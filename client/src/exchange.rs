//! One request to the app and its answer, without ever waiting forever.
//! command/client_connection.gd describes what goes over the socket.

use std::ffi::OsString;
use std::io::{self, BufRead, BufReader, ErrorKind, Read, Write};
use std::os::unix::ffi::OsStrExt;
use std::os::unix::net::UnixStream;
use std::path::{Path, PathBuf};
use std::sync::mpsc::{self, Sender};
use std::thread;
use std::time::{Duration, Instant};

const LARGEST_REQUEST: usize = 4096;
const HOW_TO_START: &str = if cfg!(target_os = "macos") {
    "open -a Avatar"
} else {
    "avatar-app"
};
const PATIENCE: Duration = Duration::from_secs(5);
/// macOS refuses a connection when too many others wait, just as when nobody listens.
const PATIENCE_WHEN_REFUSED: Duration = Duration::from_secs(1);
const PAUSE_WHEN_REFUSED: Duration = Duration::from_millis(50);

pub enum Output {
    Standard,
    Error,
}

pub struct Answer {
    pub code: u8,
    pub output: Output,
    pub text: Vec<u8>,
}

pub enum Failure {
    WrongUsage(String),
    NotRunning(String),
}

enum Progress {
    /// The app shows a question and answers within this time.
    WaitsForPerson(Duration),
    Finished(Result<Answer, Failure>),
}

/// The conversation runs on a thread of its own, because connecting, writing and
/// reading can each hang when the app does.
pub fn run(path: PathBuf, arguments: &[OsString]) -> Result<Answer, Failure> {
    let mut request = Vec::new();
    for argument in arguments {
        request.extend_from_slice(argument.as_bytes());
        request.push(0);
    }
    if request.len() > LARGEST_REQUEST {
        return Err(Failure::WrongUsage(format!(
            "the command is longer than {LARGEST_REQUEST} bytes"
        )));
    }

    let (progress, received) = mpsc::channel();
    thread::spawn(move || {
        let result = converse(path, &request, &progress);
        let _ = progress.send(Progress::Finished(result));
    });
    let mut patience = PATIENCE;
    loop {
        match received.recv_timeout(patience) {
            Ok(Progress::WaitsForPerson(longest)) => patience = longest + PATIENCE,
            Ok(Progress::Finished(result)) => return result,
            Err(_) => return Err(Failure::NotRunning("the avatar does not answer".into())),
        }
    }
}

fn converse(path: PathBuf, request: &[u8], progress: &Sender<Progress>) -> Result<Answer, Failure> {
    let mut stream = connect(&path).map_err(|_| {
        Failure::NotRunning(format!(
            "the avatar is not running; start it with: {HOW_TO_START}"
        ))
    })?;
    stream
        .write_all(format!("{}\n", request.len()).as_bytes())
        .map_err(|_| stopped())?;
    stream.write_all(request).map_err(|_| stopped())?;

    let mut reader = BufReader::new(stream);
    let mut first_line = read_line(&mut reader)?;
    if let Some(seconds) = first_line.strip_prefix("waiting ") {
        let seconds = seconds.parse().map_err(|_| not_understood())?;
        let _ = progress.send(Progress::WaitsForPerson(Duration::from_secs(seconds)));
        first_line = read_line(&mut reader)?;
    }
    let (code, output) = first_line.split_once(' ').ok_or_else(not_understood)?;
    let code = code.parse().map_err(|_| not_understood())?;
    let output = if output == "out" {
        Output::Standard
    } else {
        Output::Error
    };
    let mut text = Vec::new();
    reader.read_to_end(&mut text).map_err(|_| stopped())?;
    if text.last() != Some(&b'\n') {
        return Err(stopped());
    }
    Ok(Answer { code, output, text })
}

fn connect(path: &Path) -> io::Result<UnixStream> {
    let start = Instant::now();
    loop {
        match UnixStream::connect(path) {
            Err(error)
                if error.kind() == ErrorKind::ConnectionRefused
                    && start.elapsed() < PATIENCE_WHEN_REFUSED =>
            {
                thread::sleep(PAUSE_WHEN_REFUSED)
            }
            result => return result,
        }
    }
}

fn read_line(reader: &mut BufReader<UnixStream>) -> Result<String, Failure> {
    let mut line = String::new();
    match reader.read_line(&mut line) {
        Ok(_) if line.ends_with('\n') => Ok(line.trim_end().to_string()),
        _ => Err(stopped()),
    }
}

fn stopped() -> Failure {
    Failure::NotRunning("the avatar stopped before it answered".into())
}

fn not_understood() -> Failure {
    Failure::NotRunning("the avatar gave an answer this command does not understand".into())
}
