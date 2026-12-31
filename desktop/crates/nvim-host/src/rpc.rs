use crate::error::{Error, Result};
use rmpv::Value;
use std::collections::HashMap;
use std::io::{BufReader, BufWriter, Read, Write};
use std::process::{Child, ChildStdin};
use std::sync::atomic::{AtomicU64, Ordering};
use std::sync::mpsc::{self, RecvTimeoutError, Sender};
use std::sync::{Arc, Mutex, PoisonError};
use std::thread;
use std::time::Duration;

const REQUEST: u64 = 0;
const RESPONSE: u64 = 1;
const NOTIFICATION: u64 = 2;

type Reply = std::result::Result<Value, Value>;

pub trait Handler: Send + 'static {
    fn notification(&mut self, method: &str, params: Vec<Value>);
    fn closed(&mut self);
}

pub struct Client {
    writer: Mutex<BufWriter<ChildStdin>>,
    pending: Mutex<HashMap<u64, Sender<Reply>>>,
    next_id: AtomicU64,
    child: Mutex<Child>,
}

impl Client {
    pub fn start(mut child: Child, handler: impl Handler) -> Result<Arc<Self>> {
        let stdin = child.stdin.take().ok_or(Error::Closed)?;
        let stdout = child.stdout.take().ok_or(Error::Closed)?;
        let client = Arc::new(Client {
            writer: Mutex::new(BufWriter::new(stdin)),
            pending: Mutex::new(HashMap::new()),
            next_id: AtomicU64::new(1),
            child: Mutex::new(child),
        });
        let reader = Arc::clone(&client);
        thread::Builder::new()
            .name("nvim-host-reader".into())
            .spawn(move || reader.read_loop(stdout, handler))
            .map_err(Error::Spawn)?;
        Ok(client)
    }

    pub fn call(&self, method: &str, params: Vec<Value>, timeout: Duration) -> Result<Value> {
        let id = self.next_id.fetch_add(1, Ordering::Relaxed);
        let (sender, receiver) = mpsc::channel();
        self.pending.lock().unwrap_or_else(PoisonError::into_inner).insert(id, sender);
        let message = Value::Array(vec![REQUEST.into(), id.into(), method.into(), Value::Array(params)]);
        if let Err(error) = self.send(&message) {
            self.pending.lock().unwrap_or_else(PoisonError::into_inner).remove(&id);
            return Err(error);
        }
        match receiver.recv_timeout(timeout) {
            Ok(Ok(value)) => Ok(value),
            Ok(Err(error)) => Err(Error::Rejected { method: method.to_owned(), message: describe(&error) }),
            Err(RecvTimeoutError::Timeout) => {
                self.pending.lock().unwrap_or_else(PoisonError::into_inner).remove(&id);
                Err(Error::Timeout { method: method.to_owned(), timeout })
            }
            Err(RecvTimeoutError::Disconnected) => Err(Error::Closed),
        }
    }

    pub fn notify(&self, method: &str, params: Vec<Value>) -> Result<()> {
        self.send(&Value::Array(vec![NOTIFICATION.into(), method.into(), Value::Array(params)]))
    }

    pub fn shutdown(&self) {
        let mut child = self.child.lock().unwrap_or_else(PoisonError::into_inner);
        let _ = child.kill();
        let _ = child.wait();
    }

    fn send(&self, message: &Value) -> Result<()> {
        let mut writer = self.writer.lock().unwrap_or_else(PoisonError::into_inner);
        rmpv::encode::write_value(&mut *writer, message)?;
        writer.flush()?;
        Ok(())
    }

    fn refuse(&self, id: u64, method: &str) {
        let message = Value::Array(vec![
            RESPONSE.into(),
            id.into(),
            format!("{method} is not handled by this UI").into(),
            Value::Nil,
        ]);
        let _ = self.send(&message);
    }

    fn read_loop(&self, stdout: impl Read, mut handler: impl Handler) {
        let mut reader = BufReader::with_capacity(1 << 16, stdout);
        while let Ok(value) = rmpv::decode::read_value(&mut reader) {
            match Incoming::decode(value) {
                Some(Incoming::Notification { method, params }) => handler.notification(&method, params),
                Some(Incoming::Request { id, method }) => self.refuse(id, &method),
                Some(Incoming::Response { id, reply }) => {
                    let waiting = self.pending.lock().unwrap_or_else(PoisonError::into_inner).remove(&id);
                    if let Some(sender) = waiting {
                        let _ = sender.send(reply);
                    }
                }
                None => {}
            }
        }
        self.pending.lock().unwrap_or_else(PoisonError::into_inner).clear();
        handler.closed();
    }
}

enum Incoming {
    Request { id: u64, method: String },
    Response { id: u64, reply: Reply },
    Notification { method: String, params: Vec<Value> },
}

impl Incoming {
    fn decode(value: Value) -> Option<Self> {
        let Value::Array(parts) = value else { return None };
        let mut parts = parts.into_iter();
        match parts.next()?.as_u64()? {
            REQUEST => {
                let id = parts.next()?.as_u64()?;
                let method = parts.next()?.as_str()?.to_owned();
                Some(Incoming::Request { id, method })
            }
            RESPONSE => {
                let id = parts.next()?.as_u64()?;
                let error = parts.next()?;
                let result = parts.next().unwrap_or(Value::Nil);
                Some(Incoming::Response { id, reply: if error.is_nil() { Ok(result) } else { Err(error) } })
            }
            NOTIFICATION => {
                let method = parts.next()?.as_str()?.to_owned();
                let Value::Array(params) = parts.next()? else { return None };
                Some(Incoming::Notification { method, params })
            }
            _ => None,
        }
    }
}

fn describe(error: &Value) -> String {
    error
        .as_array()
        .and_then(|parts| parts.get(1))
        .and_then(Value::as_str)
        .map_or_else(|| error.to_string(), str::to_owned)
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn responses_carry_errors_or_results() {
        let ok = Incoming::decode(Value::Array(vec![1.into(), 4.into(), Value::Nil, 9.into()]));
        assert!(matches!(ok, Some(Incoming::Response { id: 4, reply: Ok(Value::Integer(_)) })));
        let failed = Incoming::decode(Value::Array(vec![1.into(), 5.into(), "bad".into(), Value::Nil]));
        assert!(matches!(failed, Some(Incoming::Response { id: 5, reply: Err(_) })));
    }

    #[test]
    fn neovim_errors_read_as_their_message() {
        let error = Value::Array(vec![0.into(), "Invalid key".into()]);
        assert_eq!(describe(&error), "Invalid key");
    }

    #[test]
    fn malformed_messages_are_dropped() {
        assert!(Incoming::decode(Value::from("noise")).is_none());
        assert!(Incoming::decode(Value::Array(vec![7.into()])).is_none());
    }
}
