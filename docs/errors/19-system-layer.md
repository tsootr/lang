# Errors about system code and calls of C

The rules are in [the system layer](../rules/19-system-layer.md), [calling C](../rules/25-calling-c.md) and [programs without an operating system](../rules/26-programs-without-a-system.md).

### E1901

`@system` or an import of `std/sys` in a package without `[system] code = true`, or in a single file. A dependency that contains system code and isn't named in `allow`. `@builtin`, or an import of `std/runtime`, outside the standard library. Inside the standard library, `@builtin` on a name the compiler doesn't know, or on a method of a type that isn't built in. Also a `@system` function that is used outside a `@system` block, and the same for reading a field that shares its place (R1939) with others.

```text
error[E1901]: only a package with `[system] code = true` can contain system code
  help: add it to `tsootr.toml`, or use a package that hides the system code
error[E1901]: `acme/virtio` contains system code, and `kernel` doesn't allow it
  help: after a review, write `allow = ["acme/virtio"]` in the section `[system]`
```

- Rules: R1901, R1902, R1905, R1906, R1908, R1909, R1911, R1939, R1945, R2207, R2602, R2630, R2640, R2642, R2647

### E1902

A type of the system layer (`sys.Ptr<T>`, `sys.Library`, …) in the signature of a public function that isn't `@system`.

```text
error[E1902]: the signature of the public function `page` has an address
  help: hide the address in a type with private fields, or mark the function with `@system`
```

- Rules: R1913

### E1905

A `@system` block, function or `impl` without a text that begins with `Safety:`. Before a block or an `impl`, a comment says why it is right. In the documentation of a function, it says what the caller has to make sure of.

```text
error[E1905]: this `@system` block has no `Safety:` comment
  help: write `// Safety: …` before it, and say why nothing can go wrong here
```

- Rules: R1912

### E1906

A program for a target without an operating system uses something that the target doesn't have: tasks, functions that wait, a system call or a C function, or memory when no function supplies it. The error shows the calls that lead there. Also a call of `sys.start_value()`, of an instruction of the processor or of `sys.interrupt_entry` in a program for another target.

```text
error[E1906]: `none-x64` has no tasks
  --> src/main.tsr:12:5
  note: `main` calls `work`, which starts a task
```

- Rules: R2605, R2612, R2618, R2634, R2643

### E1907

A function with `@supplies` that has another form than the runtime needs, or that allocates memory. A program for a target without an operating system that has no function for its panics, or two functions that supply the same.

```text
error[E1907]: the program has no function that reports a panic
  help: write `@supplies(panic) fn show_panic(report: sys.PanicReport) -> Never`
```

- Rules: R2620, R2623, R2626, R2629, R2631

### E1908

A function with `@interrupt` that has another form than an interrupt needs, or that allocates memory. Also `sys.interrupt_entry` with something else than the name of such a function.

```text
error[E1908]: `on_timer` can't allocate, because an interrupt enters it
  --> src/timer.tsr:12:5
   = note: the calls: `on_timer`, `note_time`
```

- Rules: R2641, R2643, R2649

### E1903

`@extern` or `@blocking` where it isn't allowed: in a package without `[interop] c = true`, in the standard library, or on something other than a function of a module without a body, type parameters and `fails`. Also a function without a body and without `@extern`, and a wrong name of a C function.

```text
error[E1903]: only a package with `[interop] c = true` can call C
```

- Rules: R0404, R2501, R2502, R2503, R2504, R2505

### E1904

A parameter or a result of a C function has a type that C can't take.

```text
error[E1904]: a C function can't take a `List<Int>`
```

- Rules: R2508, R2509, R2513, R2530
