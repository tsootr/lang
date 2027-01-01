# Files: `std/fs`

Reading and writing files and directories. Every operation needs the `Fs` capability, so tests run against an in-memory file system (`MemFs`) and never touch the disk by accident.

```tsootr
import std/fs;
import std/fs.{File, FsError, Path};
```

The lowercase module name `fs` gives free functions that call the current `Fs` implementation: `fs.read_to_str(p)` is the same as `Fs.read_to_str(p)` ([12](https://github.com/tsootr/book/blob/main/12-capabilities.md#standard-capabilities)).

```tsootr
fn load_templates(dir: Path) -> Map<Str, Str> fails FsError, Utf8Error with Fs {
    mut out: Map<Str, Str> = [:];
    for entry in try fs.read_dir(dir) {
        if entry.path.extension() == "html" {
            out[entry.path.stem()] = try fs.read_to_str(entry.path);
        }
    }
    out
}

try fs.create_dir_all("tpl");
try fs.write("tpl/home.html", "<h1>Hi</h1>");
try fs.write("tpl/notes.txt", "not a template");
println(try load_templates("tpl"));
// Output: [home: <h1>Hi</h1>]
```

Doc examples run against an empty `MemFs`, so the files above exist only for the example.

Guide: [12 — The standard capabilities](https://github.com/tsootr/book/blob/main/12-capabilities.md#standard-capabilities).

## Whole-file functions

For files that fit in memory, these are all you need.

| Signature | Description |
|---|---|
| `fs.read(p: Path) -> Bytes fails FsError with Fs` | the whole file as bytes |
| `fs.read_to_str(p: Path) -> Str fails FsError, Utf8Error with Fs` | the whole file as text; fails if it isn't valid UTF-8 |
| `fs.write(p: Path, data: Bytes) -> () fails FsError with Fs` | creates or replaces |
| `fs.write_str(p: Path, text: Str) -> () fails FsError with Fs` | creates or replaces, with the text `text` |
| `fs.write_atomic(p: Path, data: Bytes) -> () fails FsError with Fs` | writes to a temporary file, then renames: readers never see half a file |
| `fs.append(p: Path, data: Bytes) -> () fails FsError with Fs` | adds to the end of the file, creating it if needed |
| `fs.exists(p: Path) -> Bool with Fs` | whether something exists at `p`; false when it can't be checked (no permission) |
| `fs.metadata(p: Path) -> Metadata fails FsError with Fs` | size, kind, modification time |
| `fs.copy(from: Path, to: Path) -> () fails FsError with Fs` | copies a file, replacing `to` |
| `fs.rename(from: Path, to: Path) -> () fails FsError with Fs` | moves or renames, replacing the file `to`; atomic on the same file system |
| `fs.remove(p: Path) -> () fails FsError with Fs` | a file, a link or an empty directory |
| `fs.remove_all(p: Path) -> () fails FsError with Fs` | a file, or a directory and everything in it; a link is removed, not followed |
| `fs.create_dir(p: Path) -> () fails FsError with Fs` | one directory; fails if the parent is missing or `p` exists |
| `fs.create_dir_all(p: Path) -> () fails FsError with Fs` | with missing parents |
| `fs.set_executable(p: Path, on: Bool) -> () fails FsError with Fs` | allows that a file is started as a program, for everybody who may read it, or for nobody |
| `fs.read_dir(p: Path) -> List<DirEntry> fails FsError with Fs` | sorted by name |
| `fs.walk(p: Path) -> List<DirEntry> fails FsError with Fs` | everything below `p`; a directory comes before what is in it, and links aren't followed |
| `fs.glob(pattern: Str) -> List<Path> fails FsError with Fs` | the paths that fit `"migrations/*.sql"`, sorted ([below](#patterns-fsglob)) |
| `fs.temp_dir() -> TempDir fails FsError with Fs` | a new empty directory, deleted when the value is dropped ([below](#temporary-directories-tempdir)) |
| `fs.canonicalize(p: Path) -> Path fails FsError with Fs` | the absolute path without links, `.` and `..`; `p` must exist |
| `fs.create_link(target: Path, at: Path) -> () fails FsError with Fs` | a symbolic link at `at` that leads to `target`, which needn't exist. A relative `target` starts at the directory of `at` |
| `fs.read_link(p: Path) -> Path fails FsError with Fs` | where a link leads, as it was written; fails if `p` isn't a link |
| `fs.link_metadata(p: Path) -> Metadata fails FsError with Fs` | like `metadata`, but of a link itself |

A string literal can be given where a `Path` or `Bytes` is expected, as in the examples of this page. A `Str` in a variable is converted by a call: `fs.write(Path.new(name), text.to_bytes())`, or `fs.write_str(Path.new(name), text)`.

## `File`

For large files and streaming. A `File` is closed when it is dropped; it is not `Copy`.

| Signature | Description |
|---|---|
| `File.open(p: Path) -> File fails FsError with Fs` | read-only |
| `File.create(p: Path) -> File fails FsError with Fs` | write-only, creates or truncates |
| `OpenOptions.new().read().write().append().create().create_new().truncate().open(p) -> File fails FsError with Fs` | `create_new` fails with `AlreadyExists` if the file exists, and `truncate` removes what the file holds |
| `fn read_line(mut self) -> Option<Str> fails IoError, Utf8Error` | the next line without its line ending, or `none` at the end; the file isn't loaded as a whole |
| `fn reader(own self) -> Reader` / `fn writer(own self) -> Writer<File>` | the file as a buffered stream ([io](io.md)); `finish` of a `Writer` gives the file back |
| `fn sync(mut self) -> () fails FsError` | flushes to the disk |
| `fn metadata(self) -> Metadata fails FsError` | size, kind and times of the open file |
| `fn seek(mut self, to: SeekFrom) -> Int fails IoError` | moves to another place in the file; from the trait [`Seek`](io.md#seek). A file opened with `append` still writes at its end |
| `fn set_len(mut self, n: Int) -> () fails FsError` | cuts the file off after `n` bytes, or fills it up with zeros. The position stays |

A `File` also implements `Read` and `Write` ([io](io.md)), without a buffer for what is written. A file that is only written can't be created with `File.open`, and options that contradict each other, such as `read().truncate()`, make `open` fail with `FsError.Other`.

```tsootr
# try fs.write("access.log", "GET / 200 3ms\nGET /cart 500 9ms\nPOST /pay 500 12ms\n");
mut f = try File.open("access.log");
mut errors = 0;
while try f.read_line() is some(line) {
    if line.contains(" 500 ") { errors += 1; }
}
println("{errors} errors");
// Output: 2 errors
```

## `Path`

A file system path. Pure: building and splitting paths needs no capability.

| Signature | Description |
|---|---|
| `Path.new(s: Str) -> Path` | also `From<Str>`; repeated separators, and one at the end, are dropped: `a//b/` is `a/b` |
| `fn to_str(self) -> Str` | the path as text; `"{p}"` is the same |
| `p / "name"` | joins: `Path.new("data") / "users" / "1.json"`. The result is always below `p`, also when the name starts with a separator |
| `fn parent(self) -> Option<Path>` | the path without its last part; `none` for a root or an empty path |
| `fn file_name(self) -> Option<Str>` | `"report.csv"` |
| `fn stem(self) -> Str` / `fn extension(self) -> Option<Str>` | `"report"`, `some("csv")`; the extension follows the last `.`, and `.profile` has none |
| `fn with_extension(self, ext: Str) -> Path` | the same path with `ext` as extension: `report.csv` → `report.json` |
| `fn is_absolute(self) -> Bool` | whether the path starts at the root |
| `fn components(self) -> List<Str>` | the parts between separators: `[data, users, 1.json]` |
| `fn normalize(self) -> Path` | resolves `.` and `..` without touching the disk |
| `fn relative_to(self, base: Path) -> Option<Path>` | `Path.new("data/a/b.txt").relative_to("data")` is `some("a/b.txt")`; `none` if `self` is not under `base` |
| `fn starts_with(self, base: Path) -> Bool` | after normalising; use it to reject `../` escapes from user input |

```tsootr
val p = Path.new("data") / "users" / "1.json";
println(p.parent());
println("{p.stem()} {p.extension()}");
println(p.with_extension("bak"));
val upload = Path.new("uploads") / "../etc/passwd";
println(upload.normalize());
println(upload.starts_with("uploads"));             // rejected: it escapes
// Output:
// some(data/users)
// 1 some(json)
// data/users/1.bak
// etc/passwd
// false
```

The separator is `/` on every system.

**Links.** `normalize` and `starts_with` only look at the text. If somebody else can create links below a directory, compare the results of `fs.canonicalize` instead:

```tsootr
fn is_inside(p: Path, dir: Path) -> Bool fails FsError with Fs {
    (try fs.canonicalize(p)).starts_with(try fs.canonicalize(dir))
}

try fs.create_dir_all("shared");
try fs.write_str("secret.txt", "42");
try fs.create_link("../secret.txt", at: "shared/notes.txt");
println(Path.new("shared/notes.txt").starts_with("shared"));
println(try is_inside("shared/notes.txt", "shared"));
// Output:
// true
// false
```

## Patterns: `fs.glob`

| In a pattern | Fits |
|---|---|
| `*` | any text in one part of a path, also none |
| `?` | one character |
| `[abc]`, `[a-z]`, `[!a-z]` | one of these characters; one that isn't among them |
| `**`, as a whole part | any number of directories, also none |
| everything else | itself |

```tsootr
for p in ["src/main.tsr", "src/web/page.tsr", "src/web/.draft.tsr", "src/notes.md"] {
    try fs.create_dir_all(Path.new(p).parent() ?? "");
    try fs.write_str(Path.new(p), "");
}
println(try fs.glob("src/*.tsr"));
println(try fs.glob("src/**/*.tsr"));
// Output:
// [src/main.tsr]
// [src/main.tsr, src/web/page.tsr]
```

1. A name that starts with `.` fits only a part that starts with `.` too.
2. `**` doesn't follow links. At the end of a pattern it fits everything below.
3. No match is an empty list. A directory that is missing or can't be read has no matches either.
4. A `[` without its `]` is an error, `FsError.Other`. To use a name from outside in a pattern, don't: read the directory instead, and compare the names.

## Temporary directories: `TempDir`

| Signature | Description |
|---|---|
| `fn path(self) -> Path` | where it is |
| `fn keep(own self) -> Path` | gives the path, and doesn't delete the directory |
| `fn close(own self) -> () fails FsError with Fs` | deletes it now, and says whether that failed. Dropping it can't report that |

```tsootr
val path = {
    val dir = try fs.temp_dir();
    try fs.write_str(dir.path() / "part.txt", "half done");
    dir.path()
};
println(fs.exists(path));
// Output: false
```

The directory has a new name in the directory that the system has for this (`TMPDIR`, or `/tmp`), and only the user of this program can open it. It stays when the process ends without unwinding, as after `exit`.

## `Metadata` and `DirEntry`

```tsootr fragment
// declared in std/fs
struct Metadata {
    size: Int,
    kind: FileKind,
    modified: Time,
    created: Option<Time>,
    read_only: Bool,
    executable: Bool = false,       // whether it can be started as a program
}
variant FileKind { File, Dir, Symlink }
struct DirEntry { path: Path, kind: FileKind }
```

The size of a directory is 0. `created` is `none` where the system doesn't store it.

## Errors

```tsootr fragment
// declared in std/fs
@derive(Error, Debug)
variant FsError {
    @{ msg: "{path}: no such file or directory" }
    NotFound(path: Path),

    @{ msg: "{path}: permission denied" }
    PermissionDenied(path: Path),

    @{ msg: "{path}: already exists" }
    AlreadyExists(path: Path),

    @{ msg: "{path}: is a directory" }
    IsDir(path: Path),

    @{ msg: "{path}: directory not empty" }
    NotEmpty(path: Path),

    @{ msg: "{path}: {detail}" }
    Other(path: Path, detail: Str),
}
```

## The capability `Fs`

Another file system implements these methods. The trait builds the other functions of this page on them, and an implementation can replace those too.

| Signature | Description |
|---|---|
| `fn open(self, p: Path, how: OpenOptions) -> File fails FsError` | opens a file; `how.check(p)` fails for options that contradict each other |
| `fn metadata(self, p: Path) -> Metadata fails FsError` | of what `p` names, following a link |
| `fn read_dir(self, p: Path) -> List<DirEntry> fails FsError` | sorted by name |
| `fn rename(self, from: Path, to: Path) -> () fails FsError` | replaces the file `to` |
| `fn remove(self, p: Path) -> () fails FsError` | a file, a link or an empty directory |
| `fn create_dir(self, p: Path) -> () fails FsError` | one directory |
| `fn set_executable(self, p: Path, on: Bool) -> () fails FsError` | whether a file can be started as a program; without it, this always fails |
| `fn create_link(self, target: Path, at: Path) -> () fails FsError` | a symbolic link; without it, this always fails |
| `fn read_link(self, p: Path) -> Path fails FsError` | where a link leads; without it, this always fails |
| `fn link_metadata(self, p: Path) -> Metadata fails FsError` | of a link itself; without it, the same as `metadata` |
| `fn canonicalize(self, p: Path) -> Path fails FsError` | the path without links; without it, they are followed one by one, and a relative path stays relative |
| `fn create_temp_dir(self) -> Path fails FsError` | the new directory of `fs.temp_dir`; without it, a directory below `/tmp` |

The `File` that `open` returns is made with `File.over(h)`, where `h` implements `FileHandle`:

```tsootr fragment
// declared in std/fs
trait FileHandle: Send {
    fn read(self, max: Int) -> Bytes fails IoError;      // empty at the end
    fn write(self, data: Bytes) -> () fails IoError;     // all of `data`
    fn sync(self) -> () fails FsError;
    fn metadata(self) -> Metadata fails FsError;
    fn seek(self, to: SeekFrom) -> Int fails IoError;
    fn set_len(self, n: Int) -> () fails FsError;
}
```

`SystemFs` is the file system of the computer, which `main` starts with. Only `main` and `@integration` tests can name it ([capabilities](../reference/L0067.md)).

## Testing

`MemFs` implements `Fs` in memory:

```tsootr
import std/testing.{MemFs};

test "templates are loaded by name" {
    val disk = MemFs.with_files(["tpl/home.html": "<h1>Hi</h1>", "tpl/notes.txt": "skip"]);
    using Fs = disk {
        expect_eq(try load_templates("tpl").keys().collect(), ["home"]);
    }
}
```

It has links too, but no current directory: `fs.canonicalize` leaves a relative path relative. Its times are exact: each change happens one second after the one before, starting at 1970-01-01T00:00:01Z.

## See also

- [io](io.md) for the `Reader` and `Writer` streams of a `File`.
- [testing](testing.md#fakes) for `MemFs`.
- [archive](archive.md) and [compress](compress.md) for zip, tar and gzip files.
- [12](https://github.com/tsootr/book/blob/main/12-capabilities.md) for capabilities.

## Design rationale

- **The file system is a capability.** A function that touches files says so with `with Fs`, and a test swaps in `MemFs` with `using`, so no test writes to the real disk by accident and none depends on what is there.
- **Whole-file functions first.** Most files a service reads (configuration, templates, migrations) fit in memory, and one call that reads the whole file can't leave it half-read or open. `File` is there for large files and streams.
- **Lines are read with a loop, not an iterator.** Reading a line can fail, and `for` has no place for that failure. `while try f.read_line() is some(line)` shows where it leaves the function.
- **`write_atomic`.** Replacing a file in place lets a reader, or a crash, see half of it. Writing to a temporary file and renaming it is the safe pattern, so it has its own function.
- **Paths are checked, not trusted.** `normalize` and `starts_with` work on the text alone, so a path from user input can be checked before it reaches the disk.
