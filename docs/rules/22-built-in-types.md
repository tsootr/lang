# Built-in types

The types and traits that the language itself knows, how their values are shown, and what a derive writes. The [reference](../reference/built-in-types.md) explains these rules with examples. The methods of each type are in the [standard library](https://github.com/tsootr/std-docs/blob/main/README.md).

## Types

### R2201 The number types

| Types | Bytes | Values |
|---|---|---|
| `Int8`, `Int16`, `Int32`, `Int`, `Int128` | 1, 2, 4, 8, 16 | whole numbers with a sign |
| `UInt8`, `UInt16`, `UInt32`, `UInt`, `UInt128` | 1, 2, 4, 8, 16 | whole numbers from 0 |
| `Float32`, `Float` | 4, 8 | IEEE 754 |
| `Float16`, `BFloat16` | 2 | floats for GPU and model data; the processor computes them as `Float32` |
| `F8E4M3`, `F8E5M2` | 1 | floats for model data; they are stored, and converted to compute |

### R2202 Three types have a second name

`Int64` is `Int`, `UInt64` is `UInt`, and `Byte` is `UInt8`. Each pair is one type.

### R2203 The other simple types

| Type | Bytes | Values |
|---|---|---|
| `Bool` | 1 | `true`, `false` |
| `Char` | 4 | a Unicode scalar value |
| `Duration` | 8 | nanoseconds, with a sign |
| `()` | 0 | `()` |
| `Never` | 0 | none |

### R2204 There is no short form for `Option`

`T?` isn't a type.

- Error: E0002

### R2205 `Result` isn't plain

Also when its parts are.

- Error: E0302
- See: R0304

### R2206 The prelude needs no import

The types, traits and functions of the [prelude](https://github.com/tsootr/std-docs/blob/main/prelude.md) are available in every file.

- See: R0138

### R2207 Only the standard library declares built-in items

`@builtin` marks what the compiler implements or looks for. It stands only in the standard library, and only on the names that the compiler knows.

- Error: E1901

### R2208 How a built-in item is declared

A type has no fields: `@builtin pub struct Int;`. A method that the compiler implements has no body: `@builtin pub fn len(self) -> Int;`.

- See: R0404

## Functions that never return

### R2209 `panic`, `todo` and `unreachable` have the type `Never`

`panic(msg)` stops with a message. `todo(msg)` marks code that isn't written yet, and `unreachable(msg)` code that can't run. Both panic when they are reached, and their message can be left out.

- See: R0202, R2009

### R2210 A release build warns about `todo`

- Planned: `tsootr build --release` doesn't warn yet.

### R2211 `assert` panics when its condition is false

Its second argument, a message, can be left out.

## Core traits

### R2212 The traits that the language uses

| Trait | An `impl` gives | Used by |
|---|---|---|
| `Eq` | `fn eq(self, other: Self) -> Bool` | `==`, `!=` |
| `Ord` | `fn cmp(self, other: Self) -> Ordering` | `<`, `<=`, `>`, `>=`, sorting |
| `Hash` | `fn hash(self, mut h: Hasher) -> ()` | the keys of a map, the items of a set |
| `Show` | `fn show(self) -> Str` | `"{x}"` |
| `Debug` | `fn debug(self) -> Str` | `"{x:?}"`, the messages of tests |
| `Copy` | `fn copy(self) -> Self` | `.copy()` |
| `Plain` | nothing; only by a derive | implicit copies |
| `Default` | `fn default() -> Self` | |
| `Drop` | `fn drop(mut self) -> ()` | the end of a value |
| `Send` | nothing; the compiler decides | tasks |
| `Error` | nothing; `source` and `code` have defaults | `fails` |
| `Iterator` | `type Item;` `fn next(mut self) -> Option<Self.Item>` | `for` |
| `Iterable` | `type Iter: Iterator;` `fn iter(self) -> Self.Iter` | `for` |
| `From<T>` | `fn from(own x: T) -> Self` | `try`, literals |
| `TryFrom<T>` | `type Error;` `fn try_from(own x: T) -> Self fails Self.Error` | |
| `Parse` | `type Error;` `fn parse(s: Str) -> Self fails Self.Error` | `s.parse<T>()` |
| `Add<R = Self>`, `Sub`, `Mul`, `Div`, `Rem` | `type Output = Self;` `fn add(self, other: R) -> Self.Output`, and `sub`, `mul`, `div`, `rem` | `+ - * / %` |
| `Neg` | `fn neg(self) -> Self` | `-x` |
| `Index<K>` | `type Output;` `fn index(self, key: K) -> Self.Output` | `x[k]` |
| `Contains<T>` | `fn contains(self, x: T) -> Bool` | `x in value` |

An `Ordering` is `Less`, `Equal` or `Greater`.

- Error: E0605

### R2213 Some traits require others

`Ord` and `Hash` require `Eq`, and `Error` requires `Show` and `Debug`.

- Error: E0604
- See: R0604

### R2214 Equal values have equal hashes

When `a == b`, `hash` gives the same for both. The compiler can't check this for an `impl` that is written by hand.

- Why: a map finds a key by its hash first.

### R2215 What the simple types implement

The compiler implements these traits for them:

| Types | Traits |
|---|---|
| integer types | `Eq`, `Ord`, `Hash`, `Show`, `Debug`, `Copy`, `Plain`, `Default`, `Add`, `Sub`, `Mul`, `Div`, `Rem`; those with a sign also `Neg` |
| float types | the same as integers with a sign, without `Hash` |
| `Bool`, `Char` | `Eq`, `Ord`, `Hash`, `Show`, `Debug`, `Copy`, `Plain`, `Default` |
| `Duration` | the same as `Bool`, and `Add`, `Sub`, `Neg` |

- Error: E0604

### R2216 A tuple or an array implements what its items do

This holds for `Eq`, `Ord`, `Hash`, `Show`, `Debug`, `Copy`, `Plain` and `Default`.

- Error: E0604

### R2217 `Never` implements every trait

- Why: it has no value, so no method can be called on one.

## How values are shown

### R2218 `"{x}"` uses `Show`, and `"{x:?}"` uses `Debug`

- Error: E0604

### R2219 How the values of the prelude are shown

| Value | `"{x}"` | `"{x:?}"` |
|---|---|---|
| an integer | `42`, `-7` | the same |
| a float | the shortest form that reads back exactly, always with a `.` or an exponent: `2.0`, `1e-9` | the same |
| `Bool` | `true` | `true` |
| `Char` | `a` | `'a'` |
| `Str` | the text itself | `"a\"b"`, quoted and escaped |
| `Duration` | a short form: `1.5s`, `250ms`, `2h3m` | the same |
| `Time` | RFC 3339 in UTC: `2026-01-01T00:00:00Z` | the same |
| `()` | `()` | `()` |
| a list, an array | `[a, b]` | with `Debug` of the items |
| `Map` | `[k: v, k2: v2]`, and `[:]` when empty | with `Debug` of keys and values |
| `Set` | `{a, b}` | with `Debug` of the items |
| a tuple | `(a, b)` | with `Debug` of the parts |
| `Option` | `some(x)`, `none` | with `Debug` of the value |
| `Result` | `ok(x)`, `err(e)` | with `Debug` of the value |

### R2220 `Debug` escapes what a reader can't see

This holds for `Str` and `Char`:

| Character | Shown as |
|---|---|
| `"` in a `Str`, `'` in a `Char` | `\"`, `\'` |
| backslash | `\\` |
| line feed, tab, carriage return, NUL | `\n`, `\t`, `\r`, `\0` |
| any other control character (up to U+001F, and U+007F to U+009F) | `\u{1b}`, in hexadecimal with small letters and no zeros in front |

Every other character is shown as it is. `term"…"` and the formatters of the log use the same escapes for the values in their text ([term](https://github.com/tsootr/std-docs/blob/main/term.md#styles-styled-and-term)).

- Why: the result can be pasted back into code, and can't change a terminal.

### R2221 A secret is shown as `***`

This holds for `Show` and `Debug` of the types that keep secrets, such as `SecretKey` and `PasswordHash`.

- Planned: with [std/crypto](https://github.com/tsootr/std-docs/blob/main/crypto.md).

## Derives

### R2222 `@derive` writes an implementation

It gives the type the traits that it names.

- See: R0608

### R2223 The derived `Debug` of a struct

It shows `Name { field: value, … }` in the order of the declaration, a tuple struct as `Name(value, …)`, and a struct without fields as `Name {}`.

### R2224 The derived `Debug` of an enum

It shows the variant without the name of the type: `Variant`, `Variant(field: value, …)` or `Variant(value, …)`.

### R2225 Values inside use their own `Debug`

So the whole value is shown: `User(Create(CreateUser { email: "ada@example.com", admin: true }))`.

### R2226 `Show` is derived only for an enum without data

It shows the name of the variant.

- Error: E0603
- Why: a text for users is a decision that a derive can't make.

### R2227 Every field implements the derived trait

This holds for `Eq`, `Ord`, `Hash`, `Debug`, `Copy` and `Default`.

- Error: E0604
- Except: R2228
- See: R0305, for `Plain`

### R2228 A derived `Default` uses the default of a field

A field with a default value in the declaration needs no `Default` of its type.

### R2229 A derived `Default` of an enum

It gives the first variant without data. An enum without one can't derive it.

- Error: E0604

### R2230 A derive doesn't bring the traits that it requires

A type that derives `Ord` or `Hash` also implements `Eq`, and one that derives `Error` also `Debug`, by a derive or by hand.

- Error: E0604
- See: R2213

### R2231 A generic type has a derived trait when its arguments have it

`@derive(Eq)` on `Pair<T>` gives `impl<T: Eq> Eq for Pair<T>`. A derived `Error` requires `Show` and `Debug` of the arguments. Lengths don't count.

- Error: E0604
- See: R0307, for `Plain`

### R2232 A field of an associated type needs a bound

A field of type `I.Item` needs one on the type itself: `where I.Item: Debug`.

- Error: E0604
