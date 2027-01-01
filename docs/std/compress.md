# Compression: `std/compress`

Compressing and decompressing data: HTTP bodies, log files, cached values, backups. Each format is a submodule with the same API, and works on whole `Bytes` values or on streams ([io](io.md)).

```tsootr
import std/compress/gzip;
import std/compress/zstd;
```

No capability is needed. For archives that hold several files (tar, zip), see [archive](archive.md), which uses these codecs.

```tsootr
import std/json;

// whole values
val report: List<Str> = (0..1000).map(fn(_) => "status ok").collect();
val packed = zstd.compress(json.encode_bytes(report));
val back = try zstd.decompress(packed);
println(packed.len() < back.len() / 10);

// streams: compress a file while copying it
fn gzip_file(src: Path, dst: Path) -> () fails FsError, IoError with Fs {
    mut input = try File.open(src);
    mut output = try File.create(dst);
    mut enc = gzip.Encoder.new(output.writer());
    try io.copy(&input.reader(), &enc);
    try enc.finish();
}
// Output: true
```

Guide: [14 — Building a web service](https://github.com/tsootr/book/blob/main/14-building-a-web-service.md); the HTTP middleware `compress()` uses this module.

## Formats

| Module | Compress | Decompress | Use it for |
|---|---|---|---|
| `std/compress/gzip` | yes | yes | files and HTTP bodies that anything must be able to read |
| `std/compress/zstd` | yes | yes | internal data: much faster than gzip at a similar or better size |
| `std/compress/brotli` | yes | yes | web assets (HTML, CSS, JavaScript) compressed once and served many times: the smallest result |
| `std/compress/deflate` | yes | yes | raw deflate and the zlib wrapper, required by some protocols and file formats |
| `std/compress/xz` | no | yes | reading `.xz` and `.tar.xz` files made elsewhere |
| `std/compress/bzip2` | no | yes | reading older `.bz2` files |

All codecs are written in Tsootr, so decompressing hostile input can produce an error but never memory corruption.

## The codec API

Every module that compresses has the same functions and types. They are shown for `gzip`.

| Signature | Description |
|---|---|
| `gzip.compress(b: Bytes, level: Level = .Default) -> Bytes` | the compressed form of `b` |
| `gzip.decompress(b: Bytes, max_size: Int = 100_000_000) -> Bytes fails CompressError` | fails with `TooLarge` rather than produce more than `max_size` bytes |
| `gzip.Encoder.new(own w: W, level: Level = .Default) -> Encoder<W>` | wraps any `Write`; compresses what is written to it |
| `fn finish(own self) -> W fails IoError` | on `Encoder`: writes the end of the stream and returns the inner writer. A dropped `Encoder` without `finish()` produces a truncated file, so the lint `unflushed-writer` reports it |
| `gzip.Decoder.new(own r: R) -> Decoder<R>` | wraps any `Read`; reading from it gives the decompressed data |

Decompress-only modules (`xz`, `bzip2`) have `decompress` and `Decoder`.

```tsootr fragment
// declared in each codec module
variant Level { Fastest, Default, Smallest, Exact(n: Int) }
```

`Exact` takes the format's own scale (1–9 for gzip, 1–22 for zstd, 0–11 for brotli); a value out of range is clamped.

## Detecting the format

| Signature | Description |
|---|---|
| `compress.detect(b: Bytes) -> Option<Codec>` | from the first bytes of the data; `Codec` is `Gzip`, `Zstd`, `Xz`, `Bzip2`, `Zlib` (brotli and raw deflate have no signature) |
| `compress.Decoder.auto(own r: R) -> Decoder<R> fails CompressError` | detects the format from the start of the stream |
| `compress.decompress_auto(b: Bytes, max_size: Int = 100_000_000) -> Bytes fails CompressError` | recognises the format from its first bytes and decompresses; `UnknownFormat` if none matches |

## Limits

A few kilobytes of compressed data can expand to gigabytes (a "decompression bomb"). The one-shot `decompress` functions stop at `max_size`. A `Decoder` has no limit of its own, because you control how much you read: combine it with `take(n)` ([io](io.md#read-and-write)) when the input is untrusted:

```tsootr fragment
// in an HTTP handler, with `req: Request`
val body = try gzip.Decoder.new(req.body_reader()).take(10_000_000).read_all();
```

## Where the standard library uses it

- `http.middleware.compress()` compresses responses with brotli, zstd or gzip, depending on what the client accepts ([http](http.md#middleware)).
- The HTTP client decompresses response bodies automatically.
- [archive](archive.md) reads and writes `.tar.gz`, `.tar.zst` and compressed zip entries.

## Errors

```tsootr fragment
// declared in std/compress
@derive(Error, Debug)
variant CompressError {
    @{ msg: "corrupt compressed data: {reason}" }
    Corrupt(reason: Str),

    @{ msg: "decompressed data exceeds {limit} bytes" }
    TooLarge(limit: Int),

    @{ msg: "unknown compression format" }
    UnknownFormat,
}
```

Streams report corrupt data while reading as `IoError.Other` with the same message.

## Testing

Compression is pure and deterministic: compress then decompress in a test and compare with `expect_eq`. `io.from_bytes` and `io.to_bytes` let `Encoder` and `Decoder` run entirely in memory ([io](io.md#functions)).

## See also

[archive](archive.md), [io](io.md), [encoding](encoding.md).

## Design rationale

- **One API for every codec.** Changing from gzip to zstd changes an import, not the code around it.
- **A size limit on every decompression.** A few kilobytes can expand to gigabytes; making `max_size` a parameter with a default means no code decompresses untrusted data without a limit.
- **Levels by intent.** `Fastest`, `Default` and `Smallest` say what is wanted, and mean the right thing for each codec; `Exact(n)` is there when a format's own number matters.
