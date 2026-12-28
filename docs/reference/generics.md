# Generics

Code that works for many types. This page explains the rules and shows one example for each idea. The exact rules are in [generics](../rules/23-generics.md) (`R23xx`). To learn the subject from the beginning, read [chapter 9](https://github.com/tsootr/book/blob/main/09-traits-and-generics.md) of the book.

## Type parameters and bounds

A type parameter stands for a type that the user of the code chooses (R2301). The code can do with it what its bounds say, and nothing else (R2320). So it is checked once, and every type that meets the bounds works (R2322).

```tsootr
fn largest<T: Ord + Copy>(xs: List<T>) -> T {
    mut found = xs[0].copy();
    for x in xs { if x > found { found = x.copy(); } }
    found
}
println("{largest([3, 9, 4])} {largest(["b", "a"])}");
// Output: 9 b
```

Without `Ord`, `x > found` would be an error in `largest` itself, and not where it is called.

A bound can also stand in a `where` clause (R2303), which is the only place for the bound of an associated type (R2321):

```tsootr
fn show_all<I: Iterator>(own items: I) -> Str where I.Item: Show {
    mut text = "";
    for item in items { text += "<{item}>"; }
    text
}
println(show_all([1, 2].iter()));
// Output: <1><2>
```

## Associated types

`I.Item` is a type of its own. Nothing is known about it until a bound says so (R2310):

| Bound | In the body |
|---|---|
| `I: Iterator` | `I.Item` equals only itself |
| `I: Iterator<Item = Int>` | `I.Item` is `Int` (R2304) |
| `T: Add` | `a + b` is a `T.Output` |
| `T: Add<Output = T>` | `a + b` is a `T` |

## Type arguments

They are inferred from the arguments of a call (R2316). When they are written, all of them are (R2318), behind the function or the type and not behind a variant (R2319).

```tsootr
fn empty<T>() -> List<T> => [];
val numbers = empty<Int>();
val nothing = Option<Str>.none;
println("{numbers} {nothing}");
// Output: [] none
```

Traits and functions can have defaults for their type parameters (R2311 to R2313). `trait Add<R = Self>` is why `impl Add for Money` needs no argument.

Each list of type arguments gets its own copy of the code (R2325), so generic code is as fast as code for one type.

## Lengths

A length is the one kind of value that can stand in a type (R2327). It makes `[Int; 2]` and `[Int; 3]` different types (R2333).

```tsootr
struct Grid<T, comptime N: Int> { cells: [T; N] }
fn size<T, comptime N: Int>(grid: Grid<T, N>) -> Int => N;
println(size(Grid { cells: ['a', 'b', 'c'] }));
// Output: 3
```

Types don't compute with lengths (R2336). A relation between them is checked in the body, for each copy (R2337):

```tsootr
fn halves<comptime N: Int>(xs: [Int; N]) -> Int { comptime assert(N % 2 == 0); N / 2 }
println(halves([1, 2, 3, 4]));
// Output: 2
```
