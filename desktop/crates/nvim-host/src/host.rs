use crate::error::{Error, Result};
use crate::notice::Notice;
use crate::redraw::{Event, Parser};
use crate::rpc::{Client, Handler};
use rmpv::Value;
use serde::{Deserialize, Serialize, Serializer};
use std::ffi::OsString;
use std::path::PathBuf;
use std::process::{Command, Stdio};
use std::sync::{Arc, Mutex, PoisonError};
use std::time::{Duration, Instant};

const CALL_TIMEOUT: Duration = Duration::from_secs(10);

#[derive(Debug, Clone)]
pub struct Launch {
    program: OsString,
    args: Vec<OsString>,
    env: Vec<(OsString, OsString)>,
    cwd: Option<PathBuf>,
}

impl Launch {
    pub fn new(program: impl Into<OsString>) -> Self {
        Launch { program: program.into(), args: Vec::new(), env: Vec::new(), cwd: None }
    }

    #[must_use]
    pub fn args<I, S>(mut self, args: I) -> Self
    where
        I: IntoIterator<Item = S>,
        S: Into<OsString>,
    {
        self.args.extend(args.into_iter().map(Into::into));
        self
    }

    #[must_use]
    pub fn env(mut self, key: impl Into<OsString>, value: impl Into<OsString>) -> Self {
        self.env.push((key.into(), value.into()));
        self
    }

    #[must_use]
    pub fn cwd(mut self, cwd: impl Into<PathBuf>) -> Self {
        self.cwd = Some(cwd.into());
        self
    }

    fn command(&self) -> Command {
        let mut command = Command::new(&self.program);
        command.arg("--embed").args(&self.args).stdin(Stdio::piped()).stdout(Stdio::piped()).stderr(Stdio::inherit());
        command.envs(self.env.iter().map(|(key, value)| (key, value)));
        if let Some(cwd) = &self.cwd {
            command.current_dir(cwd);
        }
        command
    }
}

#[derive(Debug, Clone, Serialize)]
pub struct Batch {
    pub events: Vec<Event>,
    #[serde(rename = "since_input_us", serialize_with = "micros")]
    pub since_input: Option<Duration>,
}

#[allow(clippy::ref_option)]
fn micros<S: Serializer>(value: &Option<Duration>, serializer: S) -> std::result::Result<S::Ok, S::Error> {
    match value {
        Some(duration) => serializer.serialize_u64(u64::try_from(duration.as_micros()).unwrap_or(u64::MAX)),
        None => serializer.serialize_none(),
    }
}

pub trait Sink: Send + 'static {
    fn batch(&self, batch: Batch);
    fn notice(&self, notice: Notice);
    fn exited(&self);
}

#[derive(Debug, Clone, Copy, PartialEq, Eq, Deserialize)]
#[serde(rename_all = "lowercase")]
pub enum Button {
    Left,
    Right,
    Middle,
    Wheel,
    Move,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq, Deserialize)]
#[serde(rename_all = "lowercase")]
pub enum Action {
    Press,
    Drag,
    Release,
    Up,
    Down,
    Left,
    Right,
    Hover,
}

#[derive(Debug, Clone, Deserialize)]
pub struct Mouse {
    pub button: Button,
    pub action: Action,
    #[serde(default)]
    pub modifier: String,
    pub row: u64,
    pub col: u64,
}

impl Button {
    fn name(self) -> &'static str {
        match self {
            Button::Left => "left",
            Button::Right => "right",
            Button::Middle => "middle",
            Button::Wheel => "wheel",
            Button::Move => "move",
        }
    }
}

impl Action {
    fn name(self) -> &'static str {
        match self {
            Action::Press => "press",
            Action::Drag => "drag",
            Action::Release => "release",
            Action::Up => "up",
            Action::Down => "down",
            Action::Left => "left",
            Action::Right => "right",
            Action::Hover => "",
        }
    }
}

type InputStamp = Arc<Mutex<Option<Instant>>>;

struct Forwarder<S: Sink> {
    parser: Parser,
    sink: S,
    last_input: InputStamp,
}

impl<S: Sink> Handler for Forwarder<S> {
    fn notification(&mut self, method: &str, params: Vec<Value>) {
        if method != "redraw" {
            if let Some(notice) = Notice::from_notification(method, &params) {
                self.sink.notice(notice);
            }
            return;
        }
        let Forwarder { parser, sink, last_input } = self;
        parser.feed(&params, |events| {
            let since_input = last_input.lock().unwrap_or_else(PoisonError::into_inner).take().map(|at| at.elapsed());
            sink.batch(Batch { events, since_input });
        });
    }

    fn closed(&mut self) {
        self.sink.exited();
    }
}

pub struct Host {
    client: Arc<Client>,
    last_input: InputStamp,
}

impl Host {
    pub fn spawn(launch: &Launch, sink: impl Sink) -> Result<Self> {
        let child = launch.command().spawn().map_err(Error::Spawn)?;
        let last_input = InputStamp::default();
        let forwarder = Forwarder { parser: Parser::default(), sink, last_input: Arc::clone(&last_input) };
        let client = Client::start(child, forwarder)?;
        Ok(Host { client, last_input })
    }

    pub fn set_var(&self, name: &str, value: impl Into<Value>) -> Result<()> {
        self.client.call("nvim_set_var", vec![name.into(), value.into()], CALL_TIMEOUT).map(drop)
    }

    pub fn cwd(&self) -> Option<PathBuf> {
        let value =
            self.client.call("nvim_call_function", vec!["getcwd".into(), Value::Array(vec![])], CALL_TIMEOUT).ok()?;
        value.as_str().map(PathBuf::from).filter(|path| path.is_dir())
    }

    pub fn attach(&self, width: u64, height: u64) -> Result<()> {
        let options = Value::Map(vec![("rgb".into(), true.into()), ("ext_linegrid".into(), true.into())]);
        self.client.call("nvim_ui_attach", vec![width.into(), height.into(), options], CALL_TIMEOUT).map(drop)
    }

    pub fn input(&self, keys: &str) -> Result<()> {
        *self.last_input.lock().unwrap_or_else(PoisonError::into_inner) = Some(Instant::now());
        self.client.notify("nvim_input", vec![keys.into()])
    }

    pub fn resize(&self, width: u64, height: u64) -> Result<()> {
        self.client.notify("nvim_ui_try_resize", vec![width.into(), height.into()])
    }

    pub fn mouse(&self, mouse: &Mouse) -> Result<()> {
        self.client.notify(
            "nvim_input_mouse",
            vec![
                mouse.button.name().into(),
                mouse.action.name().into(),
                mouse.modifier.as_str().into(),
                0.into(),
                mouse.row.into(),
                mouse.col.into(),
            ],
        )
    }

    pub fn command(&self, command: &str) -> Result<()> {
        self.client.notify("nvim_command", vec![command.into()])
    }

    pub fn exec_lua(&self, code: &str, args: Vec<Value>) -> Result<()> {
        self.client.notify("nvim_exec_lua", vec![code.into(), Value::Array(args)])
    }
}

impl Drop for Host {
    fn drop(&mut self) {
        self.client.shutdown();
    }
}
