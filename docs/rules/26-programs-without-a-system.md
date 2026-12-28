# Programs without an operating system

What a kernel, a boot loader or the program of a small device can use, and what it supplies itself. The [reference](../reference/programs-without-a-system.md) explains these rules with examples. The target isn't frozen, and can change with every version.

## The image

### R2601 `--target none-x64` builds a program without a system

The result is an ELF file without libraries, `target/none-x64/debug/<name>`. A package that names only this target in `[build] targets` needs no `--target`.

### R2602 Such a package has system code

- Error: E1901
- See: R1901

### R2603 `[image]` says where the program is in memory

| Field | Value | Without it |
|---|---|---|
| `address` | where it runs: a multiple of 4096, as a text. The whole program is below 2 GiB or in the highest 2 GiB | `"0x100000"` |
| `load_address` | where the loader puts it | `address` |
| `stack` | the size of the first stack in bytes: a multiple of 4096, at least 16384 | `65536` |

- Error: E1204

### R2604 `main` never returns

It takes nothing, returns `Never` and can't fail.

- Error: E0125

### R2605 `sys.start_value()` is what the loader passed

It comes as the first argument of a C function does. Other targets don't have it.

- Error: E1906

### R2606 What the loader prepares

The processor is in 64-bit mode, the image is at its address, memory that the file doesn't fill is 0, interrupts are off, and SSE2 works.

### R2607 The program has its own stack before `main`

A stack that is used up is noticed. The runtime needs 8192 bytes below the limit.

### R2608 No memory below the stack pointer is used

- Why: an interrupt can then use the same stack.

### R2609 A program with several stacks saves three numbers

They are `UInt`s that begin at `sys.stack_limit()`: the limit, how far above it nested values are destroyed in a way that needs less stack (half of the room is right), and how many `drop`s and `defer`s run on the stack. The program saves them when it leaves a stack, and writes them when it comes back, with interrupts off. A new stack starts with 0 as the third.

### R2610 One processor runs the program

`sys.local_of` gives memory that exists once.

## What works

### R2611 Everything that is only computation works

Some of it needs memory (R2617).

### R2612 What needs a system is an error

These are tasks, what waits (channels, `Mutex`, `sleep`, `timeout`), `sys.syscall` and C.

- Error: E1906

### R2613 `main` holds no capability

It can't have `with`, and provides what it needs with `using`.

- Error: E1001

### R2614 Only code that the program reaches counts

- Why: one package can have functions for both kinds of targets.

### R2615 The tests of such a package run on this computer

They can use everything there.

### R2616 `tsootr run` refuses a program without a system

## Memory

### R2617 A function with `@supplies(pages)` gives memory

`fn(size: Int) -> Option<sys.PtrMut<Byte>>`. It is a `@system` function. The size and the address are multiples of 4096. Nobody else uses the memory, and the program doesn't take it back.

### R2618 A program without it can't allocate

The error shows the calls that lead to the allocation. `isolate` and `using` allocate.

- Error: E1906

### R2619 The report of a contract then shows no values

- Why: their text needs memory.

### R2620 The function that gives memory can't allocate

- Error: E1907

### R2621 The runtime uses memory again

### R2622 No memory is a fatal error

The program ends when the function gives `none`.

- See: R2624

## The end

### R2623 A function with `@supplies(panic)` ends the program

`fn(report: sys.PanicReport) -> Never`. Every program has one.

- Error: E1907

### R2624 When it is called

It is called when a panic reaches the end of `main`, after every `defer` and `drop`. After a fatal error, it is called at once: a second panic, a stack that is used up, or no memory.

### R2625 What a report has

`report.lines(f)` calls `f` with each line of the message and of the calls. `report.is_fatal()` says whether the program ended at once.

### R2626 A report doesn't allocate

Neither can the function that shows it. A message of `assert`, `todo` or `unreachable` is cut at 1024 bytes, and a line at 256.

- Error: E1907

### R2627 After a fatal error, the function has its own stack

It has 16 KB. When the function panics itself, the processor stops.

### R2628 At most eight panics wait for each other

This happens with an `isolate` in a `drop` that runs because of a panic. One more is a fatal error.

## Supplied functions

### R2629 The form of a supplied function

It has no type parameters, `with` or `fails`.

- Error: E1907

### R2630 `@supplies` stands in a package with system code

- Error: E1901

### R2631 A program has at most one function for each

It can be in any package of the program.

- Error: E1907

### R2632 On a target with a system, `@supplies` has no effect

## Instructions of the processor

### R2633 `std/sys` has functions for single instructions

| Function | Instruction |
|---|---|
| `port_read<T>(port)`, `port_write<T>(port, x)` | `in`, `out` |
| `read_control(n)`, `write_control(n, x)` | `mov` from and to a control register |
| `read_msr(n)`, `write_msr(n, x)` | `rdmsr`, `wrmsr` |
| `cpuid(leaf, part)` | `cpuid`; the result has the fields `a`, `b`, `c` and `d` |
| `load_gdt(table, size)`, `load_idt(table, size)` | `lgdt`, `lidt`; the size is in bytes |
| `load_segments(code, data)` | puts `code` into `cs`, and `data` into `ds`, `es` and `ss` |
| `load_task(segment)` | `ltr` |
| `forget_page(at)` | `invlpg` |
| `interrupts_off()` | `cli`; says whether interrupts were on |
| `interrupts_on()` | `sti` |
| `wait_for_interrupt()` | `sti` and `hlt` |
| `halt()` | `cli` and `hlt`, for ever |

All but `cpuid`, `forget_page`, `interrupts_off` and `halt` are `@system` functions.

### R2634 Other targets have only `cpuid`

- Error: E1906

### R2635 The number of a control register is known during compilation

It is 0, 2, 3, 4 or 8 for reading, and 0, 3, 4 or 8 for writing.

- Error: E1302

### R2636 A port has `UInt8`, `UInt16` or `UInt32`

- Error: E0604

### R2637 The compiler keeps these instructions in order

It doesn't remove or repeat them, nor move them past each other or past a volatile access.

- Except: a `cpuid` whose result isn't used can be removed.

### R2638 Some instructions are a fence for the compiler

`interrupts_off`, `interrupts_on`, `wait_for_interrupt`, `load_segments` and `write_control` are: what is written before them is in memory when they happen.

- See: R1959

### R2639 `wait_for_interrupt` misses no interrupt

None can come between its two instructions. Interrupts stay on afterwards.

### R2640 `interrupts_on` is a `@system` function

`interrupts_off` isn't.

- Error: E1901
- Why: turning them on lets code run that may use what the caller is changing.

## Interrupts

### R2641 `@interrupt` marks a function for an interrupt

It takes a `sys.Interrupted`, and a `UInt` if the processor gives an error code. It returns `()` or `Never`. It is a function of a module without type parameters, `with` and `fails`.

- Error: E1908

### R2642 `@interrupt` stands in a package with system code

- Error: E1901

### R2643 `sys.interrupt_entry(f)` gives the address for the table

`f` is the name of a function with `@interrupt`. Other targets don't have it.

- Error: E1908, E1906

### R2644 The author answers for the table of interrupts

- Why: the compiler doesn't know which interrupts have an error code.

### R2645 The interrupted code doesn't notice an interrupt

All registers that compiled code uses are saved and given back. Larger ones, such as those of AVX, aren't.

### R2646 `sys.Interrupted` has what the processor saved

`address`, `code_segment`, `flags`, `stack` and `stack_segment`, each a `UInt`.

### R2647 `at.go_on_with(next)` changes where the code goes on

It is a `@system` method. The fields can't be changed in another way.

- Error: E1901

### R2648 The stack of an interrupt isn't checked

The function runs on the stack that the processor chose, and the limit is 0 meanwhile. A stack for interrupts needs a page below it that can't be used.

### R2649 The function of an interrupt can't allocate

A text with values allocates, also in a `panic`. A call of a function value that was stored elsewhere is an error, too.

- Error: E1908
- See: R2041
- Why: the interrupted code may be allocating.

### R2650 A panic in an interrupt is a fatal error

The report shows the calls up to the interrupt, the interrupted address, and the calls that led there. The last part is missing when that code had fewer rights.

- See: R2624

### R2651 The function of an interrupt can be called

`sys.Interrupted.example()` gives an argument, whose fields are 0. So the function can be tested on this computer.
