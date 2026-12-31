# Calcit STD

Calcit 标准库模块，同时提供**三后端可移植（Native + JS + WASI/WASM）纯 Static Core 命名空间**与 **Native 宿主能力命名空间**。

在 <a href="https://repo.calcit-lang.org/calcit-viewer/?repo=calcit-lang/calcit.std" target="_blank" rel="noopener noreferrer">Calcit Viewer</a> 中在线浏览 `calcit.cirru` 源码。

## 命名空间分层（三后端可移植 vs Native 宿主）

### 三后端可移植命名空间（无需 native dylib）

- `calcit.std.pure`：纯 Static Core 数值辅助函数、UTF-8 编码、确定性 hex 颜色与 RFC 1321 MD5（Native / JS / WASM / WASI）。
- `calcit.std.path`：纯 Static Core POSIX 路径拼接与解析（`join-path`、`path-dirname`、`path-basename`、`path-extname`、`path-normalize`、`path-split`、`path-is-abs?`、`path-strip-ext`、`path-with-ext`；Native / JS / WASM / WASI）。
- `calcit.std.cirru-edn`：纯 Static Core Cirru / Cirru EDN 解析与格式化（Native / JS / WASM / WASI）。
- `calcit.std.encoding`：纯 Static Core 编码与解码（`hex-encode`/`hex-decode`、`base64-encode`/`base64-decode`、`base64url-encode`/`base64url-decode`、`url-encode`/`url-decode`、`utf8-bytes->string` 及 `*-bytes` 字节级版本；Native / JS / WASM / WASI）。
- `calcit.std.crypto`：纯 Static Core FIPS 180-4 `sha256`/`sha256-bytes` 与 RFC 4231 `hmac-sha256`/`hmac-sha256-bytes`（Native / JS / WASM / WASI）。
- `calcit.std.utc-date`：基于 Howard Hinnant 整数历法算法的 `UtcDateTime` 结构体、`from-epoch-ms`、`to-epoch-ms`、`format-iso8601`、`parse-iso8601`、`add-ms`、`diff-ms`（Native / JS / WASM / WASI），以及调用核心 `unix-time-ms` 的 `now-utc!`（Native / JS / WASI 0.3 / WASI Preview 1）。
- `calcit.std.uuid`：基于纯 Static Core 与核心 `secure-random-bytes` / `unix-time-ms` 的 RFC 9562 UUID 命名空间（名义类型 `Uuid`、`nil-uuid`、`max-uuid`、`uuid-v4!`、按时间字典序可排序的 `uuid-v7!`、确定性构造 `uuid-v4-from-bytes` / `uuid-v7-from-parts`、时间戳提取 `uuid-v7-timestamp-ms`、格式与版本校验 `valid-uuid?` / `uuid-version` / `parse-uuid` / `uuid->string`；零宿主 dylib，纯函数支持 Native / JS / WASM / WASI，`uuid-v4!` 与 `uuid-v7!` 支持 Native / JS / WASI 0.3）。
- `calcit.std.log`：面向 WASI 与 Linux `k3s` / `wk3s logs` 容器标准流采集器的纯 Static Core 单行结构化 JSON 日志命名空间（`LogLevel`、`LogField`、`LogEntry`、`log-field`、`format-json-log`、`quote-json-string`、`emit-json-log!`、`log-level->string`、`parse-log-level`、`log-level-rank`、`log-enabled?`，以及结合 `unix-time-ms` 输出到 `stdout`/`stderr` 的 `log-entry!`、`log-debug!`、`log-info!`、`log-warn!`、`log-error!`；零宿主 dylib，支持 Native / JS / WASM / WASI 0.3）。
- `calcit.std.rand`：基于核心 `secure-random-bytes` 的纯 Calcit 密码学随机数与标识符生成（`rand-float!`、`rand`、`rand-int`、`rand-between`、`rand-shift`、`rand-nth`、`rand-hex-color!`、`nanoid!`、`uuid-v4!`；零 Rust dylib，支持 Native / JS / WASI 0.3）。
- `calcit.std.deque`：纯 Static Core 不可变持久化 Banker's 双端队列（`Deque<T>`、`empty`、`empty?`、`len`、`from-list`、`to-list`、`push-front`、`push-back`、`peek-front`、`peek-back`、`pop-front`、`pop-back`；Native / JS / WASM / WASI）。
- `calcit.std.heap`：纯 Static Core 不可变持久化左偏最小堆（`HeapEntry<V>`、`MinHeap<V>`、`empty`、`empty?`、`len`、`merge`、`push`、`peek`、`pop`、`from-list`；Native / JS / WASM / WASI）。
- `calcit.std.lru`：纯 Static Core 不可变持久化均摊 O(1) LRU 缓存（`LruEntry<V>`、`LruCache<K, V>`、`new`、`len`、`empty?`、`contains-key?`、`peek`、`get`、`put`、`remove`；零可变引用，支持任意键类型 `K`，Native / JS / WASM / WASI）。
- `calcit.std.hash.wit`：基于预构建便携 WIT Component（`components/calcit-std-hash.wasm`，`calcit:std-hash/ops@0.1.0`）的哈希绑定（`md5`、`md5-bytes`、`sha256`、`sha256-bytes`；零 `build.sh` / 零 `rustc`，支持 WASI 0.3 静态组合与 Native `calcit_wasmtime` 自动桥接）。
- `calcit.std.date.wit`：基于预构建便携 WIT Component（`components/calcit-std-date.wasm`，`calcit:std-date/ops@0.1.0`）的确定性日期时间绑定（`DateParts`、`format-utc`、`format-offset`、`to-rfc3339-utc`、`parse-rfc3339-ms`、`utc-parts`、`offset-parts`；零 `build.sh` / 零 `rustc`、零 WASI 时钟导入，支持 WASI 0.3 静态组合与 Native `calcit_wasmtime` 自动桥接）。
- `calcit.std.compress.wit`：基于预构建便携 WIT Component（`components/calcit-std-compress.wasm`，`calcit:std-compress/ops@0.1.0`）的有界压缩与解压绑定（`gzip-compress`、`gzip-decompress`、`deflate-compress`、`deflate-decompress`、`gzip-compress-text`、`gzip-decompress-text`；零 `build.sh` / 零 `rustc`、零 C 依赖、零 WASI 导入，支持 WASI 0.3 静态组合与 Native `calcit_wasmtime` 自动桥接）。
- `calcit.std.crypto.wit`：基于预构建便携零导入 WIT Component（`components/calcit-std-crypto.wasm`，`calcit:std-crypto/ops@0.1.0`）的密码学绑定（Argon2id `argon2id-hash`/`argon2id-verify`/`argon2id-hash-text`/`argon2id-verify-text`、PBKDF2-HMAC-SHA256 `pbkdf2-hmac-sha256`、HMAC-SHA256 `hmac-sha256`/`hmac-sha256-verify`/`hmac-sha256-text`/`hmac-sha256-verify-text`、常量时间比较 `constant-time-eq`/`constant-time-eq-text`、Ed25519 密钥派生与签名验签 `ed25519-public-key`/`ed25519-sign`/`ed25519-verify`、ChaCha20-Poly1305 AEAD `chacha20-poly1305-seal`/`chacha20-poly1305-open`；零 `build.sh` / 零 `rustc`、零 C 依赖、零 WASI/OS-RNG 导入，支持 WASI 0.3 `command`、WASI 0.2 `http` 与 Native `calcit_wasmtime` 自动桥接）。

### Native 宿主能力命名空间（依赖 `libcalcit_std` dylib）

- `calcit.std.fs`：扩展文件系统操作（`append-text!`、`append-line!`、`append-file!`、`check-write-file!`、`path-exists?`、`create-dir!`、`create-dir-all!`、`rename!`、`glob!`、`walk-dir`、`read-file-by-line!`）及转发至 core `FsPath` 的兼容封装。
- `calcit.std.process`：结构化进程契约类型（`ProcessResult`、`ProcessError`、`ProcessOptions`、`ProcessStreamEvent`、`ProcessStreamTask`、`default-process-options`、`format-process-error`）、Native 同步子进程（`run-process!`，以及兼容入口 `execute-result!`、`execute!`）、结构化流式输出（`stream-process!` 与旧 `stream!`）及 Ctrl-C 信号订阅（`on-ctrl-c!`）。
- `calcit.std.process.js`：共享同一名义类型的 JS 进程与信号适配器（Node.js 基于 `node:child_process` 与 `globalThis.process` 实现 `run-process!`、`stream-process!` 与 `on-ctrl-c!`，浏览器与非 Node 运行时明确返回 `ProcessError :unsupported-backend`，不伪造进程或信号支持）。
- `calcit.std.time`：可取消异步定时器（`set-timeout!`、`set-interval!`）。
- `calcit.std.date`：基于本地宿主 `chrono` 的日期格式化、解析与日历运算（无时区需求的跨后端 UTC 计算优先使用 `calcit.std.utc-date`）。
- `calcit.std.hash`：`md5`（保留作为 `calcit-bindgen` C-safe FFI 基准契约；纯三后端场景可使用 `calcit.std.pure/md5` 或 `calcit.std.crypto/sha256`）。

## 对使用者的影响

当前源码模块版本 **0.10.0** 配对正式 Calcit **>=0.83.0**（新增三后端纯 Static Core 不可变持久化容器 `calcit.std.deque`、`calcit.std.heap` 与 `calcit.std.lru`），在 **0.9.1**（优化 `calcit.std.csv`、`calcit.std.encoding`、`calcit.std.pure` 中的字符串与字节拼接循环为 O(n) `&buf-list` + `split`/`&list:nth` 实现）、**0.9.0**（`calcit.std.csv`、`calcit.std.bigint`、`calcit.std.utc-date` 日历工具）、**0.8.0**（`calcit.std.uuid`、`calcit.std.log`）、**0.7.0** 的 `calcit.std.crypto.wit`（`components/calcit-std-crypto.wasm`）、**0.6.0** 的 `calcit.std.compress.wit`（`components/calcit-std-compress.wasm`）、**0.5.0** 的 `calcit.std.date.wit`（`components/calcit-std-date.wasm`）与 **0.4.0** 的 `calcit.std.hash.wit`（`components/calcit-std-hash.wasm`）基础上持续提升三后端能力；已发布 **0.3.3** 配对 **0.78.0**，**0.3.2** 配对 **0.76.1**；已发布的 Std **0.2.75** 配对预发布 Calcit **0.62.0-alpha.4**；使用 Native 宿主命名空间时仍应在目标平台重新构建 dylib。已发布的 Std **0.2.74** 配对 Calcit **0.61.0**，Std **0.2.73** 配对 Calcit **0.60.1**，Std **0.2.72** 配对 Calcit **0.60.0**，Std **0.2.69** 配对 Calcit **0.58.2**，Std **0.2.68** 配对 Calcit **0.58.1**，Std **0.2.67** 配对 Calcit **0.58.0**，Std **0.2.66** 配对 Calcit **0.57.0**，Std **0.2.65** 配对 Calcit **0.53.0**，Std **0.2.64** 配对 Calcit **0.52.0**，Std **0.2.63** 配对 Calcit **0.51.0**，Std **0.2.62** 配对 Calcit **0.49.0**，Std **0.2.61** 配对 Calcit **0.47.1**，Std **0.2.60** 配对 Calcit **0.46.0**，Std **0.2.59** 配对 Calcit **0.45.1**，Std **0.2.58** 配对 Calcit **0.44.0**。

`join-path` 接收 `List String` 参数（配合 Calcit 0.65.0 移除用户函数变长 `& args`）。进程输出、日期和文件系统接口沿用现有类型。
`calcit-bindgen 0.1.13` 随模块版本重新生成 MD5 绑定，接口差异检查确认 C-safe ABI 兼容。

从 0.31 或更早版本升级的消费者仍需注意 0.32 的 native `identical?` 对容器采用身份比较，与 JS 对齐；比较内容使用 `=`。
独立 first/get 得到的 Option 不代表相同包装对象，必要时先解包再比较元素身份，详见 [0.32 迁移说明](https://github.com/calcit-lang/calcit/blob/0.32.0/docs/run/upgrade.md)。

## 工具链与验证

精确 CLI/模块版本见 `deps.cirru`，安装构建使用 `--locked`，不在消费者安装时隐式修改 Cargo.lock。
旧兼容别名和弃用迁移窗口保留，不因本次 patch 配对删除仍被下游使用的入口。

原工作流覆盖 Rust fmt/test/clippy、release dylib 和 C-safe 导出，Caps strict、全定义及完整 strict，
公开 namespace 和 stream-process 入口检查，以及完整类型、未解决 Dynamic 和弃用调用视图。
运行门禁继续覆盖文件系统和生命周期附带测试、非法读取参数拒绝、文档与异步示例、定时器/进程取消/Ctrl+C 和默认 native 回归。
验收结果以精确版本及实际构建平台为准；macOS 本地通过不能代替 Linux CI 或其他平台 ABI 验收。

```sh
caps --strict --ci
cargo fmt --check
cargo test --locked
cargo clippy --locked --all-targets -- -D warnings
bash build.sh
calcit --check-only --all-defs
calcit fix --workflow strict --verify
calcit test --tag filesystem --require-match
calcit test --tag lifecycle --require-match
bash scripts/check-c-safe-ffi.sh
bash scripts/check-c-safe-async.sh
```

默认 `calcit calcit.cirru` 还运行原文件系统/日期/随机/路径回归和 Demo；其文件夹操作写入测试用的 target 路径，重复运行应准备干净测试夹具。
完整原门禁、FFI contract check、文档/示例与负参数检查见 [工作流](.github/workflows/check.yaml)，没有新增验证入口。

## Usages

在目标平台安装并构建 native dylib：

```sh
caps --strict --ci
bash build.sh
```

原构建脚本使用 release/locked，并复制当前平台的库到 `dylibs`；macOS 为 `.dylib`，Linux 为 `.so`。

全部 40 个同步原生方法使用 C-safe buffer protocol v1。`read-file-by-line!`
使用 blocking protocol v1，因此回调始终在 Calcit host 线程执行，不会让 Rust
closure 或 EDN 容器跨越 dylib 边界。timer、process output 和 Ctrl+C subscription
使用 async protocol v1，并返回可取消的任务控制句柄。

All 40 synchronous native methods use C-safe buffer protocol v1.
`read-file-by-line!` uses blocking protocol v1, so its callback stays on the
Calcit host thread without passing Rust closures or EDN containers across the
dylib boundary. Timers, process output, and Ctrl+C subscriptions use async
protocol v1 and return cancellable task capabilities.

`read-file-by-line!` 通过固定大小 `BufReader` 立即逐行调用 callback，不再先把
完整文件收集到内存；峰值为 O(reader buffer + longest line)。行为与 Rust
`BufRead::lines` 一致：移除 `\n` 以及其前面的 `\r`。callback error、task
closing 或 host rejection 会立即停止后续读取。

`read-file-by-line!` invokes the callback immediately for each line through a
fixed-size `BufReader` instead of collecting the complete file first. Peak
memory is O(reader buffer + longest line). Matching `BufRead::lines`, it removes
the trailing `\n` and an immediately preceding `\r`. Callback errors, task
closing, and host rejection stop further reads immediately.

ABI descriptor、buffer ownership、Cirru EDN transport、backpressure 和 adapter
实现统一来自 [`calcit_native_ffi`](https://github.com/calcit-lang/calcit-native-ffi)。
本仓库只保留 std 业务逻辑和少量兼容 wrapper，避免各原生模块复制协议模板。

ABI descriptors, buffer ownership, Cirru EDN transport, backpressure, and
adapters come from
[`calcit_native_ffi`](https://github.com/calcit-lang/calcit-native-ffi). This
repository keeps only std-specific behavior and thin compatibility wrappers,
so native modules do not fork protocol boilerplate.

process output、timer 与 Ctrl+C 普通事件在等待 host queue 时会检查各自的取消
状态，最长 10ms 响应一次；持续 `QUEUE_FULL` 默认 5 秒后失败。terminal
`complete` / `fail` 不应用业务取消 predicate，确保任务可靠收尾。

工具链使用 `deps.cirru` 声明的精确已发布 Calcit 版本。项目在默认严格模式下保持零类型债务，不使用
`--compat-types`；可选参数使用 `Option`，集合 schema 均声明具体元素类型。

Ordinary process-output, timer, and Ctrl+C events observe their own
cancellation state while waiting for host queue capacity, with at most 10ms
between checks; persistent `QUEUE_FULL` fails after the default five-second
deadline. Terminal `complete` / `fail` events do not use the business
cancellation predicate, ensuring reliable task cleanup.

`calcit.std.hash/md5` 已使用 `calcit-bindgen 0.1.13` 的 managed Rust adapter，
不再手写 symbol、arity、EDN codec 或 buffer export。维护者可只读导出类型化
contract，并检查仓库内 generated artifact 是否过期：

```bash
mkdir -p target/ffi-interface
calcit calcit.cirru ffi export --format json --ns calcit.std.hash > target/ffi-interface/calcit-std-hash.json
calcit-bindgen check target/ffi-interface/calcit-std-hash.json --out generated/ffi --backend rust
```

`calcit.std.hash/md5` now uses the managed Rust adapter from
`calcit-bindgen 0.1.13`; its symbol, arity, EDN codec, and buffer export are no
longer handwritten. CI exports the typed contract and rejects stale generated
artifacts with the commands above.

维护者在构建并复制 release dylib 后，可运行
`bash scripts/check-c-safe-ffi.sh` 检查所有预期 C entry point。

After building and copying the release dylib, maintainers can run
`bash scripts/check-c-safe-ffi.sh` to verify every expected C entry point, and
`bash scripts/check-c-safe-async.sh` for real timer, process, cancellation, and
Ctrl+C callback paths. Set `CALCIT_STD_MODULE_DIR` when validating an isolated
module copy.

Providing:

```cirru.no-check
calcit.std.fs/read-file a

calcit.std.fs/write-file! a b

calcit.std.fs/append-text! a b

calcit.std.fs/append-line! a b

calcit.std.fs/append-file! a b

calcit.std.fs/check-write-file! a b

calcit.std.fs/path-exists? a

calcit.std.fs/read-dir a

calcit.std.fs/walk-dir a

calcit.std.fs/glob! |src/*.rs

calcit.std.fs/create-dir! path

calcit.std.fs/create-dir-all! path

calcit.std.fs/rename! from to

calcit.std.fs/read-file-by-line! a $ fn (line) (println line)
```

基础文本读写与直接目录枚举推荐使用 Calcit core 的跨后端 `FsPath`（返回显式 `Result`）：

```cirru
.read-text $ fs:path |README.md

.read-dir $ fs:path |docs
```

`calcit.std.fs/read-file`、`write-file!` 和 `read-dir` 已转发至 Calcit core `FsPath`（`.read-text`、`.write-text!`、`.read-dir`），保留 `String` / `Unit` / `List<String>` 返回值与失败抛错的兼容契约；旧 `read-file!`、`read-dir!`、`walk-dir!` 标记弃用并保留为实现引用，迁移窗口与真实消费者门禁完成前不删除。
`calcit.std.fs/walk-dir` 继续通过 native 实现仅返回文件路径（不含目录），而 core `(.walk-dir (fs:path dir))` 返回包含目录项的 `Result<List<FsPath>, String>`。
`append-text!`（原样追加文本，不隐式添加换行）、`append-line!`（显式追加内容及末尾 `\n`）、兼容入口 `append-file!`（等价于 `append-line!`，目标文件不存在时均自动创建）、`check-write-file!`、`path-exists?`、`create-dir!`、`create-dir-all!`、`rename!`、`glob!` 与逐行回调的 `read-file-by-line!` 继续保留在 `calcit.std.fs`。目录读取不承诺顺序。

现有 CLI 可查询具体模块入口并执行附带语义测试：

```bash
calcit calcit.cirru query context calcit.std.fs/read-file --format edn
calcit calcit.cirru test --tag filesystem --require-match
```

部署前固定匹配的已发布 CLI，不把本地 unreleased 编译产物当正式兼容证据。

结构化子进程执行与流式消费推荐使用 `run-process!` 与 `stream-process!`（Native 使用 `calcit.std.process`，Node.js / Browser JS 使用 `calcit.std.process.js`）：
- `ProcessOptions`（配合 `default-process-options` 与 `struct-with`）统一配置 `:cwd`（`Option String`）、`:env`（`Map String String`，覆盖合并到父进程环境）、`:stdin`（`Option String`）与 `:timeout-ms`（`Option Number`）。
- `ProcessResult` 包含 `:exit-code`（`Option Number`，进程被信号终止时为 `None`）、`:signal`（`Option String`，如 `"SIGTERM"`）、`:success?`（`Bool`）、`:stdout`（`String`）、`:stderr`（`String`）与 `:timed-out?`（`Bool`）；非零退出码或外部信号终止均返回 `Result :ok`，由调用方按 `:success?`、`:exit-code` 与 `:signal` 处理。
- `ProcessError` 枚举区分 `:spawn-failed`、`:invalid-utf8`、`:stdin-failed`、`:timeout`、`:unsupported-backend`（浏览器等无 `node:child_process` 宿主明确返回，不伪造进程支持）与 `:cancelled`。
- `stream-process!` 返回 `Result<ProcessStreamTask, ProcessError>`，向回调依次投递行分帧的 `ProcessStreamEvent`（`:stdout`、`:stderr`）及唯一一次终态事件（`:exit ProcessResult` 或 `:error ProcessError`），返回句柄支持 `.cancel!` 与 `.cancel-with!`。
- `on-ctrl-c!` 在 Native（`calcit.std.process/on-ctrl-c!`，返回 `FfiTask`）与 Node.js（`calcit.std.process.js/on-ctrl-c!`，在 `globalThis.process` 上注册 `SIGINT` 并返回 `Result<ProcessStreamTask, ProcessError>`；浏览器环境返回 `:unsupported-backend`）均支持幂等 `.cancel!` / `.cancel-with!` 注销当前订阅。
- 过渡兼容入口 `execute-result!`（返回 `Result<ProcessResult, String>`）、`execute!`（返回 `[stdout stderr]` 并在错误时抛错）与 `stream!`（`ProcessOutput` + `FfiTask`）继续保留。

### 脚本自动化三层职责边界（`calcit --script`）

编写单文件 Snapshot 脚本（`#!/usr/bin/env -S calcit --script`）或跨端 CLI 工具时，能力按三层清晰分工：

1. **Calcit Core 0.78.0 宿主上下文与静态编解码**：提供跨 Native / JS / WASI 0.3 一致的只读或标准流上下文 `(get-args)`、`(cwd)`、`(env-map)`、`stdin-tty?`、`stdout-tty?`、`read-stdin-line`、基础文件读写 `FsPath`，以及静态强类型序列化 `format-cirru-edn-as` / `try-parse-cirru-edn-as`。
2. **`calcit-command` 参数规格解析**：由纯 Static Core 的 `command.args`（`CliSpec`、`parse-args`、`format-usage`）与 `command.cli/parse-current-args` 负责子命令、长短参数与 `--help` 文本生成，不耦合宿主子进程模型。
3. **`calcit.std.process` / `calcit.std.process.js` 子进程与信号生命周期**：承接带 `:cwd` / `:env` / `:stdin` / `:timeout-ms` 的结构化子进程执行（`run-process!`）、行分帧异步流与取消（`stream-process!`）以及 `Ctrl+C`（`SIGINT`）订阅与幂等清理（`on-ctrl-c!`）。

仓库内可执行示例脚本 `examples/script-process-demo.cirru` 串联了 `(cwd)`、`(env-map)`、`(get-args)`、`on-ctrl-c!`、`run-process!` 与 `format-cirru-edn-as`：

```bash
calcit --script examples/script-process-demo.cirru --target demo-arg
```

```cirru
calcit.std.process/run-process! ([] |echo |hello) calcit.std.process/default-process-options
```

```cirru
calcit.std.process/execute-result! ([] |echo |hello) None
```

```cirru.no-check
calcit.std.process/execute! ([] |ls |-la) (Option :none)

let
    res $ calcit.std.process/stream-process! ([] |sh |-c "|printf 'ready\\n'; exec sleep 5")
      calcit.std.process/default-process-options
      fn (event) (println event)
  match res
    (:ok task) (.cancel-with! task |shutdown)
    (:err err) (eprintln $ calcit.std.process/format-process-error err)
```

JSON 解析与序列化统一使用 Calcit core API：已知闭合类型首选 `try-parse-json-as` / `format-json-as`，开放文档使用 `json:parse` / `json:stringify` / `json:pretty`：

```cirru
format-json-as ([] 1 2 3) (List Number)

try-parse-json-as |[1,2,3] (List Number)

json:parse "|{\"a\": [1, 2], \"b\": 3}"
```

旧 `calcit.std.json` 入口及其 Rust JSON FFI 实现（`src/json.rs`、`serde`/`serde_json`）均已移除。与旧版 `calcit.std.json` 的行为差异：

- 旧 `parse-json` 会将冒号开头的 JSON 字符串（如 `":ok"`）自动解码为 Tag；core `try-parse-json-as` 按目标类型（如 `Tag` / `Map Tag T`）显式解码，`json:parse` 统一返回 `Result<JsonValue, String>`。
- 旧 `stringify-json` 的 `colon?` 参数不再提供；core `format-json-as` 按闭合类型统一序列化 Tag 与对象键。

Date values are represented as `%{} Date0 {:date <timestamp-ms>}` (UTC Unix epoch milliseconds). `format-time`, `extract-time`, `parse-time`, and `add-duration` operate on UTC instants; `from-ymd-utc` / `from-ywd-utc` and `*-offset` helpers accept explicit UTC / `FixedOffset` minutes east of UTC (never DST-ambiguous); `from-ymd` / `from-ywd` / `format-time-local` / `extract-time-local` operate in the host `Local` timezone:

```cirru
calcit.std.date/get-time!

; %{} Date0 $ :date 1735689600000

calcit.std.date/parse-time "|2014-11-28 21:00:09 +09:00" "|%Y-%m-%d %H:%M:%S %z"

calcit.std.date/format-time (calcit.std.date/get-time!) (Option :some "|%Y-%m-%d %H:%M:%S %z")

calcit.std.date/format-time-offset (calcit.std.date/from-ymd-utc 2024 3 15) (Option :some "|%Y-%m-%d %H:%M %z") 480

calcit.std.date/format-time-local (calcit.std.date/get-time!) (Option :none)

calcit.std.date/extract-time $ calcit.std.date/get-time!

calcit.std.date/extract-time-offset (calcit.std.date/from-ymd-offset 2024 3 15 480) 480

calcit.std.date/from-ymd 2021 11 11

calcit.std.date/from-ymd-utc 2024 1 1

calcit.std.date/from-ywd 2021 45 6 (; "weekday 0..6, 0=Sunday")

calcit.std.date/from-ywd-utc 2024 1 1

calcit.std.date/add-duration (calcit.std.date/get-time!) 4 :days
```

```cirru
calcit.std.rand/rand-float!

calcit.std.rand/rand (Option :none) (Option :none)

calcit.std.rand/rand (Option :some 10) (Option :none)

calcit.std.rand/rand (Option :some 10) (Option :some 100) (; "from 10 to 100")

calcit.std.rand/rand-int (Option :none) (Option :none)

calcit.std.rand/rand-int (Option :some 10) (Option :none)

calcit.std.rand/rand-int (Option :some 10) (Option :some 100) (; "from 10 to 100")

calcit.std.rand/rand-nth $ [] 1 2 3

calcit.std.rand/rand-shift 10 4 $ ; 10+-4

calcit.std.rand/rand-between 10 20

calcit.std.rand/nanoid! (Option :none) (Option :none)

calcit.std.rand/nanoid! (Option :some 9) (Option :none)

calcit.std.rand/nanoid! (Option :some 9) (Option :some |abcd) (; charset)

calcit.std.rand/rand-hex-color!

calcit.std.rand/uuid-v4!
```

纯 Static Core 编码（`calcit.std.encoding`）、密码学摘要（`calcit.std.crypto`）、UTC/ISO-8601 日期时间（`calcit.std.utc-date`）、RFC 9562 UUIDv4/UUIDv7（`calcit.std.uuid`）与单行结构化 JSON 日志（`calcit.std.log`）可在 Native、JS 与 WASM/WASI 上一致运行：

```cirru
calcit.std.encoding/hex-encode |foobar

calcit.std.encoding/base64-encode |foobar

calcit.std.encoding/base64url-encode |foobar

calcit.std.encoding/url-encode "|hello world!"

calcit.std.crypto/sha256 |abc

calcit.std.crypto/hmac-sha256 |Jefe "|what do ya want for nothing?"

calcit.std.utc-date/format-iso8601 (calcit.std.utc-date/from-epoch-ms 0)

calcit.std.utc-date/parse-iso8601 |2024-02-29T12:34:56.789Z

calcit.std.uuid/uuid-v4!

calcit.std.uuid/uuid-v7!

calcit.std.uuid/uuid-v7-from-parts 1645557742000 (&buffer 12 195 24 196 220 12 12 7 57 143)

calcit.std.uuid/valid-uuid? |017f22e2-79b0-7cc3-98c4-dc0c0c07398f

calcit.std.uuid/uuid-version |017f22e2-79b0-7cc3-98c4-dc0c0c07398f

calcit.std.log/format-json-log (calcit.std.log/LogEntry :level (calcit.std.log/LogLevel :info) :service |unionid-api :message "|request handled" :request-id (Some |017f22e2-79b0-7cc3-98c4-dc0c0c07398f) :fields ([] (calcit.std.log/log-field |status |200))) 1700000000123

calcit.std.log/log-info! |unionid-api "|service started" None ([])
```

```cirru.no-check
def timeout-task $ calcit.std.time/set-timeout! 1000 $ fn () (println |timeout)

def interval-task $ calcit.std.time/set-interval! 1000 $ fn () (println |repeated)

interval-task.cancel-with! :shutdown
```

`calcit.std.hash/md5` 仅提供 32 位小写十六进制的非加密传统校验和，不得用于密码存储、身份认证或安全签名：

```cirru
calcit.std.hash/md5 |content
```

### Portable WASI 0.3 / WIT Component（零 `build.sh` / 零 `rustc`）

本仓库按职责拆分为四个独立的纯计算（`:capabilities $ #{} :pure`、零 WASI 导入）预构建 WIT Component，按需组合互不膨胀体积，并在 `deps.cirru` 的 `:wasi-components` 中附带 SHA-256 校验摘要：

- `components/calcit-std-hash.wasm`（`wit/hash.wit`，`calcit:std-hash/ops@0.1.0`，约 20 KiB）：对应命名空间 `calcit.std.hash.wit`（`md5`、`md5-bytes`、`sha256`、`sha256-bytes`，其中 `list<u8>` 映射为 Calcit `Buffer`）。
- `components/calcit-std-date.wasm`（`wit/date.wit`，`calcit:std-date/ops@0.1.0`，约 72 KiB）：对应命名空间 `calcit.std.date.wit`，提供 `DateParts` 结构体（`:year`、`:month`、`:day`、`:hour`、`:minute`、`:second`、`:millisecond`、`:weekday-mon0`，其中 `0 = 周一 .. 6 = 周日`）、UTC / 固定偏移 `strftime` 格式化（`format-utc`、`format-offset`）、RFC 3339 往返转换（`to-rfc3339-utc`、`parse-rfc3339-ms`）与 UTC / 固定偏移日历字段提取（`utc-parts`、`offset-parts`）。越界时间戳、超出 `(-1440, 1440)` 的分钟偏移或非法 `strftime` / RFC 3339 字符串统一返回 `Result :err`，不会触发 Wasm trap。
- `components/calcit-std-compress.wasm`（`wit/compress.wit`，`calcit:std-compress/ops@0.1.0`，约 105 KiB）：对应命名空间 `calcit.std.compress.wit`，提供 RFC 1952 Gzip 与 RFC 1951 原始 DEFLATE 压缩/有界解压（`gzip-compress`、`gzip-decompress`、`deflate-compress`、`deflate-decompress`、`gzip-compress-text`、`gzip-decompress-text`，`list<u8>` 映射为 `Buffer`，`u32` 映射为 `UInt32`）。解压入口强制校验 `max-bytes` 输出上限，超出上限、损坏压缩流或非法 UTF-8 字节均提前中止并返回 `Result :err`，不会无限分配内存或触发 Wasm trap。
- `components/calcit-std-crypto.wasm`（`wit/crypto.wit`，`calcit:std-crypto/ops@0.1.0`，约 120 KiB）：对应命名空间 `calcit.std.crypto.wit`，提供 Argon2id 密码哈希与常量时间校验（`argon2id-hash`、`argon2id-verify`、`argon2id-hash-text`、`argon2id-verify-text`，参数 `m=19456 KiB, t=2, p=1`，调用方传入 `8..=48` 字节原始 salt）、PBKDF2-HMAC-SHA256 密钥派生（`pbkdf2-hmac-sha256`，`iterations: 1..=1000000`，`out-len: 1..=1024`）、HMAC-SHA256 计算与常量时间验签（`hmac-sha256`、`hmac-sha256-verify`、`hmac-sha256-text`、`hmac-sha256-verify-text`）、常量时间比较（`constant-time-eq`、`constant-time-eq-text`）、Ed25519 公钥派生与签名验签（`ed25519-public-key`、`ed25519-sign`、`ed25519-verify`）以及 ChaCha20-Poly1305 AEAD 认证加解密（`chacha20-poly1305-seal`、`chacha20-poly1305-open`）。非法 salt/key/nonce/seed/signature 长度、损坏 PHC 字符串或 AEAD 认证标签不匹配统一返回 `Result :err`，零宿主导入可无缝组合进 `calcit wasi`（`command` / `--world http` / `--world component`）及 Native `calcit_wasmtime`。

WASI 0.3 / WASI HTTP 0.2 与 Native `calcit_wasmtime` 消费方均无需执行 `build.sh`，也无需本地安装 `rustc`：

1. 在消费方 `deps.cirru` 中依赖 `calcit-lang/calcit.std` 并运行 `caps`（`caps verify` 自动校验各 `.wasm` 的 SHA-256 与 Component 二进制格式）。
2. 在消费方 `calcit.cirru` 的 `:modules` 中引入 `calcit.std` 的 `calcit.cirru`，按需导入 `calcit.std.hash.wit`、`calcit.std.date.wit`、`calcit.std.compress.wit` 与 `calcit.std.crypto.wit`：

```cirru.no-check
ns app.main $ :require
  calcit.std.hash.wit :refer $ md5 md5-bytes sha256 sha256-bytes
  calcit.std.date.wit :refer $ DateParts format-utc format-offset to-rfc3339-utc parse-rfc3339-ms utc-parts offset-parts
  calcit.std.compress.wit :refer $ gzip-compress gzip-decompress deflate-compress deflate-decompress gzip-compress-text gzip-decompress-text
  calcit.std.crypto.wit :refer $ argon2id-hash-text argon2id-verify-text hmac-sha256-text hmac-sha256-verify-text constant-time-eq-text

defn main! ()
  assert= |5d41402abc4b2a76b9719d911017c592 (md5 |hello)
  assert= |2cf24dba5fb0a30e26e83b2ac5b9e29e1b161e5c1fa7425e73043362938b9824 (sha256-bytes (&buffer 104 101 108 108 111))
  let
      ts $ assert-type 1700000000123 Int64
      plus8 $ assert-type 480 Int32
      gz $ gzip-compress-text "|hello 你好"
      mac $ hmac-sha256-text |secret-key |payload
    assert= (Result :ok |2023-11-14T22:13:20.123Z) (to-rfc3339-utc ts)
    assert= (Result :ok "|2023-11-15 06:13:20.123 +08:00") (format-offset ts plus8 "|%Y-%m-%d %H:%M:%S%.3f %:z")
    assert= (Result :ok ts) (parse-rfc3339-ms |2023-11-15T06:13:20.123+08:00)
    assert= (Result :ok "|hello 你好") (gzip-decompress-text gz (assert-type 64 UInt32))
    assert= true (hmac-sha256-verify-text |secret-key |payload mac)
    assert= true (constant-time-eq-text |token |token)
    match (argon2id-hash-text |s3cret-pass (.to-utf8-bytes |0123456789abcdef))
      (:ok phc) (assert= (Result :ok true) (argon2id-verify-text |s3cret-pass phc))
      (:err err) (raise err)
    match (utc-parts ts)
      (:ok parts) (assert= (assert-type 2023 Int32) (:year parts))
      (:err err) (raise err)
```

3. 使用 `calcit wasi`（支持默认 WASI 0.3 `command` 与 `--world http` 等任意 world）按需组合为自包含 WASI Component（仅导入某一个命名空间时只需组合对应的 `.wasm`，也可同时组合多个组件），再交由 Wasmtime 执行：

```bash
calcit calcit.cirru wasi -o program.wasm \
  --compose calcit:std-hash/ops@0.1.0=components/calcit-std-hash.wasm \
  --compose calcit:std-date/ops@0.1.0=components/calcit-std-date.wasm \
  --compose calcit:std-compress/ops@0.1.0=components/calcit-std-compress.wasm \
  --compose calcit:std-crypto/ops@0.1.0=components/calcit-std-crypto.wasm
wasmtime run -S p3 -W component-model-more-async-builtins=y -W component-model-async-stackful=y program.wasm
```

4. 在 Native 后端通过 `calcit_wasmtime` 自动桥接透明调用同一套 WIT Component（无需构建 `libcalcit_std`）：

```bash
CALCIT_WASI_HOST_DYLIB=/path/to/libcalcit_wasmtime.dylib calcit eval --dep ./calcit.cirru '
ns eval.demo
  :require
    calcit.std.hash.wit :refer $ md5
    calcit.std.date.wit :refer $ format-offset parse-rfc3339-ms
    calcit.std.compress.wit :refer $ gzip-compress-text gzip-decompress-text
do
  println (md5 |hello)
  println (format-offset (assert-type 1700000000123 Int64) (assert-type 480 Int32) "|%Y-%m-%d %H:%M:%S %:z")
  println (parse-rfc3339-ms |2023-11-14T22:13:20.123Z)
  println (gzip-decompress-text (gzip-compress-text "|hello 你好") (assert-type 64 UInt32))
'
```

运行双后端（WASI 0.3 组合 + Native `calcit_wasmtime` 自动桥接）回归验证：

```bash
CALCIT_WASI_HOST_DYLIB=/path/to/libcalcit_wasmtime.dylib ./scripts/check-wasi-component.sh
```

维护者在修改 `wit/*.wit`、`wasi-component/`、`wasi-date-component/`、`wasi-compress-component/` 或 `wasi-crypto-component/` 后可运行 `./scripts/build-component.sh` 重新构建四个组件并更新 SHA-256，以及使用 `calcit-bindgen import-wit` 刷新 `generated/bindings.cirru`、`generated/date/bindings.cirru`、`generated/compress/bindings.cirru` 与 `generated/crypto/bindings.cirru`。

限制：
- `calcit.std.date.wit` 为纯确定性组件，不读取宿主本地时区数据库；获取当前时间请结合核心 `unix-time-ms`，本地时区查询仍属 Native `calcit.std.date`。
- `Int64` 毫秒时间戳须位于 IEEE-754 精确整数范围 `[-9007199254740991, 9007199254740991]` 内（可使用 `(number->int64 ms)` 做运行时边界转换）。
- `calcit.std.compress.wit` 解压入口以 `UInt32` `max-bytes` 限制单次解压字节数，解压输出超过 `max-bytes` 时立即停止并返回 `Result :err`。
- `calcit.std.crypto.wit` 为零宿主导入纯确定性密码学组件，不内置 OS 随机数生成器；随机 salt、nonce 与 Ed25519 种子应由调用方通过核心 `&secure-random-bytes`（或 `calcit.std.rand`）生成后传入。

```cirru
calcit.std.path/join-path $ [] |a |b |c

calcit.std.path/path-dirname |a/b/c

; |a/b

calcit.std.path/path-basename |a/b/c

; |c
```

### License

For a searchable capability map and lifecycle guidance, use
`calcit docs read native-capabilities.md --module calcit.std` after
the module is installed.

MIT
