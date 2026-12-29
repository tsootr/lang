# Change log

What changed in the language, the standard library and the compiler, for each [version](docs/rules/30-versions.md). The newest one is at the top. *Next version* has the changes that aren't published yet.

## Next version

### Added

- The [layout of `tsootr fmt`](docs/rules/31-layout.md) has rules.
- `tsootr build --release` makes a [release build](docs/reference/tool.md#building), which checks no [contract](docs/rules/17-contracts.md#checking) and warns about each `todo()` that the program can reach. An optimiser makes the program faster. So far, it keeps fewer variables in memory.
- The capability `Programs` of [std/os](docs/std/os.md#other-programs-command-capability-programs) starts other programs, with `Command`. `Std` includes it, and so does a `main` without a clause.
- `fs.set_executable`, and `executable` in `Metadata`.
- The [standard library](std/README.md) and its [pages](docs/std/README.md) are in the repository `lang`.
- [std/toml](docs/std/toml.md) reads and writes TOML files.

### Corrected

- A type or trait that another module hides is an error also when it is written with its module, as in `p: shapes.Hidden` ([R1222](docs/rules/12-modules.md#r1222-who-can-see-an-item)). It was accepted before.
- A member of a workspace without a package is an error also when the workspace is a package itself ([R1250](docs/rules/12-modules.md#r1250-each-member-of-a-workspace-has-a-package)).
- The arguments of a type are checked also where the type stands behind an alias, as in `type Many<T> = List<Shown<T>>`, and where an alias is one of them ([R2324](docs/rules/23-generics.md#r2324-an-alias-needs-no-bounds)). Some wrong types were accepted before.
- Some wrong operators are errors: `+%`, `-%` and `*%` on numbers with a fraction, a variable `Float` times a `Duration`, and `n *= 2s` and `d /= 2s`, whose results don't fit the variable ([R2124](docs/rules/21-numbers-and-operators.md#r2124----and--wrap-around), [R2129](docs/rules/21-numbers-and-operators.md#r2129-an-integer-times-a-duration-scales-it)). A literal that is too large for one of the small floats, such as `Float16`, is one, too ([R2105](docs/rules/21-numbers-and-operators.md#r2105-a-literal-fits-its-type)).
- What isn't the name of a derive in `@derive(…)`, such as `List<Int>` or `5`, is an error ([R1326](docs/rules/13-compile-time.md#r1326-the-names-of-derives-are-only-in-derive)). It was ignored before.
- An import with an empty list, `import ~/users.{};`, is an unused import ([R1216](docs/rules/12-modules.md#r1216-an-import-that-the-file-doesnt-use-is-an-error)).
- A mistake in `tsootr.toml` is one error, and doesn't lead to others.
- A loop in the action of a `defer` works also when a panic runs the action, and the loop declares a value that is dropped.
- `../lib` can be a member of a workspace.
- `tsootr build` and `run` end with the code 2 if the package has no program to build.
- `tsootr fmt` keeps the code as it is when comments stand in unusual places. After a `/* … */` with several lines, it could write spaces into the middle of a line, and it could write `pub(pkg,)`.
- A type, a trait or another declaration inside a function is an error, except for a function ([R0464](docs/rules/04-functions.md#r0464-no-other-declaration-can-be-inside-a-function)). It was accepted before, but nothing could use it.
- A reserved word can be a name behind `?.` as well: `child?.spawn()`.
- `pub` before a declaration in a function is an error also behind an attribute ([R1249](docs/rules/12-modules.md#r1249-a-declaration-in-a-function-has-no-pub)).
- `tsootr fmt` writes no space in `child.spawn()` and `fn none()`, where the name is a reserved word.
- `tsootr fmt` ends a line before each `|` of a long pattern, as before other operators ([R3135](docs/rules/31-layout.md#r3135-a-line-begins-with-the--between-patterns)), and doesn't follow links to directories.
- `build`, `run` and `test` show what the [lints](docs/rules/29-tool.md#lints) found, like `check`.
- An operator whose left side leaves, as in `{ return; } == 1`, and a sum that begins with a block, as in `(if c { 1 } else { 2 }) + 3;`, are accepted.
- A use after a move is also found where the value is never needed, as in `[a.x, panic("b")]`.
- Some patterns that had no meaning are errors:
  - an alternative or a range that never matches, as in `1 | 1` and `5..1` ([R0225](docs/rules/02-expressions.md#r0225-an-arm-that-can-never-run-is-an-error));
  - two `..` in a list, `Cash()` for a variant without fields, and `Coin.Cash` for a value of another enum ([R0230](docs/rules/02-expressions.md#r0230-what-a-pattern-matches));
  - a field that a pattern names twice, and a `..` before other fields ([R0231](docs/rules/02-expressions.md#r0231-a-pattern-names-every-field-or-ends-with-)).
- Two texts in a `match` that are written differently, such as `"a"` and `"\u{61}"`, are the same pattern.
- A `match` with a range for every value of a type, such as `0..=99` and `100..=255` for `UInt8`, needs no `_`.
- A `match` on a list, whose arms look at the start and at the end, could be accepted although a longer list had no arm.

## 0.0.1

28 December 2026.

The first version. The [core](docs/rules/30-versions.md#the-core) is frozen from here on. The [grammar](https://github.com/tsootr/reference/blob/main/grammar.md#changes-since-version-0) lists the changes of the syntax that came before.
