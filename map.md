# `Map<K, V>`

A collection of keys, each with a value, that finds a key quickly. In the prelude.

- Iteration follows **insertion order**, so output, tests and JSON are the same on every run.
- `K` must implement `Hash` and `Eq` ([hash.tsr](https://github.com/tsootr/examples/blob/main/traits/hash.tsr)).
- The hash function is randomised per process, so an attacker can't send keys chosen to all land in the same slot and slow the map down (a *hash-flooding* attack). For hashes that stay the same between runs, see [hash](hash.md).
- `map[k]` returns `Option<V>`: a missing key is normal data, not a bug ([07](https://github.com/tsootr/book/blob/main/07-strings-and-collections.md#mapk-v)).

For keys kept in sorted order, use `SortedMap` ([collections](collections.md)).

```tsootr
mut stock: Map<Str, Int> = ["apple": 3, "pear": 0];
stock["kiwi"] = 12;                                   // insert or replace
stock.update("apple", fn(mut n) => n -= 1);
val pears = stock["pear"] ?? 0;
for (fruit, n) in stock { println("{fruit}: {n}"); }
// Output:
// apple: 2
// pear: 0
// kiwi: 12
```

Guide: [07 — Strings and collections](https://github.com/tsootr/book/blob/main/07-strings-and-collections.md#mapk-v).

## Creating

| Signature | Description |
|---|---|
| `[k1: v1, k2: v2]`, `[:]` | map literal; the empty map is `[:]` |
| `Map.new() -> Map<K, V>` | an empty map |
| `Map.with_capacity(n: Int) -> Map<K, V>` | an empty map with room for `n` entries without reallocating |
| `Map.of(own pairs: List<(K, V)>) -> Map<K, V>` | moves the pairs into a map; later duplicates replace earlier ones |

## Reading

A map owns its keys and values. A method that gives you one while the map keeps it copies it, which needs `V: Copy` (and `K: Copy` for keys). These are marked "copies".

| Signature | Description |
|---|---|
| `m[k]` | `Option<V>`: the value, or `none`; copies, except where it is [only looked at](#one-value-in-place) |
| `fn get(self, k: K) -> Option<V>` | same as `m[k]`; always copies |
| `fn get_or(self, k: K, own default: V) -> V` | the value, or `default` when the key is missing; copies |
| `fn contains_key(self, k: K) -> Bool` | used by `k in m` |
| `fn len(self) -> Int`, `fn is_empty(self) -> Bool` | the number of entries; whether there are none |
| `fn keys(self) -> Iter<K>` / `fn values(self) -> Iter<V>` | in insertion order; copies |
| `for (k, v) in m` | each key with its value, in insertion order; copies nothing |
| `fn iter(self) -> Iter<(K, V)>` | the entries, in insertion order; copies |
| `fn first(self) -> Option<(K, V)>` / `fn last(self) -> Option<(K, V)>` | oldest and newest entry; copies |

```tsootr
val ages = ["ada": 36, "alan": 41];
println(ages["bob"]);                     // a missing key is `none`, not a panic
println(ages.get_or("bob", 0));
println("alan" in ages);
println(ages.first());
// Output:
// none
// 0
// true
// some((ada, 36))
```

### One value in place

`match`, `is` and `?.` look at a value where it is, without a copy, so the values may have a type that can't be copied. With `&`, a name written `mut` in the pattern changes the value in the map:

```tsootr
struct Stock { name: Str, sizes: List<Int> }

fn main() -> () {
    mut shop = ["a1": Stock { name: "shirt", sizes: [38] }];
    if &shop["a1"] is some(mut s) { s.sizes.push(40); }
    match shop["a1"] {
        some(s) => println("{s.name}: {s.sizes}"),
        none => println("not sold here"),
    }
    println(shop["b2"]?.name ?? "unknown");
}
// Output:
// shirt: [38, 40]
// unknown
```

The map can't change while the value is used. To keep the value longer, write `.copy()`. `update` and `upsert` below do the same with a function.

## Modifying (`mut` maps)

| Signature | Description |
|---|---|
| `m[k] = v` | inserts, or replaces the value of an existing key (keeping its position) |
| `fn insert(mut self, own k: K, own v: V) -> Option<V>` | returns the old value, if any |
| `fn remove(mut self, k: K) -> Option<V>` | returns the removed value |
| `fn retain(mut self, f: fn(K, V) -> Bool) -> ()` | keeps the entries for which `f` is true, in their order |
| `fn extend(mut self, own other: Map<K, V>) -> ()` | moves every entry of `other` into the map; an existing key gets the new value and keeps its position |
| `fn clear(mut self) -> ()` | removes every entry |
| `fn update(mut self, k: K, f: fn(mut V) -> ()) -> Bool` | changes the value of `k` in place; whether the key was present |
| `fn upsert(mut self, own k: K, own default: V, f: fn(mut V) -> ()) -> ()` | changes the value of `k` in place, or inserts `default` if the key is missing |
| `fn or_insert(mut self, own k: K, own default: V) -> ()` | inserts `default` if the key is missing |
| `fn or_insert_with(mut self, own k: K, f: fn() -> V) -> ()` | the same, but computes the value only when needed |

```tsootr
mut m = ["a": 1, "b": 2];
m["a"] = 10;                              // replacing keeps the position
println(m.insert("c", 3));                // no old value
println(m.remove("b"));
println(m);
// Output:
// none
// some(2)
// [a: 10, c: 3]
```

`upsert` counts or collects in one call:

```tsootr
# val text = "the cat saw The dog";
mut counts: Map<Str, Int> = [:];
for word in text.split_whitespace() {
    counts.upsert(word.to_lower(), 1, fn(mut n) => n += 1);
}
println(counts["the"] ?? 0);
// Output: 2
```

A loop changes every value in place. The keys can't change:

```tsootr
mut prices = ["tea": 200, "cake": 350];
for mut (name, cents) in prices {
    if name != "tea" { cents -= 50; }
}
println(prices);
// Output: [tea: 200, cake: 300]
```

A closure passed to a method of `Map` may use `try`; the call then fails with its errors, as for a list ([closures that fail](list.md#closures-that-fail)).

## Transforming

| Signature | Description |
|---|---|
| `fn map_values<W>(self, f: fn(V) -> W) -> Map<K, W>` | the same keys, in the same order, with `f` applied to each value |
| `fn filter(self, f: fn(K, V) -> Bool) -> Map<K, V>` | the entries for which `f` is true; copies |
| `fn sorted_by_key(self) -> List<(K, V)>` | `K: Ord`; copies |
| `fn to_list(self) -> List<(K, V)>` | the entries as pairs, in insertion order; copies |
| `fn invert(self) -> Map<V, K>` | `V: Hash + Eq`; later keys win on duplicates; copies |

```tsootr
val stock = ["pear": 0, "fig": 4, "apple": 3];
println(stock.filter(fn(_, n) => n > 0).map_values(fn(n) => n * 10));
println(stock.sorted_by_key());
// Output:
// [fig: 40, apple: 30]
// [(apple, 3), (fig, 4), (pear, 0)]
```

## Traits

`Map<K, V>` implements `Eq` (same entries, order ignored), `Debug`, `Copy` and `Data` (as an object, or a table, when `K` is `Str`) when its parts do, plus `Default` (`[:]`), `Iterable` and `Contains<K>`.

## See also

- [set](set.md), [list](list.md), and [collections](collections.md) for `SortedMap` and `LruCache`.
- [hash](hash.md) for hashes that stay the same between runs.
- [07](https://github.com/tsootr/book/blob/main/07-strings-and-collections.md#mapk-v) for an introduction.

## Design rationale

- **Insertion order.** A map whose iteration order changes between runs makes output, snapshots and JSON responses differ for no reason. Keeping insertion order costs a little memory and makes every run reproducible.
- **`m[k]` returns an `Option`.** A key that isn't in a map is ordinary data (an unknown user id, a missing header), so it is handled like any other absence instead of panicking.
- **Randomised hashing.** A server's maps are filled from requests; a fixed hash function would let a client choose keys that all collide and slow every lookup down. Programs that need stable hashes ask for them explicitly ([hash](hash.md)).
- **In-place changes take a closure.** A value inside the map can't be returned as a borrow, so `update` and `upsert` lend it to a function for the length of the call. The map still looks the key up only once when it is present.
