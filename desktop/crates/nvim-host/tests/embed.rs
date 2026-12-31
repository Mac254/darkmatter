use nvim_host::{Batch, Event, Host, Launch, Notice, Sink};
use std::sync::mpsc::{self, Receiver, Sender};
use std::time::{Duration, Instant};

struct Collect(Sender<Batch>, Sender<Notice>);

impl Sink for Collect {
    fn batch(&self, batch: Batch) {
        let _ = self.0.send(batch);
    }

    fn notice(&self, notice: Notice) {
        let _ = self.1.send(notice);
    }

    fn exited(&self) {}
}

fn nvim_available() -> bool {
    std::process::Command::new("nvim").arg("--version").output().is_ok_and(|output| output.status.success())
}

fn start_with_notices() -> (Host, Receiver<Batch>, Receiver<Notice>) {
    let (sender, receiver) = mpsc::channel();
    let (notices, notice_receiver) = mpsc::channel();
    let launch = Launch::new("nvim").args(["--clean", "-n", "-i", "NONE"]);
    let host = Host::spawn(&launch, Collect(sender, notices)).expect("nvim starts");
    host.attach(40, 10).expect("ui attaches");
    (host, receiver, notice_receiver)
}

fn start() -> (Host, Receiver<Batch>) {
    let (host, receiver, _) = start_with_notices();
    (host, receiver)
}

fn wait_for(receiver: &Receiver<Batch>, mut found: impl FnMut(&Batch) -> bool) -> Batch {
    let deadline = Instant::now() + Duration::from_secs(10);
    loop {
        let left = deadline.saturating_duration_since(Instant::now());
        let batch = receiver.recv_timeout(left).expect("a matching batch arrives in time");
        if found(&batch) {
            return batch;
        }
    }
}

fn row_text(batch: &Batch, wanted: u64) -> String {
    batch
        .events
        .iter()
        .filter_map(|event| match event {
            Event::GridLine { row, cells, .. } if *row == wanted => Some(cells),
            _ => None,
        })
        .flatten()
        .flat_map(|cell| std::iter::repeat_n(cell.0.as_str(), usize::try_from(cell.2).unwrap_or(1)))
        .collect()
}

#[test]
fn first_batch_sizes_the_grid() {
    if !nvim_available() {
        return;
    }
    let (_host, receiver) = start();
    wait_for(&receiver, |batch| {
        batch.events.iter().any(|event| matches!(event, Event::GridResize { grid: 1, width: 40, height: 10 }))
    });
}

#[test]
fn typed_text_comes_back_as_grid_lines_with_latency() {
    if !nvim_available() {
        return;
    }
    let (host, receiver) = start();
    wait_for(&receiver, |batch| batch.events.iter().any(|event| matches!(event, Event::GridResize { .. })));
    host.input("ihello<Esc>").expect("keys are sent");
    let mut latency = None;
    wait_for(&receiver, |batch| {
        latency = latency.or(batch.since_input);
        row_text(batch, 0).starts_with("hello")
    });
    assert!(latency.is_some_and(|elapsed| elapsed < Duration::from_secs(5)), "{latency:?}");
}

#[test]
fn rejected_calls_report_neovims_message() {
    if !nvim_available() {
        return;
    }
    let (host, _receiver) = start();
    let error = host.attach(40, 10).expect_err("attaching twice is refused");
    assert!(error.to_string().contains("nvim_ui_attach"), "{error}");
}

#[test]
fn darkmatter_notifications_reach_the_sink() {
    if !nvim_available() {
        return;
    }
    let (host, _receiver, notices) = start_with_notices();
    host.command(
        "lua vim.rpcnotify(vim.api.nvim_list_uis()[1].chan, 'darkmatter_preview', { kind = 'close', line = 3 })",
    )
    .expect("the command runs");
    let notice = notices.recv_timeout(Duration::from_secs(10)).expect("the notice arrives");
    assert_eq!(notice.name, "preview");
    assert_eq!(notice.payload, serde_json::json!({ "kind": "close", "line": 3 }));
}
