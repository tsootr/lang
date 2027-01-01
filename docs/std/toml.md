# TOML: `std/toml`

Reading and writing TOML, the format of hand-written configuration files such as `tsootr.toml`. Types use the same `@derive(Data)` as JSON and YAML ([json](json.md#the-data-derive)), so one struct can be read from any of them.

```tsootr
import std/toml;
```

```tsootr
# try fs.write("settings.toml", """
#     name = "billing"
#     started = 2026-03-01T09:00:00Z
# 
#     [database]
#     url = "postgres://localhost/billing"
# 
#     [[worker]]
#     queue = "emails"
#     concurrency = 4
# 
#     [[worker]]
#     queue = "invoices"
#     concurrency = 2
#     """);
@derive(Data, Debug)
struct Settings {
    name: Str,
    @data(default) port: Int = 8080,
    started: Option<Str>,
    database: Database,
    @data(rename: "worker") workers: List<Worker>,
}

@derive(Data, Debug)
struct Database {
    url: Str,
    @data(default) pool: Int = 10,
}

@derive(Data, Debug)
struct Worker { queue: Str, concurrency: Int }

val settings = try toml.decode<Settings>(try fs.read_to_str("settings.toml"));
println("{settings.name} on {settings.port}, pool {settings.database.pool}");
println(settings.workers.map(fn(w) => "{w.queue}×{w.concurrency}"));
// Output:
// billing on 8080, pool 10
// [emails×4, invoices×2]
```

The file it reads, `settings.toml` (a missing key takes the default of a field with `@data(default)`):

```toml
name = "billing"
started = 2026-03-01T09:00:00Z

[database]
url = "postgres://localhost/billing"

[[worker]]
queue = "emails"
concurrency = 4

[[worker]]
queue = "invoices"
concurrency = 2
```

Guide: [14 — Building a web service](https://github.com/tsootr/book/blob/main/14-building-a-web-service.md) reads its configuration this way.

For application configuration that also reads environment variables and command-line flags, use [config](config.md), which reads TOML files with this module. The keys of `tsootr.toml` itself are described in [10](https://github.com/tsootr/book/blob/main/10-modules-and-packages.md).

## Functions

| Signature | Description |
|---|---|
| `toml.decode<T: Data>(text: Str) -> T fails TomlError` | reads a document into `T`; errors give the line and key path |
| `toml.decode_reader<T: Data>(mut r: Reader) -> T fails TomlError, IoError` | the same, from a stream |
| `toml.encode<T: Data>(value: T) -> Str` | nested structs become `[tables]`, lists of structs become `[[arrays of tables]]` |
| `toml.parse(text: Str) -> toml.Value fails TomlError` | into a dynamic value |
| `toml.parse_with_places(text: Str) -> List<toml.Entry> fails toml.NotToml` | the keys and values with their places in the text, for programs that report mistakes in a file ([below](#values-with-their-places)) |

## How types map to TOML

| Tsootr | TOML |
|---|---|
| `Int`, `Float`, `Bool`, `Str` | integer, float, boolean, string |
| `Decimal`, `BigInt` | float or integer with every digit, decoded from its text; a string is accepted too. TOML has no integers beyond `Int`, so one of these can only be read from a string, and writing it panics |
| struct | a table: `[name]` when nested, the top-level keys for the outer struct |
| `List<T>` | an array; a list of structs is an array of tables, `[[name]]` |
| `Map<Str, V>` | a table |
| `Option<T>` | the key is left out for `none`, and a missing key decodes as `none`: TOML has no `null` |
| variant without data | its case name as a string |
| variant with data | a table with the tag key, as in JSON |
| `Duration` | a string: `"PT1H30M"`; `"30s"` and `"1h30m"` are read too |
| a date, or a time with an offset | decodes into `Date` and `Time` of [`std/time`](time.md), which are written as strings |
| any date or time | decodes into `Str`: `2026-03-01T09:00:00Z`, `2026-03-01T09:00:00` |

All `data: (…)` attributes apply as described in [json](json.md#attributes).

## `toml.Value`

```tsootr fragment
// declared in std/toml
variant Value {
    Str(Str), Int(Int), Float(Float), Bool(Bool),
    // The text that is written: `2026-03-01T09:00:00Z`, `2026-03-01`.
    Time(Str), Date(Str), LocalDateTime(Str), LocalTime(Str),
    Array(List<Value>), Table(Map<Str, Value>),
}
```

| Signature | Description |
|---|---|
| `fn get(self, path: Str) -> Option<Value>` | a dotted path: `v.get("database.url")` |
| `fn as_str(self) -> Option<Str>`, `as_int`, `as_float`, `as_bool`, `as_table`, `as_array` | the content if the value has that kind, else `none` |
| `fn decode<T: Data>(self) -> T fails TomlError` | converts the value, or a part of it, to a typed value |
| `fn to_str(self) -> Str` | writes it back as TOML |
| `fn of<T: Data>(value: T) -> Value` | a typed value in this form |

`toml.encode` writes the dates of a `Value` as strings, and `to_str` as dates.

## Values with their places

A compiler or an editor has to show where a value is written. `toml.parse_with_places` keeps the place of each key and value, in the order of the text:

```tsootr
val text = "name = \"billing\"\nport = true";
for e in try toml.parse_with_places(text) {
    println("{e.key}: {e.value.content.kind()} at {e.value.at.start}");
}
// Output:
// name: string at 7
// port: boolean at 24
```

```tsootr fragment
// declared in std/toml
struct Entry { key: Str, key_at: Place, value: Placed }
struct Placed { content: Content, at: Place }
struct Place { start: Int, end: Int }       // bytes of the text
struct NotToml { at: Place, reason: Str }   // the error
```

`Content` has the cases of `Value`, with `List<Placed>` for an array and `List<Entry>` for a table. The place of a `[table]` is its name, and that of a `[[table]]` its line.

## Errors

```tsootr fragment
// declared in std/toml
variant TomlError {                                     // toml.TomlError
    // invalid TOML at line 3, column 5: the key `pool` is defined twice
    Syntax(line: Int, column: Int, reason: Str),

    // line 3: expected integer for `pool`, found string
    WrongType(path: Str, line: Int, expected: Str, found: Str),

    // missing key `url`
    MissingKey(path: Str),

    // unknown key `pol`
    UnknownKey(path: Str),

    // line 3: unknown case "loud" for `level`
    UnknownCase(path: Str, line: Int, value: Str),
}
```

`path` uses the TOML key names, such as `worker[1].concurrency`. `line` is 0 for `Value.decode`, whose value has no text.

## Testing

Decoding is pure, so a test passes TOML text directly:

```tsootr
test "the pool size has a default" {
    val s = try toml.decode<Database>("url = \"postgres://test\"");
    expect_eq(s.pool, 10);
}
```

## See also

[json](json.md), [yaml](yaml.md), [config](config.md).

## Design rationale

- **The same derive as JSON and YAML.** A configuration type isn't tied to one file format, and its attributes (`rename`, defaults) mean the same in all three.
- **Errors give the line.** Configuration is written by hand, so an error points at the line and the key, the way a compiler error points at code.
- **Duplicate keys are an error.** TOML forbids them, and silently keeping one of the two values would hide a mistake.
