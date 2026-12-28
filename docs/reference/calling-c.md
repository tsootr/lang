# Calling C

How a package uses a C library. This page explains the rules and shows one example for each idea. The exact rules are in [calling C](../rules/25-calling-c.md) (`R25xx`), and the types for text and objects of C in [std/interop](https://github.com/tsootr/std-docs/blob/main/interop.md). [Chapter 18](https://github.com/tsootr/book/blob/main/18-writing-libraries.md#when-c-is-still-needed) of the book says when this is the right choice.

## Declaring a function

The package asks for it and names the libraries (R2502, R2514):

```toml
[interop]
c = true
libs = ["libz.so.1"]
```

Then it declares the functions (R2501):

```tsootr fragment
@extern(c, "compressBound")
fn compress_bound(size: UInt) -> UInt;

@extern(c, "crc32_z")
fn crc32(start: UInt, data: Bytes) -> UInt;
```

`data` becomes two arguments of C: an address and a length (R2508). The compiler can't see the function of C, so the author answers for the declaration (R2507) and for what C does (R2526 to R2529). A `with` clause tells the callers what it does outside the program (R2506).

Wrap the functions in a small ordinary module. An object of C is a `Handle` in a struct that releases it in `drop`.

## When it runs

The system loads the libraries when the program starts (R2515), so building needs neither them nor a C compiler. A program without calls of C stays static (R2516).

While C runs, its worker does nothing else (R2521). A function that waits, or takes longer than about a millisecond, is `@blocking` (R2522).

Each test that can call C is a process of its own (R2532). If C destroys something, only this test fails.
