# Functions and closures

Declarations, arguments and closures. This page explains the rules and shows one example for each idea. The exact rules are in [functions and closures](../rules/04-functions.md) (`R04xx`). To learn the subject from the beginning, read [chapter 4](https://github.com/tsootr/book/blob/main/04-functions.md) of the book. What `mut` and `own` mean is in [memory](memory.md#parameter-conventions).

## Declarations

A function writes the types of its parameters and what it returns (R0401). The signature is all that a caller needs to know, so it also says how the function can fail and what it uses (R0402):

| Clause | Says |
|---|---|
| `fails E` | which [errors](https://github.com/tsootr/reference/blob/main/errors.md) the function gives |
| `with C` | which [capabilities](https://github.com/tsootr/reference/blob/main/capabilities.md) it uses |
| `where …` | what its [type parameters](https://github.com/tsootr/reference/blob/main/types.md#generics) can do |
| `requires …`, `ensures …` | its [contracts](https://github.com/tsootr/reference/blob/main/contracts.md) |

One name means one function (R0405). A function inside another one sees the names of the file, but not the variables around it (R0407). A closure sees them.

### Recursion without a growing stack

With `@tailrec`, a call of the function to itself is a jump (R0409). This works when nothing is left to do after the call (R0410), so the compiler checks that.

```tsootr
@tailrec
fn sum(n: Int, total: Int) -> Int => if n == 0 { total } else { sum(n - 1, total + n) };
println(sum(1_000_000, 0));
// Output: 500000500000
```

## Arguments

Arguments without a name come first, then those with a name, in any order (R0414). A parameter with a default can be left out (R0417). The default is computed again at each call (R0418).

```tsootr
fn area(width: Int, height: Int = 1, times: Int = 1) -> Int => width * height * times;
val times = 3;
println("{area(2)} {area(2, times: 5)} {area(2, height: 4, times)}");
// Output: 2 10 24
```

In the last call, `times` stands for `times: times` (R0415).

A lint asks for the name of a number or a `Bool` in a long call (R0420).

## `comptime` parameters

A `comptime` parameter gets its value during compilation (R0422). Inside the function it is a constant, so it can be the length of an array (R0425). Each value gives its own copy of the function (R0426), and `comptime assert` checks each of them (R0427).

```tsootr
fn zeros(comptime n: Int) -> [Int; n] {
    comptime assert(n > 0, "at least one");
    [0; n]
}
println(zeros(3));
// Output: [0, 0, 0]
```

## Closures

A closure is a function without a name. The short forms leave out what the compiler can find (R0428, R0430):

```tsootr
val double = fn(n: Int) => n * 2;
println([1, 2].map(fn(n) => double(n) + 1));
// Output: [3, 5]
```

It has no `with` clause: it can use what the function around it can use (R0435).

### What a closure does with the variables around it

The question is whether the closure *escapes*: whether it can live longer than the call that it is written in (R0437).

| | A closure that doesn't escape | One that escapes |
|---|---|---|
| Example | `xs.iter().for_each(fn(x) { sum += x; })` | `val f = fn() => n + 1;` |
| Uses variables by | borrowing them (R0438) | copying or moving them (R0440) |
| Changes variables | yes (R0439) | no (R0441) |

A capture list says exactly what an escaping closure takes (R0442):

```tsootr
val names = ["Ann", "Bo"];
val count = fn[names = names.copy()]() => names.len();
println("{count()} {names}");
// Output: 2 [Ann, Bo]
```

A closure that is kept must be `Send` (R0445), because its type doesn't tell what it captured. For the same reason it is never `Copy` (R0446).

### Closures in a chain

`filter` and `map` keep their closure until the chain runs, so it would escape. When a chain is used up where it is written (R0448), nothing can keep it longer, and its closures borrow (R0450).

```tsootr
fn rising(xs: List<Int>) -> Int => (1..xs.len()).filter(fn(i) => xs[i] > xs[i - 1]).count();
println(rising([1, 3, 2, 5]));
// Output: 2
```

Until the chain is used up, nothing changes these variables (R0451), and the closures themselves can't either (R0452). In a chain that is stored or passed on, the closures escape (R0453).

## Function types

`fn(Str) -> Int` is the type of a function that borrows a `Str` and gives an `Int` (R0457). A function fits a type when its parameters, its result and its errors do (R0458, R0459). A function that only reads its argument also fits a type that would let it do more (R0461):

| The function has | fits `fn(T)` | fits `fn(mut T)` | fits `fn(own T)` |
|---|---|---|---|
| `x: T` | yes | yes | yes |
| `mut x: T` | no | yes | no |
| `own x: T` | no | no | yes |

A function type can leave its errors open: `fn(T) -> U fails E` takes them from the caller's argument (R0462).

A function type says nothing about names and defaults, so a call of a function value gives every argument in its place (R0463).
