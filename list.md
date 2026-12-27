# `List<T>`

A growable list of values stored next to each other in memory. In the prelude.

A `List` is a value: `val b = a.copy();` gives an independent list, and modifying `b` never changes `a`. The copy is cheap because the buffer is shared until one of them is modified.

```tsootr
mut scores = [72, 95, 88];
scores.push(61);
scores.sort();
val best = scores.last() ?? 0;                        // 95
val passed = scores.filter(fn(s) => s >= 70);        // [72, 88, 95]
println("{passed.len()} passed, best {best}");
// Output: 3 passed, best 95
```

Guide: [07 — Strings and collections](https://github.com/tsootr/book/blob/main/07-strings-and-collections.md#listt).

**Indexing panics, `get` doesn't.** `xs[i]` panics when `i` is out of bounds, because an index computed by your own code that is out of range is a bug. When the index comes from outside (a request parameter, a file), use `xs.get(i)`, which returns an `Option`.

## Creating

| Signature | Description |
|---|---|
| `[a, b, c]`, `[]` | list literal; the empty list needs a known type: `val xs: List<Int> = [];` |
| `List.new() -> List<T>` | empty |
| `List.with_capacity(n: Int) -> List<T>` | empty, room for `n` items without reallocating |
| `List.filled(value: T, len: Int) -> List<T>` | `len` copies of `value` (`T: Copy`) |
| `List.with_len(len: Int) -> List<T>` | `len` default values (`T: Default`) |
| `List.from_fn(len: Int, f: fn(Int) -> T) -> List<T>` | `List.from_fn(3, fn(i) => i * i)` is `[0, 1, 4]` |
| `List.of(own it: I) -> List<T>` where `I: Iterator<Item = T>` | the values of an iterator, like `it.collect()` |

## Items and copies

A list owns its items, and most methods only borrow the list. A method that gives you an item, or a list of items, while the list keeps them has to copy: it needs `T: Copy`. These methods are marked "copies" below. The copy is cheap for text and collections, and costs one real copy for a struct with many fields.

For items that can't be copied, or to avoid the copy, use `xs[i]`, a `for` loop or `position`, which borrow, or `pop`, `remove` and `for x in own xs`, which move.

## Closures that fail

A closure passed to a method of `List` may use `try`. The call then stops at the first failure and fails with the closure's errors, so it needs a `try` or a `catch` too ([error polymorphism](https://github.com/tsootr/book/blob/main/08-errors.md#error-polymorphism)):

```tsootr
val ports = try ["80", "443"].map(fn(s) => try s.parse<Int>());   // fails ParseIntError
println(ports);
// Output: [80, 443]
```

The signatures on this page leave this out: `f: fn(T) -> U` stands for `f: fn(T) -> U fails E`, and the method itself `fails E`. After a failure, `retain`, `sort_by` and `sort_by_key` leave the list as it was.

## Reading

| Signature | Description |
|---|---|
| `fn len(self) -> Int`, `fn is_empty(self) -> Bool` | the number of items; whether there are none |
| `xs[i]` | the item at `i`; panics if out of bounds. It is a projection, so `xs[i] = v` and `&xs[i]` work |
| `fn get(self, i: Int) -> Option<T>` | the item at `i`, or `none` if out of bounds; copies |
| `fn first(self) -> Option<T>` / `fn last(self) -> Option<T>` | the first or last item; `none` for an empty list; copies |
| `xs[a..b]`, `xs[a..]`, `xs[..b]`, `xs[..]` | a new list with copies of the items in the range; nothing can be changed through it ([indexing](https://github.com/tsootr/reference/blob/main/expressions.md#indexing-and-bounds-checks)) |
| `fn slice(self, r: Range<Int>) -> List<T>` | an owned list sharing the buffer; copies |
| `fn contains(self, x: T) -> Bool` | `T: Eq`; used by `x in xs` |
| `fn index_of(self, x: T) -> Option<Int>` | `T: Eq` |
| `fn find(self, f: fn(T) -> Bool) -> Option<T>` | the first item matching `f`; copies |
| `fn position(self, f: fn(T) -> Bool) -> Option<Int>` | its index |
| `fn binary_search(self, x: T) -> Result<Int, Int>` | in a sorted list: `ok(index)`, or `err(where it would go)` |

```tsootr
val xs = [10, 20, 30];
println(xs.get(5));                       // out of bounds: no panic
println(xs.binary_search(20));
println(xs.binary_search(25));            // 25 would go at index 2
// Output:
// none
// ok(1)
// err(2)
```

## Modifying (`mut` lists)

| Signature | Description |
|---|---|
| `fn push(mut self, own x: T) -> ()` | adds at the end |
| `fn pop(mut self) -> Option<T>` | removes the last item |
| `fn insert(mut self, own x: T, at: Int) -> ()` | panics if `at > len()` |
| `fn remove(mut self, at: Int) -> T` | removes and returns the item; panics if out of bounds |
| `fn swap_remove(mut self, at: Int) -> T` | O(1); moves the last item into the hole |
| `fn extend(mut self, own other: List<T>) -> ()` | moves every item of `other` to the end |
| `fn retain(mut self, f: fn(T) -> Bool) -> ()` | keeps the items for which `f` is true |
| `fn clear(mut self) -> ()`, `fn truncate(mut self, len: Int) -> ()` | removes every item; removes the items from `len` on (no effect if the list is shorter) |
| `fn sort(mut self) -> ()` | `T: Ord`; stable (equal items keep their order) |
| `fn sort_by(mut self, f: fn(T, T) -> Ordering) -> ()` | custom order |
| `fn sort_by_key<K: Ord>(mut self, f: fn(T) -> K) -> ()` | `users.sort_by_key(fn(u) => u.age)` |
| `fn reverse(mut self) -> ()`, `fn dedup(mut self) -> ()` | `dedup` removes consecutive duplicates |
| `fn swap(mut self, i: Int, j: Int) -> ()` | exchanges two items; panics if either index is out of bounds |
| `fn shuffle(mut self) -> () with Rand` | puts the items in a random order |

```tsootr
mut xs = [3, 1, 3, 3, 2];
xs.dedup();                               // only consecutive duplicates
println(xs);
xs.retain(fn(x) => x != 2);
xs.insert(9, at: 0);
val removed = xs.swap_remove(1);          // the last item fills the hole
println("{xs} removed {removed}");
mut words = ["pear", "fig", "apple"];
words.sort_by(fn(a, b) => b.len().cmp(a.len()));   // longest first
println(words);
// Output:
// [3, 1, 3, 2]
// [9, 3, 1] removed 3
// [apple, pear, fig]
```

## Transforming (new lists)

These run immediately and return a new collection. For long chains on large lists, `xs.iter()` gives the lazy versions of the same operations ([iter](iter.md)).

| Signature | Description |
|---|---|
| `fn map<U>(self, f: fn(T) -> U) -> List<U>` | a list of `f` applied to each item |
| `fn filter(self, f: fn(T) -> Bool) -> List<T>` | the items for which `f` is true, in order; copies |
| `fn filter_map<U>(self, f: fn(T) -> Option<U>) -> List<U>` | the `some` results of `f`, without the `none`s |
| `fn flat_map<U>(self, f: fn(T) -> List<U>) -> List<U>` | the lists returned by `f`, joined into one |
| `fn enumerate(self) -> List<(Int, T)>` | each item with its index, from 0; copies |
| `fn zip<U>(self, other: List<U>) -> List<(T, U)>` | pairs of items; stops at the shorter list; copies |
| `fn chunks(self, n: Int) -> List<List<T>>` | the last chunk may be shorter; copies |
| `fn windows(self, n: Int) -> List<List<T>>` | overlapping runs of `n`; copies |
| `fn chunks_exact(self, n: Int) -> ChunksExact<T>` | iterates over runs of exactly `n` items without copying; `remainder()` gives the rest. Indexing inside a run needs no bounds check ([18](https://github.com/tsootr/book/blob/main/18-writing-libraries.md#bounds-checks)) |
| `fn sorted(self) -> List<T>`, `fn sorted_by_key<K: Ord>(self, f: fn(T) -> K) -> List<T>` | sorted copy (`T: Copy`) |
| `fn reversed(self) -> List<T>` | a copy in reverse order (`T: Copy`) |
| `fn unique(self) -> List<T>` | `T: Hash + Eq`; keeps the first occurrence; copies |
| `fn partition(self, f: fn(T) -> Bool) -> (List<T>, List<T>)` | (matching, the rest); copies |
| `fn group_by<K: Hash + Eq>(self, f: fn(T) -> K) -> Map<K, List<T>>` | the items grouped by the key `f` gives; groups and their items keep the list's order; copies |
| `fn to_map<K, V>(self) -> Map<K, V>` where `T = (K, V)` | a map of the pairs; a later pair with the same key replaces an earlier one; copies |
| `fn to_set(self) -> Set<T>` | a set of the items, without duplicates (`T: Hash + Eq`); copies |
| `fn join(self, sep: Str) -> Str` | `T: Show`; `["a", "b"].join(", ")` is `"a, b"` |

```tsootr
val xs = [1, 2, 3, 4, 5];
println(xs.chunks(2));
println(xs.windows(3));
val (even, odd) = xs.partition(fn(x) => x % 2 == 0);
println("{even} {odd}");
println(["ant", "bee", "cat", "auk"].group_by(fn(w) => w.chars().first() ?? ' '));
// Output:
// [[1, 2], [3, 4], [5]]
// [[1, 2, 3], [2, 3, 4], [3, 4, 5]]
// [2, 4] [1, 3, 5]
// [a: [ant, auk], b: [bee], c: [cat]]
```

## Aggregating

| Signature | Description |
|---|---|
| `fn sum(self) -> T` | `T: Add<Output = T> + Default` |
| `fn sum_by<N: Add<Output = N> + Default>(self, f: fn(T) -> N) -> N` | `orders.sum_by(fn(o) => o.amount)` |
| `fn min(self) -> Option<T>` / `fn max(self) -> Option<T>` | `T: Ord`; copies |
| `fn min_by_key` / `fn max_by_key<K: Ord>(self, f: fn(T) -> K) -> Option<T>` | the item with the smallest or largest key; the first one on a tie; copies |
| `fn count(self, f: fn(T) -> Bool) -> Int` | how many items match `f` |
| `fn any(self, f: fn(T) -> Bool) -> Bool` / `fn all(self, f: fn(T) -> Bool) -> Bool` | whether some item, or every item, matches `f`; `all` is `true` for an empty list |
| `fn fold<A>(self, own init: A, f: fn(own A, T) -> A) -> A` | combines the items from left to right, starting from `init` |
| `fn iter(self) -> Iter<T>` | lazy iterator borrowing the list ([iter](iter.md)); its values are copies |

```tsootr
val prices = [4, 10, 7];
println(prices.fold(0, fn(acc, p) => acc + p));
println(prices.max_by_key(fn(p) => -p));     // the smallest price, through the key
println(prices.all(fn(p) => p > 0));
// Output:
// 21
// some(4)
// true
```

## Traits

`List<T>` implements `Eq`, `Ord` (item by item), `Hash`, `Debug`, `Copy` and `Data` when `T` does, plus `Default` (`[]`), `Iterable`, `Index<Int>` and `Contains<T>`.

## Fixed-size arrays

`[T; N]` holds exactly `N` items inline, without a heap allocation: `val rgb: [Byte; 3] = [255, 128, 0];`. `[value; N]` holds `N` copies of `value`, which it borrows; the type of the value must implement `Copy` (`E0604`). `[none; N]` works for every type. The array has the methods of a list that only read it, such as `len`, `map`, `sum` and `join`, and also `x in xs` and `xs[a..b]`. They read the items where they are, without copying the array. The methods that change a list, such as `push` and `sort`, need a `List`. `SmallList<T, N>` ([collections](collections.md)) is a growable list that stores up to `N` items inline.

## See also

- [map](map.md), [set](set.md) and [collections](collections.md) for other ways to store values.
- [iter](iter.md) for lazy versions of the transformations.
- [06](https://github.com/tsootr/book/blob/main/06-memory.md#values-all-the-way-down) for why a copy of a list is independent of the original.

## Design rationale

- **Eager methods on `List`, lazy ones on `iter()`.** Most lists in a service are short (the items of an order, the rows of a page), and `xs.filter(…)` returning a `List` reads naturally. Long chains over large data use `iter()` and allocate once at `collect()`.
- **`xs[i]` panics and `get(i)` returns an `Option`.** An index computed by the program is right by construction, so a wrong one is a bug to report loudly. An index from outside is input, and absence is an expected case.
- **Copy-on-write buffers** make `.copy()` cheap, so value semantics cost nothing when the copy is never modified ([06](https://github.com/tsootr/book/blob/main/06-memory.md#values-all-the-way-down)).
- **Stable `sort`.** Sorting by one key after another gives the expected result, and output doesn't change between runs.
