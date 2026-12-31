# The tool `tsootr`

What `tsootr.toml` says and what the commands do. The [reference](../reference/tool.md) lists the commands. They aren't frozen, and can change with every version; the format of `tsootr.toml` is.

## `tsootr.toml`

### R2901 The sections of `tsootr.toml`

It is written in TOML.

| Section | Field | Value |
|---|---|---|
| `[package]` | `name` | required: the path of the package (R1233). Segments of lowercase letters, digits, `_`, `-` and `.`, each beginning with a letter or digit, with `/` between them |
| | `version` | required: three numbers, `1.2.0` |
| | `edition` | required: `"2026"` |
| | `license`, `description` | texts |
| `[dependencies]`, `[dev-dependencies]` | the path of a package | a version (R2903), `{ version = "2.1", features = ["tls"] }`, or `{ path = "../shapes" }` |
| `[[bin]]`, for each program | `name` | required: letters, digits, `_`, `-` and `.`, not beginning with `.` |
| | `main` | required: the file with `main`, seen from the package |
| `[build]` | `targets` | names of targets |
| | `std_features` | optional parts of the standard library |
| | `release.lto` | `true` or `false` |
| | `comptime_steps` | R1305; without it 100000000 in `lang`, whose steps are smaller, and 10000000 in `bootstrap` |
| `[image]` | `address`, `load_address`, `stack` | R2603 |
| `[gpu]` | `targets` | the code for GPUs |
| `[system]` | `code`, `allow` | R1901, R1902 |
| `[interop]` | `c`, `libs` | R2502, R2514 |
| `[lints]` | the name of a lint | `"allow"`, `"warn"` or `"deny"` |
| `[workspace]` | `members` | directories of packages; `*` at the end means every one there |

- Error: E1204

### R2902 `[package]` is required

- Error: E1204
- Except: a file with `[workspace]` that describes no package.

### R2903 A version of a dependency has one to three numbers

`"1.4"` accepts every `1.x.y` from `1.4.0` on.

- Error: E1204

### R2904 The programs of a package

Each `[[bin]]` is one, and their names differ. Without any, the package has one program with its own name, if a module declares `main`.

- Error: E1204

### R2905 The modules of a package are under `src/`

`src/` itself is the module `~`. When the `main` of a program is elsewhere, the files beside it are a module that nobody can import. A directory whose name begins with `.` isn't a module.

### R2906 `*_test.tsr` files are only for tests

They belong to their module when tests are compiled.

## Building

### R2907 `tsootr build` checks, then writes the programs

They are in `target/debug/`. It takes a package or a file, and `--bin <name>` chooses one program.

### R2908 `--emit=obj` writes an object file

It contains the standard library, begins at `_start`, and can't be moved when the program starts: a linker needs `-no-pie`.

### R2909 `--strip` leaves out what a debugger needs

The program does the same, and a panic still shows its lines.

### R2910 `--target` chooses the system of the program

`linux-x64` is the default, and `none-x64` has [no system](26-programs-without-a-system.md).

- Planned: `linux-arm64`, `macos-arm64`, `macos-x64`, `windows-x64` and `wasm32-wasi`.

### R2911 The same source gives the same program

It is equal byte for byte, with the same version of `tsootr` and the same flags, in whatever directory it is.

- Why: everybody can build a published program again and compare.

### R2912 `--release` builds a faster program

It is in `target/release/`, or `target/none-x64/release/`.

### R2913 A release build checks no contract

So `--contracts` can't be used with it.

### R2914 A release build does the same otherwise

It has the same output, the same panics with the same reports, and the same order of destruction as with `--contracts=none`. Only what depends on time or memory can differ.

### R2915 A release build reports the same errors

It also warns about each `todo()` that the program can reach.

### R2916 `gdb` shows a program by its source

It shows lines, variables and calls. A variable without a value, for example after it was moved, is `<optimized out>`. Each worker is a thread.

### R2917 A program has a script that shows its values

With it, `gdb` writes them as Tsootr does, once the directory is allowed in the settings of `gdb`.

## Checking and running

### R2918 `tsootr check` reports every error

It takes the package of the current directory or of one above it, or that of a path. In a workspace, it checks every member. A file outside a package is checked alone, and one inside that belongs to no module is refused.

### R2919 A check includes the tests

These are the `*_test.tsr` files of the modules.

### R2920 Errors of the grammar are reported alone

Names and types are checked once every file can be read.

### R2921 `--format json` writes one object for each error

It goes to standard output, and nothing else does. Without it, the errors are a text on standard error.

### R2922 The exit status of a command

It is 0 without errors, 1 with errors, and 2 when the command couldn't run. Warnings don't change it.

### R2923 `tsootr run` checks and runs a program

What stands after `--` is for the program, whose exit status it gives.

### R2924 `tsootr run` and a built program do the same

In `lang`, `run` builds the program and starts it. `bootstrap` uses its interpreter, which is slower, except for system code and calls of C.

### R2925 `--contracts` chooses the contracts that are checked

`all` is the default for `build`, `run` and `test`; `pub` and `none` check fewer.

- See: R1737

### R2926 `tsootr test --docs` tests the examples of documentation

It compiles each `tsootr` block, runs it and compares the output. Such a block can mix imports, declarations and statements. A `no_run` block isn't run, and a `compile_fail` block has to give its error.

### R2927 `tsootr test --json` writes one object for each test

| Field | Value |
|---|---|
| `name`, `file`, `line` | the full name and the place |
| `status` | `"passed"`, `"failed"`, `"flaky"` or `"skipped"` |
| `time_ms` | how long it ran |
| `failures` | the assertions that didn't hold, each with `assertion`, `file`, `line` and `values` |
| `ended_by` | the error or panic that ended it, or `null` |
| `input` | the smallest input of a property test that fails, with `values`, `number`, `steps` and `seed`, or `null` |
| `reason` | why it was skipped, or `null` |
| `output` | what it wrote |

With `--docs`, an object is for a block, and has `file`, `line`, `status`, `time_ms` and `failures`.

### R2928 `tsootr fmt` writes the one layout

It takes files and directories, and without them the current directory. In a directory, hidden ones, `target` outside `src`, and links to directories are left out. `--check` changes nothing, and lists the files that differ.

- See: R0102

### R2929 `TSOOTR_STD` names another standard library

It is a directory with its sources, for working on them.

### R2949 The standard library is beside the compiler

If the program is `tsootr/0.2.0/bin/tsootr`, the sources are in `tsootr/0.2.0/std`. So each version finds its own library, also through a link to the program.

- Except: R2929
- Planned: until then, a `tsootr` contains its library, or needs `TSOOTR_STD`.
- Why: the sources can be read, and no version uses the library of another.

### R2930 A command that isn't built is refused

## `tsootr audit --system`

### R2931 The list has each mark of system code

A `@system` function, block or `impl`, also inside each other, in the order of files and lines. It has the place, the name, and the `Safety:` text up to the first empty line, or that there is none.

- See: R1915

### R2932 The list has every package with system code

It has the package or the members of the workspace, and what they depend on, but not what only tests need. A package that isn't in `allow` is marked as "not allowed". A file outside a package is refused.

### R2933 The list counts the lines of system code

A line counts if a part of a `@system` block is on it. Lines with only spaces and comments don't count.

### R2934 Tests and the standard library are left out

`--std` lists the standard library instead.

### R2935 The list needs files that can be read

Other errors don't matter.

- Error: E0002, E1204

### R2936 The list as JSON

Each mark is an object, and each package after its marks:

| Object | Field | Value |
|---|---|---|
| mark | `kind` | `"function"`, `"block"` or `"impl"` |
| | `package`, `file`, `line` | the place |
| | `name` | the function, the one around a block, or the text of the `impl`; or `null` |
| | `safety` | the text, or `null` |
| package | `kind` | `"package"` |
| | `package`, `version` | its path and version |
| | `allowed` | whether everything that needs it allows it |
| | `functions`, `blocks`, `impls` | how many it has |
| | `lines`, `system_lines` | how many lines |

## `tsootr audit --caps`

### R2937 The list has the capabilities of a program

It has each capability that `main` requires, with the first place that does, and the package through which. `--bin` and `--target` are those of `build`.

- See: R1038

### R2938 The list compares them with the `with` of `main`

What is declared and not used is marked. Without a `with`, it shows one that is enough.

### R2939 The list has the packages that need no capability

These are the ones with system code or functions of C, except those that only tests need and the standard library.

- See: R1044

### R2940 The program has no errors

Otherwise, they are reported instead of the list.

### R2941 The list as JSON

| Object | Field | Value |
|---|---|---|
| capability | `kind` | `"capability"` |
| | `program`, `target` | the program |
| | `name` | such as `"Fs"` |
| | `declared`, `used` | whether `main` names it and uses it |
| | `file`, `line`, `through` | the place and the package, or `null` |
| package | `kind` | `"package"` |
| | `package`, `version` | its path and version |
| | `system_code`, `c` | what it has |

## Lints

### R2942 A lint reports what is probably a mistake

Every command that checks a program runs them.

### R2943 A lint has a level

`allow` says nothing, `warn` warns, and `deny` is an error. `[lints]` sets it for the package.

### R2944 The lints and their levels

| Lint | Level | Reports | Rule |
|---|---|---|---|
| `unread-variable` | warn | a variable that nothing reads | R2946 |
| `prefer-val` | warn | a `mut` that never changes | R2947 |
| `unused-label` | warn | a label that nothing names | R0264 |
| `deprecated` | warn | a use of something with `@deprecated` | R1350 |
| `needless-catch` | warn | a `catch` that nothing needs | R0731 |
| `needless-try` | warn | a `try` that nothing needs | R0716 |
| `needless-errdefer` | warn | an `errdefer` in code that can't fail | R2023 |
| `unnamed-literal-arg` | warn | a `true` or a number without a name in a call | R0420 |
| `pub-error-type` | warn | `fails Error` in a library | R0753 |
| `large-plain` | deny | `@derive(Plain)` on more than 64 bytes | R0312 |
| `committed-only` | deny with `CI`, otherwise allow | `@only` on a test | R2438 |
| `unchecked-block` | warn | a `bench` or `fuzz` | R2739 |

- Planned: `dead-store`, `panic-on-absence`, `lock-across-io`, `float-money`, `gpu-unproven-write`, `secret-branch`, `raw-archive`, `raw-html`, `raw-xml`, `shadowed-trait-method`, `missing-docs` and `ambiguous-angle`.

### R2945 `[lints]` names only lints that exist

One that isn't built yet is an error, too.

- Error: E1204, E0003

### R2946 What `unread-variable` reports

It is about variables of `val` and `mut`. Assigning isn't reading. A read counts even where it can never run, as after a `return`. A name with `_` at the start isn't reported, nor a variable whose type has `Drop`.

- Lint: `unread-variable`

### R2947 What `prefer-val` reports

It is about a `mut` that nothing assigns again, changes in part, or lends to a `mut` parameter.

- Lint: `prefer-val`

### R2948 Lints leave out the code of derives

- See: R1243
