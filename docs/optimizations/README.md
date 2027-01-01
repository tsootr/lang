# Optimisations

What the compiler changes so that a program runs faster, and why no program notices it. A release build does the same as a debug build without contracts ([R2914](../rules/R2914.md)).

How a page is built is in the [conventions](../conventions.md). To propose an optimisation, start with the [template](template.md). An idea that was rejected keeps its page, with the reason in its history.

## Passes of the optimiser

They run in release builds, each one several times if others give it new work. `--without=<name>` leaves one out.

- [Z0001](Z0001.md) Put small functions into their callers
- [Z0002](Z0002.md) Join blocks that follow each other
- [Z0003](Z0003.md) Name the variable behind an address
- [Z0004](Z0004.md) Leave out steps whose results nothing needs
- [Z0005](Z0005.md) Split structs into their fields
- [Z0006](Z0006.md) Keep variables out of memory
- [Z0007](Z0007.md) Work out what is known already
- [Z0008](Z0008.md) Leave out checks that can't fail
- [Z0009](Z0009.md) Jump to where a jump leads in the end

## Loops

- [Z0010](Z0010.md) Count in a loop over a range
- [Z0011](Z0011.md) Go through `enumerate()` without a copy of the list

## Arithmetic, texts and memory

- [Z0012](Z0012.md) Divide by a known number without a division
- [Z0013](Z0013.md) Compare texts eight bytes at once
- [Z0014](Z0014.md) Take a text with one part as it is
- [Z0017](Z0017.md) Rotate bits with one instruction
- [Z0015](Z0015.md) Leave out the protection of shared memory without threads
- [Z0016](Z0016.md) Keep values in registers
- [Z0018](Z0018.md) Multiply two words with one instruction
