# Regular expressions: `std/regex`

Searching, validating and splitting text with patterns. Matching always takes time **proportional to the length of the input**, whatever the pattern, so a request body that contains a hostile string can't make a pattern run for minutes. Features that would break that guarantee (backreferences, lookaround) are not supported.

```tsootr
import std/regex;
import std/regex.{Regex, Match, Captures, re};
```

No capability is needed.

```tsootr
struct Sku { family: Str, number: Int }

@derive(Error, Debug)
variant SkuError {
    @{ msg: "malformed SKU {input:?}" }
    Malformed(input: Str),
}

val SKU = re"^(?<family>[A-Z]{3})-(?<num>\d{4,6})$";

fn parse_sku(s: Str) -> Sku fails SkuError, ParseIntError {
    val caps = SKU.captures(s) ?? fail SkuError.Malformed(input: s);
    Sku { family: caps["family"], number: try caps["num"].parse<Int>() }
}

val log_line = re"(?x) ^ (\S+) \s+ \[(?<level>\w+)\] \s+ (?<msg>.*) $";   // (?x): spaces and # comments are ignored
val text = "web-1 [INFO] started\nweb-1 [ERROR] disk full\nweb-2 [WARN] slow";
for line in text.lines() {
    if log_line.captures(line) is some(c) && c["level"] == "ERROR" { println(c["msg"]); }
}
println((try parse_sku("ABC-01234")).number);
// Output:
// disk full
// 1234
```

Guide: [15 — Template literals](https://github.com/tsootr/book/blob/main/15-metaprogramming.md#template-literals).

## The `re"…"` literal

A pattern written as `re"…"` is checked and compiled **at compile time**: a syntax error, an unknown group name used with `caps["…"]`, or an unsupported feature is a compile error pointing into the literal. At run time the pattern is ready and costs nothing to build. Module-level `val` patterns are built once, at compile time ([02](https://github.com/tsootr/book/blob/main/02-basics.md)).

Backslashes are not escape sequences inside `re"…"`: `re"\d+\.\d+"` means what it shows. `{` and `}` keep their pattern meaning (repetition counts); a `re"…"` literal has no interpolation. To build a pattern from data at run time, use `Regex.new` with `regex.escape` for the parts that must match literally.

```
error[E1601]: unclosed group in pattern
  --> src/sku.tsr:1:12
   |
 1 | val SKU = re"^([A-Z]{3}-\d+$";
   |              ^ this group is never closed
```

## Syntax

| Pattern | Matches |
|---|---|
| `.` | any character except a newline (also newlines with the `s` flag) |
| `\d`, `\w`, `\s` | a decimal digit, a word character, whitespace; Unicode-aware. Upper case (`\D`, `\W`, `\S`) negates |
| `[abc]`, `[a-z]`, `[^0-9]` | a character class; `[[:alpha:]]` and `\p{Letter}`, `\p{Greek}` for Unicode classes |
| `^`, `$` | start and end of the input (of each line with the `m` flag) |
| `\b`, `\B` | a word boundary, not a word boundary |
| `x*`, `x+`, `x?` | zero or more, one or more, zero or one; add `?` for the shortest match (`x*?`) |
| `x{n}`, `x{n,}`, `x{n,m}` | exactly `n`, at least `n`, between `n` and `m` |
| `a\|b` | either |
| `(x)` | a numbered capture group |
| `(?<name>x)` | a named capture group |
| `(?:x)` | a group that doesn't capture |
| `(?i)`, `(?m)`, `(?s)`, `(?x)` | flags: ignore case, multi-line, `.` matches newline, verbose (whitespace and `#` comments ignored); `(?i:x)` applies to one group |
| `\.`, `\\`, `\(`, … | a literal special character |

Matching works on characters, not bytes. Offsets in a `Match` are byte offsets, like every offset of `Str` ([str](str.md)).

## `Regex`

| Signature | Description |
|---|---|
| `Regex.new(pattern: Str) -> Regex fails RegexError` | compiles a pattern at run time, for patterns that come from configuration or users |
| `Regex.with_options(pattern: Str, opts: RegexOptions) -> Regex fails RegexError` | the same as `Regex.new`, with options such as case-insensitive matching |
| `regex.escape(s: Str) -> Str` | escapes every special character, so the text matches literally |
| `fn is_match(self, s: Str) -> Bool` | the pattern occurs anywhere in `s`; anchor it with `^…$` to test the whole string |
| `fn find(self, s: Str) -> Option<Match>` | the first match |
| `fn find_all(self, s: Str) -> Iter<Match>` | every match that doesn't overlap the previous one |
| `fn captures(self, s: Str) -> Option<Captures>` | the first match with its groups |
| `fn captures_all(self, s: Str) -> Iter<Captures>` | every match with its groups, left to right, without overlaps |
| `fn replace(self, s: Str, replacement: Str) -> Str` | replaces the first match; `$1` and `${name}` in `replacement` insert groups, `$$` is a literal `$` |
| `fn replace_all(self, s: Str, replacement: Str) -> Str` | replaces every match; the same `$` rules as `replace` |
| `fn replace_with(self, s: Str, f: fn(Captures) -> Str) -> Str` | every match, with a computed replacement |
| `fn split(self, s: Str) -> List<Str>` | `re"\s*,\s*".split("a , b,c")` is `["a", "b", "c"]` |
| `fn splitn(self, s: Str, n: Int) -> List<Str>` | at most `n` parts |
| `fn group_names(self) -> List<Str>` | the names of the named groups, in pattern order |
| `fn as_str(self) -> Str` | the pattern text |

`Regex` is `Copy` and `Send`: compile it once and use it from every task.

| `RegexOptions` field | Default | Meaning |
|---|---|---|
| `ignore_case` | `false` | as the `i` flag |
| `multi_line` | `false` | as the `m` flag |
| `max_size` | `1_000_000` | most bytes the compiled pattern may use; `Regex.new` fails with `TooLarge` past it. This limits patterns that users supply |

## `Match` and `Captures`

| Signature | Description |
|---|---|
| `fn text(self) -> Str` | on `Match`: the matched text |
| `fn start(self) -> Int`, `fn end(self) -> Int`, `fn range(self) -> Range<Int>` | byte offsets in the searched string |
| `caps[0]` | on `Captures`: the whole match, as a `Str` |
| `caps[i]`, `caps["name"]` | a group's text; panics if the group took no part in the match (use `get`) |
| `fn get(self, group: Int) -> Option<Match>`, `fn name(self, group: Str) -> Option<Match>` | a group by number (0 is the whole match) or by name; `none` if it didn't take part in the match |
| `fn len(self) -> Int` | the number of groups, including group 0 |

With a `re"…"` literal, `caps["name"]` with a name that the pattern doesn't define is a compile error.

## Validation

`@validate(pattern: re"…")` checks a field with a pattern, next to the other validation rules ([15](https://github.com/tsootr/book/blob/main/15-metaprogramming.md#example-validation--json-in-one-declaration)):

```tsootr
@derive(Form, Validate)
struct Signup {
    @validate(pattern: re"^[a-z0-9_]{3,20}$") username: Str,
}
```

## Errors

```tsootr fragment
// declared in std/regex
@derive(Error, Eq, Debug)
variant RegexError {
    @{ msg: "invalid pattern at position {at}: {reason}" }
    Syntax(at: Int, reason: Str),

    @{ msg: "{feature} is not supported: matching must stay linear in the input length" }
    Unsupported(feature: Str),

    @{ msg: "compiled pattern exceeds {limit} bytes" }
    TooLarge(limit: Int),
}
```

`Unsupported` names backreferences (`\1`) and lookaround (`(?=…)`, `(?<=…)`). Two passes, or `replace_with` with a check in the function, usually do the same job.

## Testing

Patterns are pure, so tests call them directly. For property tests, `gen.matching(r: Regex) -> Gen<Str>` generates strings that match a pattern ([testing](testing.md#property-test-generators)):

```tsootr
import std/testing/gen;

test "every well-formed SKU parses" for (s: Str) in gen.matching(re"^[A-Z]{3}-\d{4,6}$") {
    expect_ok(parse_sku(s));
}
```

## See also

- [str](str.md) for plain searching and splitting, which is enough for fixed text.
- [unicode](unicode.md) for word and sentence boundaries.
- [testing](testing.md) for `gen.matching`.

## Design rationale

- **Linear time, always.** Patterns with backreferences or lookaround can take exponential time on crafted input, and patterns often run on request data. Leaving those features out makes every pattern safe to run on any input.
- **Checked at compile time.** A `re"…"` literal is parsed by the compiler, so a broken pattern or a misspelt group name is a compile error, not a failure in production.
- **No escaping inside `re"…"`.** Backslashes mean what the pattern language says, so patterns read the same as in any regular-expression reference.
