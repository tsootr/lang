# Unicode text: `std/unicode`

Operations that depend on how people read text rather than on bytes: user-perceived characters, normalisation, case-insensitive comparison and display width.

```tsootr
import std/unicode;
```

**Why it matters.** A single visible character can be several Unicode scalar values: `"é"` can be stored as one value (`U+00E9`) or as `e` followed by a combining accent (`U+0065 U+0301`). Both look the same and should usually be treated as equal, but their bytes differ. Emoji such as 👍🏽 or family emoji are also several values. Counting, truncating or comparing user text needs the functions below.

```tsootr
@derive(Error, Debug)
variant NameError {
    @{ msg: "a name has at most {max} characters" }
    TooLong(max: Int),
}

fn display_name(raw: Str) -> Str fails NameError {
    val name = unicode.nfc(raw.trim());                       // one canonical form
    if name.graphemes().count() > 40 { fail .TooLong(max: 40); }
    name
}

val composed = "Zo\u{EB}";                        // ë as one value
val decomposed = "Zoe\u{308}";                    // e, then a combining accent
println(composed == decomposed);
println(try display_name("  {decomposed}  ") == composed);
println("{decomposed.len()} bytes, {decomposed.chars().count()} values, {decomposed.graphemes().count()} characters");
// Output:
// false
// true
// 5 bytes, 4 values, 3 characters
```

Guide: [07 — Strings and collections](https://github.com/tsootr/book/blob/main/07-strings-and-collections.md#str).

## Functions

| Signature | Description |
|---|---|
| `fn graphemes(self) -> Iter<Str>` | on `Str` (in the prelude): user-perceived characters |
| `unicode.truncate(s: Str, max: Int, ellipsis: Str = "…") -> Str` | at most `max` graphemes, never cutting one in half |
| `unicode.nfc(s: Str) -> Str` | composed normal form: use it before storing or comparing user text |
| `unicode.nfd(s: Str) -> Str`, `unicode.nfkc(s: Str) -> Str`, `unicode.nfkd(s: Str) -> Str` | other normal forms; `nfkc` also maps look-alike forms (`ﬁ` → `fi`) |
| `unicode.is_nfc(s: Str) -> Bool` | whether `s` is already in composed normal form |
| `unicode.case_fold(s: Str) -> Str` | for case-insensitive keys: handles `ß`/`SS` and other cases `to_lower` doesn't |
| `unicode.eq_ignore_case(a: Str, b: Str) -> Bool` | `case_fold` on both, then compare |
| `unicode.width(s: Str) -> Int` | columns in a terminal (wide East Asian characters count 2) |
| `unicode.words(s: Str) -> Iter<Str>` | word boundaries |
| `unicode.sentences(s: Str) -> Iter<Str>` | sentence boundaries |
| `unicode.slugify(s: Str) -> Str` | `"Crème Brûlée!"` → `"creme-brulee"` |
| `unicode.is_confusable(a: Str, b: Str) -> Bool` | detects look-alike usernames (`paypal` / `pаypal` with a Cyrillic `а`) |
| `unicode.general_category(c: Char) -> Category` | the Unicode category: `.UppercaseLetter`, `.DecimalNumber`, `.Symbol`, … |
| `unicode.script(c: Char) -> Script` | `Latin`, `Cyrillic`, `Han`, … |

The Unicode data is embedded in the binary; `unicode.VERSION` gives its version.

```tsootr
println(unicode.slugify("Crème Brûlée!"));
println(unicode.eq_ignore_case("STRASSE", "straße"));
println(unicode.width("日本"));
println(unicode.words("Hello, world!").collect());
// Output:
// creme-brulee
// true
// 4
// [Hello, world]
```

## Testing

Every function is pure and the data is embedded, so results are the same on every machine. Property tests can check invariants such as `unicode.nfc(unicode.nfc(s)) == unicode.nfc(s)` for any string ([11](https://github.com/tsootr/book/blob/main/11-testing.md)).

## See also

- [str](str.md) for byte-level operations, `chars()` and `graphemes()`.
- [time-locale](time-locale.md) for language-specific formatting.
- [regex](regex.md) for patterns over text.

## Design rationale

- **Bytes by default, people when asked.** Most text handling (protocols, keys, logs) is about bytes, which is fast and exact. Operations that depend on how people read text are named for what they do, so a reader sees where that matters.
- **Normalise before storing.** Two equal-looking names with different bytes cause duplicate accounts and failed lookups; one call at the boundary avoids it.
- **Embedded data.** Unicode tables change with each Unicode version; embedding them makes results the same everywhere a binary runs.
