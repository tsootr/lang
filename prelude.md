# The prelude

The prelude is what every Tsootr file can use without `import`. It is small on purpose: the types almost every program needs, the core traits, a few functions, and the names of the standard capabilities. Everything else is imported from a `std/…` module.

Guide: [10 — Import rules](https://github.com/tsootr/book/blob/main/10-modules-and-packages.md#import-rules).

## Types

| Group | Types | Page |
|---|---|---|
| numbers, `Bool`, `Char`, `()`, `Never` | `Int`, `Int8` … `Int128`, `UInt`, `UInt8` (`Byte`) … `UInt128`, `Float`, `Float32`, `Float16`, `BFloat16`, `F8E4M3`, `F8E5M2` | [built-in types](https://github.com/tsootr/lang/blob/main/docs/reference/built-in-types.md#overview); their methods: [math](math.md#integers) |
| text and bytes | `Str`, `StrBuilder`, `Char`, `Bytes`, `BytesBuilder` | [str](str.md) |
| absence and failure | `Option<T>`, `Result<T, E>` | [option-result](option-result.md) |
| collections | `List<T>`, `Map<K, V>`, `Set<T>`, `[T; N]`, `Range<T>` | [list](list.md), [map](map.md), [set](set.md) |
| iteration | `Iterator`, `Iterable`, `Iter<T>` | [iter](iter.md) |
| ownership and sharing | `Box<T>`, `Rc<T>`, `Arc<T>`, `Weak<T>`, `Cell<T>` | [sync](sync.md) |
| concurrency | `Task<T, E>`, `Spawner`, `Sender<T>`, `Receiver<T>`, `TimedOut`, `TaskPanicked`, `Closed`, `Full` | [task](task.md) |
| time | `Time`, `Instant`, `Duration` | [time](time.md) |
| paths | `Path` | [fs](fs.md#path) |
| hashing | `Hasher` (what `Hash` implementations write into) | [hash](hash.md#hasher-and-the-hash-trait) |
| reflection and derives, only during compilation | `Type`, `TypeKind`, `Field`, `Variant`, `Code`, `Impl` | [attributes](https://github.com/tsootr/lang/blob/main/docs/reference/compile-time.md#types-as-values) |
| errors | `Error` (the catch-all error type), `Utf8Error`, `ParseIntError`, `ParseFloatError`, `ParseBoolError` | [08](https://github.com/tsootr/book/blob/main/08-errors.md), [str](str.md#errors) |

## Traits

`Eq`, `Ord` (with `Ordering`), `Hash`, `Show`, `Debug`, `Copy`, `Plain`, `Default`, `Drop`, `Send`, `Error`, `Iterator`, `Iterable`, `From`, `TryFrom`, `Parse`, `Add`, `Sub`, `Mul`, `Div`, `Rem`, `Neg`, `Index`, `Contains`. Their required methods are listed in [built-in types](https://github.com/tsootr/lang/blob/main/docs/reference/built-in-types.md#core-traits), and each has an example in [`examples/traits/`](https://github.com/tsootr/examples/blob/main/README.md#standard-traits).

## Functions

| Signature | Description |
|---|---|
| `print<T: Show>(x: T) -> () with Stdio`, `println<T: Show>(x: T) -> () with Stdio`, `eprintln<T: Show>(x: T) -> () with Stdio` | write a value as `"{x}"` shows it to standard output or error |
| `assert(cond: Bool, msg: Str = "") -> ()` | panics if `cond` is false; for invariants in production code |
| `panic(msg: Str) -> Never` | stops the current task with a panic: for bugs, never for expected failures ([08](https://github.com/tsootr/book/blob/main/08-errors.md#panics)) |
| `todo(msg: Str = "") -> Never` | marks unfinished code; `tsootr build --release` warns about it (*planned*) |
| `ident(text: Str) -> Code` | only during compilation: the code of a name, for a `quote`; panics if `text` isn't an identifier ([attributes](https://github.com/tsootr/lang/blob/main/docs/rules/13-compile-time.md#code-in-a-quote)) |
| `unreachable(msg: Str = "") -> Never` | marks code that can't run; panics if it does |
| `discard(own x: T) -> ()` | destroys a value now instead of at the end of its scope |
| `sleep(d: Duration) -> () with Clock` | pauses the current task for `d`; other tasks keep running |
| `timeout(d) { … }`, `race { … }`, `check_cancel()`, `isolate(f)`, `channel<T>(capacity:)` | [task](task.md) |
| `min(own a: T, own b: T) -> T`, `max(own a: T, own b: T) -> T` | `T: Ord` |

In tests, the `expect…` functions are also in scope ([testing](testing.md#assertions)).

## Capabilities and their module aliases

| Capability | Lowercase alias for free functions | Page |
|---|---|---|
| `Clock` | (use `Time.now()`, `sleep`) | [time](time.md) |
| `Net` | `net` | [net](net.md), [http](http.md) |
| `Fs` | `fs` | [fs](fs.md) |
| `Env` | `env` | [os](os.md#environment-env-capability-env) |
| `Rand` | `rand` | [os](os.md#randomness-rand-capability-rand) |
| `Log` | `log` | [log](log.md) |
| `Stdio` | (use `println`, `io.stdin()`) | [io](io.md) |
| `Process` | (use `os.next_signal`, `exit`) | [os](os.md) |
| `Metrics` | (use metric definitions) | [metrics](metrics.md) |
| `Std` | all of the above | [12](https://github.com/tsootr/book/blob/main/12-capabilities.md#standard-capabilities) |

`log.info(…)` is the same as `Log.info(…)`: the alias calls the implementation currently provided for the capability.

## See also

- [built-in types](https://github.com/tsootr/lang/blob/main/docs/reference/built-in-types.md) for the core traits and how values are shown.
- [modules](https://github.com/tsootr/lang/blob/main/docs/reference/modules.md#imports) for the import rules.
- [std/README](README.md) for every other module.

## Design rationale

- **A small prelude.** Every name in the prelude is a name a reader must know without seeing an import. Keeping it to the types and functions nearly every file uses means that any other name can be traced to an `import` line at the top of the file.
- **Your names win.** A declaration or import named like a prelude item (`max`, `log`, `Path`) hides it in its scope, with no error or warning. So adding a name to the prelude never breaks existing code; new names also arrive only with a new edition ([modules](https://github.com/tsootr/lang/blob/main/docs/rules/12-modules.md#editions)).
- **Capabilities by name, implementations by import.** `Clock` and `fs` are in the prelude because signatures mention them everywhere; the real and fake implementations (`SystemClock`, `FakeClock`) are imported where they are wired in.
