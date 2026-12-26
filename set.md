# `Set<T>`

A collection of distinct values that answers "is this value in it?" quickly. In the prelude.

Like [`Map`](map.md), a `Set` iterates in insertion order, and `T` must implement `Hash` and `Eq`. For sorted values, use `SortedSet` ([collections](collections.md)).

```tsootr
# val signups = ["ada@example.com", "ADA@example.com", "bob@example.com"];
mut seen: Set<Str> = Set.new();
for email in signups {
    if !seen.insert(email.to_lower()) {
        log.warn("duplicate signup: {email}");
    }
}
println(seen.len());
// Output: 2
```

Guide: [07 — Strings and collections](https://github.com/tsootr/book/blob/main/07-strings-and-collections.md#sett).

## Creating

| Signature | Description |
|---|---|
| `Set.new() -> Set<T>` | an empty set |
| `Set.with_capacity(n: Int) -> Set<T>` | an empty set with room for `n` values without reallocating |
| `Set.of(own items: List<T>) -> Set<T>` | moves the items into a set; duplicates are dropped: `Set.of(["a", "b", "a"])` has 2 items |

## Reading

| Signature | Description |
|---|---|
| `fn contains(self, x: T) -> Bool` | used by `x in s` |
| `fn len(self) -> Int`, `fn is_empty(self) -> Bool` | the number of values; whether there are none |
| `fn iter(self) -> Iter<T>` | in insertion order (`T: Copy`) |
| `fn is_subset(self, other: Set<T>) -> Bool`, `fn is_superset(self, other: Set<T>) -> Bool` | whether every value of `self` is in `other`; whether every value of `other` is in `self` |
| `fn is_disjoint(self, other: Set<T>) -> Bool` | no value in common |

## Modifying (`mut` sets)

| Signature | Description |
|---|---|
| `fn insert(mut self, own x: T) -> Bool` | `true` if `x` was new |
| `fn remove(mut self, x: T) -> Bool` | `true` if `x` was present |
| `fn retain(mut self, f: fn(T) -> Bool) -> ()` | keeps the values for which `f` is true |
| `fn extend(mut self, own other: Set<T>) -> ()` | moves every value of `other` into the set; values already present keep their position |
| `fn clear(mut self) -> ()` | removes every value |

## Combining

Each returns a new set.

| Signature | Description |
|---|---|
| `fn union(self, other: Set<T>) -> Set<T>` | values in either set; this method and the three below need `T: Copy` |
| `fn intersection(self, other: Set<T>) -> Set<T>` | values in both |
| `fn difference(self, other: Set<T>) -> Set<T>` | values in `self` but not in `other` |
| `fn symmetric_difference(self, other: Set<T>) -> Set<T>` | values in exactly one of them |
| `fn to_list(self) -> List<T>` | the values as a list, in insertion order (`T: Copy`) |

```tsootr
val mine = Set.of(["web", "api", "rust"]);
val yours = Set.of(["api", "cli"]);
println(mine.union(yours));
println(mine.intersection(yours));
println(mine.difference(yours));
println(mine.symmetric_difference(yours));
// Output:
// {web, api, rust, cli}
// {api}
// {web, rust}
// {web, rust, cli}
```

## Traits

`Eq` (same values, order ignored), `Debug`, `Copy`, `Data` (as a list) when `T` does, plus `Default`, `Iterable` and `Contains<T>`.

## See also

- [map](map.md), whose keys behave like a set.
- [collections](collections.md) for `SortedSet` and `BitSet`.
- [07](https://github.com/tsootr/book/blob/main/07-strings-and-collections.md#sett) for an introduction.

## Design rationale

- **`insert` returns whether the value was new.** Checking for a duplicate and adding the value is one operation, so code like the example above needs one lookup instead of two.
- **Insertion order**, as for [`Map`](map.md#design-rationale): printing or serialising a set gives the same result on every run.
