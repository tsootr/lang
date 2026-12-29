# Capabilities

What code may do outside the program, and who allows it. The [reference](../reference/capabilities.md) explains these rules with examples.

## Declaring

### R1001 A capability is a trait with `capability` before it

`capability trait Name { … }`. The rules of [traits](06-traits.md) hold for it. It has no type parameters and no associated types.

- Error: E1002
- Why: a function names only the capability, so nothing could say which types are meant.

### R1002 The name of a capability stands for its implementation

In code that holds `C`, `C.method(…)` calls the implementation that is provided there. The type of the implementation isn't known, so a method that has type parameters, or that takes a `Self`, can't be called in this way, as with a [trait type](06-traits.md#r0645-every-trait-can-be-a-type).

- Error: E1001, E0608

### R1003 Only a capability can be required or provided

Another name after `with` or `using` is an error.

- Error: E0124

### R1004 `Std` stands for every standard capability

They are `Clock`, `Net`, `Fs`, `Env`, `Rand`, `Log`, `Stdio`, `Process`, `Programs`, `Metrics` and `Gpu`. `Programs` is in `std/os`, and the others are in the prelude.

### R1005 `Gpu`, `Log` and `Metrics` aren't finished

- Planned: `Gpu` has no name yet, and `Log` and `Metrics` have no methods.

### R1049 Tasks can share what a capability stands for

So a capability requires [`Send`](09-tasks.md#r0926-only-a-send-value-goes-from-one-task-to-another) without writing it, and none of its methods has `mut self`. What an implementation changes is in an `Atomic` or a `Mutex`.

- Error: E0604, E1002
- Why: a task uses the implementations of the code that starts it, at the same time as other tasks.

## Requiring

### R1006 A function names the capabilities that it requires

It requires those of everything that it calls. Its `with` clause names each of them, except the ones that a `using` around the call provides. The error shows the chain of calls. No clause names a capability twice, but `with Std, Fs` is allowed.

- Error: E1001, E0203
- Why: the signature says everything that a function can do.

### R1007 A function without `with` requires nothing

It can't read or write anything outside the program, nor use the time or random numbers, except through a value that it is given.

- Error: E1001

### R1008 `fs`, `net`, `env`, `rand` and `log` use their capability

These modules are in the prelude. Their functions call the current implementation, so they require it: `fs.exists(p)` needs `with Fs`.

- Error: E1001

## Providing

### R1009 `using` provides an implementation for a block

`using C = expr { … }` runs the block with `expr` as `C`. Several are separated by commas, each for another capability. The value of the block is the value of the `using`.

- Error: E0203

### R1010 What `using` provides implements the capability

- Error: E0604

### R1011 `Std` can't be provided

Each capability is named.

- Error: E0124

### R1012 The innermost `using` counts

It holds for every call in the block, direct or not.

### R1013 The new implementation can use the old one

`expr` in `using C = expr` is evaluated outside the block, so `C` in it is the implementation from before.

### R1014 `using` with a variable uses the variable itself

The variable keeps its value and can be used after the block. What the implementation changed is visible in it.

### R1015 What keeps an implementation keeps its value alive

A closure or a value can keep the implementation after the block (R1024, R1034). Then the value of the variable lives on as well.

### R1016 A variable that is kept can't be moved out

Moving its value while something keeps it panics. The variable still has its value then.

- Except: R1017

### R1017 A value with nothing to clean up is copied for the block

So it can be moved while something keeps the implementation.

### R1018 A borrowed implementation can't be kept

When `expr` names something that the function only borrows, or a part of a value, and something keeps the implementation, the end of the block panics.

- Except: R1017

### R1019 With other tasks, this panic ends the program

This holds also inside `isolate`.

- See: R1018
- Why: another task may be using the value that a cleanup would destroy.

## Implementations with capabilities

### R1020 An `impl` can name the capabilities of its methods

In `impl Trait for T with C { … }`, the methods with `self` can use `C`. Their callers don't need it.

### R1021 A function without `self` can't use them

- Error: E1001
- Why: it has no value that could keep the implementation.

### R1022 Making such a value requires the capabilities

This holds for each way to make a value of `T`: a literal, a variant, a name without fields, and a constructor that is used as a function. A derive writes functions that hold no capabilities, so `T` can't have `@derive(Default)`, and the `source` of an error gives it no `From` ([R0741](07-errors.md#r0741-deriveerror-writes-error-and-show-from-attributes)).

- Error: E1001

### R1023 The value uses the implementations from where it was made

What is provided where a method is called doesn't matter.

### R1024 The value keeps the implementations alive

They exist as long as a value or a running method keeps them, also after their `using` has ended.

### R1025 A copy keeps the same implementations

So does a value that is moved, converted to a trait type, or sent to a task.

### R1026 Only the `impl` of a trait for a type of the module has `with`

The type is a struct or an enum. The functions of an `impl` without a trait have their own `with`.

- Error: E1002

### R1027 A method requires no more than its trait says

In the `impl` of a trait, a method can't name a capability that the method of the trait doesn't name.

- Error: E0605

### R1028 A capability in the method comes from the caller

When the method of the trait names `C`, it uses the implementation of its caller, even if the `impl` names `C` too.

### R1029 A value that keeps an implementation can be taken apart

The implementation is let go where the variable ends.

- Except: R0331

## Where capabilities come from

### R1030 `main` starts with the implementations of the system

- See: R0150

### R1031 A test holds no capability

- Error: E1001
- Except: R1033

### R1032 Only an `@integration` test names capabilities

- Error: E1003
- Why: other tests give the same result on every machine.

### R1033 An `@integration` test holds the real implementations

It holds those in its `with` clause. A capability that the program declares itself has none.

- Error: E0125

### R1034 A closure keeps the implementations that it needs

They are those of the place where it is created. It keeps no others.

- Error: E1001
- See: R0435

### R1035 A function as a value works like a closure

Its capabilities are required, and kept, where its name is used as a value.

- Error: E1001

### R1036 A task holds the capabilities of its `spawn`

- Error: E1001

### R1037 An example in the documentation holds capabilities

- See: [doc tests](https://github.com/tsootr/bootstrap/blob/main/docs/internals/specs/doc-tests.md#the-environment-of-a-run)

## The rights of a program

### R1038 The `with` of `main` limits the program

Code in `main` that requires another capability is an error, unless a `using` provides it. `with Std` is the same as no clause.

- Error: E1001
- See: R0151

### R1039 Using `main` requires its capabilities

This holds for a call and for `main` as a value.

- Error: E1001

### R1040 The implementations of the system are named only where the capability is real

They are `SystemClock`, `SystemNet`, `SystemFs`, `SystemEnv`, `SystemRand`, `SystemStdio`, `SystemProcess` and `SystemPrograms`. Only the body of `main` and of an `@integration` test can name them, each for the capabilities that it holds.

- Error: E1001
- Except: R1041
- Why: the caller of any other function may have provided something else.

### R1041 Code for tests can name `SystemClock`

That is every test, and every function in a file `*_test.tsr` or in `tests/`.

- Why: the clock of a test is virtual.

### R1042 A target can lack capabilities

Naming one that is missing in the `with` of `main`, or requiring it, is an error. A `main` without a clause holds those that the target has. `linux-x64` has all, and `none-x64` has none.

- Error: E1001

### R1043 What `main` does without a capability

It gets its arguments, reports a panic, and shows the error with which it fails.

### R1044 System code and C aren't checked

They can reach the system without a capability. `tsootr audit --caps` lists the packages that contain any.

### R1048 A program that is started isn't limited

It has the rights that the operating system gives it, whatever capabilities the program has that starts it.

- Why: this is why `Programs` is a capability of its own, and not a part of `Process`.

### R1045 Capabilities are checked only during compilation

The operating system doesn't know them and doesn't enforce them.

### R1046 A function without `with` receives nothing

A capability is passed without a visible parameter, and only to functions that require it.

### R1047 A capability with one implementation costs no indirect call

- Planned: a release build calls the implementation directly where only one is possible.
