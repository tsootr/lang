# The Tsootr standard library

The complete reference of the standard library: every module, type and function, with its signature, failures and capabilities. The chapters of [the book](https://github.com/tsootr/book/blob/main/README.md) are guides that introduce the most-used parts with short examples; these pages list everything.

The goal of the standard library is that a production web service (HTTP, JSON, a database, logging, metrics, configuration) needs **no third-party package**.

## Modules

**Always available** (no `import`):

| Page | Contents |
|---|---|
| [prelude](prelude.md) | what is in scope in every file |
| [str](str.md) | `Str`, `Char`, `StrBuilder`, `Bytes`, formatting |
| [list](list.md) | `List<T>`, fixed-size arrays |
| [map](map.md) | `Map<K, V>`, entries |
| [set](set.md) | `Set<T>` |
| [iter](iter.md) | `Iterator`, `Iterable`, adapters and consumers |
| [option-result](option-result.md) | `Option<T>`, `Result<T, E>` |
| [task](task.md) | `Task`, `Spawner`, `sleep`, `timeout`, `race`, `isolate`, channels, `select` |
| [sync](sync.md) | `SinglePtr`, `SharedPtr`, `SyncSharedPtr`, `WeakPtr`, `CheckedPtr`; and from `std/sync`: `Mutex`, `RwLock`, `Atomic`, `Semaphore`, `Once`, `Lazy`, `WorkQueue`, `broadcast` |

**Imported** with `import std/<module>;`:

| Module | Page | Capability | Contents |
|---|---|---|---|
| `std/collections` | [collections](collections.md) | | `Deque`, `PriorityQueue`, `SortedMap`, `SortedSet`, `LruCache`, `Arena`/`Id`, `BitSet`, `SmallList` |
| `std/time` | [time](time.md) | `Clock` | `Date`, `DateTime`, `TimeZone`, formatting, recurring `Schedule`s and cron (`Time`, `Instant`, `Duration` are in the prelude) |
| `std/time/locale` | [time-locale](time-locale.md) | | dates and times in the reader's language: month names, date order, relative times |
| `std/fs` | [fs](fs.md) | `Fs` | files, directories, `Path` |
| `std/io` | [io](io.md) | `Stdio` | `Read`, `Write`, buffered streams |
| `std/cli` | [cli](cli.md) | `Env` | subcommands, options and arguments into typed values, generated help, shell completions |
| `std/term` | [term](term.md) | `Stdio` | colours and styles, `term"…"`, tables, progress bars, prompts |
| `std/tui` | [tui](tui.md) | `Stdio` | full-screen terminal interfaces: events, layout, widgets |
| `std/os` | [os](os.md) | `Env`, `Rand`, `Process` | environment, arguments, randomness, signals |
| `std/process` | [process](process.md) | `Programs` | starting other programs, <code>shell"…"</code> |
| `std/net` | [net](net.md) | `Net` | the network as a capability, its errors, and networks for tests |
| `std/net/http` | [http](http.md) | `Net` | server, router, middleware, sessions, CSRF protection, Server-Sent Events, WebSockets, client, test client |
| `std/net/url` | [url](url.md) | | `Url`, and the `url"…"` literal that encodes its values |
| `std/net/ip` | [ip](ip.md) | | `IpAddr`, `SocketAddr`, `IpNet` |
| `std/net/tcp` | [tcp](tcp.md) | `Net` | `TcpListener`, `TcpStream` |
| `std/net/udp` | [udp](udp.md) | `Net` | `UdpSocket` |
| `std/net/dns` | [dns](dns.md) | `Net` | the addresses of a name, and its other entries |
| `std/net/tls` | [tls](tls.md) | `Net` | TLS client and server configuration |
| `std/json` | [json](json.md) | | encode, decode (JSON and JSON5), the `Data` derive, the `Json` value |
| `std/toml` | [toml](toml.md) | | TOML files, with the `Data` derive |
| `std/yaml` | [yaml](yaml.md) | | YAML documents, with the `Data` derive, safe by default |
| `std/html` | [html](html.md) | | `html"…"` templates, components, layouts, `Url` |
| `std/xml` | [xml](xml.md) | | `@derive(Xml)`, `xml"…"` templates, parsing into an element tree |
| `std/sql` | [sql](sql.md) | `Net` / `Fs` | queries, transactions, migrations; drivers `std/sql/postgres`, `std/sql/mysql`, `std/sql/mariadb`, `std/sql/sqlite` |
| `std/redis` | [redis](redis.md) | `Net` | Redis, Valkey and compatible servers: cache, rate limits, queues, pub/sub, locks |
| `std/mail` | [mail](mail.md) | `Net` | email messages (text, HTML, attachments) sent over SMTP |
| `std/log` | [log](log.md) | `Log` | structured logging, sinks (file, stderr), line and JSON formats, tracing spans |
| `std/metrics` | [metrics](metrics.md) | `Metrics` | counters, gauges, histograms |
| `std/config` | [config](config.md) | `Env`, `Fs` | typed configuration from files, environment and flags |
| `std/crypto` | [crypto](crypto.md) | `Rand` | hashing, passwords, tokens, encryption, JWT, one-time codes (TOTP), OpenID Connect sign-in |
| `std/crypto/raw` | [crypto/raw](crypto-raw.md) | | AES, carry-less multiplication, SHA compression and field arithmetic: building blocks for cryptography libraries |
| `std/hash` | [hash](hash.md) | | `Hasher`, fast non-cryptographic hashes (xxh3, FNV, CRC-32) |
| `std/secret` | [secret](secret.md) | | `Secret`: a text that is hidden in messages, logs and debug output |
| `std/uuid` | [uuid](uuid.md) | `Rand` | `Uuid`: versions 4, 5 and 7, parsing, storage |
| `std/image` | [image](image.md) | | decode, resize, rotate, crop, metadata, encode to JPEG, PNG, WebP, AVIF |
| `std/compress` | [compress](compress.md) | | gzip, zstd, brotli, deflate; xz and bzip2 to read |
| `std/archive` | [archive](archive.md) | `Fs` (path functions) | tar and zip: create, list, extract safely |
| `std/wire` | [wire](wire.md) | | binary messages with safe schema evolution, zero-copy views, Protocol Buffers |
| `std/encoding` | [encoding](encoding.md) | | bytes as text: `std/encoding/base64`, `hex`, `base32`, `base58`, `base85`, `pem` |
| `std/data/csv` | [csv](csv.md) | | CSV tables with typed rows (*planned*) |
| `std/math` | [math](math.md) | | number methods, constants, rounding modes, `Decimal`, `BigInt`; `std/math/stats` |
| `std/simd` | [simd](simd.md) | | portable vector instructions, `@multiversion` |
| `std/gpu` | [gpu](gpu.md) | `Gpu` | GPU devices, buffers, queues, kernel launches, recorded sequences |
| `std/gpu/ops` | [gpu-ops](gpu-ops.md) | `Gpu` | tensors, quantized weights, matrix products, attention with a KV cache, norms, sampling |
| `std/unicode` | [unicode](unicode.md) | | graphemes, normalisation, case folding |
| `std/regex` | [regex](regex.md) | | regular expressions that run in linear time, with a `re"…"` literal checked at compile time |
| `std/interop` | [interop](interop.md) | | text and objects for C functions: `CStr`, `Handle` |
| `std/template` | [template](template.md) | | defining your own template literals, such as `route"…"` |
| `std/testing` | [testing](testing.md) | | assertions, fakes, generators, throwaway databases |

## How to read these pages

Each module page has the same structure:

1. what the module is for, the `import` line and the capability it needs;
2. a short, realistic example;
3. one section per type, with a table of its functions and methods;
4. the module's error types;
5. how to test code that uses the module.

**Signatures** are written exactly as in Tsootr source:

| You see | It means |
|---|---|
| `fn len(self) -> Int` | a method, called as `x.len()`; `self` is borrowed read-only |
| `fn push(mut self, own x: T) -> ()` | needs a `mut` value; takes ownership of `x` ([06](https://github.com/tsootr/book/blob/main/06-memory.md#parameter-conventions)) |
| `List.with_capacity(n: Int) -> List<T>` | an associated function, called on the type |
| `fs.read(p: Path) -> Bytes fails FsError with Fs` | a module function: it can fail with `FsError` and needs the `Fs` capability |
| `fn parse<T: Parse>(self) -> T fails T.Error` | generic: `T` is chosen by the caller, `"42".parse<Int>()` |
| `name: T = default` | an optional parameter, passed by name: `json.encode(x, pretty: true)` |

Error types are shown as declarations with their `@{ msg: … }` attributes ([08](https://github.com/tsootr/book/blob/main/08-errors.md#designing-error-types)), so you can see the data each case carries and the message it produces.

## Stability

The prelude and `std/sync` belong to [the core](../rules/README.md#versions--the-core) of the language, which is frozen. All other modules can still change with every version. The [change log](../../CHANGELOG.md) lists each change, under *Standard library*.

## Tests

[bootstrap](https://github.com/tsootr/bootstrap/blob/main/README.md) tests the examples of these pages.
