# Errors about capabilities

The rules are in [capabilities](../rules/10-capabilities.md).

### E1001

A function calls code that requires a capability, without declaring it in `with` or providing it with `using`. The message shows the chain of calls.

```text
error[E1001]: `fetch_rates` requires capability `Net`
  help: add `with Net` to the signature of `fetch_rates`
```

A `subscript` can't have a `with` clause. Do the work that needs the capability in a method, or provide the capability with `using`. A `comptime fn` can't have one either, because code that runs during compilation has no capabilities (R1303).

Creating a value can require a capability too, when an `impl` block of its type has a `with` clause (R1022):

```text
error[E1001]: creating `TempFile` requires capability `Stdio`
  help: add `with Stdio` to the signature of `create`
```

The implementations of the system, such as `SystemFs`, can be named only where the real capability is held: in `main` and in an `@integration` test (R1040):

```text
error[E1001]: `load` can't use `SystemFs`: only `main` and `@integration` tests hold the real `Fs`
  help: call `Fs`, which is what the caller provides
```

- Rules: R0435, R0952, R0966, R1002, R1006, R1007, R1008, R1021, R1022, R1031, R1034, R1035, R1036, R1038, R1039, R1040, R1042, R1303, R2613
- Example: [chapter 12](https://github.com/tsootr/book/blob/main/12-capabilities.md#rules)

### E1002

An `impl` block has a `with` clause but implements no trait, or its type isn't a struct or an enum of the same module.

```text
error[E1002]: `with` is written on an `impl` of a trait only
  help: write it on the functions that need it
```

- Rules: R0457, R1001, R1026, R1049
- Example: [chapter 12](https://github.com/tsootr/book/blob/main/12-capabilities.md#rules)

### E1003

A `test` has a `with` clause, but not the attribute `@integration`. Other tests run without real files, network or clock, so that they give the same result on every machine.

```text
error[E1003]: only an `@integration` test can hold a capability
  help: provide a fake with `using`, or mark the test with `@integration`
```

- Rules: R1032
- Example: [chapter 11](https://github.com/tsootr/book/blob/main/11-testing.md#http-and-integration-tests)
