# Sharing and synchronisation: `std/sync`

Types for sharing a value between several owners and between tasks. `SinglePtr`, `SharedPtr`, `SyncSharedPtr`, `WeakPtr` and `CheckedPtr` are in the prelude; the others come from `std/sync`:

```tsootr
import std/sync.{Mutex, RwLock, Atomic, Semaphore, Once, Lazy, WorkQueue, broadcast};
```

```tsootr
val hits = SyncSharedPtr.new(Atomic<Int>.new(0));
val seen = SyncSharedPtr.new(Mutex.new(Set<Str>.new()));
scope {
    for page in own ["/", "/about", "/"] {
        spawn {
            _ = hits.add(1);
            seen.lock(fn(mut s) => { _ = s.insert(page); });
        }
    }
}
println("{hits.load()} hits, {seen.lock(fn(s) => s.len())} pages");
// Output: 3 hits, 2 pages
```

Guide: [06 — Shared ownership](https://github.com/tsootr/book/blob/main/06-memory.md#shared-ownership) and [13 — Shared state](https://github.com/tsootr/book/blob/main/13-concurrency.md#shared-state).

Most code needs none of these: values are owned by one variable and passed by borrowing. Use them when a value really has **several owners**:

| Need | Single task | Across tasks |
|---|---|---|
| shared, read-only | `SharedPtr<T>` | `SyncSharedPtr<T>` |
| shared, modifiable | `SharedPtr<CheckedPtr<T>>` | `SyncSharedPtr<Mutex<T>>`, `SyncSharedPtr<RwLock<T>>` |
| a shared counter or flag | `SharedPtr<CheckedPtr<Int>>` | `SyncSharedPtr<Atomic<Int>>` |
| a non-owning handle | `WeakPtr<T>` | none yet |

Across tasks, there are also types for work that isn't about one value:

| Need | Type |
|---|---|
| a limit on how many tasks do something at once | [`Semaphore`](#semaphore) |
| a value that is computed once, when it is first needed | [`Lazy<T>` and `Once<T>`](#oncet-and-lazyt) |
| work that several tasks share | [`WorkQueue<T>`](#workqueuet) |
| news that every task should hear | [`broadcast`](#broadcast) |

All of them are safe: the compiler or the running program stops every wrong use. They have nothing to do with `Ptr` and `PtrMut` of [std/sys](../rules/README.md#system-layer), which are plain addresses for system code.

The single-task types are not `Send`: the compiler refuses to let them cross into another task ([13](https://github.com/tsootr/book/blob/main/13-concurrency.md#send)).

Mutation always goes through a closure (`m.lock(fn(mut v) => …)`), so a lock can't be held by mistake after the closure ends, and an unlock can't be forgotten.

## `SinglePtr<T>`

A value stored on the heap with a single owner. Needed for recursive types (`variant Expr { Num(Int), Add(SinglePtr<Expr>, SinglePtr<Expr>) }`).

| Signature | Description |
|---|---|
| `SinglePtr.new(own x: T) -> SinglePtr<T>` | moves `x` to the heap |
| reading, patterns, method calls | go through to the inner value ([below](#reading-the-value-inside)) |
| `fn into_inner(own self) -> T` | takes the value out, consuming the wrapper |

## `SharedPtr<T>` and `SyncSharedPtr<T>`

Shared, **read-only** ownership: the value is freed when the last handle is dropped. `SyncSharedPtr` uses an atomic count, so it can be shared between tasks; `SharedPtr` is faster but stays in one task.

| Signature | Description |
|---|---|
| `SharedPtr.new(own x: T) -> SharedPtr<T>` / `SyncSharedPtr.new(own x: T) -> SyncSharedPtr<T>` | the first handle to a new shared value |
| `fn copy(self) -> SharedPtr<T>` | a new handle to the same value (O(1), no deep copy) |
| reading, patterns, method calls | go through to the value, read-only ([below](#reading-the-value-inside)) |
| `fn make_mut<R>(mut self, f: fn(mut T) -> R) -> R where T: Copy` | copy-on-write: `f` modifies the value in place if this is the only handle, weak ones included; otherwise the value is copied first and this handle gets the copy |
| `fn downgrade(self) -> WeakPtr<T>` | a handle that doesn't keep the value alive (`SharedPtr` only) |
| `fn count(self) -> Int` | number of strong handles |
| `fn ptr_eq(self, other: SharedPtr<T>) -> Bool` | same allocation |

```tsootr
val a = SharedPtr.new([1, 2, 3]);
mut b = a;                                // a second handle, not a copy of the list
println(a.count());
b.make_mut(fn(mut xs) => xs.push(4));     // shared, so `b` gets its own copy first
println("{a.count()} {a.len()} {b.len()}");
// Output:
// 2
// 1 3 4
```

### Reading the value inside

`SinglePtr<T>`, `SharedPtr<T>` and `SyncSharedPtr<T>` are accepted wherever a `T` is only read, so the value inside needs no extra step ([memory](../rules/README.md#life-of-a-value--reading-through-singleptr-sharedptr-and-syncsharedptr)):

```tsootr
fn total(xs: List<Int>) -> Int => xs.sum();

val shared = SharedPtr.new([1, 2, 3]);
println("{shared[0]} {shared.len()} {total(shared)}");
// Output: 1 3 6
```

They implement `Eq`, `Ord`, `Hash`, `Show` and `Debug` when `T` does, and show the value inside. `SinglePtr<T>` implements `Copy` when `T` does, and its copy is independent.

## `WeakPtr<T>`

A handle to the value of a `SharedPtr` that doesn't keep it alive, used to break cycles (a child pointing back to its parent).

| Signature | Description |
|---|---|
| `fn get(self) -> Option<SharedPtr<T>>` | `none` if the value was freed |

## `CheckedPtr<T>`

Modification of a shared value inside one task. This runtime checked pointer makes sure that two modifications never overlap.

| Signature | Description |
|---|---|
| `CheckedPtr.new(own x: T) -> CheckedPtr<T>` | a runtime checked pointer to `x` |
| `fn update(self, f: fn(mut T) -> ()) -> ()` | panics if called again from inside `f` |
| `fn read<R>(self, f: fn(T) -> R) -> R` | runs `f` with read access to the value |
| `fn replace(self, own x: T) -> T` | stores `x` and returns the previous value |

```tsootr
val counter = SharedPtr.new(CheckedPtr.new(0));
val other = counter;
other.update(fn(mut n) => n += 5);
println(counter.read(fn(n) => n));        // both handles see the change
// Output: 5
```

## `Mutex<T>`

Exclusive access across tasks: one task at a time runs its closure.

| Signature | Description |
|---|---|
| `Mutex.new(own x: T) -> Mutex<T>` | a mutex protecting `x` |
| `fn lock<R, E>(self, f: fn(mut T) -> R fails E) -> R fails E` | waits for the lock, runs `f`, releases |
| `fn try_lock<R, E>(self, f: fn(mut T) -> R fails E) -> Option<R> fails E` | `none` if the lock is taken |
| `fn into_inner(own self) -> T` | takes the value out, consuming the wrapper |

The lock is released when `f` ends, also if it fails, panics or is cancelled. Calling `lock` again inside `f` waits for itself, without end. To wait for a limited time, put the call into a `timeout` ([task](task.md#functions)).

Don't do I/O inside `lock`: every other task that needs the lock waits for it. *Planned:* the lint `lock-across-io` reports it.

## `RwLock<T>`

Many readers at once, or one writer. It is worth it when reading is frequent and takes a while. For short access, a `Mutex` is faster.

| Signature | Description |
|---|---|
| `RwLock.new(own x: T) -> RwLock<T>` | a lock protecting `x` |
| `fn read<R, E>(self, f: fn(T) -> R fails E) -> R fails E` | shared access: other readers may run at the same time |
| `fn write<R, E>(self, f: fn(mut T) -> R fails E) -> R fails E` | exclusive access: waits until every reader and writer is done |
| `fn into_inner(own self) -> T` | takes the value out, consuming the wrapper |

```tsootr
val prices = RwLock.new(["tea": 300]);
scope {
    for _ in 0..3 { spawn { _ = prices.read(fn(p) => p["tea"]); } }
    spawn prices.write(fn(mut p) { p["coffee"] = 450; });
}
println(prices.read(fn(p) => p.len()));
// Output: 2
```

**A waiting writer goes first:** readers that come after it wait, so frequent reading can't keep a writer out for ever. For this reason, don't call `read` or `write` of the same lock inside `read` or `write`. The task could wait for itself.

## `Atomic<T>`

Lock-free counters and flags. `T` is an integer type or `Bool`.

| Signature | Description |
|---|---|
| `Atomic<T>.new(x: T) -> Atomic<T>` | an atomic holding `x` |
| `fn load(self) -> T` / `fn store(self, x: T) -> ()` | reads the value; replaces it |
| `fn add(self, n: T) -> T` / `fn sub(self, n: T) -> T` | returns the previous value |
| `fn swap(self, x: T) -> T` | stores `x` and returns the previous value |
| `fn compare_swap(self, expected: T, new: T) -> Result<T, T>` | `ok(previous)` if it was `expected`, else `err(actual)` |

```tsootr
val state = Atomic<Int>.new(0);
println(state.compare_swap(0, 1));        // 0 → 1
println(state.compare_swap(0, 2));        // already 1: unchanged
// Output:
// ok(0)
// err(1)
```

All operations are sequentially consistent: every task sees them in the same order.

## `Semaphore`

Limits how many tasks do something at the same time, such as calls to a rate-limited API.

| Signature | Description |
|---|---|
| `Semaphore.new(permits: Int) -> Semaphore` | a semaphore that lets `permits` callers in at once. Fewer than 1 panics |
| `fn acquire<R, E>(self, f: fn() -> R fails E) -> R fails E` | waits for a permit, runs `f`, returns the permit, also if `f` fails or panics |
| `fn try_acquire<R, E>(self, f: fn() -> R fails E) -> Option<R> fails E` | `none` if no permit is free, for example to answer "try again later" |
| `fn available(self) -> Int` | the number of permits free now |

`Semaphore` is `Copy`: copies share the same permits, so one semaphore created in `main` can be handed to every request handler.

```tsootr
val api = Semaphore.new(2);
val peak = SyncSharedPtr.new(Atomic<Int>.new(0));
val now = SyncSharedPtr.new(Atomic<Int>.new(0));
scope {
    for _ in 0..5 {
        spawn api.acquire(fn() => {
            val n = now.add(1) + 1;
            _ = peak.swap(max(peak.load(), n));
            sleep(10ms);
            _ = now.sub(1);
        });
    }
}
println(peak.load() <= 2);
// Output: true
```

## `Once<T>` and `Lazy<T>`

One-time initialisation, safe across tasks.

| Signature | Description |
|---|---|
| **`Lazy<T>`** | knows from the start how to compute its value |
| `Lazy.new(own f: fn() -> T) -> Lazy<T>` | `f` runs on first access |
| `fn get(self) -> T where T: Copy` | the value, computing it if needed (other tasks wait) |
| **`Once<T>`** | an empty place, set at most once |
| `Once<T>.new() -> Once<T>` | nothing in it yet |
| `fn get_or_init<E>(self, f: fn() -> T fails E) -> T fails E where T: Copy` | the value, running `f` to set it if there is none (concurrent callers wait) |
| `fn get(self) -> Option<T> where T: Copy` | `none` before initialisation; doesn't wait |

`get` gives a copy. If the value is large, or has no copy, put it into a `SyncSharedPtr`, whose copy is only another handle.

If `f` fails or panics, nothing is set, and the next caller runs its `f` again. So a failed connection, for example, is tried again. `f` can't ask for the same value: it would wait for itself.

```tsootr
val settings = Lazy.new(fn() => { println("loading"); ["mode": "fast"] });
println(settings.get()["mode"]);
println(settings.get()["mode"]);          // computed once
// Output:
// loading
// some(fast)
// some(fast)
```

## `WorkQueue<T>`

A queue that many producers fill and many workers drain; each item goes to exactly one worker.

| Signature | Description |
|---|---|
| `WorkQueue<T>.new(capacity: Int) -> WorkQueue<T>` | an empty queue that holds at most `capacity` items |
| `fn push(self, own x: T) -> () fails Closed` | waits while full |
| `fn try_push(self, own x: T) -> () fails Closed, Full` | doesn't wait |
| `fn pop(self) -> Option<T>` | waits for an item; `none` once closed and empty |
| `fn close(self) -> ()` | stops new pushes; workers finish the items already queued |
| `fn len(self) -> Int` | the items that wait in the queue |
| `fn copy(self) -> WorkQueue<T>` | another handle to the same queue |

`WorkQueue<T>` is iterable: `for job in queue { … }` ends when the queue is closed and drained. Close it yourself: the workers have handles too, so the queue can't tell when the last producer is gone. Channels, the other way to pass values between tasks, are on the [task](task.md#channels) page.

```tsootr
val queue = WorkQueue<Int>.new(10);
val done = SyncSharedPtr.new(Atomic<Int>.new(0));
scope {
    for _ in 0..3 {
        val q = queue.copy();
        spawn { for job in q { _ = done.add(job); } }
    }
    for job in 1..=4 { try queue.push(job); }
    queue.close();
}
println(done.load());
// Output: 10
```

## `broadcast`

Passes every value to every subscriber, such as the messages of a chat to all open connections.

| Signature | Description |
|---|---|
| `broadcast<T: Copy>(capacity: Int = 64) -> (Publisher<T>, Subscriber<T>)` | the two ends. Each subscriber keeps up to `capacity` values that it hasn't received yet. Fewer than 1 panics |
| **`Publisher<T>`** | the sending end; `Copy`, so several tasks can publish |
| `fn send(self, x: T) -> ()` | gives `x` to every subscriber, and never waits. Without subscribers, nothing happens |
| `fn close(self) -> ()` | ends it for every subscriber; dropping the last publisher does the same. What is sent later is ignored |
| **`Subscriber<T>`** | a receiving end |
| `fn recv(self) -> Option<T>` | waits for the next value; `none` once closed and empty |
| `fn try_recv(self) -> Option<T>` | doesn't wait |
| `fn missed(self) -> Int` | how many values this subscriber has skipped so far |
| `fn copy(self) -> Subscriber<T>` | a new subscriber, which receives what is sent from now on |

`Subscriber<T>` is iterable: `for x in sub { … }` ends when the broadcast is closed.

```tsootr
val (news, first) = broadcast<Str>(capacity: 2);
val second = first.copy();
news.send("open");
println("{first.recv():?} {second.recv():?}");
for n in 1..=3 { news.send("order {n}"); }        // `first` has room for two
news.close();
for x in first { println(x); }
println("missed: {first.missed()}");
// Output:
// some("open") some("open")
// order 2
// order 3
// missed: 1
```

**A slow subscriber doesn't slow down the others.** When it has `capacity` values waiting, the oldest one is skipped for each new one. If every value counts, give each receiver a [channel](task.md#channels) of its own: there the sender waits.

An arm of `select` can't wait for a `Subscriber`. Let a small task pass the values on to a channel.

## Testing

Code that shares state between tasks is tested with `@deterministic` tests, which run the tasks in a reproducible order and replay a failing interleaving from its seed ([11](https://github.com/tsootr/book/blob/main/11-testing.md#testing-concurrent-code)).

## See also

- [task](task.md) for tasks, scopes and channels.
- [06](https://github.com/tsootr/book/blob/main/06-memory.md#shared-ownership) and [13](https://github.com/tsootr/book/blob/main/13-concurrency.md#shared-state) for when sharing is needed at all.
- [concurrency](../rules/README.md#tasks--send) for which types can cross into another task.

## Design rationale

- **Locks take a closure.** A lock guard that can be stored can also be kept by mistake across a long operation or never released. Passing the critical section as a closure ends the lock with the closure, always.
- **Shared values are read-only unless wrapped.** Shared ownership would otherwise let two owners see each other's changes, which value semantics rule out ([06](https://github.com/tsootr/book/blob/main/06-memory.md#shared-ownership)). The wrapper type says how concurrent changes are kept apart.
- **A broadcast never waits.** One client with a bad connection would otherwise hold up everyone else. Skipping its oldest values keeps the newest ones, and `missed` shows that it happened.
- **One type per need.** `SharedPtr`/`SyncSharedPtr`, `CheckedPtr`/`Mutex` and the rest differ in cost and in whether they cross tasks; the compiler's `Send` check stops the single-task version from being used across tasks by accident.
- **Sequentially consistent atomics only.** Weaker memory orderings are faster on some processors but are a common source of subtle bugs; services rarely need them.
