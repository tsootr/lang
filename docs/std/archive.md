# Archives: `std/archive`

Creating, listing and extracting archives that hold several files: tar (plain or compressed: `.tar.gz`, `.tar.zst`, `.tar.xz`) and zip. Typical uses are data exports, backups, and processing uploaded bundles.

```tsootr
import std/archive;
import std/archive.{Format, Entry, ExtractOptions};
```

Functions that take a `Path` need `Fs`. The streaming functions work on any `Reader` or `Writer` (an upload, an HTTP response, memory) and need no capability. Compression itself comes from [compress](compress.md).

```tsootr
// Back up a directory (the examples run on an in-memory file system).
try fs.create_dir_all("data/reports");
try fs.write("data/reports/march.csv", "sku,qty\nA1,2\n");
try fs.write("data/notes.txt", "keep");
try archive.create(Path.new("backups/2026-03-01.tar.zst"), from: Path.new("data"));

// Extract it elsewhere: unsafe entries are refused, sizes are limited.
val report = try archive.extract("backups/2026-03-01.tar.zst", into: Path.new("restore"));
println("{report.files} files, {report.bytes} bytes");
println(try fs.read_to_str("restore/notes.txt"));
// Output:
// 2 files, 17 bytes
// keep
```

Guide: [14 — Building a web service](https://github.com/tsootr/book/blob/main/14-building-a-web-service.md) for uploads and streamed downloads.

Extracting archives from other people is a common source of security holes: entries named `../../etc/cron.d/x` that land outside the target directory, symbolic links that point elsewhere, or small files that expand to fill the disk. **Extraction is safe by default** ([below](#safe-extraction)): none of these can happen unless you change the options.

## Formats

| `Format` | Read | Write | Extensions |
|---|---|---|---|
| `Tar` | yes | yes | `.tar` |
| `TarGz` | yes | yes | `.tar.gz`, `.tgz` |
| `TarZst` | yes | yes | `.tar.zst` |
| `TarXz` | yes | no | `.tar.xz` |
| `TarBz2` | yes | no | `.tar.bz2` |
| `Zip` | yes | yes | `.zip`; entries stored or deflate-compressed when writing; zstd entries can be read |

When reading, the format is detected from the content, never from the file name. When writing, it comes from the `format` argument, or from the file name's extension.

Not supported: encrypted zip files, multi-volume archives, and other formats such as 7z and RAR. They fail with `Unsupported`.

## Whole directories

| Signature | Description |
|---|---|
| `archive.extract(src: Path, into: Path, options: ExtractOptions = ExtractOptions {}) -> ExtractReport fails ArchiveError with Fs` | creates `into` if needed |
| `archive.extract_reader(own r: R, into: Path, options: ExtractOptions = ExtractOptions {}) -> ExtractReport fails ArchiveError with Fs` | from a stream, such as an upload; zip is buffered in memory up to `max_total_size`, because its index is at the end |
| `archive.create(dst: Path, from: Path, format: Option<Format> = none, include: fn(Path) -> Bool = fn(_) => true) -> () fails ArchiveError with Fs` | every file under `from`, with paths relative to it; `include` filters them |

`ExtractReport` has `files: Int`, `bytes: Int` and `skipped: List<Skipped>`, where `Skipped` has `path: Str` and `reason: Str` ("symbolic link", "device file", …).

## Safe extraction

| `ExtractOptions` field | Default | Meaning |
|---|---|---|
| `max_total_size` | `1_000_000_000` | total bytes written |
| `max_entry_size` | `max_total_size` | bytes for one file |
| `max_entries` | `10_000` | number of entries |
| `max_ratio` | `100` | how much an entry may expand compared to its compressed size |
| `symlinks` | `.Skip` | `.WithinRoot` creates links whose target stays inside `into`; others are skipped |
| `overwrite` | `false` | an existing file fails with `Exists` |
| `keep_permissions` | `true` | file modes are kept, except setuid, setgid and sticky bits, which are always removed |

Always, whatever the options:
- an entry whose path is absolute, contains `..`, or starts with a drive letter fails the whole extraction with `UnsafePath`, before anything else is written;
- device files and named pipes are skipped;
- the extraction never follows a symbolic link, including one created earlier in the same archive.

If extraction fails part-way, files already written stay in place; extract into a fresh directory and remove it on failure when that matters.

## Reading entry by entry

| Signature | Description |
|---|---|
| `archive.reader(own r: R) -> ArchiveReader fails ArchiveError` | for tar formats, read in one pass without loading the archive |
| `for entry in reader { … }` | `ArchiveReader` is iterable over `Entry`; reading fails with `ArchiveError` |
| `archive.open(p: Path) -> ZipArchive fails ArchiveError with Fs` / `archive.open_bytes(b: Bytes) -> ZipArchive fails ArchiveError` | zip, with random access |
| `fn list(self) -> List<EntryInfo>` | on `ZipArchive`: every entry, without reading the data |
| `fn read(self, path: Str, max_size: Int = 100_000_000) -> Bytes fails ArchiveError` | on `ZipArchive`: one entry |

```tsootr fragment
// declared in std/archive
struct Entry {
    path: Str,                   // as written in the archive; not checked
    kind: EntryKind,             // .File, .Dir, .Symlink(target: Str), .Other
    size: Int,
    modified: Time,
    mode: Int,
}
```

`fn reader(mut self) -> Reader` on `Entry` reads its content. `EntryInfo` has the same fields without the reader. Paths from `Entry` are not checked: if you write entries to disk yourself, use `archive.safe_path(into, entry.path) -> Option<Path>`, which applies the rules above.

## Writing

| Signature | Description |
|---|---|
| `archive.writer(own w: W, format: Format) -> ArchiveWriter<W>` | writes to any `Write`: a file, an HTTP response, memory |
| `fn add_file(mut self, path: Str, data: Bytes, modified: Option<Time> = none) -> () fails ArchiveError` | adds a file from memory; `modified` defaults to the Unix epoch, so archives are reproducible |
| `fn add_reader(mut self, path: Str, own r: R, size: Int) -> () fails ArchiveError` | streams the content; tar needs the size up front |
| `fn add_dir(mut self, path: Str) -> () fails ArchiveError` | adds an empty directory entry |
| `fn finish(own self) -> W fails ArchiveError` | writes the end of the archive (the index, for zip); the lint `unflushed-writer` reports a missing `finish()` |
| `archive.raw_tar_writer(own w: W) -> RawTarWriter<W>` | accepts any entry name and type, to build hostile archives in tests; the lint `raw-archive` reports it outside tests |

Paths must be relative and use `/`. Adding a path with `..` or a leading `/` fails with `UnsafePath`, so archives produced by Tsootr are always safe to extract.

```tsootr fragment
// an HTTP handler; `Files`, `ApiError` and `current_user` belong to the application
fn export(req: Request) -> Response fails ApiError with Files {
    val user = try current_user(req);
    Response.stream_with(content_type: "application/zip", fn(mut out) {
        mut zip = archive.writer(out, .Zip);
        for doc in Files.list(user.id) {
            try zip.add_reader("documents/{doc.name}", try Files.open(doc.id), doc.size);
        }
        try zip.finish();
    })
}
```

## Errors

```tsootr fragment
// declared in std/archive
@derive(Error, Debug)
variant ArchiveError {
    @{ msg: "not a recognised archive format" }
    UnknownFormat,

    @{ msg: "corrupt archive: {reason}" }
    Corrupt(reason: Str),

    @{ msg: "unsafe path in archive: {path:?}" }
    UnsafePath(path: Str),

    @{ msg: "archive exceeds the {limit} limit" }
    LimitExceeded(limit: Str),

    @{ msg: "{path} already exists" }
    Exists(path: Path),

    @{ msg: "not supported: {feature}" }
    Unsupported(feature: Str),

    @{ msg: "{cause}", source: cause }
    Fs(cause: FsError),

    @{ msg: "{cause}", source: cause }
    Io(cause: IoError),

    @{ msg: "{cause}", source: cause }
    Compress(cause: CompressError),
}
```

## Testing

- Build archives in memory with `archive.writer(io.to_bytes(), .Zip)`, so tests need no fixture files.
- Under `using Fs = MemFs.new()`, `archive.extract` writes to the in-memory file system, and `fs.files()` shows the result ([testing](testing.md#fakes)).
- Test that a hostile archive is refused by writing a tar with the low-level `archive.raw_tar_writer`, which allows any entry name, unlike `ArchiveWriter`.

```tsootr
import std/io;
import std/testing.{MemFs};

test "entries that climb out of the target are refused" {
    using Fs = MemFs.new() {
        mut w = archive.raw_tar_writer(io.to_bytes());
        try w.add_file("../../etc/cron.d/x", b"evil");
        val tar = (try w.finish()).finish();
        expect_err(archive.extract_reader(io.from_bytes(tar), into: Path.new("imports/1")), .UnsafePath(..));
        expect(!fs.exists("etc/cron.d/x"));
    }
}
```

## See also

- [compress](compress.md) for the codecs.
- [fs](fs.md) and [io](io.md) for files and streams.
- [http](http.md) for uploads and `Response.stream_with`.

## Design rationale

- **Safe extraction by default.** Paths that climb out of the target, links that point elsewhere and small files that expand without limit are the usual ways archives attack a server. The default options refuse all three, and the path check can't be turned off.
- **Fail before writing.** An unsafe path anywhere in the archive stops the extraction before the first file is written, where the format allows it, so a hostile archive leaves nothing behind.
- **Streaming writers.** Exports are written straight to the response, so a large download needs no temporary file and no memory for the whole archive.
- **Reproducible archives.** Entries added from memory get a fixed time unless one is given, so building the same archive twice gives the same bytes.
