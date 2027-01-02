# The compiler in Tsootr

A compiler of [Tsootr](https://github.com/tsootr/tsootr/blob/main/README.md) that is written in Tsootr itself, the standard library, and the documents that define the language.

It builds programs for Linux on x86-64, and it builds itself. To install it:

```bash
curl -fsSL https://tsootr.org/install.sh | sh
tsootr new hello && cd hello && tsootr run
```

Large parts of the standard library are still planned. An earlier version of this compiler builds it: the [seed](tools/seed/README.md). The first one was built by [bootstrap](https://github.com/tsootr/bootstrap), a compiler in Rust that isn't developed any more.

| Folder | What is in it |
|---|---|
| [src/](src/main.tsr) | the compiler. `main.tsr` begins with a map of it, and each module with a chapter |
| [std/](std/README.md) | the sources of the standard library |
| [docs/std/](docs/std/README.md) | a page for each module of it |
| [docs/conventions.md](docs/conventions.md) | how these documents are written, and what of them is binding |
| [docs/rules/](docs/rules/README.md) | every rule of the language, each on a page with examples |
| [docs/errors/](docs/errors/README.md) | every error code, with the rules behind it |
| [docs/reference/](docs/reference/README.md) | the explanation of the rules, with examples and tables |
| [editors/](editors/README.md) | colours and more for Neovim, Sublime Text, Visual Studio Code and Zed |
| [tools/docs/](tools/docs/) | the program that checks these documents |
| [tools/compare/](tools/compare/) | the program that compares two compilers, or this one with stored answers |
| [tools/partners/](tools/partners/) | tests of programs that need a server, a signal, OpenSSL, `curl`, `gdb` or QEMU |
| [tools/seed/](tools/seed/README.md) | the earlier compiler that builds this one |
| [tools/zones/](tools/zones/) | the program that makes the time zone data of `std/time` |
| [tools/release/](tools/release/install.sh) | the installer, and the script that packs a release |

## Building and testing

The first two lines make this compiler from the seed. `TSOOTR_STD` tells it to use the library of this repository.

```bash
tools/seed/get.sh /tmp/seed
tools/seed/build.sh /tmp/seed     # target/release/tsootr
export TSOOTR_STD="$PWD/std" PATH="$PWD/target/release:$PATH"

tsootr build                      # target/debug/tsootr
tsootr test                       # the tests of each stage
target/debug/tsootr check a.tsr   # the errors of a program
target/debug/tsootr check .       # the errors of a package or workspace
target/debug/tsootr build a.tsr   # target/debug/a
```

`tools/compare/programs` has small programs for everything that a program can do or do wrong. What each of them has to do is in `tools/compare/expected`. The first answers were those on which this compiler and `bootstrap` agreed. The work folder is outside every package.

```bash
cd tools/compare
tsootr build --release
new=../../target/debug/tsootr
target/release/compare expected/debug.txt $new programs /tmp/compare
target/release/compare expected/release.txt $new programs /tmp/compare --release
```

`--store` writes the answers of the compiler into the file instead: first `debug.txt`, then `release.txt`, which has only the programs that do something else in a release build. Read every line that changes. With another compiler in place of the file, both are compared with each other.

A program with the comment `// compare: with 1, 2 and 8 workers` runs in six ways, over `epoll` and `io_uring`, and has to say the same each time.

Programs that need somebody else are in `tools/partners`. Run `tsootr test --integration` there, with the compiler in `TSOOTR` or on the `PATH`. It needs `gcc`, `openssl`, `curl`, `gdb`, `qemu-system-x86_64`, `python3`, and the repositories `examples` and `tests` beside this one. The tests of calls of C, of the options of `tsootr test` and of the checks of system code are there as well. What the commands of `tsootr` print stands in `tools/partners/sessions`, together with programs without an operating system and what a debugger shows, as folders and commands with their output: after a change, `STORE=1 tsootr test --integration sessions` writes it again. Read every line that changes.

## The code

1. A stage is a function: data in, new data and errors out. It doesn't change what another stage has made.
2. Everything has a number in a table, with a type of its own, such as `Id<Expr>`.
3. A `match` that has to handle every form of the language has an arm for each one, so that a new form is an error there. `_` is for code that is about a few forms only.
4. `check` only finds types. A rule that can wait for them is a pass in `rules`.
5. What the compiler knows by name is in a table: known names, operators, lints.
6. An error is made with its code and its rule.
7. A special case names the rule that wants it.

A chapter says what a module is for, and how it is extended. A comment says why, not what.

## Adding a rule

The example is the lint `unread-variable`.

1. **The rule** gets a number and a page in `docs/rules` ([R2946](docs/rules/R2946.md)), with examples that are its tests. An error also needs a page in `docs/errors`. The [conventions](docs/conventions.md) say how a page is written.
2. **The pass** is a function in a file of its own ([unread.tsr](src/rules/unread.tsr)). It reads the typed tree and returns what it found. Its comment names the rule.
3. **The list** in [rules.tsr](src/rules/rules.tsr) gets its name.
4. **The programs of `tools/compare`** get one that breaks the rule in every way you can think of, and that comes close without breaking it.

## Adding a form of the language

The example is `while`.

1. **The rules**, as above, and the [grammar](docs/reference/README.md#grammar) ([R0252](docs/rules/R0252.md) and [R0254](docs/rules/R0254.md)).
2. **The syntax:** its words in [token.tsr](src/syntax/token.tsr), its node in [node.tsr](src/syntax/node.tsr), and how it is read in the file beside it with similar forms, here [control.tsr](src/syntax/control.tsr). A form that contains itself is read through `nested`, so that its depth has a limit. `tsootr fmt` needs to know its layout: a row in `shape` of [layout.tsr](src/fmt/layout.tsr).
3. **The two cases:** one in `Expr` of [forms.tsr](src/syntax/forms.tsr), which [view_expressions.tsr](src/syntax/view_expressions.tsr) makes from the node, and one in `ExprKind` of [typed.tsr](src/check/typed.tsr).
4. **The errors of the compiler** now name every place that has to decide something: its type in `check`, its parts in `typed.tsr`, and its steps in `lower`. A form that SIR can already say needs nothing after that. `while` is made of blocks, so `lir` and `x64` didn't change, and in `own` only the words of an error.
5. **The tests of the syntax:** [view_expressions_test.tsr](src/syntax/view_expressions_test.tsr) writes the form again from its case, and [syntax_test.tsr](src/syntax/syntax_test.tsr) shows that each mistake in it is one error.
6. **The programs of `tools/compare`** get one that runs, and one for each kind of mistake.

The [change log](CHANGELOG.md) says what each version changed.

## Changing the standard library

A module, its page in `docs/std` and the code of the compiler that uses it belong into one commit. The tests of the library are in [bootstrap](https://github.com/tsootr/bootstrap/blob/main/README.md#testing-another-standard-library), which can run them with this folder.

## Licence

[MIT](LICENSE-MIT) or [Apache 2.0](LICENSE-APACHE), as you choose.
