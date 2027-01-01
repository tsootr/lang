# Versions

What a version of Tsootr promises. The language is *frozen* since version 0.0.1: its core changes only in the ways of this page.

## Numbers

### R3001 Everything has one version

The language, the standard library and the compiler have the same one. `tsootr --version` prints it.

### R3002 Before 1.0.0, only the last number grows

Every published version raises it.

### R3003 The change log names each change

The [change log](../../CHANGELOG.md) has them as *Added*, *Corrected*, *Broken* or *Standard library*. A change under *Broken* says why, and how to change a program.

### R3004 From 1.0.0 on, a program keeps working

A later version with the same first number accepts each program of the core, and it does the same.

## The core

### R3005 What belongs to the core

These rules, except those of R3006. The prelude with the names of its capabilities, `std/sync`, the format of `tsootr.toml` and the codes of errors belong to it as well.

### R3006 What doesn't belong to the core

- the other modules of the standard library;
- the methods of the standard capabilities, except those of `Clock`;
- the functions of `std/sys`, and [programs without an operating system](26-programs-without-a-system.md);
- kernels and [calls of C](25-calling-c.md);
- the commands of [`tsootr`](29-tool.md) and what they print;
- the texts of errors and warnings;
- what the [runtime](28-runtime.md) does inside;
- everything that is *planned*.

## Changes of the core

### R3007 The core changes in three ways

- *added*: every program that was accepted still is, and does the same;
- *corrected*: the compiler did something else than a rule says, and now follows it;
- *broken*: a rule changes, and a program is refused or does something else.

### R3008 The core is broken only for a mistake in the language

It is one that can't be corrected in another way, such as a hole in the safety of memory. A review decides about it first.

Before 1.0.0, a name of the core can also change, if the change log has it under *Broken*.

### R3009 A new keyword or prelude name needs an edition

Before 1.0.0, a prelude name can also change without one, if the change log has it under *Broken*.

- See: R1248

### R3010 A new method in the prelude is an addition

A program can notice it, when one of its traits has a method of this name. The change log names each new method.

- See: R0631

### R3011 A new lint that warns is an addition

One that is an error comes with an edition.
