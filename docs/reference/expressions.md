# Expressions and control flow

Conditions, patterns, loops and indexing. This page explains the rules and shows one example for each idea. The exact rules are in [expressions and control flow](../rules/02-expressions.md) (`R02xx`). To learn the subject from the beginning, read [chapter 3](https://github.com/tsootr/book/blob/main/03-control-flow.md) of the book. The operators have [their own page](operators.md).

## Values

`if`, `match`, `loop` and blocks have a value (R0201). As a value, an `if` needs an `else`, and all branches have one type (R0211, R0213, R0229). A branch that leaves, with `return`, `fail`, `break` or `panic`, fits every type (R0202).

```tsootr
fn price(age: Int) -> Int {
    val full = if age < 0 { return 0; } else { 10 };
    match age { 0..=5 => 0, 6..=17 => full / 2, _ => full }
}
println("{price(-1)} {price(3)} {price(10)} {price(30)}");
// Output: 0 0 5 10
```

## Order

Everything is computed from left to right, as it is written (R0203, R0204), and defaults come last (R0205). `&&`, `||`, `??` and `?.` skip their right side when the left one decides (R0206).

An assignment looks at its place first, then at the value, and writes at the end (R0207). In `x += e`, `e` is computed before `x` is read (R0208).

## Tests with `is`, and `guard`

`value is pattern` is a `Bool` (R0214). The names in the pattern exist only where the test is known to be true (R0215, R0216):

| Code | `n` exists in |
|---|---|
| `if x is some(n) { … } else { … }` | the first block |
| `x is some(n) && n > 1` | the right side |
| `guard x is some(n) else { … }` | everything after it, to the end of the block |

The `else` of a `guard` has to leave (R0221). So the code after it can count on the condition.

```tsootr
fn first_even(xs: List<Int>) -> Str {
    guard xs is [first, ..] && first % 2 == 0 else { return "no"; }
    "yes, {first}"
}
println("{first_even([4, 5])}; {first_even([])}");
// Output: yes, 4; no
```

## `match`

A `match` handles every value (R0223). An arm with a guard doesn't count for that, because its condition may be false (R0224). An arm that can never run is an error as well (R0225). The first arm that matches runs, and no other (R0226).

```tsootr compile_fail E0202
enum Light { Red, Green, Blinking }
fn go(light: Light) -> Bool => match light { Red => false, Green => true };
```

### Patterns

The table of all patterns is in R0230. Four things are easy to miss:

- **A name is always a new variable** (R0236). It never compares with a constant, and the compiler refuses one that looks as if it did (R0237). `n if n == LOW` compares.
- **Every field is named**, unless `..` says that the others don't matter (R0231).
- **A pattern only looks** at the value. To change a part of it, write `&` before the value and `mut` before the name (R0217).
- **After `is`, alternatives with a name for different fields give a copy** (R0241).

```tsootr
struct User { name: Str, visits: Int }
mut user = User { name: "Ann", visits: 1 };
match &user { User { visits: mut n, .. } => n += 1 }
println(user.visits);
// Output: 2
```

`val`, `for` and the parameters of closures accept only a pattern that always matches (R0238).

## Loops

| Written | Each element is | Rules |
|---|---|---|
| `for x in xs` | borrowed, to read | R0243 |
| `for mut x in xs` | changed where it lies | R0244 |
| `for x in own xs` | moved out of the collection | R0245 |
| `for x in it`, with an iterator or a range | what the iterator gives next. The loop takes the iterator | R0278 |

A loop over a map gives the key and the value (R0248). The value can change with `mut`, the key never (R0249).

```tsootr
mut stock = ["apples": 2, "pears": 5];
for mut (_, count) in stock { count *= 10; }
for (fruit, count) in stock { println("{fruit}: {count}"); }
// Output:
// apples: 20
// pears: 50
```

A `loop` gives the value of its `break` (R0255, R0262). `for` and `while` give nothing (R0254).

### Labels

A label names a loop, so that `break` and `continue` can reach it from a loop inside (R0258, R0259). They can't leave a closure or a nested function (R0261).

```tsootr
val found = search: loop {
    for i in 1..100 { if i * i > 50 { break search i; } }
    break 0;
};
println(found);
// Output: 8
```

After a label, a value begins with a name, a literal, a keyword or `!` (R0263). Give any other value a name first.

## Arrays of one value

`[0; 8]` is an array with eight copies of `0` (R0267). `[none; 8]` works for every type, because `none` contains nothing to copy (R0269).

## Indexing

An index outside the collection panics (R0270), and there is no index without a check (R0272). Where the compiler can prove that a check never fails, it leaves it out (R0271, *planned* as a guarantee).

`xs[a..b]` is a new list with copies (R0273). Nothing can be changed through it (R0277). On a text, it is the part between two positions, counted in bytes (R0274).

```tsootr
val xs = [1, 2, 3, 4];
println("{xs[1..3]} {xs[2..]} {"tsootr"[..2]}");
// Output: [2, 3] [3, 4] ts
```
