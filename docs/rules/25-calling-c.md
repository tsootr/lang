# Calling C

How a package calls functions of a C library. The [reference](../reference/calling-c.md) explains these rules with examples, and [std/interop](https://github.com/tsootr/std-docs/blob/main/interop.md) has the types for text and objects of C. This part isn't frozen, and can change with every version.

## Declarations

### R2501 `@extern(c, "name")` declares a function of C

The name has ASCII letters, digits and `_`, and doesn't start with a digit.

- Error: E1903

### R2502 A package asks for calls of C

`[interop] c = true` in its `tsootr.toml` allows `@extern`. A single file can't have it, and the standard library doesn't use it.

- Error: E1903

### R2503 A function of C is declared in a module

It doesn't stand in an `impl`, a trait or another function.

- Error: E1903

### R2504 What a declaration of C can't have

It has no type parameters, no `comptime` parameters and no `fails`.

- Error: E1903

### R2505 `@extern` and a body exclude each other

A function without a body has `@extern`.

- Error: E1903

### R2506 A function of C is used like any other

It can be `pub`, have `with`, default values and contracts, and be a value. It has `with` when it reads or writes something outside the program.

### R2507 The author answers for the declaration

- Why: the compiler can't see the function of C, and a wrong declaration can damage any memory.

## Types

### R2508 What a parameter of C can be

| Parameter | What C gets |
|---|---|
| an integer of up to 64 bits, `Float`, `Float32`, `Bool` | the number (R2510) |
| `Str`, `Bytes` | two arguments: the address of the first byte, and the number of bytes (`size_t`) |
| `CStr` | the address of the text, which ends with a zero byte |
| `Handle<T>` | the address that C gave |
| `Option<CStr>`, `Option<Handle<T>>` | the same, and the null address for `none` |
| `mut` a number or `Bool` | the address of the variable, which C can change |
| `mut BytesBuilder` | two arguments: the address of the first byte, and the number of bytes. C can change them |
| `mut Option<Handle<T>>` | the address of a variable for an address or null, which C can change |

- Error: E1904

### R2509 What a function of C can return

A number of R2508, `Bool`, `()`, `Option<CStr>` or `Option<Handle<T>>`. The null address becomes `none`. The text of a `CStr` is copied.

- Error: E1904

### R2510 The numbers of C

They are those of 64-bit Linux:

| Tsootr | C |
|---|---|
| `Int8`, `Int16`, `Int32` | `signed char`, `short`, `int` |
| `Int`, `Int64` | `long`, `long long`, `ssize_t` |
| `Byte`, `UInt16`, `UInt32` | `unsigned char`, `unsigned short`, `unsigned int` |
| `UInt`, `UInt64` | `unsigned long`, `unsigned long long`, `size_t` |
| `Float32`, `Float` | `float`, `double` |
| `Bool` | `bool` |

An `enum` is an `Int32` or a `UInt32`, and a `char` that is a number is an `Int8`.

### R2511 The address of bytes is never null

This holds for `Str`, `Bytes` and `BytesBuilder` without bytes, too.

### R2512 C changes only the bytes of the builder

Bytes that a `mut BytesBuilder` shares with other values are copied before the call.

### R2513 No parameter of C is `own`

- Error: E1904
- Why: C never owns a value of Tsootr.

## Libraries

### R2514 `libs` names the libraries

`libs = ["libz.so.1"]` in `[interop]`, by the names that the system knows, without a directory. It needs `c = true`. `libc.so.6` needs no entry.

- Error: E1204

### R2515 The system loads the libraries when the program starts

Building doesn't need them. When a library or function is missing, the program doesn't start.

### R2516 Only a program that can call C needs a library

Every other program is static.

### R2517 A function with several versions is the one that C takes

### R2518 An object file leaves the functions open

After `tsootr build --emit=obj`, another linker finds them, also in a static library. `libs` has no effect there.

### R2519 Calls of C work with glibc on Linux

From version 2.34 on.

## Calls

### R2520 C runs on a stack of the thread

It has 8 MiB, and isn't that of the task.

### R2521 A call of C stops its worker

It runs no other task until the function returns.

- Except: R2522

### R2522 `@blocking` is for functions of C that take long

The call runs on another thread, and only its task waits. At most 64 such calls and calls for files run at once.

### R2523 A `@blocking` function keeps nothing for its thread

- Why: two calls of one task can run on different threads.

### R2524 A cancelled task waits for its call of C

It stops at the next place where it waits.

- See: R0943

### R2525 A program with C ends like one in C

What the C library still holds for its output files is written first.

## What C has to keep

The author of the package makes sure of these.

### R2526 C doesn't keep an address of a value

An address of a `Str`, `Bytes`, `CStr`, `BytesBuilder` or `mut` variable isn't used after the function returned.

### R2527 C changes only what is `mut` or its own

### R2528 Several tasks can use one `Handle` at once

When the library doesn't allow that, the package gives only one task access, for example with a method that takes `mut self`.

### R2529 C returns normally

It doesn't leave the call with `longjmp` or an exception of C++.

### R2530 C can't call a function of Tsootr

- Error: E1904
- Planned: functions as arguments of C.

## Running and testing

### R2531 A program that can call C is compiled to run

`tsootr run` does this by itself.

### R2532 A test that can call C is a process of its own

It runs in the directory of the package. When C stops the process, only this test fails.

### R2533 A compiled test has one worker

A test with the capability `Clock` can have more, with the variable `TSOOTR_WORKERS`.

- See: R2448

### R2534 C can't run during compilation

- Error: E1302
