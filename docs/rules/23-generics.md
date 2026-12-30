# Generics

Type parameters, what they can do, how their types are found, and lengths. The [reference](../reference/generics.md) explains these rules with examples.

## Type parameters

### R2301 What can have type parameters

These are functions, structs, enums, traits, `impl` blocks and type aliases. A parameter is written `T`, `T: Bound` or `T: A + B`.

### R2302 The parameters of an item have different names

This holds for type parameters and `comptime` parameters together. A method can't use those of its trait or `impl` block again.

- Error: E1210

### R2303 A bound can stand after the signature

It is written in a `where` clause: `where T: Show`.

### R2304 A bound can say what an associated type is

With `I: Iterator<Item = Int>`, `I.Item` is `Int` inside the item.

### R2305 The trait of the bound declares this associated type

Not one that it requires.

- Error: E0124

### R2306 Other places can't say it

Among the traits that a trait requires, and in the bounds of an associated type, `Item = Int` is an error.

- Error: E0201

## Associated types

### R2307 The bound says which associated type is meant

When a type implements a trait with several type arguments, `T.Out` is the one of the implementation that the bound of `T` names. In an `impl` block, `Self.Out` is the one that the block gives.

### R2308 Two bounds with the same associated type are ambiguous

Writing `T.Out` is then an error, and so is a call of a method that uses it. An operator says which trait it means, so with `T: Add + Sub`, `a + b` and `a - b` are allowed. Their results have two different types.

- Error: E0601

### R2309 `Money.Out` needs one answer

For a type that isn't a parameter, it is an error when its implementations give different types, and when none gives one.

- Error: E0601, E0124

### R2310 An associated type is a type of its own

It is equal to another type only when a bound says so: `a + b` has the type `T.Output`, which is `T` only with `T: Add<Output = T>`.

- Error: E0201

## Defaults

### R2311 A type parameter of a trait can have a default

So can an associated type: `trait Add<R = Self> { type Output = Self; … }`. An `impl` that leaves it out gets the default.

### R2312 Only traits and functions have such defaults

- Error: E0002

### R2313 The default of a function is used last

In `fn list<T = Int>()`, the arguments, the expected type and the bounds decide first. The default is used at the end of the function that contains the call, when nothing is known about the type.

### R2314 A default can give a closure its types

A closure without types can be the argument for a type parameter whose bound names the parameter with the default. The default is then used before the body of the closure is checked. So `get(fn(req) => req.path())` works for `fn get<Args = (Request,), H: Handler<Args>>(own h: H)`.

### R2315 A method of an `impl` has no defaults of its own

Those of the trait count.

- Error: E0605

## Type arguments

### R2316 Type arguments are inferred

They come from the arguments of the call when they aren't written.

- Error: E0218
- See: R0132

### R2317 A written type argument decides

The arguments must fit it.

- Error: E0201

### R2318 All type arguments are written, or none

This counts also those with a default.

- Error: E0201

### R2319 Only functions and types take type arguments

Behind a value or a variant they are an error: `Option.some<Int>(1)`. `Option<Int>.some(1)` is right.

- Error: E0201

### R2320 A value of type `T` can do what its bounds say

It has no other operation, method or field.

- Error: E0604, E0204
- Why: a generic function is checked once, and works for every type that meets its bounds.

### R2321 A value of an associated type can do what its bounds say

They are those of a `where` clause, `where I.Item: Debug`, and those that the trait declares for it.

- Error: E0604

### R2322 Every type argument meets the bounds

It implements the traits that the bounds and `where` clauses require, and has the associated types that they give.

- Error: E0604

### R2323 A type is checked also where it is only written

In `fn f(x: Shown<Money>)`, `Money` must meet the bounds of `Shown`.

- Error: E0604

### R2324 An alias needs no bounds

`type Twice<T> = Pair<T, T>;` is right without those of `Pair`. Each use of `Twice` must meet them.

- Error: E0604

### R2325 Each list of type arguments has its own copy

A generic item is compiled once for each different list of type arguments and lengths, and equal ones are shared.

### R2326 What generics can't do

There are no type parameters that take parameters, no special versions for some types, no variable number of type parameters, and no values as type parameters except lengths.

- Error: E0002, E0606, E0411

## Lengths

### R2327 A length is a `comptime` type parameter

It is written `comptime N: Int`, and has no other type than `Int`.

- Error: E0411

### R2328 What a length is used for

It is the length of `[T; N]`, `Simd<T, N>` or `Mask<N>`. In the body, it is a constant.

- See: R0425

### R2329 A length is inferred or written

It comes from the types of the arguments, or is written like a type argument: `Grid<Int, 2>`, `size<2>()`.

### R2330 What can be written as a length

It is an integer literal, a constant of type `Int`, a length, or a `comptime` parameter of type `Int`. The value `[0; comptime 1 + 1]` can also have a `comptime` expression, but a type can't. In system code, it can also be `sys.size_of<T>()` and the like ([memory layout](19-system-layer.md#layout)).

- Error: E0410

### R2331 A length and a type don't stand for each other

- Error: E0201, E0410

### R2332 A length isn't negative

When only one copy of a function knows the length, the error is at the call that asks for this copy.

- Error: E0410, E1302

### R2333 Different lengths make different types

`Grid<Int, 2>` isn't `Grid<Int, 3>`.

- Error: E0201

### R2334 Lengths are equal when their values are

The value of a `comptime` expression is computed where it is compared: `val a: [Int; 4] = fill(comptime WIDTH + 1);`.

### R2335 An expression with a parameter equals only itself

A `comptime` expression that uses a type parameter or a `comptime` parameter has no value while the function is checked.

- Error: E0201

### R2336 Types don't compute with a length

`[T; N * 2]` isn't a type.

- Error: E0410

### R2337 A relation between lengths is checked in the body

With `comptime assert`: `comptime assert(N % 2 == 0);`.

- See: R0427
