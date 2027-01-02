# Logging and tracing: `std/log`

Structured logging: each log entry is a message plus named fields. Entries go through a configurable *pipeline*: processors add or remove information, then each sink writes the entry somewhere (the terminal, a file, a remote service) in the format its formatter produces. Tracing spans measure how long each step of a request takes and can be exported to OpenTelemetry.

Logging goes through the `Log` capability. The lowercase name `log`, which is in the prelude so no import is needed, gives free functions that use the current implementation: `log.info(…)` is `Log.info(…)` ([12](https://github.com/tsootr/book/blob/main/12-capabilities.md#standard-capabilities)).

```tsootr
import std/log;
import std/log.{Level, Field, Span, Record, Logger, Sink, Formatter, Processor, Keep};
import std/log.{FileSink, StderrSink, WriterSink, LineFormatter, JsonFormatter};
```

The examples use the application types of [fixtures/log.tsr](fixtures/log.tsr): a `Cart`, a `Payments` capability and a `place` function that charges it.

```tsootr
import std/testing.{CaptureLog};

fn checkout(cart: Cart) -> Order fails CheckoutError with Log, Payments {
    val span = log.span("checkout", ["items": cart.len()]);   // ends when dropped
    val order = try place(cart);
    log.info("order placed", ["order_id": order.id, "total": order.total]);
    order
}

val logs = CaptureLog.new();
using Log = logs, Payments = AcceptingPayments {} {
    _ = try checkout(sample_cart());
}
for r in logs.records() { println("{r.level} {r.msg} {r.fields}"); }
// Output: Info order placed [order_id: 42, total: 12.50]
```

Guide: [12 — The standard capabilities](https://github.com/tsootr/book/blob/main/12-capabilities.md#standard-capabilities).

Output with the default setup when the output is not a terminal (one JSON object per line):

```
{"time":"2026-03-01T09:30:00.123Z","level":"info","msg":"order placed","order_id":42,"total":"12.50 EUR","request_id":"7f3a","span":"checkout"}
```

## Logging functions

Each takes a message and an optional list of fields. A field value can be any `Show` value; values that implement `Data` are logged as structured JSON.

| Signature | Description |
|---|---|
| `log.trace(msg: Str, fields: Map<Str, Field> = [:]) -> () with Log` | very detailed, off by default |
| `log.debug(msg: Str, fields: …) -> () with Log` | development details |
| `log.info(msg: Str, fields: …) -> () with Log` | normal events |
| `log.warn(msg: Str, fields: …) -> () with Log` | something unusual that was handled |
| `log.error(msg: Str, fields: …) -> () with Log` | a failure that needs attention; an `Error` field includes its source chain |
| `log.enabled(level: Level) -> Bool with Log` | to skip expensive work when no sink wants that level |
| `log.flush() -> () with Log` | writes out anything the sinks still hold (see [flushing](#flushing)) |

The message is an ordinary interpolated string, but prefer fields for values: `log.info("user created", ["user_id": id])` can be searched and aggregated, `"user {id} created"` cannot.

Values of types marked as secrets (`@config(secret)`, `tls.PrivateKey`, anything whose `Show` redacts) never appear in logs, whatever the formatter.

Logging never fails: these functions have no `fails` clause, and a sink that can't write does not stop the caller ([errors in sinks](#errors-in-sinks)).

### `Level` and `Field`

```tsootr fragment
// declared in std/log
@derive(Show, Debug, Eq, Ord)
variant Level { Trace, Debug, Info, Warn, Error }      // ordered: Trace < Debug < … < Error; `Show` gives the case name

variant Field {
    Null,
    Bool(Bool),
    Int(Int),
    Float(Float),
    Str(Str),
    Time(Time),
    Duration(Duration),
    Json(Json),                 // a `Data` value, kept as a structure
    Error(ErrorInfo),           // message, error type name and the chain of sources
}
```

You rarely write `Field` by hand: the map literal in a logging call converts each value. `Bool`, the integer and float types, `Str`, `Time` and `Duration` become the matching case; an `Error` becomes `Field.Error`; another `Data` value becomes `Field.Json`; any other `Show` value becomes `Field.Str` with its text.

## Context fields

| Signature | Description |
|---|---|
| `Log.with_fields(fields: Map<Str, Field>) -> impl Log` | a logger that adds fields to every entry |

```tsootr
val job = sample_job();
using Log = Log.with_fields(["job_id": job.id]) {
    try process(job);          // every log line inside carries job_id
}
```

The HTTP `request_id()` middleware does this for every request ([http](http.md#middleware)). If a logging call passes a field with the same name as a context field, the call's own value is kept.

## Spans

| Signature | Description |
|---|---|
| `log.span(name: Str, fields: Map<Str, Field> = [:]) -> Span with Log` | starts a span; it ends when the value is dropped |
| `fn record(self, name: Str, value: Field) -> ()` | adds a field once known |
| `fn fail(self, e: Error) -> ()` | marks the span as failed |

Spans nest automatically: a span started inside another becomes its child, also across `spawn`. Log entries carry the name of the current span.

## The pipeline

What happens to one call such as `log.warn("slow query", ["ms": 840])`, step by step:

1. **Level check.** The `Logger` compares the level with the level set for the calling module (`TSOOTR_LOG`, [configuration](#configuration)) and with the lowest level any sink accepts. If the entry would be thrown away anyway, nothing else happens, and the fields aren't even converted.
2. **Record.** The call becomes a `Record`: the time (from the `Clock` capability), the level, the message, the fields (call fields plus context fields), the current span, and the module and source line of the call.
3. **Processors.** Each processor, in the order they were added, receives the record. It can add or change fields, or drop the record entirely.
4. **Sinks.** Every sink receives the record, unless it is below that sink's minimum level or the sink's filter rejects it. One sink rejecting a record has no effect on the others.
5. **Formatter.** A sink that writes text or bytes turns the record into bytes with its formatter (a line of text, a JSON object…) and writes them.

```
log.warn(…) ─► level check ─► Record ─► processor 1 ─► processor 2 ─┬─► sink A (≥ Info)  ─► JSON formatter ─► logs/app.log
                                                                   └─► sink B (≥ Warn)  ─► line formatter ─► stderr
```

### `Record`

```tsootr fragment
// declared in std/log
struct Record {
    time: Time,
    level: Level,
    msg: Str,
    fields: Map<Str, Field>,    // call fields, then context fields; in insertion order
    span: Option<Str>,          // the name of the current span
    module: Str,                // "myapp/billing"
    location: Location,         // file and line of the logging call
}
```

| Signature | Description |
|---|---|
| `Record.new(level: Level, msg: Str, fields: Map<Str, Field> = [:]) -> Record` | for tests and for processors that create records: time 1970-01-01T00:00:00Z, no span, module `""` |

## `Logger`

`Logger` is the standard implementation of `Log`: a list of processors and a list of sinks, built step by step.

```tsootr no_run
fn main() -> () fails Error {
    using Log = Logger.new()
        .process(HostProcessor.new())
        .sink(FileSink.new("logs/app.log", format: JsonFormatter.new()), level: .Info)
        .sink(StderrSink.new(format: LineFormatter.new(color: .Auto)), level: .Warn,
              filter: fn(r) => r.module != "myapp/legacy") {
        try run_server();
    }
}
```

| Signature | Description |
|---|---|
| `Logger.new() -> Logger with Clock` | no processors and no sinks: logs nothing until a sink is added |
| `Logger.from_env() -> Logger with Clock, Env, Stdio` | the setup `main` gets when it installs nothing itself ([configuration](#configuration)) |
| `fn process(own self, own p: impl Processor) -> Logger` | adds a processor after the existing ones |
| `fn sink(own self, own s: impl Sink, level: Level = .Trace, filter: Option<fn(Record) -> Bool> = none) -> Logger` | adds a sink with its minimum level and an optional filter |
| `fn modules(own self, spec: Str) -> Logger` | levels per module, in the `TSOOTR_LOG` syntax: `"info,myapp/billing=debug"` |
| `fn dropped(self) -> Int` | how many records were lost because a sink failed |

A `Logger` built with `new()` ignores `TSOOTR_LOG` until `.modules(env.var("TSOOTR_LOG") ?? "info")` is called, so a program decides for itself whether the environment may change its log levels. Without `.modules(…)`, every module logs at every level, and only the sinks' levels apply.

**Capabilities.** A sink or a processor that needs a capability says so on its `impl` block, and keeps the implementation it was created with ([12](https://github.com/tsootr/book/blob/main/12-capabilities.md#capabilities-that-a-value-keeps)). `FileSink.new` therefore needs `Fs` and `Clock`, and a sink that posts to a web service needs `Net` where it is created, yet the functions that call `log.info` only declare `with Log`. The record's time comes from the `Clock` that `Logger.new` was called with. In tests, `MemFs` and `FakeClock` make log output exact and repeatable ([testing](#testing)).

**Tasks.** One `Logger` serves every task of the program. It calls each sink from one task at a time, so a sink never needs locking of its own, and a sink receives records in the order the calls happened. The write happens in the task that logs: a slow sink slows the code that logs.

### Errors in sinks

A logging call never fails or panics because of a sink. When `Sink.write` fails:

- the record is lost for that sink only; the other sinks still get it;
- `dropped()` goes up by one;
- the error is printed on stderr, at most once a minute per sink, with the number of records lost since the last message.

### Flushing

Some sinks hold records in memory before writing them, to write fewer, larger chunks. `log.flush()` asks every sink to write out what it holds. The runtime also flushes when the `Logger` is dropped, when `main` returns or fails, and before the process ends after a panic. It does not flush on `exit(code)`, which ends the process at once ([os](os.md#this-process)): call `log.flush()` first.

## Sinks

A sink receives records and writes them somewhere.

```tsootr fragment
// declared in std/log
trait Sink: Send {
    fn write(mut self, rec: Record) -> () fails LogError;
    fn flush(mut self) -> () fails LogError => ();      // default: nothing to flush
}
```

| Sink | Writes to |
|---|---|
| `FileSink` | a file, with optional rotation |
| `StderrSink` | the process's standard error |
| `WriterSink` | any `io.Write` ([io](io.md)): a socket, a buffer in memory… |
| `CaptureLog` | memory, for tests ([testing](#testing)) |

### `FileSink`

| Signature | Description |
|---|---|
| `FileSink.new(path: Path, format: impl Formatter = JsonFormatter.new(), sync_at: Level = .Error, rotate: Option<Rotation> = none, keep: Int = 7) -> FileSink with Fs, Clock` | appends to `path`; flushes to the disk after records at `sync_at` or above; `rotate` starts a new file and keeps the last `keep` ones |

- The file and its missing parent directories are created on the first record. The file is opened in append mode, and each record is written with a single write call, so the lines of several processes writing the same file never interleave.
- Records at level `sync_at` or above are also flushed to the disk before `write` returns, so the last error before a crash is not lost. Lower levels are written at once but left for the operating system to store.
- `rotate` starts a new file when the current one gets too old or too large. The full file is renamed with a suffix (`app.log` becomes `app.2026-03-01.log` for `.Daily`, `app.1.log`, `app.2.log`… for `.Size`), and only the `keep` most recent renamed files are kept.

```tsootr fragment
// declared in std/log
variant Rotation {
    Daily,                  // at midnight UTC, by the `Clock` of the sink
    Size(bytes: Int),       // before a write would make the file larger than `bytes`
}
```

| Signature | Description |
|---|---|
| `fn reopen(mut self) -> () fails LogError` | closes the file and opens `path` again; for when another program rotates the file (call it on the `Hangup` signal, [os](os.md#signals)) |

### `StderrSink` and `WriterSink`

| Signature | Description |
|---|---|
| `StderrSink.new(format: impl Formatter = LineFormatter.new(color: .Auto)) -> StderrSink with Stdio` | writes to the standard error of the `Stdio` it was created with |
| `WriterSink.new(own w: impl Write, format: impl Formatter = JsonFormatter.new()) -> WriterSink` | writes each formatted record to `w`; `flush` flushes `w` |

### `LogError`

```tsootr fragment
// declared in std/log
@derive(Error, Debug)
variant LogError {
    @{ msg: "{source}" }
    Fs(source: FsError),

    @{ msg: "{source}" }
    Io(source: IoError),

    @{ msg: "{source}" }
    Other(source: Error),
}
```

`try` converts `FsError` and `IoError` to the matching case and any other error to `Other`, so a custom sink can call `try` on whatever it uses.

## Formatters

A formatter turns a record into the bytes a sink writes.

```tsootr fragment
// declared in std/log
trait Formatter: Send {
    fn format(self, rec: Record) -> Bytes;
}
```

`format` has no `with` clause: formatting is pure, so it can't do I/O or read the clock, and it gives the same bytes for the same record every time. Each result ends with a newline.

### `LineFormatter`

Readable text, one record per line:

```
2026-03-01T09:30:00.123Z WARN  slow query ms=840 table=orders span=checkout
```

| Signature | Description |
|---|---|
| `LineFormatter.new(template: Str = r"{time} {level} {msg} {fields}", time_format: Str = "rfc3339", color: Color = .Never) -> LineFormatter` | one readable line per record; `color: .Auto` colours levels on a terminal |

- **Template.** The placeholders are `{time}`, `{level}` (upper case, padded to 5 characters), `{msg}`, `{fields}`, `{span}`, `{module}` and `{location}`. Any other text is copied as is. Write a template as a raw literal, `r"…"`, so that its braces aren't read as interpolation. `{span}` is empty outside a span; when the template doesn't contain `{span}`, the span appears as a `span=` field.
- **Fields** are written `key=value`, separated by spaces. A value containing a space, `=` or `"` is quoted: `user="Ada Lovelace"`. `Json` values are written as compact JSON; an `Error` is written as its message followed by `(caused by: …)` for each source.
- **One record, one line.** Newlines, tabs and other control characters in the message and the values are written as [visible escapes](../rules/README.md#built-in-types--how-values-are-shown) (`\n`, `\t`, `\u{1b}`). A user who types a newline into a form field therefore can't add a fake line to the log.
- **`time_format`** is `"rfc3339"` (UTC with milliseconds: `2026-03-01T09:30:00.000Z`), `"unix_ms"`, or a pattern of [time](time.md#format-patterns).
- **`color`** is `.Never`, `.Always`, or `.Auto` (colors only when the sink writes to a terminal). Colors mark the level only; the text is the same. While a progress bar of [term](term.md#progress-bars-and-spinners) is visible, lines written to stderr appear above it instead of breaking it.

### `JsonFormatter`

One JSON object per line, for log collectors:

```
{"time":"2026-03-01T09:30:00.123Z","level":"warn","msg":"slow query","ms":840,"table":"orders","span":"checkout"}
```

| Signature | Description |
|---|---|
| `JsonFormatter.new(time_key: Str = "time", level_key: Str = "level", msg_key: Str = "msg", fields_key: Option<Str> = none, extra: Bool = false) -> JsonFormatter` | one JSON object per line; the options are described below |

- The record's own entries come first: `time` (UTC with milliseconds), `level` (lower case), `msg`, then the fields in their order (fields added by processors come last), then `span` if any. The key names can be changed to match what a log collector expects.
- `fields_key: some("fields")` puts the fields in a nested object instead of at the top level: `{"time":…,"msg":…,"fields":{"ms":840}}`.
- A field whose name is one of the record's keys (for example a field called `msg`) is written as `field.msg`, so it never overwrites the record's own entries.
- `Json` fields are written as nested JSON. An `Error` field is written as `{"msg": …, "type": …, "source": [ … ]}`, with one entry per cause.
- `extra: true` also writes `module` and `location` (`"location":"src/db.tsr:42"`).

## Processors

A processor receives every record before the sinks do. It can add information that the code logging doesn't know (the host name, the version of the program), change fields (mask a card number), or drop records.

```tsootr fragment
// declared in std/log
trait Processor: Send {
    fn process(self, mut rec: Record) -> Keep;
}

@derive(Eq, Debug)
variant Keep { Keep, Drop }
```

Processors run in the order they were added, and a dropped record goes to no processor or sink after that. There are no built-in processors yet: the context fields of `with_fields` and the span name already cover the most common needs.

## Writing your own

Any type can be a processor, a formatter or a sink by implementing the trait. Three short examples.

A processor that adds the host name to every record. The host name is read once, when the processor is created ([os](os.md#environment-env-capability-env)):

```tsootr
# import std/log.{Field, Keep, Processor, Record};
struct HostProcessor { host: Str }

impl HostProcessor {
    fn new() -> HostProcessor with Env => HostProcessor { host: os.hostname() };
}

impl Processor for HostProcessor {
    fn process(self, mut rec: Record) -> Keep {
        rec.fields["host"] = Field.Str(self.host);
        .Keep
    }
}
```

A sink that posts errors to a chat room through a webhook URL. It uses `Net`, so its `impl` says `with Net` and creating a `ChatSink` needs `Net`. It is added with `level: .Error`, so it never sees lower levels:

```tsootr no_run
import std/net/http;

struct ChatSink { url: Str }

impl Sink for ChatSink with Net, Clock {
    fn write(mut self, rec: Record) -> () fails LogError {
        val res = try http.Client.default()
            .post(self.url)
            .json(["text": "{rec.level}: {rec.msg}"])
            .timeout(5s)
            .send();
        try res.error_for_status();
    }
}

val url = env.var("CHAT_WEBHOOK") ?? fail Error.msg("CHAT_WEBHOOK is not set");
using Log = Logger.from_env().sink(ChatSink { url }, level: .Error) {
    try run_server();
}
```

A formatter that writes `time,level,message` lines:

```tsootr
struct CsvFormatter;

impl Formatter for CsvFormatter {
    fn format(self, rec: Record) -> Bytes {
        val msg = rec.msg.replace("\"", "\"\"").replace("\n", " ");
        "{rec.time},{rec.level},\"{msg}\"\n".to_bytes()
    }
}

using Log = Logger.new().sink(FileSink.new("logs/audit.csv", format: CsvFormatter)) {
    log.warn("refund over limit");
}
print(try fs.read_to_str("logs/audit.csv"));
// Output: 2026-01-01T00:00:00Z,Warn,"refund over limit"
```

Under `MemFs` and the fake clock of doc examples, the file content is exact; in a real program the same code writes to disk.

## Configuration

The environment variables apply to `Logger.from_env()`, the setup that `main` uses when it doesn't install a `Log` itself.

| Setting | Values |
|---|---|
| level | `TSOOTR_LOG=info` (default), or per module: `TSOOTR_LOG=info,myapp/billing=debug` |
| format | readable lines when stderr is a terminal, JSON otherwise; `TSOOTR_LOG_FORMAT=json` or `pretty` forces it |
| export | `TSOOTR_OTLP_ENDPOINT=http://collector:4318` sends spans to an OpenTelemetry collector |

`Logger.from_env()` is `Logger.new().modules(…).sink(StderrSink.new(format: …))`: one sink on stderr, with a `LineFormatter` (colors on a terminal) or a `JsonFormatter`. To add a file, start from it: `Logger.from_env().sink(FileSink.new("logs/app.log"))`.

Other implementations of `Log`:

| Implementation | Use |
|---|---|
| `OtlpLog.new(own inner: impl Log, endpoint: Str) -> OtlpLog` | passes entries to `inner` and also exports spans to an OpenTelemetry collector |
| `NoLog` | discards everything |
| `CaptureLog` | records entries for tests |

## Testing

`CaptureLog` records every entry. It implements both `Log` and `Sink`.

```tsootr
# import std/log.{Field, Level};
test "failed payments are logged" {
    val logs = CaptureLog.new();
    using Log = logs, Payments = FailingPayments.new() {
        _ = Result.of(fn() => checkout(sample_cart()));
    }
    expect(logs.contains(Level.Error, "payment failed"));
    expect_eq(logs.records()[0].fields["order_id"], some(Field.Int(42)));
}
```

| Signature | Description |
|---|---|
| `CaptureLog.new() -> CaptureLog` | an empty capture |
| `fn records(self) -> List<Record>` | every record received, in order |
| `fn contains(self, level: Level, text: Str) -> Bool` | some record has this level and a message containing `text` |

Used as a sink, `CaptureLog` shows what the processors and filters of a real `Logger` let through:

```tsootr
test "health checks are not logged" {
    val seen = CaptureLog.new();
    using Clock = FakeClock.epoch() {
        using Log = app_logger().sink(seen.copy()) {
            try handle(get("/health"));
        }
    }
    expect_eq(seen.records().len(), 0);
}
```

A formatter is pure, so it is tested by calling it on a `Record`:

```tsootr
test "line formatter escapes newlines" {
    val rec = Record.new(.Warn, "bad input", ["name": "Ada\nERROR fake"]);
    val line = Str.from_utf8_lossy(LineFormatter.new(template: r"{level} {msg} {fields}").format(rec));
    expect_eq(line, "WARN  bad input name=\"Ada\\nERROR fake\"\n");
}
```

A `FileSink` under `MemFs` and `FakeClock` writes exact, repeatable files; [examples/log/pipeline.tsr](https://github.com/tsootr/examples/blob/main/log/pipeline.tsr) shows a full setup with its tests.

## See also

- [metrics](metrics.md) for counters and histograms.
- [testing](testing.md#fakes) for `CaptureLog`.
- [12](https://github.com/tsootr/book/blob/main/12-capabilities.md) for capabilities and `using`.
- [examples/log/pipeline.tsr](https://github.com/tsootr/examples/blob/main/log/pipeline.tsr) for a complete setup.

## Design rationale

- **Three stages with one job each.** Processors decide *what* a record contains, formatters decide *how it looks*, sinks decide *where it goes*. Each can be replaced without touching the others: the same JSON formatter serves a file and a socket, and the same file sink can write JSON or lines. This split comes from Monolog (PHP), whose handlers, formatters and processors match sinks, formatters and processors here.
- **"Sink" rather than "handler".** `std/net/http` already has `Handler` for request handlers, and a program that imports both modules would have two unrelated types with the same name.
- **Every sink gets every record.** Monolog lets a handler stop a record from reaching the handlers after it ("bubbling"), which makes the order of handlers part of the configuration and makes it hard to see where a record ends up. Here each sink states what it wants (a minimum level and a filter), and the order of sinks never matters.
- **Logging can't fail.** If `log.error` could fail, every function that logs would need `fails`, and a full disk would turn into errors in unrelated code. A lost log line is reported and counted, never thrown at the caller.
- **Formatters are pure.** A formatter that can't do I/O can be tested with one call, can't block, and gives the same output for the same record, which keeps file contents predictable. Anything that needs I/O (looking up a host name, an HTTP call) belongs in a processor or a sink, which do have capabilities.
- **Sinks keep the capabilities they were created with.** A file sink writes through the `Fs` capability, not straight to the operating system, so the same setup can be tested under `MemFs` and `FakeClock` without touching the disk.
