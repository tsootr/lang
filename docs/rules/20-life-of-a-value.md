# Memory: the life of a value

When a value is destroyed, how a value can have several owners, and how a function promises not to ask for memory. The [reference](../reference/memory.md#destruction) explains these rules with examples. The words *plain*, *copied implicitly* and *needs ownership* are those of [owning and borrowing](03-memory.md).

## Destruction

### R2001 A value is destroyed when its owner goes out of scope

This holds for a variable that still owns its value at the end of its scope.

### R2002 A moved value is destroyed by its new owner

### R2003 Variables are destroyed in reverse order

The last variable that was declared is destroyed first.

### R2059 A pattern in a declaration counts as one variable

After `val (a, b) = pair();`, the parts that weren't moved are destroyed together, in their order inside the value. This holds for `val _` as well.

### R2004 `defer` takes part in the order

The deferred actions of a scope and its variables have one order: what comes last in the source is undone first.

- See: R2024, R2025

### R2005 A struct is destroyed before its fields

Its `drop` method runs first, if it has one. Then its fields are destroyed in the order of their declaration.

### R2060 A variant is destroyed before its fields

The `drop` of the enum runs first, if it has one. Then the fields of the variant are destroyed in the order of their declaration.

### R2006 A list is destroyed from front to back

### R2061 Sets and maps are destroyed in the order of iteration

A `Map` destroys its keys first, then its values.

### R2007 A temporary value is destroyed after the call that uses it

A value that isn't stored in a variable is destroyed after the call or the operator that uses it. In `print_name(load_user())`, the user is destroyed when `print_name` returns, and in `load_user().name.len()`, when `len` does.

- Except: R2008

### R2008 What a pattern or a loop looks at stays until its code is done

The value that a `match`, an `is` test or a `for` loop looks at is destroyed when the code that can use its parts is done.

### R2009 A panic destroys what is in scope

It leaves the functions of the current task one after the other, and destroys every value in their scopes.

### R2010 A panic destroys everything exactly once

This includes the finished parts of a value that was being made, such as the first items of a list, and what a call that hadn't started was going to get.

### R2011 A panic in `drop` doesn't stop the destruction

The rest of the value is still destroyed, and then the values after it.

- Except: R2012

### R2012 A second panic ends the program

When a panic happens while values are destroyed because of another panic, the program ends at once with exit code 134. Nothing else is destroyed.

- Except: R2013

### R2013 A panic that is stopped inside `drop` isn't a second one

This is a panic that `isolate` stops before it leaves the `drop`.

### R2014 Destroying a value never uses up the stack

A chain of a million boxes is destroyed like a short one. This is about the parts of a value, and not about what a `drop` method calls itself.

## `drop`

### R2015 Only `impl Drop for T` gives a type a `drop` method

- Error: E0602

### R2016 `drop` can't fail

Its signature is `drop(mut self) -> ()`.

- Error: E0605

### R2017 A `drop` that needs a capability names it on the block

In `impl Drop for T with Fs`, the value keeps the implementation of `Fs` that it was created with ([capabilities](10-capabilities.md#implementations-with-capabilities)).

### R2018 `drop` runs exactly once for each value

### R2019 `drop` can't be called

- Error: E0602
- Why: the compiler calls it, and a second call would release something twice.

### R2020 `discard` destroys a value early

`discard(x)` destroys the value of `x` before the end of its scope.

## `defer`

### R2021 `defer` runs when its scope is left

`defer statement;` and `defer { … }` run when the scope around them is left in any way: at its end, by `return`, `break`, `continue` or `fail`, by an error that `try` passes on, or by a panic.

### R2022 Nothing leaves a `defer`

It contains no `return`, and no `break` or `continue` of a loop around it. An error is handled inside, with `catch`.

- Error: E0207

### R2023 `errdefer` runs only after an error

It runs when `fail` leaves the scope, or `try` with an error or a `none`. Where neither can happen, it never runs.

- Lint: `needless-errdefer`

### R2024 Deferred actions run in reverse order

The last `defer` that was reached runs first.

### R2025 A deferred action sees the variables before it

The variables that are declared before a `defer` still exist when it runs. Those declared after it are already destroyed.

## Shared values

### R2026 `SharedPtr` and `SyncSharedPtr` share a value

`SharedPtr<T>` and `SyncSharedPtr<T>` give several owners access to one value on the heap.

### R2027 A shared value can't change

Nothing can be changed through a `SharedPtr` or a `SyncSharedPtr`.

- Error: E0120
- Except: R2058
- See: R2028
- Why: one owner would see the changes of another one, against R0301.

### R2028 A shared value changes only through a type that guards it

`CheckedPtr`, `Mutex`, `RwLock` and `Atomic` make sure, while the program runs, that only one access at a time changes the value ([std/sync](../std/sync.md)).

### R2058 `make_mut` changes the value of one owner

`r.make_mut(f)` lets `f` change the value of a `SharedPtr` or a `SyncSharedPtr` that can change itself. The value is changed in place when `r` is its only handle, weak ones included. Otherwise it is copied first, and `r` gets the copy, so its type must implement `Copy`. The other owners don't see the change.

- Error: E0120, E0604

### R2029 `SharedPtr` isn't `Send`

- Error: E0604
- Why: two tasks could count its owners at the same time.

### R2030 `SyncSharedPtr<T>` is `Send` when `T` is

- Error: E0604

## Reading through `SinglePtr`, `SharedPtr` and `SyncSharedPtr`

These three are called *wrappers* here.

### R2031 A wrapper is read like the value inside

Where a value of type `T` is only read, a `SinglePtr<T>`, `SharedPtr<T>` or `SyncSharedPtr<T>` is accepted, and the value inside is read. This holds for the access to a field, a method call, an index, an operator, the value of a `for` loop, a default parameter, and a pattern that looks into the value.

- Except: R2033, R2035, R2040

### R2032 The value inside may also be converted

For a default parameter, the value inside may convert to the type of the parameter: a `SinglePtr<Circle>` is accepted for `s: Shape`, and a `SharedPtr<Str>` for `s: Option<Str>`.

### R2033 A pattern that is only a name matches the wrapper

`x` and `_` match the `SinglePtr`, `SharedPtr` or `SyncSharedPtr` itself.

### R2034 Each part of a pattern is read through

`.Add(.Num(a), rest)` matches a variant with two `SinglePtr` fields.

### R2035 A method of the wrapper comes first

A method that `SinglePtr`, `SharedPtr` or `SyncSharedPtr` has itself, such as `copy`, is chosen before one of the value inside.

### R2036 The value in a `SinglePtr` can be changed in place

This needs a `SinglePtr` that can change: `b.field = v`, `f(&b)`, or a call of a `mut self` method.

- Error: E0120

### R2037 A value can't be moved out through a wrapper

- Error: E0303
- See: R2039

### R2038 An `own` parameter doesn't accept a wrapper

A `SinglePtr<T>`, `SharedPtr<T>` or `SyncSharedPtr<T>` can't be given to a parameter `own x: T`.

- Error: E0201

### R2039 `into_inner` takes the value out of a `SinglePtr`

### R2040 A type that isn't known yet gets the wrapper

When the type that a place expects isn't known yet, as for a parameter `x: T` of a generic function, the wrapper itself is passed.

## Functions that don't allocate

### R2041 A function with `@no_alloc` can't ask for memory

This includes what it asks for through the functions that it calls.

- Error: E0312

### R2042 The functions that it calls need no mark

- Except: R2051

### R2043 The error shows the way to the allocation

It is at the last place in the code of the program, and shows the calls that lead there.

### R2044 Every request for memory counts

It counts also when it happens only sometimes, such as `push` on a list that has room.

- Error: E0312
- Except: R2045, R2046, R2047

### R2045 Giving memory back doesn't count

This holds although the end of a very long chain of values can ask for a little memory, when the stack is nearly used up.

### R2046 An implicit copy doesn't count

A copy of a `Str`, a `SharedPtr` or a `SyncSharedPtr` shares the memory.

- See: R0317

### R2047 A panic doesn't count from the moment it begins

Its report, the values in the report of a contract, and the cleanup that belongs to it may ask for memory.

### R2048 The text for a panic counts

A text that the function builds for a panic is made before the panic begins, as in `panic("no slot {n}")`.

- Error: E0312

### R2049 A closure counts as called

A closure that the function makes, or a function whose value it uses, counts as if it was called.

- Error: E0312

### R2050 A function value from elsewhere doesn't count

Whoever made it answers for it. The same holds for what happens when such a value, or a value of a trait type from elsewhere, is destroyed.

### R2051 A method that isn't known needs the mark in its trait

A method on a value of a trait type or of a capability can be called only if its declaration in the trait has `@no_alloc` too.

- Error: E0312
- Why: the implementation that will run isn't known.

### R2052 The mark in a trait holds for every implementation

An implementation doesn't repeat it.

- Error: E0312

### R2053 A C function can't be called

- Error: E0312

### R2054 Where `@no_alloc` stands

It stands on a function or a method with a body, or on a method of a trait. On a C function, a `comptime fn` and `main`, it is an error.

- Error: E0312

### R2055 Each copy of a generic function is checked by itself

### R2056 Only functions that the program can reach are checked

A program or a test that reaches a function with `@no_alloc` is compiled for this, also by `tsootr run` and `tsootr test`.

- Why: only for those functions, everything that they call is known.

### R2057 The answer doesn't depend on an optimisation

A call that would never happen counts, unless `if comptime` leaves it out.
