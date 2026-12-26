# Encodings: `std/encoding`

Converting data between representations: base64, hexadecimal, URL percent-encoding and CSV. Structured data formats have their own modules: [json](json.md), [xml](xml.md), [toml](toml.md) and [yaml](yaml.md); binary messages and Protocol Buffers are in [wire](wire.md).

```tsootr
import std/encoding.{base64, hex, url, csv};
```

```tsootr
val token = base64.url_encode(rand.bytes(24));
println(token.len());                                // 24 bytes → 32 characters
println(url.encode_query(["q": "café & bar", "page": "2"]));
println(hex.encode(b"Hi!"));
// Output:
// 32
// q=caf%C3%A9+%26+bar&page=2
// 486921
```

Guide: [14 — Building a web service](https://github.com/tsootr/book/blob/main/14-building-a-web-service.md).

## `base64` and `hex`

| Signature | Description |
|---|---|
| `base64.encode(b: Bytes) -> Str` | standard alphabet, with padding |
| `base64.decode(s: Str) -> Bytes fails DecodeError` | reads standard base64, with or without padding |
| `base64.url_encode(b: Bytes) -> Str` / `base64.url_decode(s: Str) -> Bytes fails DecodeError` | URL-safe alphabet, no padding |
| `hex.encode(b: Bytes) -> Str` | lowercase |
| `hex.decode(s: Str) -> Bytes fails DecodeError` | either case |

## `url`

| Signature | Description |
|---|---|
| `url.encode(s: Str) -> Str` | percent-encodes for use inside a path segment or query value |
| `url.decode(s: Str) -> Str fails DecodeError` | turns `%XX` sequences back into characters |
| `url.encode_query(pairs: Map<Str, Str>) -> Str` | `a=1&b=2`, each name and value encoded, in the map's order |
| `url.parse_query(s: Str) -> Map<Str, List<Str>> fails DecodeError` | every value of every name, decoded |
| `Url.parse(s: Str) -> Url fails DecodeError` | its parts: `fn scheme(self) -> Str` (empty for a relative URL such as `/docs`), `host`, `port`, `path`, `query`, `fragment` |
| `fn join(self, relative: Str) -> Url fails DecodeError` | resolves a relative link |

The `url"…"` template literal encodes each interpolated value for its position: `url"https://api.example.com/users/{name}?q={search}"` ([14](https://github.com/tsootr/book/blob/main/14-building-a-web-service.md#sql)).

## `csv`

```tsootr
@derive(Csv)
struct Row { sku: Str, qty: Int, price: Decimal }

val text = """
    sku,qty,price
    A1,2,9.99
    "B,7",1,120.00
    """;
val rows = try csv.decode<Row>(text);                  // the header line names the fields
println(rows.map(fn(r) => r.sku));
print(csv.encode(rows));
// Output:
// [A1, B,7]
// sku,qty,price
// A1,2,9.99
// "B,7",1,120.00
```

| Signature | Description |
|---|---|
| `csv.decode<T: Csv>(text: Str) -> List<T> fails CsvError` | every row, typed; the header line names the fields |
| `csv.stream<T: Csv>(mut r: Reader) -> Iter<T> fails CsvError, IoError` | row by row |
| `csv.encode<T: Csv>(rows: List<T>) -> Str` | a header line, then one line per row, quoting where needed |
| `csv.records(text: Str) -> List<List<Str>> fails CsvError` | untyped |
| `CsvOptions { delimiter: Char = ',', header: Bool = true, quote: Char = '"' }` | passed as `options:` to every function |

Field attributes: `csv: (rename: "x")`, `csv: (skip)`, `csv: (default)`.

## Errors

```tsootr fragment
// declared in std/encoding
@derive(Error, Eq, Debug)
@{ msg: "invalid {format} input at position {at}: {reason}" }
struct DecodeError { format: Str, at: Int, reason: Str }

@derive(Error, Debug)
@{ msg: "CSV line {line}, column {column:?}: {reason}" }
struct CsvError { line: Int, column: Str, reason: Str }
```

## Testing

Every function here is pure: tests call them directly. A property test checks round trips such as `base64.decode(base64.encode(b)) == b` for any `b` ([11](https://github.com/tsootr/book/blob/main/11-testing.md)).

## See also

- [json](json.md), [xml](xml.md), [toml](toml.md), [yaml](yaml.md) and [wire](wire.md) for structured formats.
- [str](str.md#bytes-and-bytesbuilder) for `Bytes`.
- [crypto](crypto.md#random-tokens) for tokens.

## Design rationale

- **One small module for text encodings.** Base64, hex, URL encoding and CSV are each a few functions; grouping them keeps imports short.
- **`url"…"` for building URLs.** Encoding each part by hand is easy to forget for one value; the template literal encodes every interpolated value for its position.
- **Typed CSV.** `@derive(Csv)` turns rows into values with checked types, so a bad number is reported with its line and column instead of surfacing later.
