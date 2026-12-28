# Built-in types

What is available in every file without an import. This page gives an overview. The exact rules are in [built-in types](../rules/22-built-in-types.md) (`R22xx`), and the methods of each type in the [standard library](https://github.com/tsootr/std-docs/blob/main/README.md).

## Overview

| For | Types |
|---|---|
| whole numbers | `Int`, `UInt`, and `Int8` to `Int128`, `UInt8` to `UInt128`; `Byte` is `UInt8` (R2201, R2202) |
| numbers with a fraction | `Float`, `Float32`, and smaller ones for models (R2201) |
| other simple values | `Bool`, `Char`, `Duration`, `()`, `Never` (R2203) |
| text and bytes | [`Str`](https://github.com/tsootr/std-docs/blob/main/str.md), `StrBuilder`, `Bytes`, `BytesBuilder` |
| a value that may be missing | `Option<T>`: `some(x)` or `none` |
| a stored success or failure | `Result<T, E>`: `ok(x)` or `err(e)` |
| collections | [`List<T>`](https://github.com/tsootr/std-docs/blob/main/list.md), [`Map<K, V>`](https://github.com/tsootr/std-docs/blob/main/map.md), [`Set<T>`](https://github.com/tsootr/std-docs/blob/main/set.md), `[T; N]`, `Range<T>` |
| owning and sharing | `Box<T>`, `Rc<T>`, `Arc<T>`, `Weak<T>`, `Cell<T>` ([std/sync](https://github.com/tsootr/std-docs/blob/main/sync.md)) |
| tasks | `Task`, `Spawner`, `Sender`, `Receiver` |
| time | `Time`, `Instant`, `Duration` ([std/time](https://github.com/tsootr/std-docs/blob/main/time.md)) |

There is no `T?` (R2204) and no way to take a value out of an `Option` without saying what happens when it is missing:

```tsootr
val port: Option<Int> = none;
println("{port ?? 8080}");
if port is some(n) { println(n); }
// Output: 8080
```

## Core traits

Operators and the language itself work through traits. The table in R2212 says what each `impl` has to give. The simple types, tuples and arrays have them from the compiler (R2215, R2216).

`Ord` and `Hash` require `Eq`, and `Error` requires `Show` and `Debug` (R2213).

## Showing values

`"{x}"` is text for the users of a program, and `"{x:?}"` text for its authors (R2218). `Debug` puts texts between quotes, and shows characters that nobody could see (R2220).

```tsootr
val name = "Ann\t";
println("{[name]:?} {some(2.0)} {1500ms}");
// Output: ["Ann\t"] some(2.0) 1.5s
```

All forms are in R2219.

## Derives

A derive writes the implementation that everybody would write by hand (R2222):

| Derive | Each field needs | Special |
|---|---|---|
| `Eq`, `Copy` | the same trait (R2227) | |
| `Ord`, `Hash` | the same trait | the type also has `Eq` (R2230) |
| `Debug` | `Debug` | shows the whole value (R2223 to R2225) |
| `Default` | `Default`, or a default value (R2228) | an enum gives its first variant without data (R2229) |
| `Show` | | only for an enum without data (R2226) |
| `Plain` | to be plain | see [memory](memory.md#plain-types-and-copies) |

```tsootr
@derive(Eq, Ord, Debug, Copy) struct Version { major: Int, minor: Int }
val old = Version { major: 1, minor: 9 };
val new = Version { major: 2, minor: 0 };
println("{old < new} {new:?}");
// Output: true Version { major: 2, minor: 0 }
```

`Show` is written by hand for everything else, because only a person knows what users should read.

## Functions that end the program

`panic`, `todo` and `unreachable` have the type `Never`, so they fit in every branch (R2209). `assert(condition, message)` panics when the condition is false (R2211).
