# JSON: `std/json`

Converting values to JSON text and back, and reading JSON5. Encoding and decoding code is generated at compile time by `@derive(Data)`: there is no reflection at run time and no intermediate tree. The same derive serves [toml](toml.md) and [yaml](yaml.md).

```tsootr
import std/json;
import std/json.{Json};
```

```tsootr
@derive(Data, Debug)
struct Item { sku: Str, qty: Int }

@derive(Data, Debug)
struct Order {
    id: Int,
    @data(rename: "customerId") customer_id: Int,
    items: List<Item>,
    note: Option<Str>,                      // missing or null → none
    @data(skip) internal: Int = 0,
}

val order = Order { id: 7, customer_id: 42, items: [Item { sku: "A1", qty: 2 }], note: none, internal: 99 };
val text = json.encode(order);
println(text);
val back = try json.decode<Order>(text);
println(back.internal);                     // skipped: back to its default
val wrong: Json = ["id": 7, "customerId": "x", "items": []];
json.decode<Order>(json.encode(wrong)) catch { e => { println(e); order } };
// Output:
// {"id":7,"customerId":42,"items":[{"sku":"A1","qty":2}],"note":null}
// 0
// expected integer at `customerId`, found string
```

Guide: [14 — JSON](https://github.com/tsootr/book/blob/main/14-building-a-web-service.md#json). Complete example: [data.tsr](https://github.com/tsootr/examples/blob/main/traits/data.tsr).

## Functions

| Signature | Description |
|---|---|
| `json.encode<T: Data>(value: T) -> Str` | compact |
| `json.encode<T: Data>(value: T, pretty: Bool) -> Str` | indented with 2 spaces when `pretty: true` |
| `json.encode_bytes<T: Data>(value: T) -> Bytes` | compact, as UTF-8 bytes: for bodies and files |
| `json.decode<T: Data>(text: Str, dialect: Dialect = .Strict) -> T fails DecodeError` | the value that the text describes |
| `json.decode_bytes<T: Data>(data: Bytes, dialect: Dialect = .Strict) -> T fails DecodeError` | the same, from UTF-8 bytes |
| `json.decode_reader<T: Data>(mut r: Reader, dialect: Dialect = .Strict) -> T fails DecodeError, IoError` | from a stream |
| `json.parse(text: Str, dialect: Dialect = .Strict) -> Json fails DecodeError` | into a dynamic value |
| `json.stream<T: Data>(mut r: Reader) -> Iter<T> fails DecodeError, IoError` | items of a large top-level array, or one JSON document per line, without loading them all |
| `json.writer(mut w: Writer) -> JsonWriter` | writes a large array item by item |

Reading fails with `Syntax` when lists and objects are more than 128 levels deep, so that a text from outside can't use up the stack. When an object has the same key twice, the last value counts.

`@derive(Data)` needs no import. A function that takes any such type imports the trait: `import std/data.{Data};`, then `fn save<T: Data>(x: T)`.

## The `Data` derive

`@derive(Data)` describes how a type maps to structured data: objects, lists and simple values. JSON, [TOML](toml.md) and [YAML](yaml.md) share this model, so one derive and one set of attributes serve all three; each page says how the model is written in its format. XML has a different model and its own derive ([xml](xml.md)).

How each type is encoded in JSON:

| Tsootr | JSON |
|---|---|
| `Int`, `Float` | number (`Float` NaN and infinity are encode errors, reported at compile time when possible, otherwise as a panic) |
| `Decimal`, `BigInt` | number with every digit (`12.50`); decoded from the number's text, never through a `Float`, so no digit is lost. A string (`"12.50"`) is accepted too ([math](math.md#decimal)) |
| `Bool`, `Str` | boolean, string |
| `Option<T>` | the value, or `null`; a missing key decodes as `none` |
| `List<T>`, `Set<T>` | array |
| `Map<Str, V>` | object; other key types encode as an array of `[key, value]` pairs |
| `SinglePtr<T>` | as `T` |
| struct | object with one key per field |
| struct with one positional field, `UserId(Int)` | as that field; with several fields, an array |
| enum whose variants carry no data | the variant name: `"Pro"` |
| other enums | tagged object: `{"type": "Card", "last4": "4242"}`. A positional field has its number as key: `"0"` |
| `Time`, `Date`, `Duration` | ISO 8601 strings |
| `Bytes` | base64 string |
| [`Uuid`](uuid.md), `IpAddr` | string |

### Attributes

| Attribute | On | Effect |
|---|---|---|
| `rename: "x"` | field, variant | use `"x"` as the key or tag value |
| `rename_all: "camelCase"` | type | also `"snake_case"`, `"kebab-case"`, `"PascalCase"`, `"SCREAMING_SNAKE_CASE"` |
| `skip` | field | never encoded or decoded; the field needs a default, which it has after decoding |
| `default` | field | a missing key uses the field's default; the field needs one |
| `flatten` | field | the fields of this struct appear at the outer level. Not together with `deny_unknown` |
| `tag: "kind"` | enum | the tag key (default `"type"`) |
| `untagged` | enum | no tag: a variant without fields is `null`, one with a positional field is its value, several are an array, and named fields are an object. Decoding tries each variant in order |
| `deny_unknown` | type | unknown keys are a decode error (by default they are ignored) |

Written as `@data(rename: "x")` or in an attribute block: `@{ data: (rename: "x", default) }` ([15](https://github.com/tsootr/book/blob/main/15-metaprogramming.md#attributes)).

## JSON5

JSON5 is JSON extended for files written by hand. Pass `dialect: .Json5` to read it:

```tsootr
@derive(Data)
struct Settings { port: Int, hosts: List<Str> }

val text = r"""
    {
      // hand-written: comments and trailing commas are fine
      port: 0x1F90,
      hosts: ['a.example', 'b.example',],
    }
    """;                                      // raw: braces are written as they are
val settings = try json.decode<Settings>(text, dialect: .Json5);
println("{settings.port} {settings.hosts}");
// Output: 8080 [a.example, b.example]
```

```tsootr fragment
// declared in std/json
enum Dialect { Strict, Json5 }
```

`.Json5` also accepts comments (`//` and `/* */`), trailing commas, unquoted keys, single-quoted strings, hexadecimal numbers, a leading `+`, and `Infinity` and `NaN` (decoded only into `Float`). Encoding always writes strict JSON, which every JSON5 reader also accepts. Errors are the same `DecodeError`, with line and column. `config.load` reads `.json5` files this way ([config](config.md)).

JSON5 is part of `std/json` rather than a separate module because it is the same data, read by the same derive, with the same errors: only the parser is more lenient.

## `Json`: the dynamic value

For JSON whose shape isn't known in advance.

```tsootr fragment
// declared in std/json
enum Json { Null, Bool(Bool), Num(Float), Str(Str), Array(List<Json>), Object(Map<Str, Json>) }
```

`Num` holds a `Float`, so a number with more than about 16 significant digits loses precision in the dynamic value. Decode such data into a type with `Decimal` or `BigInt` fields instead, which reads the exact digits ([math](math.md#decimal)).

| Signature | Description |
|---|---|
| `v["key"]`, `v[0]` | never panics: a missing key or index gives `Json.Null`, so paths can be chained |
| `fn as_str(self) -> Option<Str>`, `as_int`, `as_float`, `as_bool` | `none` if the value has another type |
| `fn as_array(self) -> Option<List<Json>>`, `fn as_object(self) -> Option<Map<Str, Json>>` | the items or the entries; `none` for other kinds of value |
| `fn is_null(self) -> Bool` | whether the value is `null`, or a missing key or index |
| `fn decode<T: Data>(self) -> T fails DecodeError` | converts to a typed value |
| `Json.of<T: Data>(value: T) -> Json` | the dynamic value of a typed one |
| `["a": 1, "b": [true]]` | a map or list literal where a `Json` is expected builds one |

```tsootr
val body = try json.parse(r"""{"items": [{"qty": 2}], "next": null}""");
println(body["items"][0]["qty"].as_int() ?? 0);
println(body["items"][5]["qty"].is_null());      // a missing path, not a panic
println(body["next"].is_null());
// Output:
// 2
// true
// true
```

## Errors

```tsootr fragment
// declared in std/data; json.DecodeError is the same type
@derive(Error, Eq, Debug)
enum DecodeError {
    @{ msg: "invalid {format} at line {line}, column {column}: {reason}" }
    Syntax(format: Str, line: Int, column: Int, reason: Str),

    @{ msg: "expected {expected} at `{path}`, found {found}" }
    WrongType(path: Str, expected: Str, found: Str),

    @{ msg: "missing key `{path}`" }
    MissingKey(path: Str),

    @{ msg: "unknown key `{path}`" }
    UnknownKey(path: Str),

    @{ msg: "unknown variant {value:?} at `{path}`" }
    UnknownVariant(path: Str, value: Str),
}
```

`path` uses the JSON names, such as `items[2].qty`, so it can be shown to API clients as is. `$` is the whole text. An HTTP handler that decodes a body with `req.json<T>()` turns a `DecodeError` into a `400` problem response ([http](http.md)).

## Another format

A module for another format writes no code per type. It implements `Encoder` and `Decoder` of `std/data`, and the `Data` implementations of the types call them: `begin_object`, `key`, `number`, and so on. `std/json` is written this way.

## Testing

Encoding is deterministic: keys come out in field order (and map keys in insertion order), so a test can compare encoded text directly. For round trips on every possible value, a property test checks `decode(encode(x)) == x` ([11](https://github.com/tsootr/book/blob/main/11-testing.md)):

```tsootr
test "orders survive a round trip" for (qty: Int) in any {
    val o = Order { id: 1, customer_id: 1, items: [Item { sku: "A", qty: qty }], note: none, internal: 0 };
    val back = try json.decode<Order>(json.encode(o));
    expect_eq(back.items[0].qty, qty);
}
```

## See also

[toml](toml.md) and [yaml](yaml.md) (same derive), [xml](xml.md) for XML data, [encoding](encoding.md) for CSV and other formats.

## Design rationale

- **Code generated at compile time.** `@derive(Data)` writes the encoder and decoder for each type, so there is no reflection, no intermediate tree for typed data, and a type that can't be encoded is a compile error.
- **One data model for JSON, TOML and YAML.** The three formats describe the same shapes; sharing the derive means one set of attributes, and a configuration type reads from any of them.
- **Errors name the path.** "expected integer at `items[3].qty`" tells the client what to fix; the HTTP layer turns it into a `400` with that text.
- **Unknown keys are ignored by default.** Clients and servers evolve separately; a new field from a newer client shouldn't break an older server. `deny_unknown` is there for configuration files, where an unknown key is usually a typo.
