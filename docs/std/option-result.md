# `Option<T>` and `Result<T, E>`

Two prelude enums for values that may be missing or may hold a failure.

```tsootr fragment
enum Option<T> { some(T), none }
enum Result<T, E> { ok(T), err(E) }
```

- `Option<T>` is a value that may be absent: `map[k]`, `list.get(i)`, `s.find("x")`. A plain `T` is wrapped automatically where an `Option<T>` is expected, so `return user;` works in a function returning `Option<User>`. An `Option<T>` is copied implicitly when `T` is, like `Option<Int>` ([plain types](https://github.com/tsootr/book/blob/main/06-memory.md#plain-types)).
- `Result<T, E>` stores the outcome of a failing call **as a value**, to keep it, pass it around or send it to another task. Functions don't return `Result`: they declare `fails E` ([08](https://github.com/tsootr/book/blob/main/08-errors.md#failing-functions-fails)).

There is no unwrap. To get the value out, handle absence or failure explicitly:

| Situation | Write |
|---|---|
| use a default | `opt ?? default` |
| stop when absent | `val x = opt ?? return;`, `?? continue`, `?? fail .NotFound` |
| branch | `if opt is some(x) { … }`, `guard opt is some(x) else { … }`, `match` |
| chain optional fields | `user?.address?.city` |
| absence is a bug | `opt ?? panic("reason")` (lint `panic-on-absence` asks for the reason) |
| turn a `Result` back into a failing call | `try r.get()` |

```tsootr
val ports = ["web": 8080, "admin": 9000];
val web = ports["web"] ?? 80;                       // a default
val admin = ports["admin"].map(fn(p) => p + 1);     // still an Option
val parsed = Result.of(fn() => "80x".parse<Int>()); // keep a failure as a value
println("{web} {admin} {parsed.is_err()}");
// Output: 8080 some(9001) true
```

Guide: [08 — Errors and optionals](https://github.com/tsootr/book/blob/main/08-errors.md#optionals-optiont).

## `Option<T>` methods

| Signature | Description |
|---|---|
| `fn is_some(self) -> Bool` / `fn is_none(self) -> Bool` | whether a value is present; whether it is absent |
| `fn map<U>(own self, f: fn(own T) -> U) -> Option<U>` | `some(f(x))` for `some(x)`, `none` for `none` |
| `fn and_then<U>(own self, f: fn(own T) -> Option<U>) -> Option<U>` | `f(x)` for `some(x)`, `none` for `none`: chains steps that may each be absent |
| `fn filter(own self, f: fn(T) -> Bool) -> Option<T>` | `none` unless `f` is true |
| `fn map_or<U>(own self, own default: U, f: fn(own T) -> U) -> U` | `f(x)` for `some(x)`, `default` for `none` |
| `fn or(own self, own other: Option<T>) -> Option<T>` | `self` if present, else `other` |
| `fn ok_or<E>(own self, own e: E) -> Result<T, E>` | `ok(x)` for `some(x)`, `err(e)` for `none` |
| `fn or_fail<E: Error>(own self, own e: E) -> T fails E` | same as `opt ?? fail e`, usable in a chain |
| `fn zip<U>(own self, own other: Option<U>) -> Option<(T, U)>` | present only if both are |
| `fn take(mut self) -> Option<T>` | moves the value out and leaves `none` |
| `fn replace(mut self, own x: T) -> Option<T>` | stores `x`, returns the old value |
| `fn iter(self) -> Iter<T>` | zero or one value (`T: Copy`) |

```tsootr
val city: Option<Str> = some("Paris");
println(city.filter(fn(c) => c.len() > 5));
println(city.zip(some(75)));
println(city.and_then(fn(c) => c.chars().first()));
mut slot = some(3);
val taken = slot.take();
println("{taken} {slot}");
// Output:
// none
// some((Paris, 75))
// some(P)
// some(3) none
```

## `Result<T, E>` methods

| Signature | Description |
|---|---|
| `Result.of(f: fn() -> T fails E) -> Result<T, E>` | runs `f` and captures its outcome |
| `fn get(own self) -> T fails E` | the value, or fails with the stored error |
| `fn is_ok(self) -> Bool` / `fn is_err(self) -> Bool` | which variant the result is |
| `fn ok(own self) -> Option<T>` / `fn err(own self) -> Option<E>` | the value or the error as an `Option`, dropping the other |
| `fn map<U>(own self, f: fn(own T) -> U) -> Result<U, E>` | applies `f` to the value of `ok`; an `err` is unchanged |
| `fn map_err<F>(own self, f: fn(own E) -> F) -> Result<T, F>` | applies `f` to the error of `err`; an `ok` is unchanged |
| `fn and_then<U>(own self, f: fn(own T) -> Result<U, E>) -> Result<U, E>` | `f(x)` for `ok(x)`; an `err` is unchanged |
| `fn map_or<U>(own self, own default: U, f: fn(own T) -> U) -> U` | `f(x)` for `ok(x)`, `default` for an `err` |
| `Result.all(own rs: List<Result<T, E>>) -> Result<List<T>, E>` | the first error, or every value |
| `Result.partition(own rs: List<Result<T, E>>) -> (List<T>, List<E>)` | (every value, every error), each in order |

```tsootr
val inputs = ["1", "x", "3"];
val results = inputs.map(fn(s) => Result.of(fn() => s.parse<Int>()));
println(Result.all(results.copy()).is_ok());        // stops at the first error
val (good, bad) = Result.partition(results);
println("{good} and {bad.len()} bad");
println(try inputs[0].parse<Int>() + 1);
// Output:
// false
// [1, 3] and 1 bad
// 2
```

## Traits

Both implement `Eq`, `Ord`, `Hash`, `Debug`, `Copy`, `Data` and `Arbitrary` when their parts do. `Option<T>` implements `Default` (`none`); in JSON it is the value or `null`.

## See also

- [08](https://github.com/tsootr/book/blob/main/08-errors.md) for `fails`, `try` and `catch`, and when to use `Option`, an error or a panic.
- [errors](https://github.com/tsootr/lang/blob/main/docs/reference/errors.md) for the exact rules of `??`, `?.` and `try` on optional values.

## Design rationale

- **No unwrap.** A method that panics on absence makes the risky choice the shortest one to type. With `??`, every place that gets a value out of an `Option` says what happens when it is absent; `?? panic("reason")` is still possible when absence would be a bug, and it carries the reason.
- **`Result` is for storing, `fails` is for returning.** Functions describe failure in their signature, where callers must handle it ([08](https://github.com/tsootr/book/blob/main/08-errors.md#failing-functions-fails)). `Result` exists for the cases where an outcome has to wait: collected in a list, sent to a task, retried later.
- **Automatic wrapping into `Option`.** Writing `some(user)` on every return adds nothing; only `none` needs to be written, because it is the case a reader looks for.
