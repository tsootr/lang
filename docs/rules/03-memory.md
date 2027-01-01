# Memory: owning and borrowing

Who owns a value, when it is copied or moved, and who may use it meanwhile. The [reference](../reference/memory.md) explains these rules with examples. What happens at the end of a value is in [the life of a value](20-life-of-a-value.md).

Three words are used in many rules:

- A type is *plain* when [R0304](#r0304-the-plain-types) lists it.
- A value is *copied implicitly* when its type is plain or one of those in [R0315](#r0315-texts-and-shared-values-are-copied-implicitly) and [R0316](#r0316-an-option-or-a-tuple-is-copied-implicitly-like-its-parts).
- A use *needs ownership* when it is one of those in [R0320](#r0320-the-last-use-of-a-variable-moves-its-value).

## Values

### R0301 Every variable owns its value

Assigning, passing or returning a value never makes two variables refer to the same data that can change.

- Why: to understand a variable, it is enough to read the code that names it.

### R0302 A value has no address

A program can't take the address of a value, and there is no arithmetic with addresses. Only [system code](19-system-layer.md) has addresses.

- Error: E0211, E0002

### R0303 A function returns an owned value

A function can't return a borrow.

- Error: E0303
- Why: what a function returns can then never refer to something that is gone.

## Copies

### R0304 The plain types

These types are plain, which means that they implement `Plain`:

1. the number types, `Bool`, `Char`, `Duration`, `Time` and `()`;
2. tuples and arrays of a fixed size whose parts are plain;
3. `Option<T>` when `T` is plain;
4. structs and enums declared with `@derive(Plain)`.

- Error: E0604

### R0305 A plain type has only plain fields

`@derive(Plain)` requires that every field is plain.

- Error: E0609

### R0306 A plain type keeps no capability

No `impl` block of a type with `@derive(Plain)` may have a `with` clause.

- Error: E0609
- Why: a value of a type with such a block keeps an implementation of the capability, and so it is more than its bits.

### R0307 A generic type is plain when its fields are

A generic type with `@derive(Plain)` is plain for the type arguments that make all its fields plain.

- Error: E0604

### R0308 `Plain` can't be implemented by hand

Only `@derive(Plain)` makes a struct or an enum plain.

- Error: E0609

### R0309 A plain value is copied wherever it is used

The copy is implicit, and the variable stays usable.

### R0310 What is copied implicitly is copied before a call changes its origin

In the arguments of a call that changes a variable, a value that comes from this variable is copied first, when it is copied implicitly: `self.set(self.n)` is allowed when `set` changes `self`.

- Error: E0310, for a value that isn't copied implicitly
- See: R0370

### R0311 A plain type implements `Copy`

So `x.copy()` works for it, and it satisfies the bound `T: Copy`.

### R0312 A plain type has at most 64 bytes

`@derive(Plain)` on a larger type is reported by a lint, which is an error by default.

- Lint: `large-plain`
- Why: an implicit copy should stay cheap.

### R0313 Other values are copied only by `.copy()`

A value that isn't copied implicitly is duplicated only by calling `.copy()`, which exists when its type implements `Copy`.

- Error: E0302, E0604
- Why: a copy that can be expensive is visible in the code.

### R0314 A unique resource can't be copied

Types that stand for something that exists once, such as `File`, `TcpStream`, `Mutex` and `Task`, don't implement `Copy`.

- Error: E0604

### R0315 Texts and shared values are copied implicitly

A `Str`, a `Bytes`, a `SharedPtr` or a `SyncSharedPtr` is copied wherever a use needs ownership and isn't the last one.

- Why: such a copy is cheap (R0317), and written copies of texts never pointed at a mistake in the programs that tried it.

### R0316 An `Option` or a tuple is copied implicitly like its parts

An `Option` or a tuple is copied implicitly when it is made only of plain types and the types of R0315.

### R0317 An implicit copy shares what is on the heap

Copying a `Str`, a `Bytes`, a `SharedPtr` or a `SyncSharedPtr` counts one more owner. It takes the same short time whatever the size.

### R0318 A shared text is copied when an owner changes it

When one of several owners changes a `Str` or a `Bytes`, it gets the content for itself first. The others don't see the change.

### R0319 No other type is copied implicitly

A struct that holds a `Str` needs `.copy()`, and so does a list of numbers.

- Error: E0302

## Moves

### R0320 The last use of a variable moves its value

A use needs ownership when it is a binding, the argument of an `own` parameter, the field of a struct, the value that a function returns, or a capture of a closure that escapes. Such a use moves the value when it is the last use of the variable.

### R0321 A borrow that lasts counts as a use until it ends

The borrow of a running task, a loop or a `using` counts as a use of the variable until it ends. Before that, a value that is copied implicitly is copied, and moving any other value is an error.

- Error: E0310

### R0322 An earlier use can't take a value that can be copied

When a use that needs ownership isn't the last use of the variable, and the type implements `Copy`, that use is an error. The compiler proposes to insert `.copy()`.

- Error: E0302
- Except: R0309, R0315, R0316

### R0323 A value that can't be copied is moved by its first owner

When a use that needs ownership isn't the last use of the variable, and the type doesn't implement `Copy`, that use moves the value. The later use is the error.

- Error: E0301
- Why: no copy is possible, so the mistake is the later use.

### R0324 In a loop, the next pass comes later

The uses of the next pass of a loop come after those of this one. So a variable that is declared outside the loop can be moved in it only if the loop is left, or the variable gets a new value, before the next use.

- Error: E0301, E0302

### R0325 A value moved in one branch is moved after it

A value that one branch of an `if` or `match` moves counts as moved after the whole expression, whichever branch ran. If a branch without the move ran, the value is destroyed at the end of its scope.

- Error: E0301

### R0326 Only an owner can give a value away

Moving out of something borrowed is an error, unless the value is copied implicitly. These are borrowed: a default parameter, a `mut` parameter, a variable of a `for` loop without `own`, a variable of a pattern that borrows, an element `v[i]`, a module-level `val`, and a variable captured by a closure.

- Error: E0303
- Except: R0327
- Why: the owner would be left without a value, and nothing in its code shows it.

### R0327 A `mut` parameter can be moved out when it gets a new value

A `mut` parameter may be moved out of when it gets a new value on every path before the function ends.

- Error: E0303
- See: R0328

### R0328 The new value comes before anything that can panic

Between moving out of a `mut` parameter and giving it a new value, nothing can panic, such as a call.

- Error: E0303
- Why: the caller must find a value there even after a panic.

### R0329 A field can be moved on its own

A field of a struct or a tuple that is owned can be moved, and the other fields stay usable.

### R0330 A value with a moved field isn't usable as a whole

This holds until the field gets a new value.

- Error: E0301

### R0331 A field can't be moved out of a type with `Drop`

- Error: E0303
- Why: its `drop` runs on the whole value.

### R0332 A pattern borrows the value it looks at

A `match`, an `is` test or a binding that takes a value apart borrows this value, and its variables name parts of it.

- Except: R0333

### R0333 A pattern moves the parts that are needed

When the value that a pattern looks at is a temporary, or a variable that is owned and not used later, the parts that an arm uses in a place that needs ownership are moved to the variables of the arm.

- Error: E0301, for a later use of the variable

### R0334 The parts that a pattern doesn't move are destroyed later

They are destroyed when the whole value would have been.

- See: R2003, R2008

### R0335 A guard only borrows the variables of its pattern

Moving one in the guard is an error.

- Error: E0303
- Why: when the guard says no, the next arm needs the value.

## Parameters

### R0336 A parameter borrows by default

A parameter `x: T` is a borrow that can only be read. The caller writes `f(x)`.

- Error: E0120

### R0337 A `mut` parameter changes the caller's variable

A parameter `mut x: T` is an exclusive borrow of a variable of the caller, who sees the changes after the call. The caller writes `f(&x)`.

### R0338 An `own` parameter takes the value

A parameter `own x: T` gets the value itself. The caller writes `f(x)`, which moves it at the last use, or `f(x.copy())`.

### R0339 The argument of a `mut` parameter is a place that can change

It is a `mut` variable, a `mut` or `own` parameter, or a projection of one.

- Error: E0120 for a place that can't change, E0211 for something that isn't a place

### R0340 `&` stands before the argument of a `mut` parameter, and only there

Leaving it out, and writing it for another parameter, are errors.

- Error: E0211
- Why: the call shows what it may change.

### R0341 A `mut` argument is never converted

The place has exactly the type of the parameter.

- Error: E0201
- Why: the function may give it any value of that type.

### R0342 An `own` parameter is a variable of the function

It can change and get another value. It is destroyed at the end of the function, unless its value is moved on.

### R0343 `&` has no other meaning

Besides the argument of a `mut` parameter, `&` is written only in `match &place` and in `&place is pattern`. Anywhere else, as in `mut y = &x`, it is an error.

- Error: E0211
- Why: a borrow can't be kept in a variable.

### R0344 A receiver has the convention of `self`

The value before the dot in `x.name()` is borrowed, borrowed to change or taken, as the parameter `self` of the method says. The `&` isn't written.

### R0345 A `mut self` method needs a receiver that can change

Calling one on a `val` or on a default parameter is an error.

- Error: E0120

### R0346 A default argument is borrowed also when it is converted

The argument of a default parameter is borrowed also when it converts to a trait type, to `Option<T>` or to another function type. After `f(x)`, the caller still owns `x`.

## Borrows

### R0347 What borrows a value

A *borrow* is the access that a parameter, a `for` loop, a closure or a projection has to a value that something else owns.

### R0348 A borrow ends with the code that made it

It lasts at most as long as the call, the loop or the block that created it.

### R0349 A borrow can't be stored

It can't be kept in a variable that outlives it, in the field of a struct, in a collection, or in a closure that escapes.

- Error: E0303
- See: R0303
- Why: no signature has to say how long a borrowed value lives.

### R0379 A call that borrows a value can't also take it

A call borrows its arguments until it returns. So a value that isn't copied implicitly can't be the argument of an `own` parameter and of another parameter of the same call.

- Error: E0302, or E0301 for a type without `Copy`

## Projections

### R0350 A field or an element is a borrow of a part

A field `v.f` and an element `v[i]` or `v[key]` are *projections*: borrows of a part of `v`.

- Except: R0352, for a map

### R0351 A projection is used like a borrow

It can be read, passed with `&` to a `mut` parameter, gone through with `for mut`, and assigned to, as in `v.f = x` and `v[i] = x`.

### R0352 The entry of a map is borrowed where it is only looked at

The entry `m[k]` may be missing. It is a borrow in these places only:

1. `match m[k] { … }` and `m[k] is …`;
2. `m[k]?.method()`;
3. `m[k]?.field`, when the type of the field is copied implicitly.

- See: R0355

### R0353 The entry of a map can be changed in place

In `match &m[k]` and `&m[k] is …`, a name written `mut v` changes the value in the map.

### R0354 A map is borrowed as long as its entry is used

- Error: E0310

### R0355 Everywhere else the entry of a map is a copy

This needs a type of values that implements `Copy`.

- Error: E0604

### R0356 A name for the whole entry gets a copy

A pattern that is a name for the whole `Option`, as in `match m[k] { o => … }`, gets a copy as in R0355, and can't be changed in place.

- Error: E0120

### R0357 A `subscript` defines a projection

A `subscript` is declared in an `impl` block, and lends a part of a value with `yield`, where a function would return one.

### R0358 A `subscript` has a parameter besides `self`

- Error: E0212

### R0359 The number of values chooses the `subscript`

A type can have several. The number of values in `x[…]` decides which one is used, so two with the same number of parameters are an error.

- Error: E1210

### R0360 A `subscript` lends a part of a parameter

What it yields is a part of `self` or of another parameter: not a computed value, not a constant, and not a variable.

- Error: E0212
- Why: the part still exists when the caller uses it.

### R0361 A name of a pattern stands for the part that it names

In a `subscript`, `match self.slots[i] { some(v) => { yield v; } … }` lends what is inside the `Option`. A name written `mut v` is a variable, and can't be lent.

- Error: E0212

### R0362 What a `subscript` lends can change when its base can

It can be read, and assigned to when the value before the `[` can change. A `subscript` with `mut self` needs such a value also to read, like a method with `mut self`, because the code around its `yield` can change it.

- Error: E0120
- Except: R0363

### R0363 A `subscript` lends no right that it doesn't have

Nothing can be changed through it when what it lends is a part of a parameter that the `subscript` only reads, or of a value in a `SharedPtr` or a `SyncSharedPtr`.

- Error: E0120

### R0364 A `subscript` yields exactly once

Every path to its end runs exactly one `yield`. A path that panics needs none.

- Error: E0212

### R0365 What a `subscript` borrows exists until the access ends

The access lasts as long as the caller uses it. Until then, what was passed to the parameters that borrow exists.

### R0366 An access that only gives copies ends early

When a `match` or an `is` test looks at what a `subscript` lends, and all names of the pattern are copies, the access ends before the code after the pattern.

### R0367 The code after `yield` runs when the access ends

It runs also when the caller panics during the access.

### R0368 `return` in a `subscript` gives no value

It ends the code after the `yield`. A `subscript` returns nothing.

- Error: E0201

### R0369 `yield` stands in the `subscript` itself

It can't be in a closure, in a function declared inside, in a task or in a `defer` statement.

- Error: E0212

## Exclusivity

### R0370 What is borrowed to change has no other access

While a value is borrowed `mut`, no other access to it, reading or writing, overlaps that borrow.

- Error: E0310
- Except: R0310

### R0371 What is borrowed to read doesn't change

- Error: E0310

### R0372 A call can't get the same variable twice to change it

Passing one variable to two `mut` parameters of one call is an error.

- Error: E0311

### R0373 Different fields are different values

The fields of a struct may be borrowed independently.

### R0374 Two elements of a collection count as the same value

`xs[i]` and `xs[j]` are the same value for these checks. The names of one pattern are not: in `[mut a, .., mut b]`, `a` and `b` stand for different elements.

- Error: E0310, E0311
- Why: in general, the compiler doesn't know that two indices are different. A pattern shows it.

### R0375 Exclusivity is checked within one function

The checks are made during compilation. They need only the function itself and the signatures that it uses.

## Initialisation

### R0376 A variable has a value before every use

- Error: E0304

### R0377 A declaration without a value is assigned once

`val x: T;` is followed by exactly one assignment on every path before the first use. A second one is an error.

- Error: E0304

### R0378 No type has an implicit zero value

- Error: E0304, E0210
