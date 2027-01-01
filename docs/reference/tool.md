# The tool `tsootr`

One program is the compiler, the build system, the formatter and the test runner. This page lists its commands. The exact rules are in [the tool](../rules/README.md#the-tool).

## Commands

| Command | What it does |
|---|---|
| `tsootr new <name> [--lib]` | makes a package with a program that runs, or a library with a test |
| `tsootr check [path] [--format json]` | reports every error, without building (R2918) |
| `tsootr run [path] [-- args]` | checks and runs a program (R2923) |
| `tsootr build [path]` | writes the programs of a package (R2907) |
| `tsootr test [filter]` | runs the tests whose name contains `filter` (R2447) |
| `tsootr test --docs [paths]` | tests the examples in documentation, of `docs/` and `examples/` without a path (R2926) |
| `tsootr fmt [paths] [--check]` | formats files (R2928) |
| `tsootr explain <number>` | prints the page of an error or a rule |
| `tsootr expand <file>` | shows the code that derives generate |
| `tsootr audit --system [path] [--std]` | lists the system code of a package and its dependencies (R2931) |
| `tsootr audit --caps [path]` | lists the capabilities of a program (R2937) |
| `tsootr parse <file> [--tree]` | reports errors of the grammar, or shows the syntax tree |
| `tsootr dump sir\|lir [path]` | shows the intermediate code, for working on the compiler |

*Planned:* `add`, `remove`, `update`, `vendor`, `audit` for known weaknesses, `fix`, `doc`, `lsp`, `repl`, `watch`, `ci`, `bench`, `fuzz`, `equiv`, `query`, `context`, `db`, `wire`, `gen`, `debug` and `gpu`. `tsootr` refuses them (R2930).

## Flags

| Flag | For | Effect |
|---|---|---|
| `--bin <name>` | `build`, `run`, `audit --caps` | chooses one program of the package |
| `--contracts=all\|pub\|none` | `build`, `run`, `test` | which contracts are checked (R2925) |
| `--release` | `build` | a faster program, without contracts (R2912) |
| `--target <t>` | `build`, `audit --caps` | the system of the program (R2910) |
| `--emit=exe\|obj` | `build` | a program or an object file (R2908) |
| `--strip` | `build` | leaves out what a debugger needs (R2909) |
| `--sys-check`, `--no-sys-check` | `run`, `test` | checks each address of system code (R1961) |
| `--format json` | `check`, `audit` | one JSON object for each line (R2921) |
| `--json` | `test` | the same for tests (R2927) |
| `--integration` | `test` | runs `@integration` tests, too (R2437) |
| `--cases <n>`, `--seed <n>\|random` | `test` | how many inputs a property test has, and which |
| `--deterministic` | `test` | a fixed order of tasks, which tests always have today |
| `--update-snapshots` | `test` | stores the snapshots that changed (R2444) |

*Planned* for `test`: `--explore`, `--coverage`, `--mutate`, `--leaks`, `-j` and `--gpu`. *Planned* for `build`: `--panic=abort` and `--alloc=system`.

## `tsootr.toml`

A package has this file in its directory. Every field is in R2901:

```toml
[package]
name = "github.com/acme/billing"
version = "1.2.0"
edition = "2026"

[dependencies]
"github.com/acme/shapes" = { path = "../shapes" }

[lints]
prefer-val = "deny"
```

A package has one program with its own name, or one for each `[[bin]]` (R2904). Its modules are the directories under `src/` (R2905).

## Building

```
$ tsootr build
$ ./target/debug/billing
```

A build with `--release` does the same, only faster and without contracts (R2914). Every build of the same source is equal, byte for byte (R2911).

A program can be examined with `gdb`, by its source (R2916):

```
$ gdb target/debug/billing
(gdb) break main.tsr:12
(gdb) run
(gdb) print total
```

Start it in the directory of the package. To see values as Tsootr writes them (R2917), allow the directory of your projects in `~/.config/gdb/gdbinit`:

```
add-auto-load-safe-path /home/me/projects
```

## Lints

A lint finds code that is allowed and is probably a mistake (R2942). The names and levels are in R2944, and `[lints]` changes a level (R2943).

## What a package may do

`tsootr audit --system` shows each place that the compiler can't check, with the reason why it is right:

```
$ tsootr audit --system
github.com/acme/virtio 1.2.0, not allowed
  ../virtio/src/queue/queue.tsr:41  @system fn Pages.give_back
      `page` came from `take_page`, and nothing uses it any more.
  ../virtio/src/queue/queue.tsr:44  block in Pages.give_back
      the caller answers for `page`, so it can join the free ones.
  ../virtio/src/queue/queue.tsr:80  @system impl Send for Pages
      a `Pages` is the only owner of its memory, which any thread can give back.
  1 function, 1 block, 1 impl; 9 of 212 lines are system code (4%)

1 of 3 packages has system code
```

`tsootr audit --caps` shows what a program can do, and which packages could go round that (R2939):

```
$ tsootr audit --caps
notes 0.1.0, program notes for linux-x64
  Fs     src/main.tsr:12, through github.com/acme/store
  Stdio  src/main.tsr:9
  `main` has no `with` clause; this one is enough: `with Fs, Stdio`

packages that can reach the system without a capability:
  github.com/acme/store 1.2.0  system code
```

## Another standard library

The variable `TSOOTR_STD` names a directory with the sources of another standard library (R2929).
