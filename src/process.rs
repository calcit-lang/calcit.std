use cirru_edn::{Edn, EdnListView, EdnMapView};
use std::collections::HashMap;
use std::io::{BufRead, BufReader, Read, Write};
use std::panic::{AssertUnwindSafe, catch_unwind};
use std::process::{Child, ChildStderr, ChildStdin, ChildStdout, Command, ExitStatus, Stdio};
use std::sync::atomic::{AtomicBool, AtomicU64, Ordering};
use std::sync::{Arc, Mutex, OnceLock, mpsc};
use std::thread;
use std::time::{Duration, Instant};

use crate::ffi::{
  CalcitFfiAsyncHostV1, CalcitFfiAsyncTaskV1, FFI_STATUS_HANDLE_CLOSING, FFI_STATUS_HANDLE_FINISHED, FFI_STATUS_INTERNAL_ERROR,
  FFI_STATUS_INVALID_PAYLOAD, FFI_STATUS_OK, FFI_TASK_SERIAL_EVENTS, FFI_TASK_STREAM, configure_task, prepare_async_call,
  publish_complete, publish_emit_until, publish_failure,
};

struct RawCommandOutput {
  exit_code: Option<i32>,
  signal: Option<String>,
  success: bool,
  stdout: String,
  stderr: String,
}

enum StructuredErrorKind {
  SpawnFailed(String),
  InvalidUtf8(String),
  StdinFailed(String),
  Timeout(f64),
  Cancelled(String),
}

struct ParsedProcessRequest {
  program: String,
  extra_args: Vec<String>,
  cwd: Option<String>,
  env: Vec<(String, String)>,
  stdin: Option<String>,
  timeout: Option<(f64, Duration)>,
}

fn exit_status_code_and_signal(status: ExitStatus) -> (Option<i32>, Option<String>) {
  if let Some(code) = status.code() {
    return (Some(code), None);
  }
  #[cfg(unix)]
  {
    use std::os::unix::process::ExitStatusExt;
    if let Some(sig) = status.signal() {
      let name = match sig {
        1 => "SIGHUP".to_owned(),
        2 => "SIGINT".to_owned(),
        3 => "SIGQUIT".to_owned(),
        6 => "SIGABRT".to_owned(),
        9 => "SIGKILL".to_owned(),
        13 => "SIGPIPE".to_owned(),
        14 => "SIGALRM".to_owned(),
        15 => "SIGTERM".to_owned(),
        other => format!("SIG{other}"),
      };
      return (None, Some(name));
    }
  }
  (None, None)
}

#[allow(clippy::mutable_key_type)]
fn build_process_result_edn(
  exit_code: Option<i32>,
  signal: Option<String>,
  success: bool,
  stdout: String,
  stderr: String,
  timed_out: bool,
) -> Edn {
  let mut data: HashMap<Edn, Edn> = HashMap::with_capacity(6);
  data.insert(
    Edn::tag("exit-code"),
    match exit_code {
      Some(code) => Edn::Number(f64::from(code)),
      None => Edn::Nil,
    },
  );
  data.insert(
    Edn::tag("signal"),
    match signal {
      Some(sig) => Edn::Str(sig.into()),
      None => Edn::Nil,
    },
  );
  data.insert(Edn::tag("success?"), Edn::Bool(success));
  data.insert(Edn::tag("stdout"), Edn::Str(stdout.into()));
  data.insert(Edn::tag("stderr"), Edn::Str(stderr.into()));
  data.insert(Edn::tag("timed-out?"), Edn::Bool(timed_out));
  Edn::Map(EdnMapView(data))
}

#[allow(clippy::mutable_key_type)]
fn encode_run_wire_ok(output: RawCommandOutput) -> Edn {
  let mut wire: HashMap<Edn, Edn> = HashMap::with_capacity(5);
  wire.insert(Edn::tag("ok?"), Edn::Bool(true));
  wire.insert(
    Edn::tag("result"),
    build_process_result_edn(output.exit_code, output.signal, output.success, output.stdout, output.stderr, false),
  );
  wire.insert(Edn::tag("error-kind"), Edn::Nil);
  wire.insert(Edn::tag("error-message"), Edn::Nil);
  wire.insert(Edn::tag("error-timeout-ms"), Edn::Nil);
  Edn::Map(EdnMapView(wire))
}

#[allow(clippy::mutable_key_type)]
fn encode_run_wire_err(err: StructuredErrorKind) -> Edn {
  let (kind, message, timeout_ms) = match err {
    StructuredErrorKind::SpawnFailed(msg) => ("spawn-failed", msg, None),
    StructuredErrorKind::InvalidUtf8(msg) => ("invalid-utf8", msg, None),
    StructuredErrorKind::StdinFailed(msg) => ("stdin-failed", msg, None),
    StructuredErrorKind::Timeout(ms) => ("timeout", String::new(), Some(ms)),
    StructuredErrorKind::Cancelled(reason) => ("cancelled", reason, None),
  };
  let mut wire: HashMap<Edn, Edn> = HashMap::with_capacity(5);
  wire.insert(Edn::tag("ok?"), Edn::Bool(false));
  wire.insert(Edn::tag("result"), Edn::Nil);
  wire.insert(Edn::tag("error-kind"), Edn::str(kind));
  wire.insert(Edn::tag("error-message"), Edn::Str(message.into()));
  wire.insert(
    Edn::tag("error-timeout-ms"),
    match timeout_ms {
      Some(ms) => Edn::Number(ms),
      None => Edn::Nil,
    },
  );
  Edn::Map(EdnMapView(wire))
}

#[allow(clippy::mutable_key_type)]
fn encode_prepare_stream_wire_ok(stream_id: u64) -> Edn {
  let mut wire: HashMap<Edn, Edn> = HashMap::with_capacity(5);
  wire.insert(Edn::tag("ok?"), Edn::Bool(true));
  wire.insert(Edn::tag("stream-id"), Edn::Number(stream_id as f64));
  wire.insert(Edn::tag("error-kind"), Edn::Nil);
  wire.insert(Edn::tag("error-message"), Edn::Nil);
  wire.insert(Edn::tag("error-timeout-ms"), Edn::Nil);
  Edn::Map(EdnMapView(wire))
}

#[allow(clippy::mutable_key_type)]
fn encode_prepare_stream_wire_err(err: StructuredErrorKind) -> Edn {
  let (kind, message, timeout_ms) = match err {
    StructuredErrorKind::SpawnFailed(msg) => ("spawn-failed", msg, None),
    StructuredErrorKind::InvalidUtf8(msg) => ("invalid-utf8", msg, None),
    StructuredErrorKind::StdinFailed(msg) => ("stdin-failed", msg, None),
    StructuredErrorKind::Timeout(ms) => ("timeout", String::new(), Some(ms)),
    StructuredErrorKind::Cancelled(reason) => ("cancelled", reason, None),
  };
  let mut wire: HashMap<Edn, Edn> = HashMap::with_capacity(5);
  wire.insert(Edn::tag("ok?"), Edn::Bool(false));
  wire.insert(Edn::tag("stream-id"), Edn::Nil);
  wire.insert(Edn::tag("error-kind"), Edn::str(kind));
  wire.insert(Edn::tag("error-message"), Edn::Str(message.into()));
  wire.insert(
    Edn::tag("error-timeout-ms"),
    match timeout_ms {
      Some(ms) => Edn::Number(ms),
      None => Edn::Nil,
    },
  );
  Edn::Map(EdnMapView(wire))
}

#[allow(clippy::mutable_key_type)]
fn encode_stream_event_chunk(kind: &str, text: String) -> Edn {
  let mut wire: HashMap<Edn, Edn> = HashMap::with_capacity(5);
  wire.insert(Edn::tag("kind"), Edn::str(kind));
  wire.insert(Edn::tag("text"), Edn::Str(text.into()));
  wire.insert(Edn::tag("result"), Edn::Nil);
  wire.insert(Edn::tag("error-kind"), Edn::Nil);
  wire.insert(Edn::tag("error-timeout-ms"), Edn::Nil);
  Edn::Map(EdnMapView(wire))
}

#[allow(clippy::mutable_key_type)]
fn encode_stream_event_exit(exit_code: Option<i32>, signal: Option<String>, success: bool) -> Edn {
  let mut wire: HashMap<Edn, Edn> = HashMap::with_capacity(5);
  wire.insert(Edn::tag("kind"), Edn::str("exit"));
  wire.insert(Edn::tag("text"), Edn::str(""));
  wire.insert(
    Edn::tag("result"),
    build_process_result_edn(exit_code, signal, success, String::new(), String::new(), false),
  );
  wire.insert(Edn::tag("error-kind"), Edn::Nil);
  wire.insert(Edn::tag("error-timeout-ms"), Edn::Nil);
  Edn::Map(EdnMapView(wire))
}

#[allow(clippy::mutable_key_type)]
fn encode_stream_event_error(err: StructuredErrorKind) -> Edn {
  let (err_kind, message, timeout_ms) = match err {
    StructuredErrorKind::SpawnFailed(msg) => ("spawn-failed", msg, None),
    StructuredErrorKind::InvalidUtf8(msg) => ("invalid-utf8", msg, None),
    StructuredErrorKind::StdinFailed(msg) => ("stdin-failed", msg, None),
    StructuredErrorKind::Timeout(ms) => ("timeout", String::new(), Some(ms)),
    StructuredErrorKind::Cancelled(reason) => ("cancelled", reason, None),
  };
  let mut wire: HashMap<Edn, Edn> = HashMap::with_capacity(5);
  wire.insert(Edn::tag("kind"), Edn::str("error"));
  wire.insert(Edn::tag("text"), Edn::Str(message.into()));
  wire.insert(Edn::tag("result"), Edn::Nil);
  wire.insert(Edn::tag("error-kind"), Edn::str(err_kind));
  wire.insert(
    Edn::tag("error-timeout-ms"),
    match timeout_ms {
      Some(ms) => Edn::Number(ms),
      None => Edn::Nil,
    },
  );
  Edn::Map(EdnMapView(wire))
}

fn parse_structured_request(args: &[Edn], method: &str) -> Result<Result<ParsedProcessRequest, StructuredErrorKind>, String> {
  let [
    Edn::List(EdnListView(parts)),
    Edn::Bool(has_cwd),
    Edn::Str(cwd_str),
    Edn::Map(EdnMapView(env_map)),
    Edn::Bool(has_stdin),
    Edn::Str(stdin_str),
    Edn::Bool(has_timeout),
    Edn::Number(timeout_ms),
  ] = args
  else {
    return Err(format!("{method} received unexpected argument payload: {args:?}"));
  };

  let command_parts = parts
    .iter()
    .map(|part| match part {
      Edn::Str(value) => Ok(value.to_string()),
      _ => Err(format!("{method} expected string command arguments: {args:?}")),
    })
    .collect::<Result<Vec<_>, _>>()?;

  let mut env_pairs = Vec::with_capacity(env_map.len());
  for (key, val) in env_map {
    let key_str = match key {
      Edn::Str(s) => s.to_string(),
      Edn::Tag(t) => t.ref_str().to_owned(),
      _ => return Err(format!("{method} expected string env keys: {args:?}")),
    };
    let Edn::Str(val_str) = val else {
      return Err(format!("{method} expected string env values: {args:?}"));
    };
    env_pairs.push((key_str, val_str.to_string()));
  }

  let Some((program, extra_args)) = command_parts.split_first() else {
    return Ok(Err(StructuredErrorKind::SpawnFailed("command list cannot be empty".to_owned())));
  };
  if program.is_empty() {
    return Ok(Err(StructuredErrorKind::SpawnFailed("executable name cannot be empty".to_owned())));
  }

  let timeout = if *has_timeout {
    if !timeout_ms.is_finite() || *timeout_ms <= 0.0 {
      return Ok(Err(StructuredErrorKind::SpawnFailed(format!(
        "timeout-ms must be a positive finite number, got {timeout_ms}"
      ))));
    }
    Some((*timeout_ms, Duration::from_secs_f64(*timeout_ms / 1000.0)))
  } else {
    None
  };

  Ok(Ok(ParsedProcessRequest {
    program: program.clone(),
    extra_args: extra_args.to_vec(),
    cwd: has_cwd.then(|| cwd_str.to_string()),
    env: env_pairs,
    stdin: has_stdin.then(|| stdin_str.to_string()),
    timeout,
  }))
}

fn spawn_configured_child(
  req: &ParsedProcessRequest,
) -> Result<(Child, Option<ChildStdin>, ChildStdout, ChildStderr), StructuredErrorKind> {
  let mut cmd = Command::new(&req.program);
  cmd.args(&req.extra_args);
  if let Some(cwd) = &req.cwd {
    cmd.current_dir(cwd);
  }
  if !req.env.is_empty() {
    cmd.envs(req.env.iter().map(|(k, v)| (k.as_str(), v.as_str())));
  }
  cmd.stdin(if req.stdin.is_some() { Stdio::piped() } else { Stdio::null() });
  cmd.stdout(Stdio::piped());
  cmd.stderr(Stdio::piped());

  let mut child = cmd
    .spawn()
    .map_err(|error| StructuredErrorKind::SpawnFailed(format!("failed to spawn `{}`: {error}", req.program)))?;

  let stdin_pipe = if req.stdin.is_some() {
    let Some(pipe) = child.stdin.take() else {
      let _ = child.kill();
      let _ = child.wait();
      return Err(StructuredErrorKind::SpawnFailed("failed to capture child stdin pipe".to_owned()));
    };
    Some(pipe)
  } else {
    None
  };
  let Some(stdout_pipe) = child.stdout.take() else {
    let _ = child.kill();
    let _ = child.wait();
    return Err(StructuredErrorKind::SpawnFailed("failed to capture child stdout pipe".to_owned()));
  };
  let Some(stderr_pipe) = child.stderr.take() else {
    let _ = child.kill();
    let _ = child.wait();
    return Err(StructuredErrorKind::SpawnFailed("failed to capture child stderr pipe".to_owned()));
  };
  Ok((child, stdin_pipe, stdout_pipe, stderr_pipe))
}

fn run_structured_command(req: ParsedProcessRequest) -> Result<RawCommandOutput, StructuredErrorKind> {
  let (mut child, stdin_pipe, mut stdout_pipe, mut stderr_pipe) = spawn_configured_child(&req)?;

  let stdin_handle = match (stdin_pipe, req.stdin) {
    (Some(mut pipe), Some(input)) => Some(thread::spawn(move || -> Option<String> {
      if let Err(err) = pipe.write_all(input.as_bytes()).and_then(|()| pipe.flush()) {
        return Some(format!("failed to write process stdin: {err}"));
      }
      drop(pipe);
      None
    })),
    _ => None,
  };

  let (out_tx, out_rx) = mpsc::channel();
  thread::spawn(move || {
    let mut buf = Vec::new();
    let res = stdout_pipe.read_to_end(&mut buf).map(|_| buf);
    let _ = out_tx.send(res);
  });

  let (err_tx, err_rx) = mpsc::channel();
  thread::spawn(move || {
    let mut buf = Vec::new();
    let res = stderr_pipe.read_to_end(&mut buf).map(|_| buf);
    let _ = err_tx.send(res);
  });

  let status = match req.timeout {
    None => child
      .wait()
      .map_err(|err| StructuredErrorKind::SpawnFailed(format!("failed waiting on child process: {err}")))?,
    Some((timeout_ms, duration)) => {
      let deadline = Instant::now() + duration;
      loop {
        match child.try_wait() {
          Ok(Some(status)) => break status,
          Ok(None) => {
            if Instant::now() >= deadline {
              let _ = child.kill();
              let _ = child.wait();
              return Err(StructuredErrorKind::Timeout(timeout_ms));
            }
            let remaining = deadline.saturating_duration_since(Instant::now());
            thread::sleep(remaining.min(Duration::from_millis(2)));
          }
          Err(err) => {
            let _ = child.kill();
            let _ = child.wait();
            return Err(StructuredErrorKind::SpawnFailed(format!("failed waiting on child process: {err}")));
          }
        }
      }
    }
  };

  if let Some(handle) = stdin_handle
    && let Ok(Some(stdin_err)) = handle.join()
  {
    return Err(StructuredErrorKind::StdinFailed(stdin_err));
  }

  let stdout_bytes = out_rx
    .recv()
    .map_err(|err| StructuredErrorKind::SpawnFailed(format!("stdout reader disconnected: {err}")))?
    .map_err(|err| StructuredErrorKind::SpawnFailed(format!("failed reading stdout: {err}")))?;
  let stderr_bytes = err_rx
    .recv()
    .map_err(|err| StructuredErrorKind::SpawnFailed(format!("stderr reader disconnected: {err}")))?
    .map_err(|err| StructuredErrorKind::SpawnFailed(format!("failed reading stderr: {err}")))?;

  let stdout = String::from_utf8(stdout_bytes)
    .map_err(|error| StructuredErrorKind::InvalidUtf8(format!("command stdout is not UTF-8: {error}")))?;
  let stderr = String::from_utf8(stderr_bytes)
    .map_err(|error| StructuredErrorKind::InvalidUtf8(format!("command stderr is not UTF-8: {error}")))?;

  let (exit_code, signal) = exit_status_code_and_signal(status);
  Ok(RawCommandOutput {
    exit_code,
    signal,
    success: status.success(),
    stdout,
    stderr,
  })
}

pub fn run_process(args: Vec<Edn>) -> Result<Edn, String> {
  match parse_structured_request(&args, "run-process")? {
    Ok(req) => match run_structured_command(req) {
      Ok(output) => Ok(encode_run_wire_ok(output)),
      Err(err) => Ok(encode_run_wire_err(err)),
    },
    Err(err) => Ok(encode_run_wire_err(err)),
  }
}

fn parse_command_args(args: &[Edn], method: &str) -> Result<(String, Vec<String>), String> {
  let [Edn::Str(dir), Edn::List(EdnListView(parts))] = args else {
    return Err(format!("{method} expected working directory and command list: {args:?}"));
  };
  let command_parts = parts
    .iter()
    .map(|part| match part {
      Edn::Str(value) => Ok(value.to_string()),
      _ => Err(format!("{method} expected string arguments: {args:?}")),
    })
    .collect::<Result<Vec<_>, _>>()?;
  Ok((dir.to_string(), command_parts))
}

fn parse_command(args: &[Edn], method: &str) -> Result<(String, String, Vec<String>), String> {
  let (dir, parts) = parse_command_args(args, method)?;
  let Some((program, extra_args)) = parts.split_first() else {
    return Err(format!("{method} expected a non-empty string command: {args:?}"));
  };
  Ok((dir, program.clone(), extra_args.to_vec()))
}

fn run_utf8_command(dir: &str, program: &str, extra_args: &[String]) -> Result<RawCommandOutput, String> {
  let output = Command::new(program)
    .current_dir(dir)
    .args(extra_args)
    .stdin(Stdio::null())
    .output()
    .map_err(|error| format!("failed to execute command: {error}"))?;
  let stdout = String::from_utf8(output.stdout).map_err(|error| format!("command stdout is not UTF-8: {error}"))?;
  let stderr = String::from_utf8(output.stderr).map_err(|error| format!("command stderr is not UTF-8: {error}"))?;
  let (exit_code, signal) = exit_status_code_and_signal(output.status);
  Ok(RawCommandOutput {
    exit_code,
    signal,
    success: output.status.success(),
    stdout,
    stderr,
  })
}

pub fn execute_command(args: Vec<Edn>) -> Result<Edn, String> {
  let (dir, program, extra_args) = parse_command(&args, "execute-command")?;
  let output = run_utf8_command(&dir, &program, &extra_args)?;
  Ok(Edn::List(EdnListView(vec![
    Edn::Str(output.stdout.into()),
    Edn::Str(output.stderr.into()),
  ])))
}

pub fn execute_command_result(args: Vec<Edn>) -> Result<Edn, String> {
  let (dir, parts) = parse_command_args(&args, "execute-command-result")?;
  let Some((program, extra_args)) = parts.split_first() else {
    return Ok(Edn::enum_value(
      "err",
      vec![Edn::str("execute-result! expected a non-empty command list")],
    ));
  };
  match run_utf8_command(&dir, program, extra_args) {
    Ok(output) => Ok(Edn::enum_value(
      "ok",
      vec![build_process_result_edn(
        output.exit_code,
        output.signal,
        output.success,
        output.stdout,
        output.stderr,
        false,
      )],
    )),
    Err(message) => Ok(Edn::enum_value("err", vec![Edn::Str(message.into())])),
  }
}

struct PreparedStreamProcess {
  child: Child,
  stdin_pipe: Option<ChildStdin>,
  stdin_data: Option<String>,
  stdout_pipe: ChildStdout,
  stderr_pipe: ChildStderr,
  timeout: Option<(f64, Duration)>,
}

struct StreamWorkerInputs {
  stdin_pipe: Option<ChildStdin>,
  stdin_data: Option<String>,
  stdout_pipe: ChildStdout,
  stderr_pipe: ChildStderr,
  timeout: Option<(f64, Duration)>,
}

enum StructuredStreamSignal {
  Chunk(&'static str, String),
  PipeEof,
  InvalidUtf8(String),
  ReadError(String),
  StdinFailed(String),
  TimedOut(f64),
  Cancelled(String),
}

struct StructuredStreamControl {
  cancelled: AtomicBool,
  finished: AtomicBool,
  child: Mutex<Option<Child>>,
  signal_tx: mpsc::Sender<StructuredStreamSignal>,
  host: CalcitFfiAsyncHostV1,
  task: CalcitFfiAsyncTaskV1,
}

static PREPARED_STREAMS: OnceLock<Mutex<HashMap<u64, PreparedStreamProcess>>> = OnceLock::new();
static STRUCTURED_STREAM_CONTROLS: OnceLock<Mutex<HashMap<u64, Arc<StructuredStreamControl>>>> = OnceLock::new();

fn prepared_streams() -> &'static Mutex<HashMap<u64, PreparedStreamProcess>> {
  PREPARED_STREAMS.get_or_init(|| Mutex::new(HashMap::new()))
}

fn structured_stream_controls() -> &'static Mutex<HashMap<u64, Arc<StructuredStreamControl>>> {
  STRUCTURED_STREAM_CONTROLS.get_or_init(|| Mutex::new(HashMap::new()))
}

pub fn prepare_stream_process(args: Vec<Edn>) -> Result<Edn, String> {
  let req = match parse_structured_request(&args, "prepare-stream-process")? {
    Ok(req) => req,
    Err(err) => return Ok(encode_prepare_stream_wire_err(err)),
  };
  let (child, stdin_pipe, stdout_pipe, stderr_pipe) = match spawn_configured_child(&req) {
    Ok(parts) => parts,
    Err(err) => return Ok(encode_prepare_stream_wire_err(err)),
  };
  let stream_id = next_process_context();
  prepared_streams().lock().unwrap_or_else(|poisoned| poisoned.into_inner()).insert(
    stream_id,
    PreparedStreamProcess {
      child,
      stdin_pipe,
      stdin_data: req.stdin,
      stdout_pipe,
      stderr_pipe,
      timeout: req.timeout,
    },
  );
  Ok(encode_prepare_stream_wire_ok(stream_id))
}

pub fn cancel_stream_process(args: Vec<Edn>) -> Result<Edn, String> {
  let [Edn::Number(raw_id), Edn::Str(reason)] = args.as_slice() else {
    return Err(format!("cancel-stream-process expected stream-id and reason: {args:?}"));
  };
  let stream_id = *raw_id as u64;
  if let Some(mut prepared) = prepared_streams()
    .lock()
    .unwrap_or_else(|poisoned| poisoned.into_inner())
    .remove(&stream_id)
  {
    let _ = prepared.child.kill();
    let _ = prepared.child.wait();
    return Ok(Edn::Nil);
  }
  let control = structured_stream_controls()
    .lock()
    .unwrap_or_else(|poisoned| poisoned.into_inner())
    .get(&stream_id)
    .cloned();
  if let Some(control) = control
    && !control.cancelled.swap(true, Ordering::AcqRel)
  {
    if let Some(child) = control.child.lock().unwrap_or_else(|poisoned| poisoned.into_inner()).as_mut() {
      let _ = child.kill();
    }
    let _ = control.signal_tx.send(StructuredStreamSignal::Cancelled(reason.to_string()));
  }
  Ok(Edn::Nil)
}

unsafe extern "C" fn cancel_structured_stream_host(
  task_context: u64,
  _task_handle: u64,
  reason_ptr: *const u8,
  reason_len: usize,
) -> i32 {
  if reason_ptr.is_null() && reason_len != 0 {
    return FFI_STATUS_INVALID_PAYLOAD;
  }
  let reason = if reason_len == 0 {
    "cancelled".to_owned()
  } else {
    // SAFETY: reason bytes are valid for this cancellation callback.
    let bytes = unsafe { std::slice::from_raw_parts(reason_ptr, reason_len) };
    String::from_utf8_lossy(bytes).into_owned()
  };
  let control = structured_stream_controls()
    .lock()
    .unwrap_or_else(|poisoned| poisoned.into_inner())
    .get(&task_context)
    .cloned();
  let Some(control) = control else {
    return FFI_STATUS_HANDLE_FINISHED;
  };
  control.cancelled.store(true, Ordering::Release);
  if let Some(child) = control.child.lock().unwrap_or_else(|poisoned| poisoned.into_inner()).as_mut() {
    let _ = child.kill();
  }
  let _ = control.signal_tx.send(StructuredStreamSignal::Cancelled(reason));
  FFI_STATUS_OK
}

fn forward_utf8_chunks<R: Read + Send + 'static>(pipe: R, name: &'static str, tx: mpsc::Sender<StructuredStreamSignal>) {
  thread::spawn(move || {
    let mut reader = BufReader::new(pipe);
    loop {
      let mut buf = Vec::new();
      match reader.read_until(b'\n', &mut buf) {
        Ok(0) => {
          let _ = tx.send(StructuredStreamSignal::PipeEof);
          return;
        }
        Ok(_) => match String::from_utf8(buf) {
          Ok(chunk) => {
            if tx.send(StructuredStreamSignal::Chunk(name, chunk)).is_err() {
              return;
            }
          }
          Err(err) => {
            let _ = tx.send(StructuredStreamSignal::InvalidUtf8(format!("command {name} is not UTF-8: {err}")));
            return;
          }
        },
        Err(err) => {
          let _ = tx.send(StructuredStreamSignal::ReadError(format!("failed reading process {name}: {err}")));
          return;
        }
      }
    }
  });
}

fn reap_structured_child(control: &StructuredStreamControl) -> Option<ExitStatus> {
  loop {
    let outcome = {
      let mut guard = control.child.lock().unwrap_or_else(|poisoned| poisoned.into_inner());
      let child = guard.as_mut()?;
      match child.try_wait() {
        Ok(Some(status)) => {
          *guard = None;
          Some(Some(status))
        }
        Ok(None) => {
          if control.cancelled.load(Ordering::Acquire) {
            let _ = child.kill();
          }
          None
        }
        Err(_) => {
          *guard = None;
          Some(None)
        }
      }
    };
    if let Some(done) = outcome {
      return done;
    }
    thread::sleep(Duration::from_millis(3));
  }
}

fn kill_structured_child(control: &StructuredStreamControl) {
  if let Some(child) = control.child.lock().unwrap_or_else(|poisoned| poisoned.into_inner()).as_mut() {
    let _ = child.kill();
  }
}

fn run_structured_stream_worker(
  stream_id: u64,
  control: Arc<StructuredStreamControl>,
  rx: mpsc::Receiver<StructuredStreamSignal>,
  inputs: StreamWorkerInputs,
) {
  forward_utf8_chunks(inputs.stdout_pipe, "stdout", control.signal_tx.clone());
  forward_utf8_chunks(inputs.stderr_pipe, "stderr", control.signal_tx.clone());

  if let (Some(mut pipe), Some(input)) = (inputs.stdin_pipe, inputs.stdin_data) {
    let tx = control.signal_tx.clone();
    let control_ref = Arc::clone(&control);
    thread::spawn(move || {
      if let Err(err) = pipe.write_all(input.as_bytes()).and_then(|()| pipe.flush())
        && !control_ref.cancelled.load(Ordering::Acquire)
      {
        let _ = tx.send(StructuredStreamSignal::StdinFailed(format!("failed to write process stdin: {err}")));
      }
      drop(pipe);
    });
  }

  if let Some((timeout_ms, duration)) = inputs.timeout {
    let tx = control.signal_tx.clone();
    let control_ref = Arc::clone(&control);
    thread::spawn(move || {
      let deadline = Instant::now() + duration;
      while Instant::now() < deadline {
        if control_ref.finished.load(Ordering::Acquire) || control_ref.cancelled.load(Ordering::Acquire) {
          return;
        }
        let remaining = deadline.saturating_duration_since(Instant::now());
        thread::sleep(remaining.min(Duration::from_millis(5)));
      }
      if !control_ref.finished.load(Ordering::Acquire) && !control_ref.cancelled.load(Ordering::Acquire) {
        let _ = tx.send(StructuredStreamSignal::TimedOut(timeout_ms));
      }
    });
  }

  let mut eof_count = 0usize;
  let mut terminal_error: Option<StructuredErrorKind> = None;
  let mut host_closed = false;

  while eof_count < 2 {
    let Ok(signal) = rx.recv() else {
      break;
    };
    match signal {
      StructuredStreamSignal::Chunk(name, chunk) => {
        if control.cancelled.load(Ordering::Acquire) {
          continue;
        }
        let wire = encode_stream_event_chunk(name, chunk);
        let status = publish_emit_until(control.host, control.task, vec![wire], || {
          !control.cancelled.load(Ordering::Acquire)
        });
        if status != FFI_STATUS_OK {
          host_closed = true;
          control.cancelled.store(true, Ordering::Release);
          kill_structured_child(&control);
          break;
        }
      }
      StructuredStreamSignal::PipeEof => {
        eof_count += 1;
      }
      StructuredStreamSignal::InvalidUtf8(msg) => {
        terminal_error = Some(StructuredErrorKind::InvalidUtf8(msg));
        control.cancelled.store(true, Ordering::Release);
        kill_structured_child(&control);
        break;
      }
      StructuredStreamSignal::ReadError(msg) => {
        terminal_error = Some(StructuredErrorKind::SpawnFailed(msg));
        control.cancelled.store(true, Ordering::Release);
        kill_structured_child(&control);
        break;
      }
      StructuredStreamSignal::StdinFailed(msg) => {
        terminal_error = Some(StructuredErrorKind::StdinFailed(msg));
        control.cancelled.store(true, Ordering::Release);
        kill_structured_child(&control);
        break;
      }
      StructuredStreamSignal::TimedOut(ms) => {
        // Check if child already exited right before timeout signal arrived.
        let already_exited = control
          .child
          .lock()
          .unwrap_or_else(|poisoned| poisoned.into_inner())
          .as_mut()
          .and_then(|c| c.try_wait().ok())
          .flatten();
        if let Some(status) = already_exited {
          *control.child.lock().unwrap_or_else(|poisoned| poisoned.into_inner()) = None;
          control.finished.store(true, Ordering::Release);
          let (exit_code, sig) = exit_status_code_and_signal(status);
          let wire = encode_stream_event_exit(exit_code, sig, status.success());
          let _ = publish_emit_until(control.host, control.task, vec![wire], || true);
          let _ = publish_complete(control.host, control.task);
          structured_stream_controls()
            .lock()
            .unwrap_or_else(|poisoned| poisoned.into_inner())
            .remove(&stream_id);
          return;
        }
        terminal_error = Some(StructuredErrorKind::Timeout(ms));
        control.cancelled.store(true, Ordering::Release);
        kill_structured_child(&control);
        break;
      }
      StructuredStreamSignal::Cancelled(reason) => {
        terminal_error = Some(StructuredErrorKind::Cancelled(reason));
        control.cancelled.store(true, Ordering::Release);
        kill_structured_child(&control);
        break;
      }
    }
  }

  // Drain any synchronous cancellation signal that arrived right before EOF.
  if terminal_error.is_none() {
    while let Ok(pending) = rx.try_recv() {
      match pending {
        StructuredStreamSignal::Cancelled(reason) => {
          terminal_error = Some(StructuredErrorKind::Cancelled(reason));
          break;
        }
        StructuredStreamSignal::StdinFailed(msg) if !control.cancelled.load(Ordering::Acquire) => {
          terminal_error = Some(StructuredErrorKind::StdinFailed(msg));
          break;
        }
        StructuredStreamSignal::InvalidUtf8(msg) => {
          terminal_error = Some(StructuredErrorKind::InvalidUtf8(msg));
          break;
        }
        _ => {}
      }
    }
  }

  control.finished.store(true, Ordering::Release);
  let exit_status = reap_structured_child(&control);

  if !host_closed {
    let terminal_wire = match terminal_error {
      Some(err) => encode_stream_event_error(err),
      None => match exit_status {
        Some(status) => {
          let (exit_code, signal) = exit_status_code_and_signal(status);
          encode_stream_event_exit(exit_code, signal, status.success())
        }
        None => encode_stream_event_error(StructuredErrorKind::SpawnFailed(
          "failed waiting on streamed child process".to_owned(),
        )),
      },
    };
    let _ = publish_emit_until(control.host, control.task, vec![terminal_wire], || true);
  }

  let complete_status = publish_complete(control.host, control.task);
  if complete_status != FFI_STATUS_OK && !matches!(complete_status, FFI_STATUS_HANDLE_CLOSING | FFI_STATUS_HANDLE_FINISHED) {
    eprintln!(
      "structured process stream task {} failed to complete with status {complete_status}",
      control.task.handle
    );
  }
  structured_stream_controls()
    .lock()
    .unwrap_or_else(|poisoned| poisoned.into_inner())
    .remove(&stream_id);
}

unsafe fn start_stream_process_async_v1(
  request_ptr: *const u8,
  request_len: usize,
  task: *const CalcitFfiAsyncTaskV1,
  host: *const CalcitFfiAsyncHostV1,
) -> i32 {
  // SAFETY: forwarded from the exported async ABI contract.
  let (args, task, host) = match unsafe { prepare_async_call(request_ptr, request_len, task, host) } {
    Ok(values) => values,
    Err(status) => return status,
  };
  let [Edn::Number(raw_id)] = args.as_slice() else {
    return FFI_STATUS_INVALID_PAYLOAD;
  };
  let stream_id = *raw_id as u64;
  let prepared = prepared_streams()
    .lock()
    .unwrap_or_else(|poisoned| poisoned.into_inner())
    .remove(&stream_id);
  let Some(mut prepared) = prepared else {
    return FFI_STATUS_INVALID_PAYLOAD;
  };

  let (signal_tx, signal_rx) = mpsc::channel();
  let control = Arc::new(StructuredStreamControl {
    cancelled: AtomicBool::new(false),
    finished: AtomicBool::new(false),
    child: Mutex::new(Some(prepared.child)),
    signal_tx,
    host,
    task,
  });
  structured_stream_controls()
    .lock()
    .unwrap_or_else(|poisoned| poisoned.into_inner())
    .insert(stream_id, Arc::clone(&control));

  let status = configure_task(
    host,
    task,
    FFI_TASK_STREAM,
    FFI_TASK_SERIAL_EVENTS,
    stream_id,
    cancel_structured_stream_host,
  );
  if status != FFI_STATUS_OK {
    if let Some(child) = control.child.lock().unwrap_or_else(|poisoned| poisoned.into_inner()).as_mut() {
      let _ = child.kill();
      let _ = child.wait();
    }
    structured_stream_controls()
      .lock()
      .unwrap_or_else(|poisoned| poisoned.into_inner())
      .remove(&stream_id);
    return status;
  }

  let worker_inputs = StreamWorkerInputs {
    stdin_pipe: prepared.stdin_pipe.take(),
    stdin_data: prepared.stdin_data.take(),
    stdout_pipe: prepared.stdout_pipe,
    stderr_pipe: prepared.stderr_pipe,
    timeout: prepared.timeout,
  };

  thread::spawn(move || {
    if catch_unwind(AssertUnwindSafe(|| {
      run_structured_stream_worker(stream_id, Arc::clone(&control), signal_rx, worker_inputs)
    }))
    .is_err()
    {
      let _ = publish_failure(control.host, control.task, "structured process stream worker panicked");
      structured_stream_controls()
        .lock()
        .unwrap_or_else(|poisoned| poisoned.into_inner())
        .remove(&stream_id);
    }
  });
  FFI_STATUS_OK
}

/// Attach to a prepared structured process stream through async protocol v1.
///
/// # Safety
///
/// Request bytes and both descriptors must remain readable for this call.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn stream_process_calcit_ffi_async_v1(
  request_ptr: *const u8,
  request_len: usize,
  task: *const CalcitFfiAsyncTaskV1,
  host: *const CalcitFfiAsyncHostV1,
) -> i32 {
  catch_unwind(AssertUnwindSafe(|| {
    // SAFETY: forwarded from the exported C contract above.
    unsafe { start_stream_process_async_v1(request_ptr, request_len, task, host) }
  }))
  .unwrap_or(FFI_STATUS_INTERNAL_ERROR)
}

enum PipeEvent {
  Line(&'static str, String),
  Error(&'static str, String),
}

fn forward_lines<R: Read + Send + 'static>(pipe: R, name: &'static str, tx: mpsc::Sender<PipeEvent>) {
  thread::spawn(move || {
    for line in BufReader::new(pipe).lines() {
      match line {
        Ok(content) => {
          if tx.send(PipeEvent::Line(name, content + "\n")).is_err() {
            return;
          }
        }
        Err(error) => {
          let _ = tx.send(PipeEvent::Error(name, error.to_string()));
          return;
        }
      }
    }
  });
}

struct ProcessControl {
  cancelled: AtomicBool,
  child: Mutex<Option<Child>>,
  host: CalcitFfiAsyncHostV1,
  task: CalcitFfiAsyncTaskV1,
}

static PROCESS_CONTROLS: OnceLock<Mutex<HashMap<u64, Arc<ProcessControl>>>> = OnceLock::new();
static NEXT_PROCESS_CONTEXT: AtomicU64 = AtomicU64::new(1);

fn process_controls() -> &'static Mutex<HashMap<u64, Arc<ProcessControl>>> {
  PROCESS_CONTROLS.get_or_init(|| Mutex::new(HashMap::new()))
}

fn next_process_context() -> u64 {
  loop {
    let id = NEXT_PROCESS_CONTEXT.fetch_add(1, Ordering::Relaxed);
    if id != 0 {
      return id;
    }
  }
}

unsafe extern "C" fn cancel_process(task_context: u64, _task_handle: u64, reason_ptr: *const u8, reason_len: usize) -> i32 {
  if reason_ptr.is_null() && reason_len != 0 {
    return FFI_STATUS_INVALID_PAYLOAD;
  }
  let control = process_controls()
    .lock()
    .unwrap_or_else(|poisoned| poisoned.into_inner())
    .get(&task_context)
    .cloned();
  let Some(control) = control else {
    return FFI_STATUS_HANDLE_FINISHED;
  };
  control.cancelled.store(true, Ordering::Release);
  if let Some(child) = control.child.lock().unwrap_or_else(|poisoned| poisoned.into_inner()).as_mut() {
    let _ = child.kill();
  }
  FFI_STATUS_OK
}

fn wait_for_child(control: &ProcessControl) {
  loop {
    let done = {
      let mut child = control.child.lock().unwrap_or_else(|poisoned| poisoned.into_inner());
      match child.as_mut().and_then(|child| child.try_wait().ok()).flatten() {
        Some(_) => true,
        None => {
          if control.cancelled.load(Ordering::Acquire)
            && let Some(child) = child.as_mut()
          {
            let _ = child.kill();
          }
          false
        }
      }
    };
    if done {
      return;
    }
    thread::sleep(Duration::from_millis(5));
  }
}

fn run_process_stream(
  context: u64,
  control: Arc<ProcessControl>,
  stdout: impl Read + Send + 'static,
  stderr: impl Read + Send + 'static,
) {
  let (tx, rx) = mpsc::channel();
  forward_lines(stdout, "stdout", tx.clone());
  forward_lines(stderr, "stderr", tx.clone());
  drop(tx);
  let mut failure = None;
  for event in rx {
    if control.cancelled.load(Ordering::Acquire) {
      break;
    }
    match event {
      PipeEvent::Line(name, content) => {
        let event = Edn::typed_enum("ProcessOutput", name, vec![Edn::Str(content.into())]);
        let status = publish_emit_until(control.host, control.task, vec![event], || {
          !control.cancelled.load(Ordering::Acquire)
        });
        if status != FFI_STATUS_OK {
          if !matches!(status, FFI_STATUS_HANDLE_CLOSING | FFI_STATUS_HANDLE_FINISHED) {
            failure = Some(format!("host rejected process output with status {status}"));
          }
          break;
        }
      }
      PipeEvent::Error(name, error) => {
        failure = Some(format!("failed to read process {name}: {error}"));
        break;
      }
    }
  }
  if failure.is_some() {
    control.cancelled.store(true, Ordering::Release);
    if let Some(child) = control.child.lock().unwrap_or_else(|poisoned| poisoned.into_inner()).as_mut() {
      let _ = child.kill();
    }
  }
  wait_for_child(&control);
  let status = match failure {
    Some(error) => publish_failure(control.host, control.task, error),
    None => publish_complete(control.host, control.task),
  };
  if status != FFI_STATUS_OK {
    eprintln!(
      "process stream task {} failed to terminate with status {status}",
      control.task.handle
    );
  }
  process_controls()
    .lock()
    .unwrap_or_else(|poisoned| poisoned.into_inner())
    .remove(&context);
}

unsafe fn start_stream_command_async_v1(
  request_ptr: *const u8,
  request_len: usize,
  task: *const CalcitFfiAsyncTaskV1,
  host: *const CalcitFfiAsyncHostV1,
) -> i32 {
  // SAFETY: forwarded from the exported async ABI contract.
  let (args, task, host) = match unsafe { prepare_async_call(request_ptr, request_len, task, host) } {
    Ok(values) => values,
    Err(status) => return status,
  };
  let (dir, program, extra_args) = match parse_command(&args, "stream-command") {
    Ok(command) => command,
    Err(_) => return FFI_STATUS_INVALID_PAYLOAD,
  };
  let mut child = match Command::new(program)
    .current_dir(dir)
    .args(extra_args)
    .stdout(Stdio::piped())
    .stderr(Stdio::piped())
    .spawn()
  {
    Ok(child) => child,
    Err(_) => return FFI_STATUS_INVALID_PAYLOAD,
  };
  let Some(stdout) = child.stdout.take() else {
    let _ = child.kill();
    return FFI_STATUS_INTERNAL_ERROR;
  };
  let Some(stderr) = child.stderr.take() else {
    let _ = child.kill();
    return FFI_STATUS_INTERNAL_ERROR;
  };
  let context = next_process_context();
  let control = Arc::new(ProcessControl {
    cancelled: AtomicBool::new(false),
    child: Mutex::new(Some(child)),
    host,
    task,
  });
  process_controls()
    .lock()
    .unwrap_or_else(|poisoned| poisoned.into_inner())
    .insert(context, Arc::clone(&control));
  let status = configure_task(host, task, FFI_TASK_STREAM, FFI_TASK_SERIAL_EVENTS, context, cancel_process);
  if status != FFI_STATUS_OK {
    if let Some(child) = control.child.lock().unwrap_or_else(|poisoned| poisoned.into_inner()).as_mut() {
      let _ = child.kill();
    }
    process_controls()
      .lock()
      .unwrap_or_else(|poisoned| poisoned.into_inner())
      .remove(&context);
    return status;
  }
  thread::spawn(move || {
    if catch_unwind(AssertUnwindSafe(|| {
      run_process_stream(context, Arc::clone(&control), stdout, stderr)
    }))
    .is_err()
    {
      let _ = publish_failure(control.host, control.task, "process stream worker panicked");
      process_controls()
        .lock()
        .unwrap_or_else(|poisoned| poisoned.into_inner())
        .remove(&context);
    }
  });
  FFI_STATUS_OK
}

/// Start a cancellable process-output stream through async protocol v1.
///
/// # Safety
///
/// Request bytes and both descriptors must remain readable for this call.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn stream_command_calcit_ffi_async_v1(
  request_ptr: *const u8,
  request_len: usize,
  task: *const CalcitFfiAsyncTaskV1,
  host: *const CalcitFfiAsyncHostV1,
) -> i32 {
  catch_unwind(AssertUnwindSafe(|| {
    // SAFETY: forwarded from the exported C contract above.
    unsafe { start_stream_command_async_v1(request_ptr, request_len, task, host) }
  }))
  .unwrap_or(FFI_STATUS_INTERNAL_ERROR)
}

struct SignalControl {
  finished: AtomicBool,
  host: CalcitFfiAsyncHostV1,
  task: CalcitFfiAsyncTaskV1,
}

static SIGNAL_CONTROLS: OnceLock<Mutex<HashMap<u64, Arc<SignalControl>>>> = OnceLock::new();
static NEXT_SIGNAL_CONTEXT: AtomicU64 = AtomicU64::new(1);
static CTRL_C_INIT: OnceLock<Result<(), String>> = OnceLock::new();

fn signal_controls() -> &'static Mutex<HashMap<u64, Arc<SignalControl>>> {
  SIGNAL_CONTROLS.get_or_init(|| Mutex::new(HashMap::new()))
}

fn next_signal_context() -> u64 {
  loop {
    let id = NEXT_SIGNAL_CONTEXT.fetch_add(1, Ordering::Relaxed);
    if id != 0 {
      return id;
    }
  }
}

fn dispatch_ctrl_c() {
  let controls = signal_controls()
    .lock()
    .unwrap_or_else(|poisoned| poisoned.into_inner())
    .iter()
    .map(|(context, control)| (*context, Arc::clone(control)))
    .collect::<Vec<_>>();
  let mut finished = vec![];
  for (context, control) in controls {
    if !control.finished.load(Ordering::Acquire) {
      let status = publish_emit_until(control.host, control.task, vec![], || !control.finished.load(Ordering::Acquire));
      if matches!(status, FFI_STATUS_HANDLE_CLOSING | FFI_STATUS_HANDLE_FINISHED) {
        control.finished.store(true, Ordering::Release);
        finished.push(context);
      } else if status != FFI_STATUS_OK {
        eprintln!("Ctrl+C task {} rejected signal with status {status}", control.task.handle);
      }
    }
  }
  if !finished.is_empty() {
    let mut controls = signal_controls().lock().unwrap_or_else(|poisoned| poisoned.into_inner());
    for context in finished {
      controls.remove(&context);
    }
  }
}

fn ensure_ctrl_c_dispatcher() -> Result<(), String> {
  CTRL_C_INIT
    .get_or_init(|| {
      let (tx, rx) = mpsc::sync_channel(1);
      ctrlc::set_handler(move || {
        let _ = tx.try_send(());
      })
      .map_err(|error| format!("failed to install Ctrl+C handler: {error}"))?;
      thread::spawn(move || {
        while rx.recv().is_ok() {
          dispatch_ctrl_c();
        }
      });
      Ok(())
    })
    .clone()
}

unsafe extern "C" fn cancel_signal(task_context: u64, _task_handle: u64, reason_ptr: *const u8, reason_len: usize) -> i32 {
  if reason_ptr.is_null() && reason_len != 0 {
    return FFI_STATUS_INVALID_PAYLOAD;
  }
  let control = signal_controls()
    .lock()
    .unwrap_or_else(|poisoned| poisoned.into_inner())
    .remove(&task_context);
  let Some(control) = control else {
    return FFI_STATUS_HANDLE_FINISHED;
  };
  if !control.finished.swap(true, Ordering::AcqRel) {
    let status = publish_complete(control.host, control.task);
    if status != FFI_STATUS_OK {
      return status;
    }
  }
  FFI_STATUS_OK
}

unsafe fn start_on_ctrl_c_async_v1(
  request_ptr: *const u8,
  request_len: usize,
  task: *const CalcitFfiAsyncTaskV1,
  host: *const CalcitFfiAsyncHostV1,
) -> i32 {
  // SAFETY: forwarded from the exported async ABI contract.
  let (args, task, host) = match unsafe { prepare_async_call(request_ptr, request_len, task, host) } {
    Ok(values) => values,
    Err(status) => return status,
  };
  if !args.is_empty() || ensure_ctrl_c_dispatcher().is_err() {
    return FFI_STATUS_INVALID_PAYLOAD;
  }
  let context = next_signal_context();
  let control = Arc::new(SignalControl {
    finished: AtomicBool::new(false),
    host,
    task,
  });
  signal_controls()
    .lock()
    .unwrap_or_else(|poisoned| poisoned.into_inner())
    .insert(context, control);
  let status = configure_task(host, task, FFI_TASK_STREAM, FFI_TASK_SERIAL_EVENTS, context, cancel_signal);
  if status != FFI_STATUS_OK {
    signal_controls()
      .lock()
      .unwrap_or_else(|poisoned| poisoned.into_inner())
      .remove(&context);
  }
  status
}

/// Register a cancellable Ctrl+C event stream through async protocol v1.
///
/// # Safety
///
/// Request bytes and both descriptors must remain readable for this call.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn on_ctrl_c_calcit_ffi_async_v1(
  request_ptr: *const u8,
  request_len: usize,
  task: *const CalcitFfiAsyncTaskV1,
  host: *const CalcitFfiAsyncHostV1,
) -> i32 {
  catch_unwind(AssertUnwindSafe(|| {
    // SAFETY: forwarded from the exported C contract above.
    unsafe { start_on_ctrl_c_async_v1(request_ptr, request_len, task, host) }
  }))
  .unwrap_or(FFI_STATUS_INTERNAL_ERROR)
}

#[cfg(test)]
mod tests {
  use super::*;
  use crate::ffi::{AsyncTaskCancel, CalcitFfiAsyncHostV1, FFI_EVENT_COMPLETE, FFI_EVENT_EMIT, encode_callback_args};
  use std::ptr;

  type Config = (u64, AsyncTaskCancel);
  type EventLog = Vec<(u32, Vec<u8>)>;
  static EVENTS: OnceLock<Mutex<EventLog>> = OnceLock::new();
  static CONFIG: OnceLock<Mutex<Option<Config>>> = OnceLock::new();
  static TEST_LOCK: OnceLock<Mutex<()>> = OnceLock::new();
  static BLOCK_EMIT: AtomicBool = AtomicBool::new(false);
  static QUEUE_FULL_CALLS: AtomicU64 = AtomicU64::new(0);

  unsafe extern "C" fn enqueue(
    _context: u64,
    _task_handle: u64,
    kind: u32,
    _response_handle: u64,
    payload_ptr: *const u8,
    payload_len: usize,
  ) -> i32 {
    if kind == FFI_EVENT_EMIT && BLOCK_EMIT.load(Ordering::Acquire) {
      QUEUE_FULL_CALLS.fetch_add(1, Ordering::Relaxed);
      return calcit_native_ffi::status::QUEUE_FULL;
    }
    let payload = if payload_len == 0 {
      vec![]
    } else {
      // SAFETY: the module keeps event payloads readable for this host call.
      unsafe { std::slice::from_raw_parts(payload_ptr, payload_len) }.to_vec()
    };
    EVENTS
      .get_or_init(|| Mutex::new(vec![]))
      .lock()
      .expect("events")
      .push((kind, payload));
    FFI_STATUS_OK
  }

  unsafe extern "C" fn configure(
    _context: u64,
    _task_handle: u64,
    _kind: u32,
    _flags: u32,
    task_context: u64,
    cancel: Option<AsyncTaskCancel>,
  ) -> i32 {
    *CONFIG.get_or_init(|| Mutex::new(None)).lock().expect("config") = cancel.map(|cancel| (task_context, cancel));
    FFI_STATUS_OK
  }

  fn descriptors(handle: u64) -> (CalcitFfiAsyncTaskV1, CalcitFfiAsyncHostV1) {
    (
      CalcitFfiAsyncTaskV1 {
        protocol_version: 1,
        struct_size: std::mem::size_of::<CalcitFfiAsyncTaskV1>() as u32,
        handle,
        kind: FFI_TASK_STREAM,
        flags: FFI_TASK_SERIAL_EVENTS,
      },
      CalcitFfiAsyncHostV1 {
        protocol_version: 1,
        struct_size: std::mem::size_of::<CalcitFfiAsyncHostV1>() as u32,
        context: 1,
        enqueue: Some(enqueue),
        configure_task: Some(configure),
        open_response: None,
      },
    )
  }

  fn wait_for_event_count(kind: u32, count: usize) {
    let deadline = Instant::now() + Duration::from_secs(3);
    while Instant::now() < deadline {
      let found = EVENTS
        .get_or_init(|| Mutex::new(vec![]))
        .lock()
        .expect("events")
        .iter()
        .filter(|(event_kind, _)| *event_kind == kind)
        .count();
      if found >= count {
        return;
      }
      thread::sleep(Duration::from_millis(2));
    }
    panic!("timed out waiting for {count} event(s) of kind {kind}");
  }

  fn command_request(script: &str) -> Vec<u8> {
    let dir = std::env::current_dir().expect("cwd").to_string_lossy().into_owned();
    encode_callback_args(vec![
      Edn::str(dir),
      Edn::List(EdnListView(vec![Edn::str("sh"), Edn::str("-c"), Edn::str(script)])),
    ])
    .expect("request")
  }

  #[allow(clippy::mutable_key_type)]
  fn structured_args(
    command: &[&str],
    cwd: Option<&str>,
    env_entries: &[(&str, &str)],
    stdin: Option<&str>,
    timeout_ms: Option<f64>,
  ) -> Vec<Edn> {
    let cmd_list = Edn::List(EdnListView(command.iter().map(|s| Edn::str(*s)).collect()));
    let mut env_map = HashMap::new();
    for (k, v) in env_entries {
      env_map.insert(Edn::str(*k), Edn::str(*v));
    }
    vec![
      cmd_list,
      Edn::Bool(cwd.is_some()),
      Edn::str(cwd.unwrap_or("")),
      Edn::Map(EdnMapView(env_map)),
      Edn::Bool(stdin.is_some()),
      Edn::str(stdin.unwrap_or("")),
      Edn::Bool(timeout_ms.is_some()),
      Edn::Number(timeout_ms.unwrap_or(0.0)),
    ]
  }

  #[test]
  fn process_streams_output_and_acknowledges_cancellation() {
    let _guard = TEST_LOCK.get_or_init(|| Mutex::new(())).lock().expect("test lock");
    EVENTS.get_or_init(|| Mutex::new(vec![])).lock().expect("events").clear();
    let (task, host) = descriptors(201);
    let request = command_request("printf 'hello\\n'");
    assert_eq!(
      unsafe { stream_command_calcit_ffi_async_v1(request.as_ptr(), request.len(), &task, &host) },
      FFI_STATUS_OK
    );
    wait_for_event_count(FFI_EVENT_EMIT, 1);
    wait_for_event_count(FFI_EVENT_COMPLETE, 1);
    let payload = EVENTS
      .get()
      .expect("events")
      .lock()
      .expect("events")
      .iter()
      .find(|(kind, _)| *kind == FFI_EVENT_EMIT)
      .expect("emit")
      .1
      .clone();
    let decoded = cirru_edn::parse(std::str::from_utf8(&payload).expect("UTF-8 event")).expect("event EDN");
    assert!(format!("{decoded}").contains("hello"));

    let request = command_request("exec sleep 5");
    let (task, host) = descriptors(202);
    assert_eq!(
      unsafe { stream_command_calcit_ffi_async_v1(request.as_ptr(), request.len(), &task, &host) },
      FFI_STATUS_OK
    );
    let (context, cancel) = CONFIG.get().expect("config").lock().expect("config").expect("configured");
    assert_eq!(unsafe { cancel(context, task.handle, ptr::null(), 0) }, FFI_STATUS_OK);
    wait_for_event_count(FFI_EVENT_COMPLETE, 2);
  }

  #[test]
  fn ctrl_c_subscription_is_cancellable() {
    let _guard = TEST_LOCK.get_or_init(|| Mutex::new(())).lock().expect("test lock");
    let complete_before = EVENTS
      .get_or_init(|| Mutex::new(vec![]))
      .lock()
      .expect("events")
      .iter()
      .filter(|(kind, _)| *kind == FFI_EVENT_COMPLETE)
      .count();
    let request = encode_callback_args(vec![]).expect("request");
    let (task, host) = descriptors(203);
    assert_eq!(
      unsafe { on_ctrl_c_calcit_ffi_async_v1(request.as_ptr(), request.len(), &task, &host) },
      FFI_STATUS_OK
    );
    let (context, cancel) = CONFIG.get().expect("config").lock().expect("config").expect("configured");
    assert_eq!(unsafe { cancel(context, task.handle, ptr::null(), 0) }, FFI_STATUS_OK);
    wait_for_event_count(FFI_EVENT_COMPLETE, complete_before + 1);
  }

  #[test]
  fn process_cancellation_interrupts_queue_backpressure() {
    let _guard = TEST_LOCK.get_or_init(|| Mutex::new(())).lock().expect("test lock");
    EVENTS.get_or_init(|| Mutex::new(vec![])).lock().expect("events").clear();
    QUEUE_FULL_CALLS.store(0, Ordering::Release);
    BLOCK_EMIT.store(true, Ordering::Release);
    let request = command_request("printf 'blocked\\n'; exec sleep 5");
    let (task, host) = descriptors(204);
    assert_eq!(
      unsafe { stream_command_calcit_ffi_async_v1(request.as_ptr(), request.len(), &task, &host) },
      FFI_STATUS_OK
    );
    let deadline = Instant::now() + Duration::from_secs(1);
    while QUEUE_FULL_CALLS.load(Ordering::Acquire) == 0 {
      assert!(Instant::now() < deadline, "process output never reached queue backpressure");
      thread::sleep(Duration::from_millis(2));
    }
    let (context, cancel) = CONFIG.get().expect("config").lock().expect("config").expect("configured");
    assert_eq!(unsafe { cancel(context, task.handle, ptr::null(), 0) }, FFI_STATUS_OK);
    wait_for_event_count(FFI_EVENT_COMPLETE, 1);
    BLOCK_EMIT.store(false, Ordering::Release);
  }

  #[test]
  fn execute_command_result_captures_exit_status_and_operational_errors() {
    let cwd = std::env::current_dir().expect("cwd").to_string_lossy().into_owned();

    let ok_value = execute_command_result(vec![
      Edn::str(cwd.clone()),
      Edn::List(EdnListView(vec![
        Edn::str("sh"),
        Edn::str("-c"),
        Edn::str("printf 'out'; printf 'err' >&2; exit 7"),
      ])),
    ])
    .expect("structured result");
    let Edn::Enum(ok_enum) = ok_value else {
      panic!("expected Result enum");
    };
    assert_eq!(ok_enum.variant.as_ref(), "ok");
    assert_eq!(ok_enum.extra.len(), 1);
    let Edn::Map(EdnMapView(record)) = &ok_enum.extra[0] else {
      panic!("expected ProcessResult map payload");
    };
    assert_eq!(record.get(&Edn::tag("exit-code")), Some(&Edn::Number(7.0)));
    assert_eq!(record.get(&Edn::tag("signal")), Some(&Edn::Nil));
    assert_eq!(record.get(&Edn::tag("success?")), Some(&Edn::Bool(false)));
    assert_eq!(record.get(&Edn::tag("stdout")), Some(&Edn::str("out")));
    assert_eq!(record.get(&Edn::tag("stderr")), Some(&Edn::str("err")));
    assert_eq!(record.get(&Edn::tag("timed-out?")), Some(&Edn::Bool(false)));

    let empty_cmd = execute_command_result(vec![Edn::str(cwd.clone()), Edn::List(EdnListView(vec![]))]).expect("empty cmd");
    assert!(matches!(&empty_cmd, Edn::Enum(view) if view.variant.as_ref() == "err"));

    let missing_bin = execute_command_result(vec![
      Edn::str(cwd.clone()),
      Edn::List(EdnListView(vec![Edn::str("/nonexistent-calcit-std-binary-xyz")])),
    ])
    .expect("missing bin");
    assert!(matches!(&missing_bin, Edn::Enum(view) if view.variant.as_ref() == "err"));

    let non_utf8 = execute_command_result(vec![
      Edn::str(cwd),
      Edn::List(EdnListView(vec![Edn::str("sh"), Edn::str("-c"), Edn::str("printf '\\377'")])),
    ])
    .expect("non-utf8 output");
    let Edn::Enum(non_utf8_enum) = non_utf8 else {
      panic!("expected Result enum");
    };
    assert_eq!(non_utf8_enum.variant.as_ref(), "err");
    assert!(format!("{}", non_utf8_enum.extra[0]).contains("not UTF-8"));
  }

  #[test]
  fn run_process_covers_options_timeout_signal_and_errors() {
    // 1. cwd + env + stdin + stdout + stderr
    let Edn::Map(EdnMapView(wire)) = run_process(structured_args(
      &["sh", "-c", "cat; printf ':%s' \"$CALCIT_TEST_TOKEN\"; printf 'warn' >&2"],
      Some("docs"),
      &[("CALCIT_TEST_TOKEN", "alpha")],
      Some("from-stdin"),
      Some(2000.0),
    ))
    .expect("run_process ok") else {
      panic!("expected wire map");
    };
    assert_eq!(wire.get(&Edn::tag("ok?")), Some(&Edn::Bool(true)));
    let Some(Edn::Map(EdnMapView(result))) = wire.get(&Edn::tag("result")) else {
      panic!("expected result map");
    };
    assert_eq!(result.get(&Edn::tag("exit-code")), Some(&Edn::Number(0.0)));
    assert_eq!(result.get(&Edn::tag("signal")), Some(&Edn::Nil));
    assert_eq!(result.get(&Edn::tag("success?")), Some(&Edn::Bool(true)));
    assert_eq!(result.get(&Edn::tag("stdout")), Some(&Edn::str("from-stdin:alpha")));
    assert_eq!(result.get(&Edn::tag("stderr")), Some(&Edn::str("warn")));
    assert_eq!(result.get(&Edn::tag("timed-out?")), Some(&Edn::Bool(false)));

    // 2. timeout
    let Edn::Map(EdnMapView(timeout_wire)) =
      run_process(structured_args(&["sh", "-c", "exec sleep 3"], None, &[], None, Some(40.0))).expect("timeout")
    else {
      panic!("expected wire map");
    };
    assert_eq!(timeout_wire.get(&Edn::tag("ok?")), Some(&Edn::Bool(false)));
    assert_eq!(timeout_wire.get(&Edn::tag("error-kind")), Some(&Edn::str("timeout")));
    assert_eq!(timeout_wire.get(&Edn::tag("error-timeout-ms")), Some(&Edn::Number(40.0)));

    // 3. spawn-failed
    let Edn::Map(EdnMapView(spawn_wire)) =
      run_process(structured_args(&["/nonexistent-calcit-bin-xyz"], None, &[], None, None)).expect("spawn-failed")
    else {
      panic!("expected wire map");
    };
    assert_eq!(spawn_wire.get(&Edn::tag("ok?")), Some(&Edn::Bool(false)));
    assert_eq!(spawn_wire.get(&Edn::tag("error-kind")), Some(&Edn::str("spawn-failed")));

    // 4. invalid-utf8
    let Edn::Map(EdnMapView(utf8_wire)) =
      run_process(structured_args(&["sh", "-c", "printf '\\377'"], None, &[], None, None)).expect("invalid-utf8")
    else {
      panic!("expected wire map");
    };
    assert_eq!(utf8_wire.get(&Edn::tag("ok?")), Some(&Edn::Bool(false)));
    assert_eq!(utf8_wire.get(&Edn::tag("error-kind")), Some(&Edn::str("invalid-utf8")));

    // 5. signal termination on Unix
    #[cfg(unix)]
    {
      let Edn::Map(EdnMapView(sig_wire)) =
        run_process(structured_args(&["sh", "-c", "kill -TERM $$"], None, &[], None, None)).expect("signal")
      else {
        panic!("expected wire map");
      };
      assert_eq!(sig_wire.get(&Edn::tag("ok?")), Some(&Edn::Bool(true)));
      let Some(Edn::Map(EdnMapView(sig_result))) = sig_wire.get(&Edn::tag("result")) else {
        panic!("expected signal result");
      };
      assert_eq!(sig_result.get(&Edn::tag("exit-code")), Some(&Edn::Nil));
      assert_eq!(sig_result.get(&Edn::tag("signal")), Some(&Edn::str("SIGTERM")));
      assert_eq!(sig_result.get(&Edn::tag("success?")), Some(&Edn::Bool(false)));
    }
  }

  #[test]
  fn structured_stream_process_emits_chunks_and_exit_or_cancellation() {
    let _guard = TEST_LOCK.get_or_init(|| Mutex::new(())).lock().expect("test lock");
    EVENTS.get_or_init(|| Mutex::new(vec![])).lock().expect("events").clear();

    let Edn::Map(EdnMapView(prep)) = prepare_stream_process(structured_args(
      &["sh", "-c", "cat; printf 'err-line\\n' >&2; exit 3"],
      None,
      &[],
      Some("in-line\n"),
      None,
    ))
    .expect("prepare stream") else {
      panic!("expected prepare map");
    };
    assert_eq!(prep.get(&Edn::tag("ok?")), Some(&Edn::Bool(true)));
    let Some(Edn::Number(stream_id)) = prep.get(&Edn::tag("stream-id")).cloned() else {
      panic!("expected stream-id");
    };
    let (task, host) = descriptors(301);
    let req = encode_callback_args(vec![Edn::Number(stream_id)]).expect("req");
    assert_eq!(
      unsafe { stream_process_calcit_ffi_async_v1(req.as_ptr(), req.len(), &task, &host) },
      FFI_STATUS_OK
    );
    wait_for_event_count(FFI_EVENT_COMPLETE, 1);
    let emitted: Vec<String> = EVENTS
      .get()
      .expect("events")
      .lock()
      .expect("events")
      .iter()
      .filter(|(k, _)| *k == FFI_EVENT_EMIT)
      .map(|(_, bytes)| std::str::from_utf8(bytes).expect("utf8").to_owned())
      .collect();
    assert_eq!(emitted.len(), 3, "expected stdout + stderr + exit events: {emitted:?}");
    assert!(emitted.iter().any(|e| e.contains("in-line")));
    assert!(emitted.iter().any(|e| e.contains("err-line")));
    assert!(emitted.last().expect("terminal").contains("exit"));

    // Explicit cancel_stream_process delivers terminal :cancelled event and completes cleanly.
    EVENTS.get().expect("events").lock().expect("events").clear();
    let Edn::Map(EdnMapView(prep2)) =
      prepare_stream_process(structured_args(&["sh", "-c", "exec sleep 5"], None, &[], None, None)).expect("prepare2")
    else {
      panic!("expected prepare2 map");
    };
    let Some(Edn::Number(stream_id2)) = prep2.get(&Edn::tag("stream-id")).cloned() else {
      panic!("expected stream-id2");
    };
    let (task2, host2) = descriptors(302);
    let req2 = encode_callback_args(vec![Edn::Number(stream_id2)]).expect("req2");
    assert_eq!(
      unsafe { stream_process_calcit_ffi_async_v1(req2.as_ptr(), req2.len(), &task2, &host2) },
      FFI_STATUS_OK
    );
    cancel_stream_process(vec![Edn::Number(stream_id2), Edn::str("user-stop")]).expect("cancel stream");
    wait_for_event_count(FFI_EVENT_COMPLETE, 1);
    let emitted2: Vec<String> = EVENTS
      .get()
      .expect("events")
      .lock()
      .expect("events")
      .iter()
      .filter(|(k, _)| *k == FFI_EVENT_EMIT)
      .map(|(_, bytes)| std::str::from_utf8(bytes).expect("utf8").to_owned())
      .collect();
    assert!(
      emitted2.iter().any(|e| e.contains("cancelled") && e.contains("user-stop")),
      "expected cancelled event, got {emitted2:?}"
    );
  }
}
