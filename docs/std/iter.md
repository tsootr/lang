# Iterators: `Iterator`, `Iterable` and `std/iter`

An *iterator* produces values one at a time: each call to `next()` returns the next value, or `none` when it is finished. Iterators are **lazy**: a chain like `xs.iter().map(…).filter(…)` does no work until something consumes it (`count`, `sum`, `collect`, a `for` loop), and it builds no intermediate list.

The `Iterator` and `Iterable` traits are in the prelude ([09](https://github.com/tsootr/book/blob/main/09-traits-and-generics.md), [built-in types](https://github.com/tsootr/lang/blob/main/docs/reference/built-in-types.md#core-traits), example [iterator.tsr](https://github.com/tsootr/examples/blob/main/traits/iterator.tsr)).

```tsootr
# val log_lines = ["12:00 INFO: started", "12:01 ERROR: disk full", "12:02 ERROR: retrying"];
val errors = log_lines.iter()
    .filter(fn(l) => l.contains("ERROR"))
    .map(fn(l) => l.split_once(": ")?.1 ?? l)
    .take(20)
    .collect();                       // List<Str>
println(errors.join(" | "));
// Output: disk full | retrying
```

Guide: [07 — Iteration and iterators](https://github.com/tsootr/book/blob/main/07-strings-and-collections.md#iteration-and-iterators).

**An iterator over a collection borrows it.** Like every borrow it is second-class: chain and consume it in place, but don't store it in a struct or return it. The values it produces are copies of the items, so the item type must implement `Copy`. `collect()` turns the results into an owned list. Iterators that own their state (such as a counter) are ordinary values.

## Types

| Type | Description |
|---|---|
| `Iterator` | trait: `type Item; fn next(mut self) -> Option<Self.Item>` |
| `Iterable` | trait: `type Iter: Iterator; fn iter(self) -> Self.Iter`; what `for x in value` uses |
| `Iter<T>` | the iterator type returned by the std collections (`List`, `Map`, `Set`, …) |
| `Range<T>` | `a..b` (excludes `b`) and `a..=b` (includes `b`) are iterators over integers and `Char`. The fields `start`, `end` and `inclusive` can be read |

## Adapters (lazy, return a new iterator)

Every method below is available on every `Iterator`. An adapter runs its closure later, so the closure can't change the variables around it. In a chain that is used up in place, it can read them without a copy ([closures in a chain](https://github.com/tsootr/lang/blob/main/docs/rules/04-functions.md#closures-in-a-chain)).

| Signature | Description |
|---|---|
| `fn map<U>(own self, own f: fn(own Self.Item) -> U) -> MapIter<Self, U>` | transforms each value |
| `fn filter(own self, own f: fn(Self.Item) -> Bool) -> FilterIter<Self>` | keeps the matching values |
| `fn filter_map<U>(own self, own f: fn(own Self.Item) -> Option<U>) -> …` | transforms and drops `none` |
| `fn flat_map<U>(own self, own f: fn(own Self.Item) -> List<U>) -> …` | the values of each list that `f` returns |
| `fn take(own self, n: Int) -> …` / `fn skip(own self, n: Int) -> …` | the first `n` / all but the first `n` |
| `fn take_while(own self, own f: fn(Self.Item) -> Bool) -> …` / `fn skip_while(…)` | the values up to the first that fails `f`; the values from the first that fails `f` on |
| `fn step_by(own self, n: Int) -> …` | every `n`-th value |
| `fn enumerate(own self) -> …` | `(index, value)` pairs |
| `fn zip<J: Iterator>(own self, own other: J) -> …` | pairs, stops at the shorter |
| `fn chain<J: Iterator<Item = Self.Item>>(own self, own other: J) -> …` | one after the other |
| `fn chunks(own self, n: Int) -> …` | `List<Self.Item>` groups of `n` |
| `fn inspect(own self, own f: fn(Self.Item) -> ()) -> …` | runs `f` on each value, for debugging |
| `fn peekable(own self) -> Peekable<Self>` | adds `fn peek(self) -> Option<Self.Item>` |
| `fn rev(own self) -> …` | backwards, for iterators that support it (lists, ranges) |
| `fn par(own self) -> ParIter<Self>` | parallel version over the worker pool ([13](https://github.com/tsootr/book/blob/main/13-concurrency.md#data-parallelism-parallel-for)) |

The adapter types (`MapIter<Self, U>`, `FilterIter<Self>`, …) rarely need to be written: let the compiler infer them, or `collect()`.

```tsootr
val xs = [1, 2, 3, 4, 5, 6];
println(xs.iter().take_while(fn(x) => x < 4).collect());
println(xs.iter().skip(1).step_by(2).collect());
println((1..=3).zip(["a", "b"].iter()).collect());   // stops at the shorter one
println((1..4).chain(7..9).rev().collect());
// Output:
// [1, 2, 3]
// [2, 4, 6]
// [(1, a), (2, b)]
// [8, 7, 3, 2, 1]
```

`peekable()` lets a parser look at the next value without taking it:

```tsootr
mut it = "12+3".chars().peekable();
mut digits = "";
while it.peek() is some(c) && c.is_numeric() {
    digits += (it.next() ?? ' ').to_str();
}
println("{digits} then {it.next()}");
// Output: 12 then some(+)
```

## Consumers (run the iterator)

| Signature | Description |
|---|---|
| `fn collect(own self) -> List<Self.Item>` | also `to_list()`; `to_set()`, `to_map()` for pairs |
| `fn count(own self) -> Int` | the number of values; consumes the iterator |
| `fn sum(own self) -> Self.Item` / `fn product(own self) -> Self.Item` | numbers, `Money`-like types with `Add` |
| `fn min(own self) -> Option<Self.Item>` / `fn max(own self) -> Option<Self.Item>` | `Item: Ord` |
| `fn min_by_key` / `fn max_by_key<K: Ord>(own self, f: fn(Self.Item) -> K) -> Option<Self.Item>` | the value with the smallest or largest key; the first one on a tie |
| `fn first(own self) -> Option<Self.Item>` / `fn last(own self) -> Option<Self.Item>` | the first value (stops there); the last value (runs to the end) |
| `fn nth(own self, n: Int) -> Option<Self.Item>` | the value at position `n`, from 0 |
| `fn find(own self, f: fn(Self.Item) -> Bool) -> Option<Self.Item>` | stops at the first match |
| `fn position(own self, f: fn(Self.Item) -> Bool) -> Option<Int>` | the position of the first match |
| `fn any(own self, f: …) -> Bool` / `fn all(own self, f: …) -> Bool` | stop early |
| `fn fold<A>(own self, own init: A, f: fn(own A, own Self.Item) -> A) -> A` | combines the values from first to last, starting from `init` |
| `fn for_each(own self, f: fn(own Self.Item) -> ()) -> ()` | prefer a `for` loop |
| `fn join(own self, sep: Str) -> Str` | `Item: Show` |
| `fn partition(own self, f: fn(Self.Item) -> Bool) -> (List<Self.Item>, List<Self.Item>)` | (matching values, the rest) |
| `fn group_by<K: Hash + Eq>(own self, f: fn(Self.Item) -> K) -> Map<K, List<Self.Item>>` | the values grouped by the key `f` gives, in order of first appearance |

A closure passed to a consumer may use `try`: the consumer then stops at the first failure and fails with the closure's errors.

```tsootr
# val lines = ["1", "2", "3"];
val sum = try lines.iter().fold(0, fn(acc, l) => acc + try l.parse<Int>());   // fails ParseIntError
println(sum);
// Output: 6
```

The signatures above leave this out: `f: fn(…) -> U` stands for `f: fn(…) -> U fails E`, and the consumer itself `fails E`.

The closure of an adapter can't fail, because it runs later, inside `next()`, which has no errors. Either use the methods of `List`, which run at once (`try lines.map(fn(l) => try l.parse<Int>())`), or keep each outcome as a `Result`:

```tsootr
# val lines = ["1", "x", "3"];
val ids = Result.all(lines.iter().map(fn(l) => Result.of(fn() => l.parse<Int>())).collect());
println(ids.is_ok());
// Output: false
```

Short-circuiting consumers (`find`, `any`, `all`, `first`, `position`) stop at the answer, so they don't run the rest of a long chain:

```tsootr
val first_square_over_50 = (1..1_000_000).map(fn(n) => n * n).find(fn(sq) => sq > 50);
println(first_square_over_50);
// Output: some(64)
```

## Writing an iterator

Implement `next`, and every adapter above comes with it:

```tsootr
struct Countdown { n: Int }

impl Iterator for Countdown {
    type Item = Int;
    fn next(mut self) -> Option<Int> {
        if self.n == 0 { return none; }
        self.n -= 1;
        self.n + 1
    }
}

println(Countdown { n: 3 }.map(fn(i) => i * 10).collect());
// Output: [30, 20, 10]
```

## Building iterators: `std/iter`

```tsootr
import std/iter;
```

| Signature | Description |
|---|---|
| `iter.repeat(x: T) -> Iter<T>` | `x` forever (`T: Copy`); combine with `take` |
| `iter.once(x: T) -> Iter<T>` | `x`, once |
| `iter.empty<T>() -> Iter<T>` | no values |
| `iter.from_fn(f: fn() -> Option<T>) -> Iter<T>` | calls `f` until it returns `none` |

```tsootr
mut n = 0;
val evens = iter.from_fn(fn() => { n += 2; if n > 6 { none } else { some(n) } });
println(evens.chain(iter.repeat(0).take(2)).collect());
// Output: [2, 4, 6, 0, 0]
```

## See also

- [list](list.md), whose eager methods (`map`, `filter`, …) return lists directly.
- [task](task.md) and [13](https://github.com/tsootr/book/blob/main/13-concurrency.md#data-parallelism-parallel-for) for `par()` and `parallel for`.
- [07](https://github.com/tsootr/book/blob/main/07-strings-and-collections.md#iteration-and-iterators) for an introduction.

## Design rationale

- **Lazy chains.** Each value passes through the whole chain before the next one starts, so a chain builds no intermediate lists and stops as soon as a consumer has its answer.
- **Iterators borrow.** An iterator over a list is a view of it, second-class like every borrow, so the list can't change while it is iterated and no iterator can be left pointing at a list that is gone ([06](https://github.com/tsootr/book/blob/main/06-memory.md#parameter-conventions)).
- **Consumers may fail, adapters may not.** A function that runs its closure at once can pass on its errors ([08](https://github.com/tsootr/book/blob/main/08-errors.md#error-polymorphism)). An adapter only stores the closure. If its errors came out of `next()`, every iterator and every `for` loop would have to say how it fails, also the many that can't.
