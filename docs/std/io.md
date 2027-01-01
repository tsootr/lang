# Streams: `std/io`

Reading and writing data in pieces instead of all at once: files, sockets, HTTP bodies and standard input/output all use the same two traits, `Read` and `Write`.

```tsootr
import std/io;
import std/io.{Read, Write, Reader, Writer};
```

Reading and writing suspend the task while waiting for data, without blocking the thread ([13](https://github.com/tsootr/book/blob/main/13-concurrency.md)). There is no separate asynchronous API.

```tsootr
# import std/fs.{File, FsError};
import std/compress/gzip;

fn gzip_file(src: Path, dst: Path) -> () fails FsError, IoError with Fs {
    mut input = try File.open(src);
    mut output = try File.create(dst);
    mut enc = gzip.Encoder.new(output.writer());
    mut from = input.reader();
    try io.copy(&from, &enc);
    try enc.finish();
}

try fs.write_str("app.log", "started\n".repeat(1000));
try gzip_file("app.log", "app.log.gz");
val packed = try fs.read("app.log.gz");
val unpacked = try gzip.decompress(packed);
println("{packed.len() < 8000} {unpacked.len()}");
// Output: true 8000
```

Guide: [12 — The standard capabilities](https://github.com/tsootr/book/blob/main/12-capabilities.md#standard-capabilities).

## `Read` and `Write`

| Trait | Required method | Description |
|---|---|---|
| `Read` | `fn read(mut self, mut buf: BytesBuilder, max: Int) -> Int fails IoError` | appends up to `max` bytes to `buf`, returns how many; `0` means the end |
| `Write` | `fn write(mut self, data: Bytes) -> () fails IoError` | writes all of `data` |
| | `fn flush(mut self) -> () fails IoError` | sends buffered data on; nothing is lost if it isn't called, but errors are only reported here |

Provided methods on every `Read`:

| Signature | Description |
|---|---|
| `fn read_all(mut self) -> Bytes fails IoError` | to the end |
| `fn read_to_str(mut self) -> Str fails IoError, Utf8Error` | to the end, as text |
| `fn read_exact(mut self, n: Int) -> Bytes fails IoError` | fails with `UnexpectedEof` if fewer bytes remain |
| `fn take(own self, n: Int) -> Limited<Self>` | at most `n` more bytes; protects against huge inputs |

Provided on every `Write`: `fn write_str(mut self, s: Str) -> () fails IoError`, and `writeln`.

```tsootr
mut r = io.from_bytes(b"HEAD:rest of the data");
println(try Str.from_utf8(try r.read_exact(5)));
mut limited = r.take(7);                  // reads stop after 7 more bytes
println(try limited.read_to_str());
// Output:
// HEAD:
// rest of
```

## Buffered `Reader` and `Writer`

A buffered stream reads or writes in large blocks, which is much faster for many small operations. `File.reader()`, sockets and request bodies return them already buffered.

| Signature | Description |
|---|---|
| `Reader.new(own r: R) -> Reader` | wraps any `Read` |
| `fn read_line(mut self) -> Option<Str> fails IoError, Utf8Error` | without the line ending; `none` at the end |
| `fn read_until(mut self, byte: Byte) -> Option<Bytes> fails IoError` | up to and including `byte`; `none` at the end |
| `Writer.new(own w: W) -> Writer<W>` | wraps any `Write` |
| `fn finish(own self) -> W fails IoError` | flushes and returns the inner stream |

Reading a line can fail, so a loop over the lines of a stream is a `while` that calls `read_line`:

```tsootr
mut input = Reader.new(io.from_bytes(b"name=ada\nrole=admin\n"));
while try input.read_line() is some(line) {
    println(line.split_once("=") ?? (line, ""));
}
mut out = Writer.new(io.to_bytes());
try out.write_str("a,b\n");
println((try out.finish()).finish().len());
// Output:
// (name, ada)
// (role, admin)
// 4
```

A `Writer` that is dropped without `finish()` flushes but can't report an error; the lint `unflushed-writer` reminds you to call `finish()`.

## `Seek`

Some streams also have a position, from which they read and at which they write: files do, sockets and standard input don't.

| Signature | Description |
|---|---|
| `fn seek(mut self, to: SeekFrom) -> Int fails IoError` | moves the position, and returns the new one, counted in bytes from the start |
| `fn position(mut self) -> Int fails IoError` | where it is now; the same as `seek(.Current(0))` |

`SeekFrom` has the cases `.Start(n: Int)`, `.Current(n: Int)` and `.End(n: Int)`: `n` bytes after the start, the position or the end. `n` can be negative for the last two.

```tsootr
import std/io.{Read, Seek};
# import std/fs.{File};

/// The last `n` bytes of a file.
fn tail(p: Path, n: Int) -> Bytes fails FsError, IoError with Fs {
    mut f = try File.open(p);
    discard(try f.seek(.End(-n)));
    try f.read_all()
}

# try fs.write_str("app.log", "first\nlast");
println(try Str.from_utf8(try tail("app.log", 4)));
// Output: last
```

1. A position before the start is an error, and the old one stays. One after the end is allowed: nothing can be read there, and what is written there leaves a gap of zeros.
2. A `Reader` and a `Writer` have no `seek`, because their buffer would hold bytes of another place. Seek before `reader()` or `writer()`.

## Functions

| Signature | Description |
|---|---|
| `io.copy(mut from: R, mut to: W) -> Int fails IoError` | streams everything, returns the number of bytes |
| `io.stdin() -> Reader with Stdio` | the program's standard input, buffered. Keep the `Reader` instead of calling `io.stdin()` again: it may already have read more than you asked for |
| `io.stdout() -> Writer<Stdout> with Stdio` / `io.stderr() -> Writer<Stderr> with Stdio` | the program's standard output and error streams, buffered |
| `io.empty() -> Reader`, `io.sink() -> Writer<Sink>` | read nothing / discard everything |
| `io.from_bytes(b: Bytes) -> Reader` | read from memory, handy in tests |
| `io.to_bytes() -> BytesWriter` | write to memory; `finish()` returns the `Bytes` |

## The `Stdio` capability

`println` and the functions above call the current `Stdio`, whose methods read and write directly, without a buffer:

| Signature | Description |
|---|---|
| `fn read(self, max: Int) -> Bytes fails IoError` | up to `max` bytes of standard input; empty at the end |
| `fn write(self, data: Bytes) -> () fails IoError` | writes to standard output |
| `fn write_err(self, data: Bytes) -> () fails IoError` | writes to standard error |
| `fn is_terminal(self, s: Stream) -> Bool` | whether a stream is a terminal; `false` by default |
| `fn terminal_size(self) -> Option<TermSize>` | the size of the terminal; `none` by default |
| `fn colors(self, s: Stream) -> ColorSupport` | the colours that a stream shows; `.None` by default |

The types of the last three are declared in [term](term.md#terminal-detection), whose functions call them.

`print`, `println` and `eprintln` can't fail: they ignore the errors of `write`, for example when the program that reads the output has ended. Use `io.stdout()` when a lost line matters.

A type that implements `Stdio` can stand in for the real streams:

```tsootr
import std/io.{IoError, SystemStdio};

struct Shout { to: SystemStdio }

impl Stdio for Shout {
    fn read(self, max: Int) -> Bytes fails IoError => try self.to.read(max);
    fn write(self, data: Bytes) -> () fails IoError {
        try self.to.write(Str.from_utf8_lossy(data).to_upper().to_bytes());
    }
    fn write_err(self, data: Bytes) -> () fails IoError { try self.to.write_err(data); }
}

using Stdio = Shout { to: SystemStdio } {
    println("quiet");
}
// Output: QUIET
```

`SystemStdio` is the implementation that `main` starts with. Only `main` and `@integration` tests can name it ([capabilities](../reference/L0067.md)).

## Terminals

The streams of this page carry bytes and don't change what they carry. For colours, tables, progress bars and questions asked interactively, use [term](term.md); for full-screen interfaces, [tui](tui.md); for parsing the command line, [cli](cli.md).

## Compression

Compression codecs (gzip, zstd, brotli, …) wrap any `Write` or `Read`; they are in [compress](compress.md). Archives of several files are in [archive](archive.md).

## Errors

```tsootr fragment
// declared in std/io
@derive(Error, Eq, Debug, Copy)
variant IoError {
    @{ msg: "unexpected end of input" }
    UnexpectedEof,

    @{ msg: "connection reset" }
    ConnectionReset,

    @{ msg: "broken pipe" }
    BrokenPipe,

    @{ msg: "{detail}" }
    Other(detail: Str),
}
```

Streams over files and sockets report `IoError` for read and write failures; opening them reports `FsError` or `NetError`.

## Testing

`io.from_bytes` and `io.to_bytes` stand in for files and sockets: a function that takes any `Read` or `Write` is tested without a file system or network. Standard input and output are captured by `CaptureStdio` ([testing](testing.md#fakes)).

## See also

- [fs](fs.md) for files, [net](net.md) for sockets, [http](http.md) for request bodies.
- [compress](compress.md) and [archive](archive.md) for codecs that wrap streams.
- [term](term.md) for terminals.

## Design rationale

- **Two small traits.** Every source and destination of bytes implements `Read` or `Write`, so a codec or a parser written once works on files, sockets and memory alike.
- **No separate asynchronous API.** Reading suspends the task, not the thread ([13](https://github.com/tsootr/book/blob/main/13-concurrency.md)), so the same code serves one request or ten thousand and there are not two versions of every function.
- **`finish()` reports errors.** A buffered writer that flushes when dropped can't report that the last write failed. `finish` makes the final flush a call that can fail, and a lint points at writers that skip it.
- **`take(n)` on untrusted input.** Limiting the size of what is read is one call, so reading an upload or a request body without a limit stands out.
