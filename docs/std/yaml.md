# YAML: `std/yaml`

Reading and writing YAML, common for deployment files, CI pipelines and configuration written by other tools. Types use the same `@derive(Data)` as JSON and TOML ([json](json.md#the-data-derive)).

```tsootr
import std/yaml;
```

Parsing is **safe by default**: values are never turned into types chosen by the document, `no` and `on` stay strings, and aliases can't be used to blow up memory. There is no option to turn these protections off.

```tsootr
# val text = """
#     service: billing
#     replicas: 3
#     env:
#       REGION: eu-west-1
#       COUNTRY: no          # the string "no", not false
#     ports: [8080, 9090]
#     """;
@derive(Data, Debug)
struct Deployment {
    service: Str,
    replicas: Int = 1,
    env: Map<Str, Str> = [:],
    ports: List<Int>,
}

val deploy = try yaml.decode<Deployment>(text);
println("{deploy.service} ×{deploy.replicas} {deploy.env} {deploy.ports}");
// Output: billing ×3 [REGION: eu-west-1, COUNTRY: no] [8080, 9090]
```

The document it reads:

```yaml
service: billing
replicas: 3
env:
  REGION: eu-west-1
  COUNTRY: no          # the string "no", not false
ports: [8080, 9090]
```

Guide: [14 — Building a web service](https://github.com/tsootr/book/blob/main/14-building-a-web-service.md) covers the formats a service reads.

## Functions

| Signature | Description |
|---|---|
| `yaml.decode<T: Data>(text: Str, options: YamlOptions = YamlOptions {}) -> T fails YamlError` | exactly one document |
| `yaml.decode_all<T: Data>(text: Str, options: YamlOptions = YamlOptions {}) -> List<T> fails YamlError` | a stream of documents separated by `---` |
| `yaml.decode_reader<T: Data>(mut r: Reader, options: YamlOptions = YamlOptions {}) -> T fails YamlError, IoError` | the same as `decode`, from a stream |
| `yaml.encode<T: Data>(value: T) -> Str` | block style, strings quoted whenever they could be read as another type |
| `yaml.parse(text: Str) -> yaml.Value fails YamlError` | into a dynamic value |

## How types map to YAML

| Tsootr | YAML |
|---|---|
| `Int`, `Float`, `Bool`, `Str` | scalars, read with the YAML 1.2 core schema: only `true`/`false` are booleans and only `null`/`~` are null |
| `Decimal`, `BigInt` | a plain number scalar with every digit, decoded from its text |
| struct, `Map<Str, V>` | a mapping |
| `List<T>`, `Set<T>` | a sequence |
| `Option<T>` | the value, or `null`; a missing key decodes as `none` |
| variant without data | its case name as a string |
| variant with data | a mapping with the tag key, as in JSON |
| `Time`, `Date`, `Duration` | ISO 8601 strings (`Duration` also accepts `"30s"`) |
| `Bytes` | base64 string |

A field of type `Str` accepts any scalar as written: `version: 1.10` decodes as `"1.10"`, not as the number 1.1. All `data: (…)` attributes apply as described in [json](json.md#attributes).

## Safety and limits

- **No types from tags.** Tags such as `!!python/object` or custom `!Tag` are rejected with `TagNotAllowed`. The standard tags `!!str`, `!!int`, `!!float`, `!!bool`, `!!null`, `!!seq` and `!!map` are allowed.
- **YAML 1.2 core schema.** `yes`, `no`, `on`, `off`, `y` and `n` are strings, and `012` is the number 12, not an octal.
- **Aliases are limited.** Anchors (`&base`) and aliases (`*base`) work, including merge keys (`<<: *base`), but the total size after expansion is limited, so a small document can't expand into gigabytes.
- **Duplicate keys** in a mapping are an error, not silently overwritten.

| `YamlOptions` field | Default | Purpose |
|---|---|---|
| `max_depth` | 128 | nesting limit |
| `max_size` | 10 MB | input size limit |
| `max_alias_expansion` | 100_000 | most nodes that aliases may produce in total |
| `max_documents` | 1_000 | for `decode_all` |

## `yaml.Value`

```tsootr fragment
// declared in std/yaml
variant Value { Null, Bool(Bool), Int(Int), Float(Float), Str(Str), Seq(List<Value>), Map(Map<Str, Value>) }
```

| Signature | Description |
|---|---|
| `v["key"]`, `v[0]` | never panics: a missing key or index gives `Value.Null` |
| `fn as_str(self) -> Option<Str>`, `as_int`, `as_float`, `as_bool`, `as_seq`, `as_map` | the content if the value has that kind, else `none` |
| `fn decode<T: Data>(self) -> T fails YamlError` | converts the value, or a part of it, to a typed value |
| `fn to_str(self) -> Str` | writes it back as YAML; comments are not preserved |

Mapping keys that aren't strings are converted to strings when parsed into a `Value`.

## Errors

```tsootr fragment
// declared in std/yaml
@derive(Error, Debug)
variant YamlError {                                     // yaml.YamlError
    @{ msg: "invalid YAML at line {line}, column {column}: {reason}" }
    Syntax(line: Int, column: Int, reason: Str),

    @{ msg: "expected {expected} at `{path}` (line {line}), found {found}" }
    WrongType(path: Str, line: Int, expected: Str, found: Str),

    @{ msg: "missing key `{key}` at `{path}`" }
    MissingKey(path: Str, key: Str),

    @{ msg: "unknown key `{key}` at `{path}`" }
    UnknownKey(path: Str, key: Str),

    @{ msg: "duplicate key `{key}` at line {line}" }
    DuplicateKey(key: Str, line: Int),

    @{ msg: "tag {tag} is not allowed at line {line}" }
    TagNotAllowed(tag: Str, line: Int),

    @{ msg: "document exceeds the {limit} limit" }
    LimitExceeded(limit: Str),
}
```

## Testing

Decoding is pure, so a test passes YAML text directly:

```tsootr
test "on and no stay strings" {
    val env = try yaml.decode<Map<Str, Str>>("A: on\nB: no");
    expect_eq(env["A"], some("on"));
}
```

## See also

[json](json.md), [toml](toml.md), [config](config.md).

## Design rationale

- **Safe by default, with no way out.** YAML features that build arbitrary types, guess booleans from words, or expand aliases without limit have caused real security problems and surprising values. Parsing the document only into the declared type removes those problems; there is no option to bring them back.
- **The same derive as JSON and TOML.** One configuration type reads from any of the three formats.
