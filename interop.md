# Calling C: `std/interop`

Types for packages that call C functions: text that ends with a zero byte, and objects that only C can look into.

```tsootr
import std/interop.{CStr, Handle, ZeroInside};
```

A function of a C library is declared with `@extern`. This one gives the value of an environment variable:

```tsootr fragment
@extern(c, "getenv")
fn getenv(name: CStr) -> Option<CStr> with Env;

/// The directory for temporary files.
pub fn temp_dir() -> Str with Env {
    val name = CStr.new("TMPDIR") catch { _ => return "/tmp" };
    guard getenv(name) is some(dir) else { return "/tmp"; }
    dir.to_str() catch { _ => "/tmp" }
}
```

Guide: [18 — Writing libraries](https://github.com/tsootr/book/blob/main/18-writing-libraries.md#when-c-is-still-needed). The exact rules are in [calling C](https://github.com/tsootr/lang/blob/main/docs/reference/calling-c.md).

## Which type to use

| C has | Use |
|---|---|
| `const char *` that ends with a zero byte | `CStr` |
| an address and a length | `Str` or `Bytes` |
| an address and a length that C fills | `mut BytesBuilder` ([str](str.md#bytes-and-bytesbuilder)) |
| a pointer to an object, which other functions take | `Handle<T>` |

## `CStr`

Text for C: bytes without a zero among them, followed by a zero byte. Its content is often UTF-8, but C doesn't promise that.

| Signature | Description |
|---|---|
| `CStr.new(text: Str) -> CStr fails ZeroInside` | a copy of the text with a zero byte after it. Fails if the text contains `"\0"`, because C would see only the part before it |
| `CStr.from_bytes(b: Bytes) -> CStr fails ZeroInside` | the same for bytes in any encoding |
| `fn to_str(self) -> Str fails Utf8Error` | the text. Fails if it isn't UTF-8 |
| `fn to_bytes(self) -> Bytes` | the bytes, without the zero at the end |
| `fn len(self) -> Int`, `fn is_empty(self) -> Bool` | the number of bytes, without the zero at the end; whether there are none |

`CStr` implements `Eq`, `Copy` and `Debug`. A copy shares the bytes.

```tsootr
val name = try CStr.new("café");
println(name.len());
println(try name.to_str());

val cut = CStr.new("a\0b") catch e {
    println(e);
    return;
};
println(cut.len());
// Output:
// 5
// café
// the text has a zero byte at 1
```

## `Handle`

`Handle<T>` is the address of an object that C made. Tsootr code can keep it and give it back to C, and nothing else. `T` is a struct without fields that names the kind of object, so that two kinds can't be mixed up.

A handle does nothing when it is destroyed. A package puts it in a struct of its own, whose `drop` calls the C function that releases the object:

```tsootr fragment
/// The object that zlib calls `gzFile`.
struct GzFile {}

@extern(c, "gzopen") @blocking
fn gzopen(path: CStr, mode: CStr) -> Option<Handle<GzFile>> with Fs;

@extern(c, "gzclose") @blocking
fn gzclose(file: Handle<GzFile>) -> Int32;

/// A compressed file.
pub struct Reader { file: Handle<GzFile> }

impl Drop for Reader {
    fn drop(mut self) -> () { _ = gzclose(self.file); }
}
```

The complete package is the example [gzip](https://github.com/tsootr/examples/tree/main/projects/gzip).

A handle can't be copied, so exactly one struct has it, and the object is released once. The struct can be moved to another task.

## Errors

| Type | Meaning |
|---|---|
| `ZeroInside { at: Int }` | the text has a zero byte at this position |

## Testing

The interpreter can't call C, so `tsootr test` compiles the tests of code that does ([calling C](https://github.com/tsootr/lang/blob/main/docs/rules/25-calling-c.md#running-and-testing)).

## See also

[str](str.md) for `Bytes` and `BytesBuilder` · [calling C](https://github.com/tsootr/lang/blob/main/docs/reference/calling-c.md) for the rules · [compress](compress.md) for compression without C.

## Design rationale

- **A type for text with a zero at the end.** `Str` keeps its length, may contain zeros and doesn't end with one. If it became an address without a length, C would read past its end. `CStr` makes the copy visible, and the one thing that can go wrong is an error at the place where it is made.
- **`Handle` has no methods.** Reading what is behind the address, or comparing and changing it, is work for C functions. So the only code that can use a wrong address is in declarations with `@extern`.
