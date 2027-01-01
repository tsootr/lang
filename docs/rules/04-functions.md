# Functions and closures

How functions are declared and called, and what a closure does with the variables around it. The [reference](../reference/functions.md) explains these rules with examples. How a parameter borrows or takes its argument is in [owning and borrowing](03-memory.md#parameters).

## Declarations

### R0401 A function writes its types

It writes the type of every parameter and the return type, also `-> ()`. Types are never inferred across the border of a function.

- Error: E0002
- Why: a signature says all that a caller has to know, and a change inside a function can't break its callers.

### R0402 The clauses of a function have an order

After the return type stand, each at most once: `fails`, `with`, `where`. Then follow any number of `requires` and `ensures`.

- Error: E0002

### R0403 A body is a block or one expression

It is `{ … }`, or `=> expr;`.

- Error: E0002

### R0404 A function without a body is declared elsewhere

It ends with `;`, and stands only in a trait, for a C function with `@extern`, or for a function of the standard library with `@builtin`.

- Error: E1903

### R0405 A name means one function

There is no overloading.

- Error: E1210
- Why: a call says which function it means without a search through the types of its arguments.

### R0406 Functions can be declared inside functions

Such a function is visible from its declaration to the end of the block.

- Error: E0121, E0124

### R0464 No other declaration can be inside a function

This means types, traits, `impl`, constants, contracts, derives and tests.

- Error: E0002

### R0407 A nested function doesn't see the variables around it

It sees the names of the file and the functions declared before it, but not the type parameters of the function around it, nor its `Self`. Values come in as arguments, or a closure is used.

- Error: E0124

## Recursion

### R0408 A function can call itself

### R0409 With `@tailrec`, a call to itself is a jump

Each such call is compiled as a jump to the start of the function, so any number of calls needs the memory of one.

### R0410 A `@tailrec` call is the last thing that happens

Only a `return`, a `try` or the end of a block may follow it. No `defer`, `scope` or `using` may be open.

- Error: E0412

### R0411 The variables are destroyed before the jump

Elsewhere, they are destroyed after the call.

### R0412 The arguments of a `@tailrec` call outlive the jump

The argument for a parameter that borrows is the parameter itself, or a value that is copied implicitly. Any other parameter is `own`.

- Error: E0412
- Why: the variables that a borrow would refer to are gone by then.

### R0413 Where `@tailrec` stands

The function calls itself at least once, has no contract, and isn't a method of a `trait` or its default.

- Error: E0412

## Arguments

### R0414 Arguments without a name come first

After them come named arguments, `name: value`, in any order.

- Error: E0203
- Except: R0415

### R0415 A variable can stand for the parameter with its name

After a named argument, `most` means `most: most`: `f(size: 2, most)`.

### R0416 Every parameter gets one argument

A missing argument, one too many, a name that isn't a parameter, and a parameter given twice are errors.

- Error: E0203
- Except: R0417

### R0417 A parameter with a default can be left out

### R0418 A default is computed at each call

It is evaluated where the call stands.

### R0419 The defaults of a trait's method stand in the trait

An `impl` can't declare one.

- Error: E0605

### R0420 A number or a `Bool` in a long call has a name

The lint warns about `true`, `false` or a number without a name, in the call of a function with more than two parameters, not counting `self`. It leaves out:

1. a number that is the first argument;
2. a parameter whose name has one letter, because such a name explains nothing;
3. a call whose last argument is a closure without a name.

The help names the argument and those after it.

- Lint: `unnamed-literal-arg`
- Why: in `open(path, true, false)`, nobody sees what the values mean.

### R0421 What can be called

These are a function, a value of a function type, a tuple struct, and a variant with fields.

- Error: E0205

## `comptime` parameters

### R0422 A `comptime` parameter takes a value known during compilation

This is a literal, a constant or a field of one, a constant of a type such as `Int.MAX` or `T.LIMIT`, another `comptime` parameter, an array of those, or a `comptime` expression. The same holds for its default value.

- Error: E0410

### R0423 The types of `comptime` parameters

They are `Int`, `Bool`, an enum without data, and arrays of a fixed size of those.

- Error: E0411

### R0424 A `comptime` parameter has no convention

It can't be `mut` or `own`.

- Error: E0002

### R0425 A `comptime` parameter is a constant in the function

It can be used where a constant is required, such as the length of an array or a type argument.

### R0426 Each combination of `comptime` arguments has its own copy

The compiler produces one copy of the function for each of them.

### R0427 `comptime assert` is checked for each copy

When `comptime assert(cond, msg)` in the body fails, the error is reported at the call.

- Error: E1302

## Closures

### R0428 The forms of a closure

The full form is `fn(params) -> R fails E { … }`. The short forms are `fn(params) => expr` and `fn(params) { … }`.

### R0429 The full form writes what the closure gives

What it gives and how it fails must agree with the written types. The clause `fails` is optional. The type of a parameter may be left out where a function type is expected, as in `apply(fn(n) -> Int { n + 1 })`. Elsewhere it is written.

- Error: E0201, E0218, E0702

### R0430 The short form infers its types

The types of parameters may be left out. The return type and the errors are always inferred.

- Error: E0218, when nothing decides the type of a parameter

### R0431 The parameters of a closure have conventions

They are those of a declaration: `fn(mut v) => …`, `fn(own job) => …`. Where a function type is expected, they must match it.

- Error: E0201
- Except: R0432, R0433
- See: R0461

### R0432 A closure can leave out `own`

Where the expected type says `own`, `fn(job) => …` takes it from the type.

### R0433 A closure without `mut` only reads

Where the expected type says `mut`, a closure may leave it out. It can't change its argument then.

- Error: E0120

### R0434 The parameter of a closure can be a pattern

`fn((key, value)) => …` takes the argument apart. The names are parts of it: they borrow from a borrowed argument, and after `mut` they change it in place.

- See: R0238

### R0435 A closure uses the capabilities around it

It has no `with` clause. It uses the capabilities that are available where it is created.

- Error: E0002, E1001

### R0436 `fn(` and `fn[` start a closure

`fn name` starts the declaration of a function.

## Captures

### R0437 Which closures escape

A closure doesn't escape when it is passed directly to a parameter that the called function doesn't store, return or send to a task. Every other closure escapes.

- Except: R0450

### R0438 A closure that doesn't escape borrows

It borrows the variables that it uses until the call ends: to change when it assigns to them or passes them as `mut`, and otherwise to read.

- Error: E0310

### R0439 A closure that doesn't escape can change variables

The variable is one that can change, and the change is made in the enclosing function.

- Error: E0120

### R0440 An escaping closure takes its values

It copies the values that are copied implicitly, and moves the others on their last use. Any other use needs `.copy()`.

- Error: E0302

### R0441 An escaping closure can't change variables around it

- Error: E0305
- Why: it may run when the function and its variables are gone.

### R0442 A capture list says what a closure takes

`fn[name = expr, other](…)` replaces the inferred captures. Each entry takes the value of `expr`, or of the variable with that name. Other variables aren't available.

- Error: E0124

### R0443 A capture list has each name once

- Error: E0123

### R0444 A closure is `Send` when its captures are

### R0445 Only a `Send` closure is kept

One that isn't `Send` can't be stored, returned or given to an `own` parameter.

- Error: E0902
- Why: a function type doesn't say what a closure captured, so every value of it must be safe to send to a task.

### R0446 A closure is never `Copy`

Several owners can share a struct that holds one, in a `SharedPtr`.

- Error: E0204
- Why: its type doesn't say what it captured.

## Closures in a chain

### R0447 What a chain is

A chain is an iterator with [adapters](../std/iter.md#adapters-lazy-return-a-new-iterator) of `Iterator`, such as `filter` and `map`, called directly on it, one after another.

### R0448 When a chain is used up in place

This is so when a method of `Iterator` that returns no iterator, such as `count` or `collect`, is called directly on it, or when it stands after the `in` of a `for` loop.

### R0449 A chain can contain others

A chain written as the argument of `zip` or `chain` is a part of the chain around it.

### R0450 A closure in such a chain borrows

A closure written as the argument of an adapter, in a chain that is used up in place, borrows the variables that it uses, to read.

- Why: nothing keeps it longer than the expression.

### R0451 The borrows last until the chain is used up

In a `for` loop, they last until the loop ends. Nothing may change these variables before that: neither the last closure of the chain nor the body of the loop.

- Error: E0310

### R0452 A closure in a chain can't change variables around it

- Error: E0305
- Why: an adapter runs its closure later than it is written.

### R0453 In any other chain, the closures escape

This is a chain that is stored in a variable, returned or given to another function.

- Error: E0302, E0303

### R0454 A closure in a chain needs no `Send`

The closures of a chain that is used up in place may use values that aren't `Send`.

- Except: R0455
- Why: no function value is kept.

### R0455 After `par()`, closures need `Send`

Several tasks use them.

- Error: E0902
- Planned: with `par()`.

### R0456 An iterator can't replace the methods of `Iterator`

An implementation of `Iterator` gives only `Item` and `next`.

- Error: E0605
- Why: each adapter is then known to follow the rules of chains.

## Function types

### R0457 How a function type is written

It is `fn(T1, T2) -> R`, always with the return type. It can have conventions and a `fails` clause: `fn(mut List<Int>) -> ()`, `fn(Str) -> Int fails ParseError`. It has no `with`, because a closure keeps the capabilities that it needs ([R1034](10-capabilities.md#r1034-a-closure-keeps-the-implementations-that-it-needs)).

- Error: E0002, E1002

### R0465 Behind a function type as a result, `with` belongs to the function

In `fn f() -> fn() -> () with Stdio { … }`, `f` requires `Stdio`. The type has no `with` (R0457). A `fails` there belongs to the type.

### R0458 When a function fits a function type

A function or a closure converts to a function type when its conventions, its parameter types and its return type match.

- Error: E0201

### R0459 The errors of a function fit the type

A function converts to a function type only when the `fails` clause of the type includes all its errors.

- Error: E0201

### R0460 The conventions of a declared function

They are those of its declaration. A tuple struct or a variant that is used as a function takes its fields `own`.

### R0461 When conventions match

They match when they are the same. A function whose parameter borrows by default also fits a type that says `own`, where the value is destroyed after the call, or `mut`, where the function only reads it.

- Error: E0201

### R0462 A function type can be generic over its errors

In `fn(T) -> U fails E`, the argument of the caller fixes `E`. It is `Never` when the function can't fail.

- Error: E0701, for a caller that doesn't handle the errors

### R0463 A function value has no names and no defaults

A call of a value of a function type gives every argument, and without names. This holds also when the value came from a function that has defaults: after `val f = g;`, only `g` can be called with them.

- Error: E0203
- Why: a function type says neither the names of the parameters nor their defaults, and the value could be any function that fits it.
