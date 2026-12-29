# UUIDs: `std/uuid`

The `Uuid` type: a 128-bit identifier that can be generated anywhere without coordination, for record ids, idempotency keys and correlation ids.

```tsootr
import std/uuid.{Uuid};
```

Generating needs `Rand`; version 7 also needs `Clock`.

```tsootr
# import std/math.{Decimal};
@derive(Data, Debug)
struct Order { id: Uuid, total: Decimal }

fn new_order(total: Decimal) -> Order with Rand, Clock => Order { id: Uuid.v7(), total };

val a = new_order(10.00);
val b = new_order(25.00);
println(a.id.version());
println(a.id < b.id);                              // version 7 ids sort by creation time
println(try Uuid.parse("0190F2A4-7C1E-7B3A-9F00-2D4C8E6B1A55"));
// Output:
// 7
// true
// 0190f2a4-7c1e-7b3a-9f00-2d4c8e6b1a55
```

Guide: [14 — Building a web service](https://github.com/tsootr/book/blob/main/14-building-a-web-service.md).

In a handler, a `Path<Uuid>` parameter parses the id from the URL:

```tsootr
import std/http;

fn show_order(id: http.Path<Uuid>) -> Str => "order {id}";

val app = http.TestClient.new(http.Router.new().get("/orders/:id", show_order));
println(app.get("/orders/0190f2a4-7c1e-7b3a-9f00-2d4c8e6b1a55").text());
println(app.get("/orders/42").status.code());      // a malformed id is a 400
// Output:
// order 0190f2a4-7c1e-7b3a-9f00-2d4c8e6b1a55
// 400
```

**Which version to use:**

| Version | Made of | Use it for |
|---|---|---|
| `Uuid.v7()` | the current time in milliseconds, then random bits | **database keys**: new ids sort after older ones, so inserts stay at the end of the index |
| `Uuid.v4()` | random bits only | ids that must not reveal when they were created |
| `Uuid.v5(namespace, name)` | a SHA-1 hash of a namespace and a name | the same id every time for the same name, such as an id derived from a URL |

A UUID is an identifier, not a secret: anyone who sees it can copy it. For session ids, API keys and reset links, use `token.url_safe` from [crypto](crypto.md#random-tokens).

## `Uuid`

| Signature | Description |
|---|---|
| `Uuid.v4() -> Uuid with Rand` | also `rand.uuid()` ([os](os.md#randomness-rand-capability-rand)) |
| `Uuid.v7() -> Uuid with Rand, Clock` | ids made in the same millisecond by one process still sort in creation order |
| `Uuid.v5(namespace: Uuid, name: Str) -> Uuid` | deterministic; `Uuid.ns_dns`, `Uuid.ns_url` are the standard namespaces |
| `Uuid.parse(s: Str) -> Uuid fails UuidError` | `"0190f2a4-7c1e-7b3a-9f00-2d4c8e6b1a55"`; either case, with or without braces or hyphens |
| `Uuid.from_bytes(b: [Byte; 16]) -> Uuid` | from the 16 bytes, most significant first |
| `Uuid.nil` | all zeros; `Uuid.max` is all ones |
| `fn to_bytes(self) -> [Byte; 16]` | the 16 bytes, most significant first: the compact form for storage |
| `fn to_str(self) -> Str` | lowercase with hyphens; also its `Show` form |
| `fn simple(self) -> Str` | lowercase without hyphens |
| `fn version(self) -> Int` | `4`, `5`, `7`, … |
| `fn time(self) -> Option<Time>` | for a version 7 UUID, when it was created; `none` for other versions |

`Uuid` is `Plain`, `Eq`, `Ord` (byte order, which is creation order for version 7), `Hash` and `Parse`, so it works as a map key, in `config` and in path extraction.

## How it is stored

| Format | Form |
|---|---|
| [json](json.md), [toml](toml.md), [yaml](yaml.md) (`Data`) | the hyphenated string |
| [sql](sql.md#mapping-rows-deriverow) | the native `uuid` column in PostgreSQL and MariaDB; `binary(16)` in MySQL; `TEXT` in SQLite |
| [wire](wire.md) | 16 bytes |
| [redis](redis.md) keys | interpolate it: `"order:{id}"` |

## Errors

```tsootr fragment
// declared in std/uuid
@derive(Error, Eq, Debug)
@{ msg: "invalid UUID {input:?}: {reason}" }
struct UuidError { input: Str, reason: Str }
```

## Testing

With `SeededRand` and `FakeClock`, generated UUIDs are the same on every run, so tests can compare them exactly:

```tsootr
import std/testing.{FakeClock, SeededRand};

test "order ids are repeatable" {
    using Rand = SeededRand.new(1), Clock = FakeClock.at("2026-03-01T00:00:00Z") {
        val a = new_order(10.00);
        expect_eq(a.id.version(), 7);
        expect_eq(a.id.time(), some(Time.from_unix(1_772_323_200)));   // 2026-03-01T00:00:00Z
    }
}
```

## See also

- [os](os.md) for `rand.uuid()`.
- [sql](sql.md) and [json](json.md), which store and encode `Uuid`.
- [crypto](crypto.md#random-tokens) for secret tokens: a UUID is an identifier, not a secret.

## Design rationale

- **Version 7 for keys.** Random ids scatter inserts across an index; ids that start with the time keep new rows together, which keeps databases fast. Version 4 remains for ids that must not reveal a time.
- **Generation is a capability call.** `Uuid.v7()` needs `Rand` and `Clock`, so tests get repeatable ids from `SeededRand` and `FakeClock`.
- **A UUID is not a secret.** Its format is public and version 7 includes the time; the page points to `crypto` for tokens that must not be guessed.
