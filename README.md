# Tsootr

Tsootr is a programming language, with its compiler, its standard library and its documentation. Start with [Getting started](https://github.com/tsootr/book/blob/main/01-getting-started.md).

The compiler is being built. It checks, runs and formats programs, and builds them for Linux on x86-64.

| Repository | What is in it |
|---|---|
| [bootstrap](https://github.com/tsootr/bootstrap) | the compiler and the tools, written in Rust, and how they are built |
| [std](https://github.com/tsootr/std) | the standard library, written in Tsootr |
| [book](https://github.com/tsootr/book) | the book: learn the language, in order |
| [reference](https://github.com/tsootr/reference) | the exact rules of the language |
| [std-docs](https://github.com/tsootr/std-docs) | the pages of the standard library |
| [examples](https://github.com/tsootr/examples) | example programs |
| [tests](https://github.com/tsootr/tests) | a test for each rule of the reference |
| [editors](https://github.com/tsootr/editors) | support for editors |
| [ages](https://github.com/tsootr/ages) | a game engine, which comes later |
| tsootr | this page, and later the compiler written in Tsootr |

To build the compiler and check a program, with Rust installed:

```console
$ git clone --recurse-submodules https://github.com/tsootr/bootstrap
$ cd bootstrap
$ cargo build
$ cargo run -- check examples/traits/eq.tsr
```

## The compiler in Tsootr

A compiler written in Tsootr will have its place here. The language comes first ([plan](https://github.com/tsootr/bootstrap/blob/main/docs/internals/plans/core-self-hosting-os.md#stage-h-the-compiler-in-tsootr)). It will be a package like any other, and each of its parts a module:

```text
tsootr.toml
src/
  main.tsr
  syntax/      imported as `~/syntax`
```

## Licence

[MIT](LICENSE-MIT) or [Apache 2.0](LICENSE-APACHE), as you choose.
