---
title: "Calcit Std native capabilities"
summary: "Choose filesystem, process, time, date, JSON, path, random, and hash APIs while keeping blocking and async host effects explicit"
scope: "module"
kind: "reference"
category: "stdlib"
aliases:
  - "calcit std"
  - "filesystem"
  - "process stream"
  - "timer task"
  - "Ctrl-C"
  - "native capability"
  - "read file by line"
entry_for:
  - "calcit.std.fs"
  - "calcit.std.process"
  - "calcit.std.time"
  - "calcit.std.date"
  - "calcit.std.path"
---

# Calcit Std native capabilities

`calcit.std` groups native host capabilities by namespace. Keep these effects at application boundaries; pure updaters, projection functions, and render functions should receive values rather than invoking filesystem, process, or timer APIs directly.

## Capability map

### Portable three-backend namespaces (Native + JS + WASI/WASM, zero dylib)

- `calcit.std.pure`: pure Static Core numeric helpers, UTF-8 byte encoding, deterministic hex color, and RFC 1321 MD5.
- `calcit.std.path`: 100% pure Static Core POSIX path composition and manipulation (`join-path`, `path-dirname`, `path-basename`, `path-extname`, `path-normalize`, `path-split`, `path-is-abs?`, `path-strip-ext`, `path-with-ext`).
- `calcit.std.cirru-edn`: pure Static Core Cirru / Cirru EDN parser and formatter.
- `calcit.std.encoding`: pure Static Core `hex-encode`/`hex-decode`, `base64-encode`/`base64-decode`, `base64url-encode`/`base64url-decode`, `url-encode`/`url-decode`, strict RFC 3629 `utf8-bytes->string`, and byte-level `*-bytes` variants.
- `calcit.std.crypto`: pure Static Core FIPS 180-4 `sha256`/`sha256-bytes` and RFC 4231 `hmac-sha256`/`hmac-sha256-bytes`.
- `calcit.std.utc-date`: pure Static Core `UtcDateTime` calendar/ISO-8601 helpers (`from-epoch-ms`, `to-epoch-ms`, `format-iso8601`, `parse-iso8601`, `add-ms`, `diff-ms`, `leap-year?`, `days-in-month`) plus `now-utc!` over core `unix-time-ms`.
- `calcit.std.uuid`: pure Static Core RFC 9562 UUIDv4 and time-ordered UUIDv7 helpers (`Uuid`, `nil-uuid`, `max-uuid`, `uuid-v4-from-bytes`, `uuid-v7-from-parts`, `uuid-v7-timestamp-ms`, `valid-uuid?`, `uuid-version`, `parse-uuid`, `uuid->string`) plus `uuid-v4!` and `uuid-v7!` over core `secure-random-bytes` and `unix-time-ms` (Native, JS, and WASI 0.3; zero dylib).
- `calcit.std.log`: pure Static Core single-line structured JSON log formatter and WASI / Linux `k3s` microservice logging helpers (`LogLevel`, `LogField`, `LogEntry`, `log-field`, `format-json-log`, `quote-json-string`, `emit-json-log!`, `log-level->string`, `parse-log-level`, `log-level-rank`, `log-enabled?`, plus `log-entry!`, `log-debug!`, `log-info!`, `log-warn!`, and `log-error!` over `println`/`eprintln` and `unix-time-ms`).
- `calcit.std.rand`: pure Calcit finite-checked random numbers, `nanoid!`, `rand-hex-color!`, and RFC 4122 `uuid-v4!` backed directly by core `secure-random-bytes` (Native, JS, and WASI 0.3; no Rust dylib).
- `calcit.std.hash.wit`: prebuilt pure WIT Component bindings (`components/calcit-std-hash.wasm`, `calcit:std-hash/ops@0.1.0`) for `md5`, `md5-bytes`, `sha256`, and `sha256-bytes` (WASI 0.3 static composition and Native `calcit_wasmtime` auto-bridge; zero `build.sh` / zero `rustc`).
- `calcit.std.date.wit`: prebuilt pure WIT Component bindings (`components/calcit-std-date.wasm`, `calcit:std-date/ops@0.1.0`) for `DateParts`, `format-utc`, `format-offset`, `to-rfc3339-utc`, `parse-rfc3339-ms`, `utc-parts`, and `offset-parts` (WASI 0.3 static composition and Native `calcit_wasmtime` auto-bridge; zero `build.sh` / zero `rustc`, zero WASI clock imports).
- `calcit.std.compress.wit`：基于预构建纯 WIT Component（`components/calcit-std-compress.wasm`，`calcit:std-compress/ops@0.1.0`）的 RFC 1952 Gzip 与 RFC 1951 原始 DEFLATE 压缩及有界解压绑定（`gzip-compress`、`gzip-decompress`、`deflate-compress`、`deflate-decompress`、`gzip-compress-text`、`gzip-decompress-text`；强制 `max-bytes` 解压上限防止压缩炸弹，支持 WASI 0.3 静态组合与 Native `calcit_wasmtime` 自动桥接，零 `build.sh` / 零 `rustc`、零 WASI 导入）。
- `calcit.std.crypto.wit`：基于预构建零导入纯 WIT Component（`components/calcit-std-crypto.wasm`，`calcit:std-crypto/ops@0.1.0`）的密码学绑定（Argon2id `argon2id-hash`/`argon2id-verify`/`argon2id-hash-text`/`argon2id-verify-text`、PBKDF2-HMAC-SHA256 `pbkdf2-hmac-sha256`、HMAC-SHA256 `hmac-sha256`/`hmac-sha256-verify`/`hmac-sha256-text`/`hmac-sha256-verify-text`、常量时间比较 `constant-time-eq`/`constant-time-eq-text`、Ed25519 `ed25519-public-key`/`ed25519-sign`/`ed25519-verify`、ChaCha20-Poly1305 AEAD `chacha20-poly1305-seal`/`chacha20-poly1305-open`；零 `build.sh` / 零 `rustc`、零 WASI/OS-RNG 导入，支持 WASI 0.3 `command`、WASI 0.2 `http` 与 Native `calcit_wasmtime` 自动桥接）。

### Native-only host namespaces (require `libcalcit_std` dylib)

- `calcit.std.fs`: extended native filesystem operations (`append-file!` appending content plus a trailing `\n`, `check-write-file!`, `path-exists?`, `create-dir!`, `create-dir-all!`, `rename!`, `glob!`, `walk-dir` files-only, and streaming `read-file-by-line!`), plus throwing compatibility wrappers (`read-file`, `write-file!`, `read-dir`) forwarding to Calcit core `FsPath`.
- `calcit.std.process`: shared nominal process contract (`ProcessResult`, `ProcessError`, `ProcessOptions`, `ProcessStreamEvent`, `ProcessStreamTask`, `default-process-options`, `format-process-error`), Native structured synchronous execution (`run-process!`), Native structured streaming (`stream-process!`), backwards-compatible `execute-result!` / `execute!` / `stream!`, and Ctrl-C signal subscriptions (`on-ctrl-c!`).
- `calcit.std.process.js`: JavaScript process and signal adapter implementing `run-process!`, `stream-process!`, and `on-ctrl-c!` over Node.js `node:child_process` and `globalThis.process`, while returning `Result :err (ProcessError :unsupported-backend ...)` cleanly in browser and non-Node JS environments without faking process or signal support.
- `calcit.std.time`: cancellable timeout and interval tasks.
- `calcit.std.date`: host `chrono`-backed Date values, custom strftime formatting/parsing, extraction, and arithmetic (for portable UTC/ISO-8601 timestamps, prefer `calcit.std.utc-date`).
- `calcit.std.hash`: legacy non-cryptographic MD5 checksum (`md5` must not be used for passwords or security signatures; retained as the `calcit-bindgen` typed FFI pilot).
- JSON 解析/序列化统一使用 Calcit core 的 `try-parse-json-as` / `format-json-as`（闭合类型往返）或 `json:parse` / `json:stringify` / `json:pretty`（`JsonValue`）；旧 `calcit.std.json` 与对应 Rust FFI 实现（`serde`/`serde_json`）均已移除。

## Typed FFI contract pilot

`calcit.std.hash/md5` is the sync-pure reference contract for typed FFI
generation. Its `(String) -> String` logical schema is lowered as a synchronous
`pure-function` over `edn-buffer-v1`, with no callback, resource, or host-state
lifecycle.

```bash
calcit calcit.cirru ffi export --format json --ns calcit.std.hash
```

This read-only export gives bindgen a minimal deterministic baseline before it
handles opaque resources and async streams. `md5` remains an ordinary
method-free hashing helper; the contract metadata does not move host effects
into pure application updaters.

`calcit.std.hash/md5` 是 typed FFI generator 的同步纯函数基准契约：逻辑签名
为 `(String) -> String`，通过 `edn-buffer-v1` 同步 lowering，不涉及 callback、
resource 或 host-state 生命周期。该只读导出为后续 opaque resource 与 async
stream 生成提供最小确定性基线。

## Blocking and asynchronous work

`read-file-by-line!` uses the blocking host protocol so callbacks execute on the Calcit host thread. Lines are delivered lazily from a fixed-size reader; the module retains at most the reader buffer and current longest line rather than the full file. Line terminators follow `BufRead::lines` semantics (`\n` and a preceding `\r` are removed), and callback failure or host closing stops the read immediately.

Process streams, timers, and Ctrl-C subscriptions return typed `FfiTask` capabilities. Retain the task when lifecycle control matters and cancel it explicitly during shutdown or reload.

```cirru.no-check
def task $ calcit.std.time/set-interval! 1000 $ fn ()
  println |tick

task.cancel-with! :reload
```

Cancellation stops ordinary events while preserving exactly one terminal completion or failure event. Queue backpressure is bounded; do not treat a pending callback as durable application state.

启动或注册宿主工作使用 `set-timeout!`、`set-interval!` 和 `on-ctrl-c!`。
旧 `set-timeout`、`set-interval`、`on-ctrl-c` 仅保留为同一函数的弃用引用，
不是第二套 scheduler；两种拼写共享具体 callback 签名、`FfiTask` 返回值和宿主 symbol。
保留原任务并在适当的生命周期取消；改名不会增加 callback 次数或改变终止策略。

取消任务使用 `.cancel!` 或携带原因的 `.cancel-with!`，`!` 表示显式资源生命周期操作，
不是失败标记。它们与旧 `.cancel` / `.cancel-with` 指向同一 core 实现，
不改变取消次数、事件顺序或 terminal completion/failure 语义；旧名仅用于迁移兼容。

## Process and signal boundary

同步与流式子进程优先使用结构化契约 `run-process!` 与 `stream-process!`（Native 位于 `calcit.std.process`，Node.js / Browser JS 位于 `calcit.std.process.js`）：

```cirru
calcit.std.process/run-process! ([] |echo |ready) calcit.std.process/default-process-options
```

- `ProcessOptions`（配合 `default-process-options` 与 `struct-with`）统一携带 `:cwd`（`Option String`）、`:env`（`Map String String`，覆盖合并到父进程环境）、`:stdin`（`Option String`）和 `:timeout-ms`（`Option Number`）。
- `ProcessResult` 包含 `:exit-code`（`Option Number`，信号终止无退出码时为 `None`）、`:signal`（`Option String`，如 `"SIGTERM"`）、`:success?`（`Bool`）、`:stdout`（`String`）、`:stderr`（`String`）和 `:timed-out?`（`Bool`）；非零退出与外部信号终止仍返回 `Result :ok`，由调用方按 `:success?`、`:exit-code` 与 `:signal` 决策。
- `ProcessError` 显式区分 `:spawn-failed`、`:invalid-utf8`、`:stdin-failed`、`:timeout`、`:unsupported-backend`（浏览器环境不伪造进程支持，直接返回 `:unsupported-backend`）与 `:cancelled`。
- `stream-process!` 返回 `Result<ProcessStreamTask, ProcessError>`，流式投递 UTF-8 行输出（`ProcessStreamEvent :stdout` / `:stderr`）并以单次终态事件（`:exit ProcessResult` 或 `:error ProcessError`）收尾；`.cancel!` / `.cancel-with!` 立即终止子进程并投递 `:error (ProcessError :cancelled ...)`。
- 兼容入口 `execute-result!`（`Result<ProcessResult, String>`）、`execute!`（`[stdout stderr]`）与 `stream!`（`ProcessOutput` + `FfiTask`）保持可用。
- Native `calcit.std.process/on-ctrl-c!` 复用进程级单一 `ctrlc` 信号分发器向活跃 `FfiTask` 订阅广播事件；Node.js `calcit.std.process.js/on-ctrl-c!` 在 `globalThis.process` 上注册独立 `SIGINT` 监听器并返回 `Result<ProcessStreamTask, ProcessError>`（浏览器环境返回 `ProcessError :unsupported-backend`）。两端取消单个任务句柄（`.cancel!` / `.cancel-with!`）均幂等注销该订阅，不会误删其他订阅或直接终止宿主进程。
- 进程、操作系统信号、glob、可取消定时器生命周期、时区数据库与密码学属于宿主 capability 模块边界，不进入 Calcit core，也不得在 macro expansion 阶段执行。

## Three-layer scripting boundary

Standalone Snapshot scripts (`#!/usr/bin/env -S calcit --script`) and CLI tools compose three explicit layers without overlapping responsibilities:

1. **Calcit Core 0.78.0 host context & static codecs**: cross-backend `(get-args)`, `(cwd)`, `(env-map)`, `stdin-tty?`, `stdout-tty?`, `read-stdin-line`, `FsPath`, and `format-cirru-edn-as` / `try-parse-cirru-edn-as`.
2. **`calcit-command` CLI specification & argument parsing**: pure Static Core `command.args` (`CliSpec`, `parse-args`, `format-usage`) and `command.cli/parse-current-args` for flags, subcommands, and `--help`.
3. **`calcit.std.process` / `calcit.std.process.js` subprocess & signal control**: `ProcessOptions` (`:cwd`, `:env`, `:stdin`, `:timeout-ms`), synchronous `run-process!`, cancellable `stream-process!`, and `on-ctrl-c!` signal lifecycle.

See `examples/script-process-demo.cirru` for a runnable `calcit --script` Snapshot combining `(cwd)`, `(env-map)`, `(get-args)`, `on-ctrl-c!`, `run-process!`, and `format-cirru-edn-as`.

## Storage boundary

基础文本读写与目录枚举优先使用 Calcit core `FsPath`（`.read-text`、`.write-text!`、`.read-dir`、`.walk-dir`），以显式 `Result` 处理错误并保持跨后端一致。
`calcit.std.fs/read-file`、`write-file!` 与 `read-dir` 已在 Calcit 层转发至 core `FsPath`，保留 `String` / `Unit` / `List<String>` 返回值与失败抛错的兼容契约；旧 `read-file!`、`read-dir!`、`walk-dir!` 仅保留为带弃用提示的过渡引用。
`calcit.std.fs/walk-dir` 保留 native 实现以维持“仅返回文件、不含目录”的契约（区别于 core `FsPath .walk-dir` 包含目录项）。
`append-file!`（每次写入在末尾追加 `\n`，不存在时创建文件）、`check-write-file!`、`path-exists?`、`create-dir!`、`create-dir-all!`、`rename!`、`glob!` 以及 callback 流式 `read-file-by-line!` 继续由 `calcit.std.fs` 提供。

Use filesystem APIs to persist a fully validated serialized value. Write to a snapshot copy during migrations, verify decode/encode equivalence, then replace the live file atomically. Persistent schema evolution belongs to the application, not `calcit.std.fs`.
