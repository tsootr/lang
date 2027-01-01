# Sharing and synchronisation: `std/sync`

Types for sharing a value between several owners and between tasks. `SinglePtr`, `SharedPtr`, `SyncSharedPtr`, `WeakPtr` and `CheckedPtr` are in the prelude; the others come from `std/sync`:

```tsootr
import std/sync.{Mutex, RwLock, Atomic, Semaphore, Once, Lazy, WorkQueue};
```

`Mutex` and `Atomic` exist today. The other types of `std/sync` on this page are *planned*.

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
| `fn lock<R>(self, f: fn(mut T) -> R) -> R` | waits for the lock, runs `f`, releases |
| `fn try_lock<R>(self, f: fn(mut T) -> R) -> Option<R>` | `none` if the lock is taken |
| `fn into_inner(own self) -> T` | takes the value out, consuming the wrapper |

Doing I/O inside `lock` is reported by the lint `lock-across-io`: it blocks every other task waiting for the lock.

## `RwLock<T>`

Many readers at once, or one writer.

| Signature | Description |
|---|---|
| `RwLock.new(own x: T) -> RwLock<T>` | a lock protecting `x` |
| `fn read<R>(self, f: fn(T) -> R) -> R` | shared access |
| `fn write<R>(self, f: fn(mut T) -> R) -> R` | exclusive access |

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
| `Semaphore.new(permits: Int) -> Semaphore` | a semaphore that lets `permits` callers in at once |
| `fn acquire<R>(self, f: fn() -> R) -> R` | waits for a permit, runs `f`, returns the permit; `f` may fail, and `acquire` then fails the same way |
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
| `Lazy.new(f: fn() -> T) -> Lazy<T>` | `f` runs on first access |
| `fn get(self) -> T` | the value, computing it if needed (other tasks wait) |
| `Once.new() -> Once<T>` | an empty place, set at most once |
| `fn get_or_init(self, f: fn() -> T) -> T` | the value, running `f` to set it if this is the first call (concurrent callers wait) |
| `fn get(self) -> Option<T>` | `none` before initialisation |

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
| `WorkQueue.new(capacity: Int) -> WorkQueue<T>` | an empty queue that holds at most `capacity` items |
| `fn push(self, own x: T) -> () fails Closed` | waits while full |
| `fn pop(self) -> Option<T>` | waits for an item; `none` once closed and empty |
| `fn close(self) -> ()` | stops new pushes; workers finish the items already queued |
| `fn copy(self) -> WorkQueue<T>` | another handle to the same queue |

`WorkQueue<T>` is iterable: `for job in queue { … }` ends when the queue is closed and drained. Channels, the other way to pass values between tasks, are on the [task](task.md#channels) page.

```tsootr
val queue: WorkQueue<Int> = WorkQueue.new(10);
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

## Testing

Code that shares state between tasks is tested with `@deterministic` tests, which run the tasks in a reproducible order and replay a failing interleaving from its seed ([11](https://github.com/tsootr/book/blob/main/11-testing.md#testing-concurrent-code)).

## See also

- [task](task.md) for tasks, scopes and channels.
- [06](https://github.com/tsootr/book/blob/main/06-memory.md#shared-ownership) and [13](https://github.com/tsootr/book/blob/main/13-concurrency.md#shared-state) for when sharing is needed at all.
- [concurrency](../rules/README.md#tasks--send) for which types can cross into another task.

## Design rationale

- **Locks take a closure.** A lock guard that can be stored can also be kept by mistake across a long operation or never released. Passing the critical section as a closure ends the lock with the closure, always.
- **Shared values are read-only unless wrapped.** Shared ownership would otherwise let two owners see each other's changes, which value semantics rule out ([06](https://github.com/tsootr/book/blob/main/06-memory.md#shared-ownership)). The wrapper type says how concurrent changes are kept apart.
- **One type per need.** `SharedPtr`/`SyncSharedPtr`, `CheckedPtr`/`Mutex` and the rest differ in cost and in whether they cross tasks; the compiler's `Send` check stops the single-task version from being used across tasks by accident.
- **Sequentially consistent atomics only.** Weaker memory orderings are faster on some processors but are a common source of subtle bugs; services rarely need them.
