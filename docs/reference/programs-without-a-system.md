# Programs without an operating system

Kernels, boot loaders and programs of small devices. This page explains the rules and shows one example for each idea. The exact rules are in [programs without an operating system](../rules/26-programs-without-a-system.md) (`R26xx`). Such a program contains [system code](system-layer.md).

`tsootr build --target none-x64` builds one (R2601). It is ordinary Tsootr, but nothing answers a system call, gives memory or shows a panic. The program supplies that itself:

```tsootr fragment
import std/sys;

/// Starts here. `sys.start_value()` is what the loader left for the program.
fn main() -> Never {
    val memory = Memory.found_by(sys.start_value());
    …
}

/// Safety: only the runtime calls it.
@system
@supplies(pages)
fn more_pages(size: Int) -> Option<sys.PtrMut<Byte>> { … }

@supplies(panic)
fn show_panic(report: sys.PanicReport) -> Never {
    report.lines(fn(line) { serial_line(line); });
    sys.halt()
}
```

## What works

Everything that is only computation works (R2611): the same collections, closures, contracts and `isolate`. Without `@supplies(pages)`, nothing can allocate, and the compiler shows the calls that lead to an allocation (R2618). Tasks, `sleep` and files need a system (R2612). A capability needs an implementation of the program, given with `using` (R2613).

Only code that the program reaches is looked at (R2614). So a package can keep its logic apart from the device and test it on this computer (R2615).

## Interrupts

An interrupt leaves the running code at any instruction and enters a function with `@interrupt` (R2641). The program writes its address into the table of the processor (R2643):

```tsootr fragment
@interrupt
fn on_timer(at: sys.Interrupted) -> () {
    // Safety: the memory exists once, and every access to it is atomic.
    @system { _ = sys.atomic_add<UInt>(sys.static_of<Ticks>(), 1); }
    end_of_interrupt();
}

fn fill(mut table: InterruptTable) -> () {
    table.set(32, sys.interrupt_entry(on_timer));
}
```

The interrupted code may be allocating or hold a lock. So such a function can't allocate (R2649) and doesn't wait for a lock (R1937).

To use something that an interrupt uses as well, turn interrupts off meanwhile (R2633, R2640):

```tsootr fragment
/// Calls `f` while no interrupt can come.
fn without_interrupts<R>(f: fn() -> R) -> R {
    val were_on = sys.interrupts_off();
    defer {
        // Safety: they were on before, so whoever called this expects them.
        if were_on { @system { sys.interrupts_on(); } }
    }
    f()
}
```
