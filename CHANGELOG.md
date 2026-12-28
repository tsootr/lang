# Change log

What changed in the language, the standard library and the compiler, for each [version](docs/rules/30-versions.md). The newest one is at the top. *Next version* has the changes that aren't published yet.

## Next version

### Added

- `tsootr build --release` makes a [release build](docs/reference/tool.md#building), which checks no [contract](docs/rules/17-contracts.md#checking) and warns about each `todo()` that the program can reach. An optimiser makes the program faster. So far, it keeps fewer variables in memory.
- The capability `Programs` of [std/os](https://github.com/tsootr/std-docs/blob/main/os.md#other-programs-command-capability-programs) starts other programs, with `Command`. `Std` includes it, and so does a `main` without a clause.
- `fs.set_executable`, and `executable` in `Metadata`.

### Corrected

- `build`, `run` and `test` show what the [lints](docs/rules/29-tool.md#lints) found, like `check`.
- An operator whose left side leaves, as in `{ return; } == 1`, and a sum that begins with a block, as in `(if c { 1 } else { 2 }) + 3;`, are accepted.
- A use after a move is also found where the value is never needed, as in `[a.x, panic("b")]`.

## 0.0.1

28 December 2026.

The first version. The [core](docs/rules/30-versions.md#the-core) is frozen from here on. The [grammar](https://github.com/tsootr/reference/blob/main/grammar.md#changes-since-version-0) lists the changes of the syntax that came before.
