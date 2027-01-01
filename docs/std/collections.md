# Specialised collections: `std/collections`

Collections for specific needs. `List`, `Map` and `Set`, in the prelude, cover most code; reach for these when you need ordering, a queue, a cache or a graph.

```tsootr
import std/collections.{Deque, PriorityQueue, SortedMap, SortedSet, LruCache, Arena, Id, BitSet, SmallList};
```

```tsootr
mut recent: LruCache<Str, Int> = LruCache.new(2);
_ = recent.insert("a", 1);
_ = recent.insert("b", 2);
_ = recent.get("a");                       // "a" is now the most recently used
val evicted = recent.insert("c", 3);       // the cache is full: "b" goes
println(evicted);
// Output: some((b, 2))
```

Guide: [07 — Strings and collections](https://github.com/tsootr/book/blob/main/07-strings-and-collections.md) introduces the prelude collections; [06](https://github.com/tsootr/book/blob/main/06-memory.md#prefer-arenas-for-graphs) explains arenas.

All of them are values with explicit, cheap `.copy()`, like `List` and `Map`, and implement `Iterable`, `Debug` and `Eq` when their items do.

| Type | Use it for |
|---|---|
| [`Deque<T>`](#dequet) | a queue: add and remove at both ends in O(1) |
| [`PriorityQueue<T>`](#priorityqueuet) | always taking the smallest (or largest) item next |
| [`SortedMap<K, V>`, `SortedSet<T>`](#sortedmapk-v-and-sortedsett) | keys kept in order, range queries |
| [`LruCache<K, V>`](#lrucachek-v) | a size-limited cache that evicts the least recently used entry |
| [`Arena<T>` and `Id<T>`](#arenat-and-idt) | graphs and trees: nodes refer to each other by id |
| [`BitSet`](#bitset) | a compact set of small integers |
| [`SmallList<T, N>`](#smalllistt-n) | a list that stores up to `N` items without a heap allocation |

## `Deque<T>`

```tsootr
mut jobs: Deque<Str> = Deque.new();
jobs.push_back("resize");
jobs.push_back("upload");
jobs.push_front("urgent");                // jumps the queue
while jobs.pop_front() is some(job) { println(job); }
// Output:
// urgent
// resize
// upload
```

| Signature | Description |
|---|---|
| `Deque.new() -> Deque<T>`, `Deque.with_capacity(n: Int) -> Deque<T>` | an empty queue; with room for `n` items |
| `fn push_back(mut self, own x: T) -> ()` / `fn push_front(mut self, own x: T) -> ()` | adds at the back or the front, O(1) |
| `fn pop_back(mut self) -> Option<T>` / `fn pop_front(mut self) -> Option<T>` | removes from the back or the front; `none` when empty |
| `fn front(self) -> Option<T>` / `fn back(self) -> Option<T>` | the first or last item, without removing it |
| `fn len(self) -> Int`, `fn is_empty(self) -> Bool`, `fn clear(mut self) -> ()` | the number of items; whether there are none; removes every item |
| `d[i]`, `fn get(self, i: Int) -> Option<T>` | from the front |

## `PriorityQueue<T>`

Returns the **smallest** item first (by `Ord`). For largest first, wrap the item in `Reverse(x)`.

| Signature | Description |
|---|---|
| `PriorityQueue.new() -> PriorityQueue<T>` | `T: Ord` |
| `fn push(mut self, own x: T) -> ()` | O(log n) |
| `fn pop(mut self) -> Option<T>` | removes the smallest, O(log n) |
| `fn peek(self) -> Option<T>` | the smallest item, without removing it |
| `fn len(self) -> Int`, `fn is_empty(self) -> Bool` | the number of items; whether there are none |

```tsootr
mut timers: PriorityQueue<(Duration, Str)> = PriorityQueue.new();
timers.push((30s, "flush"));
timers.push((5s, "ping"));
timers.push((10s, "retry"));
println(timers.pop());                    // the smallest first
mut biggest: PriorityQueue<Reverse<Int>> = PriorityQueue.new();
for n in [3, 9, 4] { biggest.push(Reverse(n)); }
println(biggest.pop().map(fn(r) => r.0));
// Output:
// some((5s, ping))
// some(9)
```

## `SortedMap<K, V>` and `SortedSet<T>`

Same methods as [`Map`](map.md) and [`Set`](set.md), with keys kept in ascending order (`K: Ord`, no `Hash` needed), plus:

| Signature | Description |
|---|---|
| `fn range(self, r: Range<K>) -> Iter<(K, V)>` | entries with keys in `r`, in order |
| `fn first(self) -> Option<(K, V)>` / `fn last(self) -> Option<(K, V)>` | smallest / largest key |
| `fn floor(self, k: K) -> Option<(K, V)>` | the largest key `<= k` |
| `fn ceiling(self, k: K) -> Option<(K, V)>` | the smallest key `>= k` |
| `fn pop_first(mut self) -> Option<(K, V)>` / `fn pop_last(mut self) -> Option<(K, V)>` | removes and returns the entry with the smallest or largest key |

`SortedSet<T>` has the same methods without the values.

```tsootr
mut prices: SortedMap<Int, Str> = SortedMap.new();
prices[30] = "basic";
prices[10] = "free";
prices[90] = "pro";
println(prices.range(10..50).collect());
println(prices.floor(50));                // the largest key <= 50
println(prices.ceiling(50));
// Output:
// [(10, free), (30, basic)]
// some((30, basic))
// some((90, pro))
```

## `LruCache<K, V>`

| Signature | Description |
|---|---|
| `LruCache.new(capacity: Int) -> LruCache<K, V>` | `K: Hash + Eq` |
| `fn get(mut self, k: K) -> Option<V>` | marks `k` as recently used, hence `mut` |
| `fn peek(self, k: K) -> Option<V>` | reads without updating the order |
| `fn insert(mut self, own k: K, own v: V) -> Option<(K, V)>` | returns the evicted entry, if any |
| `fn remove(mut self, k: K) -> Option<V>` | removes an entry, returning its value |
| `fn len(self) -> Int`, `fn capacity(self) -> Int` | the number of entries; the most it holds before evicting |

To share a cache between tasks, wrap it: `SyncSharedPtr<Mutex<LruCache<K, V>>>` ([sync](sync.md)).

## `Arena<T>` and `Id<T>`

Values can't hold references to each other, so graph-shaped data stores its nodes in an arena and refers to them by `Id<T>`, a small plain number ([06](https://github.com/tsootr/book/blob/main/06-memory.md#prefer-arenas-for-graphs)).

```tsootr
struct Category { name: Str, parent: Option<Id<Category>> }

mut cats: Arena<Category> = Arena.new();
val root = cats.add(Category { name: "All", parent: none });
val books = cats.add(Category { name: "Books", parent: root });
println(cats[cats[books].parent ?? root].name);
// Output: All
```

| Signature | Description |
|---|---|
| `Arena.new() -> Arena<T>` | an empty arena |
| `fn add(mut self, own x: T) -> Id<T>` | stores `x` and returns its id |
| `arena[id]` | projection: read, assign and pass with `&`; panics if `id` was removed |
| `fn get(self, id: Id<T>) -> Option<T>` | the value, or `none` if it was removed |
| `fn remove(mut self, id: Id<T>) -> Option<T>` | the id is never reused |
| `fn len(self) -> Int`, `fn iter(self) -> Iter<(Id<T>, T)>` | the number of values; every value with its id, in the order they were added |

`Id<T>` is `Plain`, `Eq`, `Hash`, `Ord`, `Debug` and `Data`. An id from one arena can't be confused with an id of another item type.

## `BitSet`

| Signature | Description |
|---|---|
| `BitSet.new() -> BitSet`, `BitSet.with_capacity(bits: Int) -> BitSet` | an empty set; with room for the numbers below `bits` |
| `fn insert(mut self, n: Int) -> Bool` / `fn remove(mut self, n: Int) -> Bool` | `n >= 0` |
| `fn contains(self, n: Int) -> Bool` | whether `n` is a member |
| `fn len(self) -> Int` | number of members |
| `fn union`, `intersection`, `difference(self, other: BitSet) -> BitSet` | the same combinations as on [`Set`](set.md#combining), on whole words at a time |

## `SmallList<T, N>`

Has every method of [`List`](list.md). The first `N` items are stored inside the value itself; it moves to the heap only when it grows beyond `N`. Useful for lists that are almost always short, such as the tags of a request.

```tsootr
mut tags: SmallList<Str, 4> = SmallList.new();
tags.push("api");
tags.push("v2");                          // still inline: no heap allocation
println(tags.len());
// Output: 2
```

## `Reverse<T>`

`Reverse(x)` inverts the ordering of `x`: `Reverse(2) < Reverse(1)`. Use it with `PriorityQueue`, `sort_by_key` or `SortedMap` to get descending order.

## See also

- [list](list.md), [map](map.md) and [set](set.md), the prelude collections.
- [sync](sync.md) to share a collection between tasks.
- [06](https://github.com/tsootr/book/blob/main/06-memory.md#prefer-arenas-for-graphs) for graphs without references.

## Design rationale

- **A small prelude, specialised types on import.** `List`, `Map` and `Set` cover most code; the others have trade-offs (ordering, eviction, ids) a reader should notice, so an import names them.
- **Arenas instead of references between values.** Values can't refer to each other ([06](https://github.com/tsootr/book/blob/main/06-memory.md#why-there-are-no-references-in-structs)). An arena with typed ids gives graphs and trees without shared mutable state, and an id from one arena can't be used by mistake for another kind of value.
- **`LruCache.get` takes `mut self`.** Reading updates the order of use, and the signature says so; `peek` reads without that effect.
