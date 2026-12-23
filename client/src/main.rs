//! The `avatar` command. Hands its arguments to the running app and prints what
//! comes back; the app itself decides what is right and wrong, so the two
//! cannot disagree.

mod exchange;

use std::env;
use std::ffi::OsString;
use std::io::{self, Write};
use std::os::unix::ffi::OsStrExt;
use std::path::PathBuf;
use std::process::ExitCode;

use exchange::{Answer, Failure, Output};

const HELP: &str = include_str!("../help.txt");
const WRONG_USAGE: u8 = 2;
const NOT_RUNNING: u8 = 3;

fn main() -> ExitCode {
    let arguments: Vec<OsString> = env::args_os().skip(1).collect();
    let options: Vec<&OsString> = arguments
        .iter()
        .take_while(|argument| *argument != "--")
        .collect();
    let is_given = |name: &str| options.iter().any(|argument| *argument == name);
    let wants_help = is_given("--help")
        || arguments
            .first()
            .is_some_and(|first| first == "help" || first == "-h");
    if wants_help {
        return finish(Output::Standard, HELP.as_bytes(), 0);
    }

    let result = socket_path().and_then(|path| exchange::run(path, &arguments));
    match result {
        Ok(Answer { code, output, text }) => finish(output, &text, code),
        Err(failure) => report(&failure, is_given("--json")),
    }
}

/// Where the app listens; command/socket_place.gd has the same path.
fn socket_path() -> Result<PathBuf, Failure> {
    let (variable, folder) = if cfg!(target_os = "macos") {
        ("HOME", "Library/Application Support/avatar")
    } else {
        ("XDG_RUNTIME_DIR", "avatar")
    };
    match env::var_os(variable) {
        Some(base) if !base.as_bytes().is_empty() => {
            Ok(PathBuf::from(base).join(folder).join("avatar.sock"))
        }
        _ => Err(Failure::NotRunning(format!(
            "{variable} is not set, so the avatar cannot be found"
        ))),
    }
}

fn report(failure: &Failure, as_json: bool) -> ExitCode {
    let (code, text) = match failure {
        Failure::WrongUsage(text) => (WRONG_USAGE, text),
        Failure::NotRunning(text) => (NOT_RUNNING, text),
    };
    if as_json {
        // Every text a failure can have is written in this program, without quotes in it.
        let line = format!("{{\"ok\":false,\"code\":{code},\"error\":\"{text}\"}}\n");
        return finish(Output::Standard, line.as_bytes(), code);
    }
    finish(Output::Error, format!("{text}\n").as_bytes(), code)
}

/// Writes the text and turns the code into the program's own. A reader that has
/// gone away does not change what happened.
fn finish(output: Output, text: &[u8], code: u8) -> ExitCode {
    let _ = match output {
        Output::Standard => io::stdout().write_all(text),
        Output::Error => io::stderr().write_all(text),
    };
    ExitCode::from(code)
}
