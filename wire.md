# Binary messages: `std/wire`

A compact binary format for data that programs exchange or store: messages between services, events in a log or queue, cached values, files that must stay readable for years. Types describe themselves with `@derive(Wire)` and a number on each field. The same types can also be read and written as Protocol Buffers, for systems written in other languages.

```tsootr
import std/wire;
import std/wire.{Wire};
import std/wire/protobuf;          // only for Protocol Buffers
```

No capability is needed: the module works on `Bytes` and streams ([io](io.md)).

Guide: [14 — Building a web service](https://github.com/tsootr/book/blob/main/14-building-a-web-service.md) and [05](https://github.com/tsootr/book/blob/main/05-structs-and-enums.md) for the types it encodes.

**When to use it instead of JSON:** JSON ([json](json.md)) is readable and accepted everywhere, which makes it right for public APIs. `std/wire` is smaller and much faster to read and write, keeps old data readable as types change (with a compatibility check in CI), and can read a single field of a large message without decoding the rest.

```tsootr
@derive(Wire, Eq, Debug)
@{ wire: (reserved: [4]) }                  // number 4 belonged to a removed field
struct OrderPlaced {
    @wire(1) id: Int,
    @wire(2) customer: Str,
    @wire(3) lines: List<Line>,
    @wire(5) coupon: Option<Str>,           // added later: older data decodes as none
}

@derive(Wire, Eq, Debug)
struct Line {
    @wire(1) sku: Str,
    @wire(2) quantity: Int32,
    @wire(3) price_cents: Int,
}

val event = OrderPlaced {
    id: 1, customer: "ada", lines: [Line { sku: "A1", quantity: 2, price_cents: 1250 }], coupon: none,
};
val bytes = wire.encode(event);
val back = try wire.decode<OrderPlaced>(bytes);
println(back == event);
// Output: true
```

## Field numbers

The data stores **numbers, not names**: each field is identified by its `@wire(n)` number. This is what keeps old data readable.

- Every field needs a number. A missing one is a compile error that suggests the next free number.
- Numbers are unique within a type and start at 1. Their order doesn't matter.
- Renaming a field or moving it in the declaration changes nothing in the data.
- When a field is removed, its number goes into `reserved` on the type, so it can never be given to a new field that would misread old data. Using a reserved number is a compile error.

Enum variants are numbered the same way:

```tsootr
@derive(Wire, Eq, Debug)
@{ wire: (unknown: Unknown) }
enum Payment {
    @wire(1) Card(last4: Str),
    @wire(2) Transfer(iban: Str),
    @wire(3) Unknown,                       // receives variants added in newer versions
}
```

The fields of a data-carrying variant are numbered in order from 1 unless they have their own `@wire(n)`.

## Functions

| Signature | Description |
|---|---|
| `wire.encode<T: Wire>(value: T) -> Bytes` | the compact binary form of `value` |
| `wire.decode<T: Wire>(b: Bytes, limits: Limits = Limits {}) -> T fails wire.DecodeError` | reads a whole message; unknown fields from newer versions are skipped |
| `wire.view<T: Wire>(b: Bytes, limits: Limits = Limits {}) -> T.View fails wire.DecodeError` | reads fields on demand ([views](#views-reading-without-decoding)) |
| `wire.write_framed<T: Wire>(mut w: W, value: T) -> () fails IoError` | writes the length, then the message: for files and streams holding many messages |
| `wire.read_framed<T: Wire>(mut r: R, limits: Limits = Limits {}) -> Option<T> fails wire.DecodeError, IoError` | the next message; `none` at the end of the stream |
| `wire.frames<T: Wire>(own r: R) -> Iter<T> fails wire.DecodeError, IoError` | every framed message, one at a time |

## Views: reading without decoding

A message is stored as a small table of field positions followed by the values. A **view** uses that table to read any field directly from the bytes, without decoding or copying the rest. This matters when you scan many large messages but only need a few fields.

```tsootr
fn revenue(log: List<Bytes>) -> Int fails wire.DecodeError {
    mut total = 0;
    for b in log {
        val event = try wire.view<OrderPlaced>(b);
        for line in event.lines() {                 // nothing else is decoded
            total += line.quantity().to_int() * line.price_cents();
        }
    }
    total
}

println(try revenue([wire.encode(event), wire.encode(event)]));
// Output: 5000
```

- `@derive(Wire)` generates the type `T.View`, with one method per field, named like the field: `view.customer() -> Str`, `view.lines() -> ListView<Line.View>`, `view.coupon() -> Option<Str>`.
- `fn to_owned(self) -> T` on a view decodes everything.
- `wire.view` checks every position and length in the data once, before returning. After that, no accessor can read outside the data, whatever the bytes contain.
- A view holds the `Bytes` it reads from (a shared, reference-counted buffer), not a borrow, so it can be kept, returned and sent to other tasks.
- `Str` and `Bytes` values returned by a view share the same buffer instead of copying.

**The trade-off:** the position table makes messages slightly larger than Protocol Buffers. When size matters more than access speed (long-term storage, slow networks), compress with zstd ([compress](compress.md)).

## How types are encoded

| Tsootr | Encoding |
|---|---|
| `Int`, `Int8` … `Int64`, `UInt8` … `UInt64` | fixed width, little-endian |
| `Float`, `Float32` | IEEE 754 |
| `Decimal`, `BigInt` | the digits as a variable-length integer, plus the scale for `Decimal` |
| `Int128`, `UInt128` | fixed width, little-endian |
| `Bool` | one byte |
| `Str`, `Bytes` | length and content; `Str` is checked to be valid UTF-8 when decoded |
| `Option<T>` | absent for `none`: costs nothing |
| `List<T>`, `Set<T>` | length and items |
| `Map<K, V>` | length and pairs |
| struct with `@derive(Wire)` | a nested table |
| enum with `@derive(Wire)` | the variant number, then its fields |
| `Time`, `Duration` | nanoseconds as `Int` |
| `Date` | days since 1970-01-01 |
| [`Uuid`](uuid.md) | 16 bytes |

Fields with their default value are still written; only `none` is omitted.

## Changing types safely

Data written by an old version must stay readable by a new one, and usually the reverse, because services are rarely all updated at the same moment.

| Change | Allowed |
|---|---|
| add a field that is an `Option` or has a default | yes: old data gives `none` or the default, old readers skip the new field |
| remove a field, adding its number to `reserved` | yes: new readers skip it in old data |
| rename a field, reorder fields | yes |
| widen an integer type: `Int8` → `Int16` → `Int32` → `Int`, and the same for unsigned types | yes |
| any other type change | no |
| add a required field (no default, not an `Option`) | no: old data can't provide it |
| add an enum variant | yes, if old readers have an `unknown` variant to receive it; otherwise they fail with `UnknownVariant` |
| reuse a number | never |

### The compatibility check

*Planned.*

`tsootr wire snapshot` records the layout of every public `Wire` type in `wire.lock`, which is committed with the code. `tsootr wire check`, run by `tsootr ci`, compares the current types with that file and fails on any change the table forbids:

```
error[E1501]: incompatible change to wire type `OrderPlaced`
  --> src/events.tsr:9:5
   |
 9 |     @wire(3) lines: List<LineV2>,
   |              ^^^^^^^^^^^^^^^^^^^ field 3 changed from List<Line> to List<LineV2>
   = help: give the new field a new number, and reserve 3 if the old field is removed
```

After an intended, compatible change, `tsootr wire snapshot` updates the file, so the change shows up in code review ([CLI](https://github.com/tsootr/lang/blob/main/docs/reference/tool.md)).

## Protocol Buffers

For systems written in other languages, `std/wire/protobuf` reads and writes the same types in the Protocol Buffers (proto3) format, using the same field numbers. Nothing changes in the type.

| Signature | Description |
|---|---|
| `protobuf.encode<T: Wire>(value: T) -> Bytes` | the Protocol Buffers form, using the field numbers |
| `protobuf.decode<T: Wire>(b: Bytes, limits: Limits = Limits {}) -> T fails wire.DecodeError` | reads a Protocol Buffers message |

| Tsootr | Protocol Buffers |
|---|---|
| `Int`, `Int32`, `UInt64`, `UInt32` | `int64`, `int32`, `uint64`, `uint32` |
| `Int8`, `Int16`, `UInt8`, `UInt16` | `int32` / `uint32`, range-checked when decoding |
| `Float`, `Float32`, `Bool` | `double`, `float`, `bool` |
| `Str`, `Bytes` | `string`, `bytes` |
| `Option<T>` | `optional` |
| `List<T>`, `Set<T>` | `repeated` |
| `Map<K, V>` | `map` |
| enum without data | `enum`; `unknown` receives unrecognised values |
| enum with data | `oneof` |
| `Time`, `Duration` | `google.protobuf.Timestamp`, `google.protobuf.Duration` |

- *Planned:* `tsootr gen proto api.proto` generates Tsootr types from a `.proto` file.
- *Planned:* `tsootr wire schema OrderPlaced --format proto` writes the `.proto` file for a Tsootr type, to give to other teams.
- Views are a feature of the native format; Protocol Buffers data is always decoded in full.
- gRPC services are not part of this module.

## Limits

| `Limits` field | Default | Meaning |
|---|---|---|
| `max_size` | `64_000_000` | bytes in one message |
| `max_depth` | `64` | nesting of structs and lists |
| `max_list_len` | `10_000_000` | items in one list or map |

A message that claims a list of a billion items fails before any memory is allocated for it.

## Errors

```tsootr fragment
// declared in std/wire
@derive(Error, Debug)
enum DecodeError {                                   // wire.DecodeError
    @{ msg: "message is truncated" }
    Truncated,

    @{ msg: "invalid position {at} in message" }
    InvalidOffset(at: Int),

    @{ msg: "field {field} at `{path}` has the wrong type" }
    WrongType(field: Int, path: Str),

    @{ msg: "missing required field `{path}`" }
    MissingField(path: Str),

    @{ msg: "unknown variant {number} at `{path}`" }
    UnknownVariant(path: Str, number: Int),

    @{ msg: "invalid UTF-8 in `{path}`" }
    InvalidUtf8(path: Str),

    @{ msg: "message exceeds the {limit} limit" }
    LimitExceeded(limit: Str),
}
```

`path` uses field names, such as `lines[2].quantity`, because the decoder knows the type.

## Testing

- A round-trip property test covers every value of a type: `test "wire round trip" for (e: OrderPlaced) in any { expect_eq(try wire.decode<OrderPlaced>(wire.encode(e)), e) }` ([11](https://github.com/tsootr/book/blob/main/11-testing.md#property-based-tests)).
- `expect_snapshot(wire.encode(sample))` stores the bytes, so any change to the encoding shows up in review ([testing](testing.md#assertions)).
- To prove that old data stays readable, keep the old version of a type in the test file under another name, encode with it, and decode with the current type ([example](https://github.com/tsootr/examples/blob/main/wire/events.tsr)).

## See also

[json](json.md) for human-readable data, [compress](compress.md), [io](io.md), [redis](redis.md) streams, which carry `Bytes` well.

## Design rationale

- **Numbers, not names, identify fields.** Names change as code is refactored; a number written once keeps old data readable. `reserved` stops a number from being reused for a different meaning.
- **A compatibility check in CI.** Breaking old data is easy to do and hard to notice; checking each change against the previous schema catches it before it ships.
- **Views read without decoding.** Many consumers need one or two fields of a large message. A view reads them in place, with bounds checks, instead of building the whole value.
- **Protocol Buffers as a second encoding, not the model.** The types are ordinary Tsootr types with a derive; the Protocol Buffers form exists for exchanging data with systems written in other languages.
