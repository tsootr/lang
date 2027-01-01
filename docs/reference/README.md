# The Tsootr reference

How each part of the language is used, with its forms and examples, for looking things up. Each page has a number, and names the [rules](../rules/README.md) behind it. To learn the language, read [the book](https://github.com/tsootr/book/blob/main/README.md). The modules are in the [standard library](../std/README.md), and the terms in the [glossary](glossary.md).

How a page is built is in the [conventions](../conventions.md). To add one, start with the [template](template.md).

## Names

How a program is written down and how things in it are named.

- [L0001](L0001.md) Statements and blocks
- [L0002](L0002.md) The style of a name
- [L0003](L0003.md) Variables
- [L0004](L0004.md) Types that are left out
- [L0005](L0005.md) Scopes
- [L0006](L0006.md) The entry point

## Expressions

Conditions, patterns, loops and indexing.

- [L0007](L0007.md) The value of an expression
- [L0008](L0008.md) The order of evaluation
- [L0009](L0009.md) Tests with `is`, and `guard`
- [L0010](L0010.md) `match`
- [L0011](L0011.md) Patterns
- [L0012](L0012.md) Loops
- [L0013](L0013.md) Labels of loops
- [L0014](L0014.md) Arrays of one value
- [L0015](L0015.md) Indexing

## Functions

Declarations, arguments and closures.

- [L0016](L0016.md) Declaring a function
- [L0017](L0017.md) Recursion without a growing stack
- [L0018](L0018.md) Arguments
- [L0019](L0019.md) `comptime` parameters
- [L0020](L0020.md) Closures
- [L0021](L0021.md) What a closure does with the variables around it
- [L0022](L0022.md) Closures in a chain
- [L0023](L0023.md) Function types

## Types

How a program declares its own types.

- [L0024](L0024.md) Structs
- [L0025](L0025.md) Structs with fields by position, or without fields
- [L0026](L0026.md) Variants
- [L0027](L0027.md) Methods
- [L0028](L0028.md) The layout of a struct

## Traits

What types have in common.

- [L0029](L0029.md) Declaring and implementing a trait
- [L0030](L0030.md) One implementation for each type
- [L0031](L0031.md) Which method runs
- [L0032](L0032.md) Traits as types

## Generics

Code that works for many types.

- [L0033](L0033.md) Type parameters and bounds
- [L0034](L0034.md) Associated types
- [L0035](L0035.md) Type arguments
- [L0036](L0036.md) Lengths

## Memory

How Tsootr knows who owns a value, who may use it, and when it is destroyed.

- [L0037](L0037.md) Values and their owners
- [L0038](L0038.md) Plain types and copies
- [L0039](L0039.md) Moves
- [L0040](L0040.md) Moves out of patterns
- [L0041](L0041.md) Parameter conventions
- [L0042](L0042.md) Borrows
- [L0043](L0043.md) Projections
- [L0044](L0044.md) Exclusivity
- [L0045](L0045.md) Destruction
- [L0046](L0046.md) `drop`
- [L0047](L0047.md) `defer` and `errdefer`
- [L0048](L0048.md) Initialisation
- [L0049](L0049.md) Shared ownership
- [L0050](L0050.md) Reading through `SinglePtr`, `SharedPtr` and `SyncSharedPtr`
- [L0051](L0051.md) Functions that don't allocate

## Errors

How a program deals with what is missing and what goes wrong.

- [L0052](L0052.md) Three kinds of trouble
- [L0053](L0053.md) Optional values
- [L0054](L0054.md) Failing functions
- [L0055](L0055.md) `catch`
- [L0056](L0056.md) `Result`
- [L0057](L0057.md) Error types
- [L0058](L0058.md) Errors as HTTP responses
- [L0059](L0059.md) Panics

## Modules

How code is divided, and what each part sees of the others.

- [L0060](L0060.md) Modules
- [L0061](L0061.md) Imports
- [L0062](L0062.md) Visibility
- [L0063](L0063.md) Packages

## Capabilities

What code may do outside the program.

- [L0064](L0064.md) Requiring a capability
- [L0065](L0065.md) Providing another implementation
- [L0066](L0066.md) A value that needs a capability
- [L0067](L0067.md) The rights of a program

## Tasks

How parts of a program run at the same time.

- [L0068](L0068.md) A scope waits for its tasks
- [L0069](L0069.md) What a task uses
- [L0070](L0070.md) When a task fails
- [L0071](L0071.md) Channels
- [L0072](L0072.md) Parallel loops

## Compile time

Code that runs while the program is compiled.

- [L0073](L0073.md) `comptime`
- [L0074](L0074.md) Types as values
- [L0075](L0075.md) Derives
- [L0076](L0076.md) Attributes
- [L0077](L0077.md) Template literals

## Contracts

What a function needs and what it promises, checked while a program is developed.

- [L0078](L0078.md) The three clauses
- [L0079](L0079.md) Contracts with a name
- [L0080](L0080.md) What a condition can do
- [L0081](L0081.md) Contracts of traits
- [L0082](L0082.md) When contracts are checked

## Tests

How a package tests itself.

- [L0083](L0083.md) A test
- [L0084](L0084.md) Tests with many inputs
- [L0085](L0085.md) Snapshots

## Grammar

Every form of the language, in EBNF. What a form means is in the [rules](../rules/README.md). How its text is read, and what happens where it could mean two things, is in [the rules of the grammar](../rules/README.md#grammar).

- [L0086](L0086.md) Tokens
- [L0087](L0087.md) Files and items
- [L0088](L0088.md) The grammar of types
- [L0089](L0089.md) The grammar of statements
- [L0090](L0090.md) The grammar of expressions
- [L0091](L0091.md) The grammar of patterns
- [L0092](L0092.md) Reserved words
- [L0093](L0093.md) Texts
- [L0094](L0094.md) Forms with two meanings

## Numbers and operators

How numbers are written, converted and computed, and how operators combine.

- [L0095](L0095.md) Literals
- [L0096](L0096.md) Conversions
- [L0097](L0097.md) Arithmetic
- [L0098](L0098.md) Precedence
- [L0099](L0099.md) Logic and bits
- [L0100](L0100.md) Symbols with two meanings
- [L0101](L0101.md) Assignment
- [L0102](L0102.md) Operators for your own types

## Built-in types

What is available in every file without an import.

- [L0103](L0103.md) The built-in types
- [L0104](L0104.md) Core traits
- [L0105](L0105.md) Showing values
- [L0106](L0106.md) The derives of the language
- [L0107](L0107.md) Functions that end the program

## Runtime

What a program contains besides its own code.

Every program has a small runtime, which is written in Tsootr: it runs tasks, waits for input and output, gives out memory and reports panics. There is no virtual machine and no garbage collector.

- [L0108](L0108.md) How tasks run
- [L0109](L0109.md) What a panic prints
- [L0110](L0110.md) Variables of the environment

## The tool

One program is the compiler, the build system, the formatter and the test runner.

- [L0111](L0111.md) The commands of `tsootr`
- [L0112](L0112.md) The flags of `tsootr`
- [L0113](L0113.md) `tsootr.toml`
- [L0114](L0114.md) Building
- [L0115](L0115.md) Lints
- [L0116](L0116.md) What a package may do
- [L0117](L0117.md) Another standard library

## Calling C

How a package uses a C library.

- [L0118](L0118.md) Declaring a function of C
- [L0119](L0119.md) What happens while C runs

## System layer

Code that uses addresses and the operating system directly.

The standard library and the runtime are written in Tsootr, without C or assembly. A small part of them talks to the kernel, and it needs what ordinary code can't do: addresses, fixed layouts and system calls. Drivers and kernels need the same.

- [L0120](L0120.md) Permission and marks
- [L0121](L0121.md) Addresses and tasks
- [L0122](L0122.md) Exact layouts
- [L0123](L0123.md) The order of accesses
- [L0124](L0124.md) Testing system code

## Programs without a system

Kernels, boot loaders and programs of small devices.

- [L0125](L0125.md) Building a program without a system
- [L0126](L0126.md) What works without a system
- [L0127](L0127.md) Interrupts

## Design goals

1. **Developer experience first.** Fast compiles, one tool, one formatter, readable errors, and as few concepts as possible.
2. **Performance without a GC.** Ahead-of-time native code, deterministic destruction, no stop-the-world pauses, and predictable p99 latency.
3. **Safe by construction.** No raw pointers, no null, no data races, no use-after-free. You get these without writing lifetime annotations.
4. **Concurrency is easy.** Code that does I/O looks sequential. Parallelism is one keyword away. Every task has an owner (structured concurrency).
5. **Testability is a language feature.** Tests live next to the code. Side effects are declared in signatures as *capabilities*, so you can swap in fakes without a mocking framework.
6. **Made for humans *and* AI assistants.** There is one obvious way to write things. Signatures are explicit. Nothing is converted implicitly or overloaded. Diagnostics are machine-readable and carry suggested fixes.
7. **Libraries are written in Tsootr.** Everything a web service needs, down to checksums, codecs and cryptography, can be written in the language itself, safely and fast, without C ([18](https://github.com/tsootr/book/blob/main/18-writing-libraries.md)).

## Non-goals

- Systems programming in ordinary code. Kernels and drivers need addresses and a fixed memory layout, which only a package with [system code](L0120.md) has.
- Training machine-learning models in the standard library. GPU support targets running models (inference); training is left to packages ([19](https://github.com/tsootr/book/blob/main/19-gpu-programming.md)).
- Maximum expressiveness: no higher-kinded types, no inheritance, no operator overloading on arbitrary symbols, no text macros.
- Source compatibility with C or C++.
