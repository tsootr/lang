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
    port: Int = 8080,
    started: Option<Time>,
    database: Database,
    @data(rename: "worker") workers: List<Worker>,
}

@derive(Data, Debug)
struct Database { url: Str, pool: Int = 10 }

@derive(Data, Debug)
struct Worker { queue: Str, concurrency: Int }

val settings = try toml.decode<Settings>(try fs.read_to_str("settings.toml"));
println("{settings.name} on {settings.port}, pool {settings.database.pool}");
println(settings.workers.map(fn(w) => "{w.queue}×{w.concurrency}"));
// Output:
// billing on 8080, pool 10
// [emails×4, invoices×2]
```

The file it reads, `settings.toml` (missing keys take the field defaults):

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

## How types map to TOML

| Tsootr | TOML |
|---|---|
| `Int`, `Float`, `Bool`, `Str` | integer, float, boolean, string |
| `Decimal`, `BigInt` | float or integer with every digit, decoded from its text; a string is accepted too |
| struct | a table: `[name]` when nested, the top-level keys for the outer struct |
| `List<T>` | an array; a list of structs is an array of tables, `[[name]]` |
| `Map<Str, V>` | a table |
| `Option<T>` | the key is left out for `none`, and a missing key decodes as `none`: TOML has no `null` |
| enum without data | its variant name as a string |
| enum with data | a table with the tag key, as in JSON |
| `Time` | an offset date-time: `2026-03-01T09:00:00Z` |
| `Date` | a local date: `2026-03-01` |
| `Duration` | a string: `"30s"`, `"1h30m"` |
| local date-times and local times | decode into `Str`, or any type that implements `Parse` |

All `data: (…)` attributes apply as described in [json](json.md#attributes).

## `toml.Value`

```tsootr fragment
// declared in std/toml
enum Value {
    Str(Str), Int(Int), Float(Float), Bool(Bool),
    Time(Time), Date(Date), LocalDateTime(Str), LocalTime(Str),
    Array(List<Value>), Table(Map<Str, Value>),
}
```

| Signature | Description |
|---|---|
| `fn get(self, path: Str) -> Option<Value>` | a dotted path: `v.get("database.url")` |
| `fn as_str(self) -> Option<Str>`, `as_int`, `as_float`, `as_bool`, `as_table`, `as_array` | the content if the value has that kind, else `none` |
| `fn decode<T: Data>(self) -> T fails TomlError` | converts the value, or a part of it, to a typed value |
| `fn to_str(self) -> Str` | writes it back as TOML |

## Errors

```tsootr fragment
// declared in std/toml
@derive(Error, Debug)
enum TomlError {                                     // toml.TomlError
    @{ msg: "invalid TOML at line {line}, column {column}: {reason}" }
    Syntax(line: Int, column: Int, reason: Str),

    @{ msg: "line {line}: expected {expected} for `{path}`, found {found}" }
    WrongType(path: Str, line: Int, expected: Str, found: Str),

    @{ msg: "missing key `{path}`" }
    MissingKey(path: Str),

    @{ msg: "unknown key `{path}`" }
    UnknownKey(path: Str),

    @{ msg: "key `{path}` is defined twice" }
    Duplicate(path: Str),
}
```

`path` uses the TOML key names, such as `worker[1].concurrency`.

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
