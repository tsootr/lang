# The compiler in Tsootr

A compiler of [Tsootr](https://github.com/tsootr/tsootr/blob/main/README.md) that is written in Tsootr itself, the standard library, and the documents that define the language.

The compiler is at its beginning. It reads every form of the language, and goes the whole way from a text to an executable for Linux on x86-64, but it can compile only a small part: functions, structs, `Int`, `Bool`, variables, `if`, `while`, operators and `println`, in packages with any number of modules. The other parts come [step by step](https://github.com/tsootr/bootstrap/blob/main/docs/internals/plans/core-self-hosting-os.md#stage-h-the-compiler-in-tsootr). Until then, use [bootstrap](https://github.com/tsootr/bootstrap), which is written in Rust and also builds this one.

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
| [tools/compare/](tools/compare/) | the program that compares this compiler with `bootstrap` |

## Building and testing

`tsootr` is the one of `bootstrap` here. `TSOOTR_STD` tells both compilers to use the library of this repository. The work folder of `compare` is outside every package.

```bash
export TSOOTR_STD="$PWD/std"

tsootr build                      # target/debug/tsootr
tsootr test                       # the tests of each stage
target/debug/tsootr check a.tsr   # the errors of a program
target/debug/tsootr check .       # the errors of a package or workspace
target/debug/tsootr build a.tsr   # target/debug/a

cd tools/compare
tsootr build
target/debug/compare "$(command -v tsootr)" ../../target/debug/tsootr programs /tmp/compare
```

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
4. **The comparison** gets a program that breaks the rule in every way you can think of, and that comes close without breaking it.

## Adding a form of the language

The example is `while`.

1. **The rules**, as above, and the [grammar](docs/reference/README.md#grammar) ([R0252](docs/rules/R0252.md) and [R0254](docs/rules/R0254.md)).
2. **The syntax:** its words in [token.tsr](src/syntax/token.tsr), its node in [node.tsr](src/syntax/node.tsr), and how it is read in the file beside it with similar forms, here [control.tsr](src/syntax/control.tsr). A form that contains itself is read through `nested`, so that its depth has a limit. `tsootr fmt` needs to know its layout: a row in `shape` of [layout.tsr](src/fmt/layout.tsr).
3. **The two cases:** one in `Expr` of [forms.tsr](src/syntax/forms.tsr), which [view_expressions.tsr](src/syntax/view_expressions.tsr) makes from the node, and one in `ExprKind` of [typed.tsr](src/check/typed.tsr).
4. **The errors of the compiler** now name every place that has to decide something: its type in `check`, its parts in `typed.tsr`, and its steps in `lower`. A form that SIR can already say needs nothing after that. `while` is made of blocks, so `lir` and `x64` didn't change, and in `own` only the words of an error.
5. **The tests of the syntax:** [view_expressions_test.tsr](src/syntax/view_expressions_test.tsr) writes the form again from its case, and [syntax_test.tsr](src/syntax/syntax_test.tsr) shows that each mistake in it is one error.
6. **The comparison** gets one program that runs, and one for each kind of mistake.

The [change log](CHANGELOG.md) says what each version changed.

## Changing the standard library

A module, its page in `docs/std` and the code of the compiler that uses it belong into one commit. The tests of the library are in [bootstrap](https://github.com/tsootr/bootstrap/blob/main/README.md#testing-another-standard-library), which can run them with this folder.

## Licence

[MIT](LICENSE-MIT) or [Apache 2.0](LICENSE-APACHE), as you choose.
