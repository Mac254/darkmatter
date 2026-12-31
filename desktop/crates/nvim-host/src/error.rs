use std::io;
use std::time::Duration;

#[derive(Debug, thiserror::Error)]
pub enum Error {
    #[error("could not start Neovim: {0}")]
    Spawn(#[source] io::Error),
    #[error("lost the connection to Neovim: {0}")]
    Io(#[from] io::Error),
    #[error("could not encode a message for Neovim: {0}")]
    Encode(#[from] rmpv::encode::Error),
    #[error("Neovim rejected {method}: {message}")]
    Rejected { method: String, message: String },
    #[error("Neovim did not answer {method} within {}ms", timeout.as_millis())]
    Timeout { method: String, timeout: Duration },
    #[error("Neovim has exited")]
    Closed,
}

pub type Result<T, E = Error> = std::result::Result<T, E>;
