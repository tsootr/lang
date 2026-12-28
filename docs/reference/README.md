# The Tsootr reference

The rules of Tsootr, explained and shown with examples, for looking things up. Each page names the [rules](../rules/README.md) by their numbers. To learn the language, read [the book](https://github.com/tsootr/book/blob/main/README.md). The modules are in the [standard library](https://github.com/tsootr/std-docs/blob/main/README.md).

## Pages

### The language

| Page | Contents |
|---|---|
| [Names](names.md) | source files, statements, `val` and `mut`, scopes, the entry point |
| [Expressions and control flow](expressions.md) | `if`, `is`, `guard`, `match` and patterns, loops, indexing |
| [Functions and closures](functions.md) | declarations, arguments, `comptime` parameters, closures, function types |
| [Structs, enums and methods](types.md) | how types are declared, and how they lie in memory |
| [Traits](traits.md) | declaring and implementing them, which method runs, traits as types |
| [Generics](generics.md) | type parameters, bounds, associated types, lengths |
| [Memory](memory.md) | copies, moves, parameter conventions, borrows, destruction, shared values |
| [Errors](errors.md) | `Option`, `fails`, `try`, `catch`, error types, panics |
| [Modules and packages](modules.md) | modules, imports, visibility, packages |
| [Capabilities](capabilities.md) | requiring and providing them, the rights of a program |
| [Tasks](tasks.md) | scopes, what a task uses, cancelling, channels, parallel loops |
| [Compile-time code and attributes](compile-time.md) | `comptime`, reflection, derives, attributes, template literals |
| [Contracts](contracts.md) | conditions of functions and types, and when they are checked |
| [Tests](tests.md) | tests, tables, properties, snapshots |

### Syntax, types and tools

| Page | Contents |
|---|---|
| [Grammar](grammar.md) | the syntax in EBNF, and all words |
| [Literals, numbers and operators](operators.md) | conversions, arithmetic, precedence, operators for your own types |
| [Built-in types](built-in-types.md) | the types and traits that every program has, and how values are shown |
| [The runtime](runtime.md) | tasks, panics, variables of the environment |
| [The tool `tsootr`](tool.md) | commands, flags, `tsootr.toml`, lints |
| [Calling C](calling-c.md) | declaring functions of C, and calling them |
| [The system layer](system-layer.md) | addresses, layouts, the order of accesses |
| [Programs without an operating system](programs-without-a-system.md) | what works without a system, and interrupts |
| [Glossary](glossary.md) | the terms of the documentation |

## Design goals

1. **Developer experience first.** Fast compiles, one tool, one formatter, readable errors, and as few concepts as possible.
2. **Performance without a GC.** Ahead-of-time native code, deterministic destruction, no stop-the-world pauses, and predictable p99 latency.
3. **Safe by construction.** No raw pointers, no null, no data races, no use-after-free. You get these without writing lifetime annotations.
4. **Concurrency is easy.** Code that does I/O looks sequential. Parallelism is one keyword away. Every task has an owner (structured concurrency).
5. **Testability is a language feature.** Tests live next to the code. Side effects are declared in signatures as *capabilities*, so you can swap in fakes without a mocking framework.
6. **Made for humans *and* AI assistants.** There is one obvious way to write things. Signatures are explicit. Nothing is converted implicitly or overloaded. Diagnostics are machine-readable and carry suggested fixes.
7. **Libraries are written in Tsootr.** Everything a web service needs, down to checksums, codecs and cryptography, can be written in the language itself, safely and fast, without C ([18](https://github.com/tsootr/book/blob/main/18-writing-libraries.md)).

## Non-goals

- Systems programming in ordinary code. Kernels and drivers need addresses and a fixed memory layout, which only a package with [system code](system-layer.md#permission-and-marks) has.
- Training machine-learning models in the standard library. GPU support targets running models (inference); training is left to packages ([19](https://github.com/tsootr/book/blob/main/19-gpu-programming.md)).
- Maximum expressiveness: no higher-kinded types, no inheritance, no operator overloading on arbitrary symbols, no text macros.
- Source compatibility with C or C++.
