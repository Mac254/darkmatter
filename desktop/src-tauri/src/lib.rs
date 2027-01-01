mod app;
mod files;
mod git;
mod shell;

use nvim_host::{Batch, Host, Launch, Mouse, Notice, Sink};
use serde::{Serialize, Serializer};
use std::sync::atomic::{AtomicBool, Ordering};
use std::sync::{Arc, Mutex, PoisonError};
use tauri::ipc::Channel;
use tauri::{AppHandle, State};

const BENCH_OUTPUT: &str = "DARKMATTER_BENCH_OUT";

#[derive(Debug, thiserror::Error)]
enum Error {
    #[error(transparent)]
    Nvim(#[from] nvim_host::Error),
    #[error("Neovim is not running")]
    NotRunning,
    #[error("{BENCH_OUTPUT} is not set")]
    NoBenchOutput,
    #[error("could not write the benchmark result: {0}")]
    Write(#[from] std::io::Error),
    #[error("the preview only shows local addresses, not {0}")]
    Address(String),
    #[error("the main window is missing")]
    NoWindow,
    #[error(transparent)]
    Tauri(#[from] tauri::Error),
}

impl Serialize for Error {
    fn serialize<S: Serializer>(&self, serializer: S) -> Result<S::Ok, S::Error> {
        serializer.serialize_str(&self.to_string())
    }
}

type CommandResult<T = ()> = Result<T, Error>;

struct WindowSink {
    channel: Channel<Batch>,
    notices: Channel<Notice>,
    app: AppHandle,
    retired: Arc<AtomicBool>,
}

impl Sink for WindowSink {
    fn batch(&self, batch: Batch) {
        let _ = self.channel.send(batch);
    }

    fn notice(&self, notice: Notice) {
        let _ = self.notices.send(notice);
    }

    fn exited(&self) {
        if !self.retired.load(Ordering::Acquire) {
            self.app.exit(0);
        }
    }
}

struct Attached {
    host: Host,
    retired: Arc<AtomicBool>,
}

impl Drop for Attached {
    fn drop(&mut self) {
        self.retired.store(true, Ordering::Release);
    }
}

#[derive(Default)]
struct Session {
    attached: Mutex<Option<Attached>>,
}

impl Session {
    fn with_host<T>(&self, action: impl FnOnce(&Host) -> nvim_host::Result<T>) -> CommandResult<T> {
        let attached = self.attached.lock().unwrap_or_else(PoisonError::into_inner);
        let host = &attached.as_ref().ok_or(Error::NotRunning)?.host;
        Ok(action(host)?)
    }
}

#[derive(Serialize)]
struct LaunchOptions {
    bench: bool,
    trace: bool,
}

fn launch() -> Launch {
    let program = std::env::var_os("DARKMATTER_NVIM").unwrap_or_else(|| "nvim".into());
    let mut launch = Launch::new(program).args(std::env::args_os().skip(1));
    if std::env::var_os("NVIM_APPNAME").is_none() {
        launch = launch.env("NVIM_APPNAME", "darkmatter");
    }
    launch
}

#[tauri::command]
fn launch_options() -> LaunchOptions {
    LaunchOptions {
        bench: std::env::var_os(BENCH_OUTPUT).is_some(),
        trace: std::env::var_os("DARKMATTER_TRACE").is_some(),
    }
}

#[tauri::command]
fn trace(message: String) {
    eprintln!("[window] {message}");
}

#[tauri::command(async)]
fn attach(
    app: AppHandle,
    session: State<'_, Session>,
    width: u64,
    height: u64,
    on_redraw: Channel<Batch>,
    on_notice: Channel<Notice>,
) -> CommandResult {
    let mut slot = session.attached.lock().unwrap_or_else(PoisonError::into_inner);
    let folder = slot.take().and_then(|previous| previous.host.cwd());
    let retired = Arc::new(AtomicBool::new(false));
    let sink = WindowSink { channel: on_redraw, notices: on_notice, app, retired: Arc::clone(&retired) };
    let launch = match folder {
        Some(folder) => launch().cwd(folder),
        None => launch(),
    };
    let host = Host::spawn(&launch, sink)?;
    host.set_var("darkmatter_window", 1)?;
    host.set_var("darkmatter_app", 1)?;
    host.attach(width, height)?;
    *slot = Some(Attached { host, retired });
    Ok(())
}

#[tauri::command]
fn input(session: State<'_, Session>, keys: String) -> CommandResult {
    session.with_host(|host| host.input(&keys))
}

#[tauri::command]
fn resize(session: State<'_, Session>, width: u64, height: u64) -> CommandResult {
    session.with_host(|host| host.resize(width, height))
}

#[tauri::command]
fn mouse(session: State<'_, Session>, mouse: Mouse) -> CommandResult {
    session.with_host(|host| host.mouse(&mouse))
}

#[tauri::command]
fn save_bench(session: State<'_, Session>, results: serde_json::Value) -> CommandResult {
    let output = std::env::var_os(BENCH_OUTPUT).ok_or(Error::NoBenchOutput)?;
    std::fs::write(output, results.to_string())?;
    session.with_host(|host| host.command("qall!"))
}

#[cfg_attr(mobile, tauri::mobile_entry_point)]
pub fn run() {
    tauri::Builder::default()
        .plugin(tauri_plugin_opener::init())
        .manage(Session::default())
        .invoke_handler(tauri::generate_handler![
            launch_options,
            trace,
            attach,
            input,
            resize,
            mouse,
            save_bench,
            app::app_open,
            app::app_bounds,
            app::app_reload,
            app::app_close,
            shell::list_folder,
            files::create_entry,
            files::rename_entry,
            files::trash_entry,
            git::git_status,
            git::git_history,
            git::git_stage,
            git::git_unstage,
            git::git_commit,
            shell::ui_action,
            shell::relaunch
        ])
        .run(tauri::generate_context!())
        .expect("the Darkmatter window failed to start");
}
