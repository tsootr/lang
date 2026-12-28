# Tasks, scopes and channels: `std/task`

Running work concurrently. Everything on this page is in the prelude: `scope`, `spawn`, `select` and `parallel for` are part of the language ([13](https://github.com/tsootr/book/blob/main/13-concurrency.md)), and the types and functions below support them.

```tsootr
fn fetch(what: Str, d: Duration) -> Str with Clock {
    sleep(d);                                       // stands for a network call
    what
}

val started = Time.now();
val page = scope {
    val user = spawn fetch("user", 100ms);          // both calls run at the same time
    val orders = spawn fetch("orders", 100ms);
    "{user.join()} + {orders.join()}"
};                                                  // the scope waits for both tasks
println("{page} in {Time.now() - started}");
// Output: user + orders in 100ms
```

Guide: [13 — Concurrency](https://github.com/tsootr/book/blob/main/13-concurrency.md). The exact rules are in [concurrency](https://github.com/tsootr/lang/blob/main/docs/reference/tasks.md).

The rules in brief: `spawn` is only allowed inside a `scope` (or with a `Spawner`), the scope doesn't end until all its tasks have finished, and a failure or panic in one task cancels the others.

## `Task<T, E>`

What `spawn expr` returns: a handle to a running task whose result is a `T` or a failure `E` (`Never` if it can't fail). It is second-class: it can't be stored or returned, so it can't outlive its scope.

| Signature | Description |
|---|---|
| `fn join(own self) -> T fails E` | waits for the task and returns its result |
| `fn cancel(own self) -> ()` | asks the task to stop at its next suspension point; the handle is used up, so the task can't be joined afterwards |
| `fn is_done(self) -> Bool` | whether the task has finished, without waiting |

A task that is never joined still runs to the end of the scope. If it fails and nobody joins it, the scope cancels the others and re-raises the failure. The exact rule for the types of these errors is in [concurrency](https://github.com/tsootr/lang/blob/main/docs/reference/tasks.md#when-a-task-fails).

## `Spawner`

The scope itself, named with `scope as s`, so that a helper function can start tasks in it: `s.spawn work()`. Second-class, like `Task`.

## Functions

| Signature | Description |
|---|---|
| `sleep(d: Duration) -> () with Clock` | suspends the task; under `FakeClock` it completes instantly once every task is waiting |
| `timeout(d: Duration) { … }` with `Clock` | a scope with a deadline; fails with `TimedOut` when it passes, cancelling everything inside |
| `race { spawn a; spawn b }` | the first successful result wins and the others are cancelled; fails only if all fail |
| `check_cancel() -> ()` | a suspension point for long CPU loops |
| `isolate<T, E>(f: fn() -> T fails E) -> Result<T, TaskPanicked> fails E` | runs `f` in its own task scope; a panic inside becomes `err(TaskPanicked)`, errors of `f` propagate ([16](https://github.com/tsootr/book/blob/main/16-contracts.md#handling-violations)) |
| `after(d: Duration)` with `Clock` | a `select` arm that fires after `d` |
| `spawn_blocking(f: fn() -> T) -> Task<T, Never>` | runs code that blocks its thread (a call into a foreign library) on a separate thread pool |

```tsootr
val slow = timeout(50ms) { sleep(1s); "done" } catch { _ => "gave up" };
println(slow);
val first = race {
    spawn { sleep(30ms); "replica a" };
    spawn { sleep(10ms); "replica b" }
};
println(first);
val outcome = isolate(fn() => { panic("bug in job 7"); 0 });
println(outcome.is_err());
// Output:
// gave up
// replica b
// true
```

## Standard errors

```tsootr fragment
// declared in the prelude
@derive(Error, Eq, Debug)
@{ msg: "deadline of {after} exceeded" }
struct TimedOut { after: Duration }

@derive(Error, Debug)
@{ msg: "task panicked: {message}" }
struct TaskPanicked { message: Str, backtrace: Backtrace }

/// The functions that were active, the innermost first. Shown with one
/// line for each: `at src/main.tsr:2:5 in `third``.
struct Backtrace { … }
```

A cancelled task has no error: it stops at its next suspension point (I/O, `sleep`, `join`, a channel operation, a lock, `check_cancel()`). `defer` and `Drop` run normally while it unwinds, and no `catch` stops it. A `defer` action or a `drop` that has begun is always finished first.

## Channels

A channel passes values from one task to another. It comes as a pair: a `Sender<T>` and a `Receiver<T>`. Channels are bounded: `send` waits when the buffer is full, which slows down a producer that is faster than its consumer.

```tsootr
val incoming = ["order-1", "order-2", "order-3"];
val (tx, rx) = channel<Str>(capacity: 100);
scope {
    spawn {
        for order in own incoming { tx.send(order) catch { _ => break }; }
        tx.close();
    }
    spawn {
        for order in rx { println("shipping {order}"); }   // ends when the channel is closed and empty
    }
}
// Output:
// shipping order-1
// shipping order-2
// shipping order-3
```

| Signature | Description |
|---|---|
| `channel<T>(capacity: Int) -> (Sender<T>, Receiver<T>)` | `capacity: 0` hands each value over directly; there is no channel without a limit |
| `channel.broadcast<T>(capacity: Int = 64) -> (Sender<T>, Subscriber<T>)` | every subscriber receives every value; `sub.copy()` adds a subscriber. Senders never wait for slow subscribers: one that falls `capacity` values behind skips the oldest, and `fn missed(self) -> Int` on `Subscriber` counts them |
| **`Sender<T>`** | the sending end; `Copy`, so several tasks can produce |
| `fn send(self, own x: T) -> () fails Closed` | waits while full; fails if the receiver is gone |
| `fn try_send(self, own x: T) -> () fails Closed, Full` | doesn't wait |
| `fn close(self) -> ()` | dropping the last sender also closes the channel |
| `fn copy(self) -> Sender<T>` | another producer |
| **`Receiver<T>`** | the receiving end; one per channel |
| `fn recv(self) -> Option<T>` | waits; `none` once closed and empty |
| `fn try_recv(self) -> Option<T>` | doesn't wait |
| `fn len(self) -> Int` | values waiting in the buffer |
| `for x in rx { … }` | `Receiver` is iterable |

`Receiver` is not `Copy`: a channel has one consumer. For several consumers that share the work, use [`WorkQueue`](sync.md#workqueuet); for several consumers that each see everything, use `channel.broadcast`.

```tsootr fragment
// declared in the prelude
@derive(Error, Eq, Debug)
@{ msg: "the channel is closed" }
struct Closed {}

@derive(Error, Eq, Debug)
@{ msg: "the channel is full" }
struct Full {}
```

## `select`

Waits on several channel operations and runs the first that is ready ([13](https://github.com/tsootr/book/blob/main/13-concurrency.md#select)):

```tsootr
val (jobs_tx, jobs) = channel<Str>(capacity: 10);
val (stop_tx, shutdown) = channel<()>(capacity: 1);
scope {
    spawn {
        try jobs_tx.send("resize");
        sleep(45s);                                 // a quiet period
        try stop_tx.send(());
    }
    loop {
        select {
            job = jobs.recv()       => println("job {job ?? break}"),
            _   = shutdown.recv()   => break,
            after(30s)              => println("idle"),
        }
    }
}
println("stopped");
// Output:
// job resize
// idle
// stopped
```

## Errors

`TimedOut` and `TaskPanicked` are described in [Standard errors](#standard-errors), and `Closed` and `Full` with [channels](#channels). All are in the prelude.

## Testing

- Under `FakeClock`, `sleep`, `timeout` and `after` take no real time: a sleeping task resumes when every other task is waiting, so tests of timeouts are instant and repeatable ([testing](testing.md#fakes)).
- `@deterministic` tests run tasks in a reproducible order and replay a failing interleaving from its seed ([11](https://github.com/tsootr/book/blob/main/11-testing.md#testing-concurrent-code)).

## See also

- [sync](sync.md) for shared state: `Arc`, `Mutex`, `Atomic`, `WorkQueue`.
- [13](https://github.com/tsootr/book/blob/main/13-concurrency.md) for the guide, and [concurrency](https://github.com/tsootr/lang/blob/main/docs/reference/tasks.md) for the exact rules.
- [runtime](https://github.com/tsootr/lang/blob/main/docs/reference/runtime.md#tasks) for how tasks are scheduled.

## Design rationale

- **Structured concurrency.** Every task belongs to a scope that waits for it, so no task outlives the values it borrows, and no failure is lost in a task nobody watches.
- **Bounded channels.** An unbounded queue hides a producer that is faster than its consumer until memory runs out. A bound makes the producer wait, which spreads back-pressure to where the work comes from.
- **Panics are not errors.** `catch` handles expected failures; a panic is a bug. `isolate` is the one place that turns a panic into a value, for workers that must keep going after one job crashes.
