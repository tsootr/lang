# `Str`, `StrBuilder`, `Char`, `Bytes`

Text and binary data. All four types are in the prelude: no `import` needed.

- `Str` is a UTF-8 string. It is a value that is copied implicitly, like a number. A copy is cheap, because the text buffer is shared until one copy is modified (*copy-on-write*). Short strings are stored inline without a heap allocation.
- `Char` is one Unicode scalar value (a "character" as Unicode defines it), written `'a'`.
- `StrBuilder` builds a long string piece by piece without re-copying.
- `Bytes` is the binary counterpart of `Str`: an immutable, shareable buffer of bytes. `BytesBuilder` builds one.

```tsootr
val raw = "  Ada Lovelace <ADA@example.com>  ";
val clean = raw.trim();
val (name, rest) = clean.split_once(" <") ?? (clean, "");
val email = rest.strip_suffix(">")?.to_lower() ?? "";
println("{name} / {email}");
// Output: Ada Lovelace / ada@example.com
```

Guide: [07 — Strings and collections](https://github.com/tsootr/book/blob/main/07-strings-and-collections.md#str).

## `Str`

**Lengths and positions are in bytes.** `s.len()` counts bytes, and every offset (`find`, `slice`) is a byte offset. To count what a reader sees as characters, use `s.chars().count()` or, for user-visible text with accents and emoji, `s.graphemes().count()` ([unicode](unicode.md)). Strings can't be indexed with `s[i]`: a byte index into UTF-8 text is almost always a bug.

A slice (`s.slice(a..b)`) is an owned `Str` that shares the buffer of `s`: no copy, and it can be stored anywhere.

### Creating and converting

| Signature | Description |
|---|---|
| `Str.new() -> Str` | the empty string (same as `""`) |
| `Str.from_utf8(b: Bytes) -> Str fails Utf8Error` | checks that the bytes are valid UTF-8 |
| `Str.from_utf8_lossy(b: Bytes) -> Str` | replaces invalid sequences with `�` |
| `Str.from_chars(cs: List<Char>) -> Str` | the string made of these characters |
| `fn to_bytes(self) -> Bytes` | the UTF-8 bytes, shared without copying |
| `fn parse<T: Parse>(self) -> T fails T.Error` | `"42".parse<Int>()`, `"1.5".parse<Float>()`, `"true".parse<Bool>()` |
| `fn to_str(self) -> Str` | a copy (every `Show` type has `to_str`) |

### Size and inspection

| Signature | Description |
|---|---|
| `fn len(self) -> Int` | length in bytes |
| `fn is_empty(self) -> Bool` | whether the length is 0 |
| `fn is_blank(self) -> Bool` | empty or only whitespace |
| `fn contains(self, part: Str) -> Bool` | whether `part` occurs in `self`; used by `part in s`. From `Contains<Str>` |
| `fn contains(self, c: Char) -> Bool` | whether `c` occurs in `self`; used by `c in s`. From `Contains<Char>` |
| `fn starts_with(self, prefix: Str) -> Bool` | whether `self` begins with `prefix` |
| `fn ends_with(self, suffix: Str) -> Bool` | whether `self` ends with `suffix` |
| `fn count(self, part: Str) -> Int` | non-overlapping occurrences |
| `fn find(self, part: Str) -> Option<Int>` | byte offset of the first occurrence |
| `fn rfind(self, part: Str) -> Option<Int>` | byte offset of the last occurrence |
| `fn eq_ignore_case(self, other: Str) -> Bool` | Unicode case-insensitive comparison |

```tsootr
val s = "naïve café";
println(s.len());                         // bytes: `ï` and `é` take 2 each
println(s.chars().count());
println(s.find("café"));                  // a byte offset
println("a-b-a-b".count("a-b"));
println("STRASSE".eq_ignore_case("strasse"));
// Output:
// 12
// 10
// some(7)
// 2
// true
```

### Slicing and splitting

| Signature | Description |
|---|---|
| `fn slice(self, r: Range<Int>) -> Str` | substring by byte range; panics if out of bounds or not on a character boundary |
| `fn get(self, r: Range<Int>) -> Option<Str>` | same, `none` instead of a panic |
| `fn take(self, n: Int) -> Str` | the first `n` characters (not bytes), or all of them |
| `fn skip(self, n: Int) -> Str` | everything after the first `n` characters |
| `fn strip_prefix(self, prefix: Str) -> Option<Str>` | the rest, if `self` starts with `prefix` |
| `fn strip_suffix(self, suffix: Str) -> Option<Str>` | the rest, if `self` ends with `suffix` |
| `fn split(self, sep: Str) -> List<Str>` | `"a,b,,c".split(",")` is `["a", "b", "", "c"]` |
| `fn splitn(self, sep: Str, n: Int) -> List<Str>` | at most `n` parts |
| `fn split_once(self, sep: Str) -> Option<(Str, Str)>` | around the first `sep` |
| `fn rsplit_once(self, sep: Str) -> Option<(Str, Str)>` | around the last `sep` |
| `fn split_whitespace(self) -> List<Str>` | splits on runs of whitespace, no empty parts |
| `fn lines(self) -> List<Str>` | splits on `\n` and `\r\n` |

```tsootr
val path = "/srv/app/config.toml";
println(path.rsplit_once("/"));
println("k=v=w".splitn("=", 2));
println("héllo".take(2));                 // characters, not bytes
println("v1.2".strip_prefix("v") ?? "?");
println("a  b \t c".split_whitespace());
// Output:
// some((/srv/app, config.toml))
// [k, v=w]
// hé
// 1.2
// [a, b, c]
```

### Transforming

Each method returns a new `Str`; `self` is unchanged.

| Signature | Description |
|---|---|
| `fn trim(self) -> Str` | removes leading and trailing whitespace |
| `fn trim_start(self) -> Str` / `fn trim_end(self) -> Str` | one side only |
| `fn to_lower(self) -> Str` / `fn to_upper(self) -> Str` | Unicode-aware case conversion |
| `fn replace(self, from: Str, to: Str) -> Str` | every occurrence |
| `fn replacen(self, from: Str, to: Str, n: Int) -> Str` | the first `n` occurrences |
| `fn repeat(self, n: Int) -> Str` | `n` copies joined: `"ab".repeat(3)` is `"ababab"` |
| `fn pad_start(self, width: Int, fill: Char = ' ') -> Str` | pads to `width` characters |
| `fn pad_end(self, width: Int, fill: Char = ' ') -> Str` | pads on the right to `width` characters |
| `fn reverse(self) -> Str` | by grapheme, so accents stay on their letter |

```tsootr
println("7".pad_start(3, '0'));
println("id".pad_end(6) + "|");
println("a.b.c".replacen(".", "/", 1));
println("ab".repeat(3));
// Output:
// 007
// id    |
// a/b.c
// ababab
```

### Iterating

| Signature | Description |
|---|---|
| `fn chars(self) -> Chars` | Unicode scalar values |
| `fn char_indices(self) -> CharIndices` | with their byte offsets |
| `fn bytes(self) -> ByteIter` | the UTF-8 bytes |
| `fn graphemes(self) -> Iter<Str>` | user-perceived characters ([unicode](unicode.md)) |

`Chars`, `CharIndices` and `ByteIter` are iterators that share the text and allocate nothing. The text can change while one of them goes through it: the iterator still sees the old one.

```tsootr
for (at, c) in "aé!".char_indices() { print("{at}:{c} "); }
println("");
// Output: 0:a 1:é 3:!
```

### Modifying a `mut` string

| Signature | Description |
|---|---|
| `fn push(mut self, c: Char) -> ()` | appends one character |
| `fn push_str(mut self, s: Str) -> ()` | same as `s += part` |
| `fn insert(mut self, s: Str, at: Int) -> ()` | at a byte offset on a character boundary |
| `fn truncate(mut self, len: Int) -> ()` | keeps the first `len` bytes; panics off a boundary |
| `fn clear(mut self) -> ()` | makes the string empty |

### Operators and traits

`+` concatenates (`"a" + "b"`), `+=` appends, `==` and `<` compare by bytes (so ordering is by Unicode code point), `part in s` tests containment. `Str` implements `Eq`, `Ord`, `Hash`, `Show`, `Debug`, `Copy`, `Default` (`""`), `Data` and `Arbitrary`.

## Interpolation and formatting

`"{expr}"` inserts any `Show` value; `"{expr:?}"` uses `Debug`. Format specifiers come after `:`:

| Spec | Meaning | For | Example |
|---|---|---|---|
| `:>8`, `:<8`, `:^8` | right, left, centre in 8 characters | any type | `"{n:>8}"` |
| `:*>8` | the same, filled with `*` or any other character | any type | `"{n:*>8}"` → `******42` |
| `:8` | 8 characters: numbers to the right, everything else to the left | any type | `"{name:8}"` |
| `:08` | pad with zeros | numbers | `"{id:08}"` → `00000042` |
| `:.2` | 2 decimals | floats, `Decimal` | `"{price:.2}"` |
| `:.2` | the first 2 characters | `Str` | `"{name:.2}"` |
| `:x`, `:X`, `:b`, `:o` | hexadecimal, binary, octal | integers | `"{bytes:x}"` |
| `:e` | scientific notation | numbers | `"{big:e}"` |
| `:?` | `Debug` form | `Debug` types | `"{user:?}"` |
| `:#?` | `Debug`, pretty-printed on several lines | `Debug` types | `"{config:#?}"` |

A width, decimals and a letter can be combined, in this order: `"{x:>10.2e}"`, `"{n:08x}"`. A width and a number of decimals are at most 65535. A specifier that doesn't exist, or that isn't for the type of the value, is a compile error (`E0217`). A value whose type is a type parameter takes only the specifiers for any type, and `:?` with a `Debug` bound.

```tsootr
val price = 3.14159;
val id = 42;
println("[{price:.2}] [{id:>5}] [{id:<5}] [{id:^5}] [{id:08}]");
println("{255:x} {255:X} {5:b} {8:o} {1234.5:e}");
val t = "tab\t";
println("{t:?} {{literal}}");
// Output:
// [3.14] [   42] [42   ] [ 42  ] [00000042]
// ff FF 101 10 1.2345e3
// "tab\t" {literal}
```

`{{` and `}}` are literal braces. `r"…"` is a raw string (no escapes, no interpolation), `"""…"""` a multi-line string with its common indentation removed, and `r"""…"""` a raw multi-line string, which can hold `"`, `{` and `\` as written: JSON, SQL, expected output ([02](https://github.com/tsootr/book/blob/main/02-basics.md#strings-quick-tour)).

## `Char`

| Signature | Description |
|---|---|
| `fn is_alphabetic(self) -> Bool`, `is_numeric`, `is_alphanumeric`, `is_whitespace`, `is_uppercase`, `is_lowercase`, `is_ascii` | Unicode properties |
| `fn to_digit(self, radix: Int = 10) -> Option<Int>` | `'7'.to_digit()` is `some(7)` |
| `fn to_lower(self) -> Char` / `fn to_upper(self) -> Char` | the lowercase or uppercase form; unchanged when there is none, or when it takes several characters (use `Str.to_lower` for those) |
| `fn len_utf8(self) -> Int` | 1 to 4 |
| `fn to_int(self) -> Int` / `Char.from_int(n: Int) -> Option<Char>` | code point |

```tsootr
println('A'.to_int());
println(Char.from_int(0x1F600).is_some());
println('f'.to_digit(16));
println('é'.len_utf8());
// Output:
// 65
// true
// some(15)
// 2
```

## `StrBuilder`

| Signature | Description |
|---|---|
| `StrBuilder.new() -> StrBuilder` | an empty builder |
| `StrBuilder.with_capacity(bytes: Int) -> StrBuilder` | pre-allocates |
| `fn write(mut self, s: Str) -> ()` | appends; interpolation works: `b.write("{x}\n")` |
| `fn write_char(mut self, c: Char) -> ()` | appends one character |
| `fn len(self) -> Int` | bytes written so far |
| `fn finish(own self) -> Str` | the result, without copying |

```tsootr
# struct Item { sku: Str, qty: Int }
# val items = [Item { sku: "A1", qty: 2 }, Item { sku: "B7", qty: 1 }];
mut b = StrBuilder.with_capacity(4096);
for item in items { b.write("{item.sku}: {item.qty}\n"); }
val report = b.finish();
print(report);
// Output:
// A1: 2
// B7: 1
```

## `Bytes` and `BytesBuilder`

`Bytes` is used by every file and network API. Slicing shares the buffer, like `Str`.

| Signature | Description |
|---|---|
| `Bytes.from(list: List<Byte>) -> Bytes` | also `From<Str>` (the UTF-8 bytes), so a string literal can be given where `Bytes` is expected |
| `fn len(self) -> Int`, `fn is_empty(self) -> Bool` | the number of bytes; whether there are none |
| `fn slice(self, r: Range<Int>) -> Bytes` | panics if out of bounds |
| `b[i]`, `fn get(self, i: Int) -> Option<Byte>` | the byte at `i`: `b[i]` panics if out of bounds, `get` gives `none` |
| `fn to_list(self) -> List<Byte>` | a list of the bytes (a copy) |
| `fn iter(self) -> ByteIter` | the bytes, in order; allocates nothing |
| `fn starts_with(self, prefix: Bytes) -> Bool` | whether the bytes begin with `prefix` |
| `fn find(self, part: Bytes) -> Option<Int>` | where `part` first occurs |
| `fn to_hex(self) -> Str` | see also [encoding](encoding.md) |
| `fn u16_le(self, at: Int) -> UInt16`, `fn u32_le(self, at: Int) -> UInt32`, `fn u64_le(self, at: Int) -> UInt64` | reads a number stored in little-endian order (lowest byte first) starting at byte `at`; panics if the bytes are out of bounds. Also `_be` (big-endian, highest byte first), `i16_le`… for signed numbers, `f32_le`/`f64_le` for floats |
| `fn try_u32_le(self, at: Int) -> Option<UInt32>` | `none` instead of a panic; for every method in the row above |
| `fn array(self, at: Int) -> [Byte; N]` | copies `N` bytes into a fixed-size array; `N` comes from the expected type: `val nonce: [Byte; 12] = b.array(0);`. Panics if out of bounds |
| `fn chunks_exact(self, n: Int) -> ChunksExact` | iterates over slices of exactly `n` bytes; `fn remainder(self) -> Bytes` on the iterator gives the last, shorter part. Reads inside a chunk need no bounds check ([18](https://github.com/tsootr/book/blob/main/18-writing-libraries.md#bounds-checks)) |
| `fn windows(self, n: Int) -> Windows` | an iterator over the overlapping slices of `n` bytes |
| `BytesBuilder.new() -> BytesBuilder`, `BytesBuilder.with_capacity(n: Int) -> BytesBuilder` | an empty builder; one with room for `n` bytes. `fn len(self) -> Int` is the number of bytes written so far |
| `fn write(mut self, b: Bytes) -> ()`, `fn write_byte(mut self, b: Byte) -> ()` | appends bytes; appends one byte |
| `fn put_u16_le(mut self, x: UInt16) -> ()`, `put_u32_le`, `put_u64_le` | appends a number in little-endian order; also `_be`, `put_i32_le`…, `put_f64_le`… |
| `BytesBuilder.zeros(n: Int) -> BytesBuilder` | a builder that holds `n` zero bytes, for something else to fill, such as a [C function](https://github.com/tsootr/lang/blob/main/docs/rules/25-calling-c.md#types) |
| `fn truncate(mut self, len: Int) -> ()` | keeps the first `len` bytes; nothing happens if there are fewer |
| `fn finish(own self) -> Bytes` | the result, without copying |
| `fn take(mut self) -> Bytes` | what was written so far; the builder is empty again |

Byte literals: `b"GET "` is a `Bytes` value, `b'a'` a `Byte`.

`+` joins two `Bytes`, and `==` and `<` compare them byte by byte. `Bytes` implements `Eq`, `Ord`, `Hash`, `Copy`, `Default` and `Debug`: `"{b:?}"` gives `b"GET "`, or the hexadecimal digits, as in `Bytes(ff00)`, when a byte isn't ASCII. It has no `Show`: convert it to text with `Str.from_utf8`.

```tsootr
mut out = BytesBuilder.with_capacity(16);
out.write(b"PNG");
out.put_u32_be(0x0000_0010);
val bytes = out.finish();
println(bytes.len());
println(bytes.u32_be(3));
println(bytes.try_u32_le(10));            // out of bounds: no panic
println(bytes.slice(0..3).to_hex());
// Output:
// 7
// 16
// none
// 504e47
```

## Errors

```tsootr fragment
@derive(Error, Eq, Debug)
@{ msg: "invalid UTF-8 at byte {at}" }
struct Utf8Error { at: Int }

@derive(Error, Eq, Debug)
enum ParseIntError {
    @{ msg: "empty string" }
    Empty,

    @{ msg: "invalid digit {char:?} at position {at}" }
    BadDigit(at: Int, char: Char),

    @{ msg: "number out of range" }
    Overflow,
}
```

`ParseFloatError` and `ParseBoolError` have the variants `Empty` and `Invalid`.

## See also

- [unicode](unicode.md): graphemes, normalisation, case folding.
- [encoding](encoding.md): base64, hex, URL encoding.
- [regex](regex.md): searching, validating and splitting with patterns.
- [html](html.md), [14](https://github.com/tsootr/book/blob/main/14-building-a-web-service.md#sql): `html"…"`, `sql"…"`, `url"…"` template literals for injection-safe text ([15](https://github.com/tsootr/book/blob/main/15-metaprogramming.md#template-literals)).

## Design rationale

- **UTF-8 and byte offsets.** Text arrives as UTF-8 from files, sockets and JSON, so storing it as UTF-8 needs no conversion. Offsets in bytes are what every search returns cheaply; methods that count characters (`take`, `skip`, `pad_start`) say so in their description.
- **No `s[i]`.** A byte index into text lands in the middle of a character as soon as the text isn't English. Slicing by range checks character boundaries, and `chars()` or `graphemes()` iterate over what a reader sees.
- **Cheap copies and slices.** Copy-on-write and shared slices make value semantics affordable for the most-copied type in a service: no copy happens until one of the strings is modified.
- **`Bytes` separate from `Str`.** Binary data and text have different operations and different mistakes; a `Str` is always valid UTF-8, and converting from `Bytes` is the one place where that is checked.
