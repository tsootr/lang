# The tool `tsootr`

One program is the compiler, the build system, the formatter and the test runner. This page lists its commands. The exact rules are in [the tool](../rules/29-tool.md) (`R29xx`).

## Commands

The full command set below is the language specification and is not implemented
by every compiler. In this repository, the self-hosted compiler in `src/main.tsr`
currently supports only `check`, `build`, `fmt`, and `dump`; `tsootr test` and the
other commands in the table require the bootstrap compiler.

| Command | What it does |
|---|---|
| `tsootr check [path] [--format json]` | reports every error, without building (R2918) |
| `tsootr build [path]` | writes the programs of a package (R2907) |
| `tsootr fmt [paths] [--check]` | formats files (R2928) |
| `tsootr dump sir\|lir [path]` | shows the intermediate code |
| `tsootr dump tokens [file]` | shows the tokens of a source file |
| `tsootr dump tree [file]` | shows the syntax tree of a source file |
| `tsootr dump example [file]` | shows the syntax tree of a documentation example |

The specification also has `tsootr run`, `test`, `new`, `explain`, `expand`, `audit`,
and `parse`, plus package-management and development commands. This repository's
compiler refuses commands outside the implemented list (R2930); use the bootstrap
compiler while those commands are pending.

## Flags

| Flag | For | Effect |
|---|---|---|
| `--bin <name>` | `build`, `dump lir` | chooses one program of the package |
| `--format json` | `check`, `dump` | one JSON object for each line (R2921) |
| `--check` | `fmt` | reports which files differ without changing them (R2928) |
| `--std` | `check`, `dump` | includes the standard library in checking |

The self-hosted implementation currently reads `--format json` and `--format text`
for `check`, `--bin <name>` for `build` and `dump lir`, `--std` for library-aware
checking, and `--check` for formatting. The other flags in the language specification
require a compiler that implements those commands.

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
