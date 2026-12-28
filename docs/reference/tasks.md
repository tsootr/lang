# Tasks

How parts of a program run at the same time. This page explains the rules and shows one example for each idea. The exact rules are in [tasks](../rules/09-tasks.md) (`R09xx`), the functions in [std/task](https://github.com/tsootr/std-docs/blob/main/task.md) and [std/sync](https://github.com/tsootr/std-docs/blob/main/sync.md). To learn the subject from the beginning, read [chapter 13](https://github.com/tsootr/book/blob/main/13-concurrency.md) of the book.

## A scope waits for its tasks

`spawn` starts a task inside a `scope` (R0901, R0903). The scope ends after its tasks (R0906), so no task is forgotten, and a task can borrow what is outside the scope:

```tsootr
val words = ["one", "three"];
val total = scope {
    val a = spawn words[0].len();
    val b = spawn { words[1].len() };
    a.join() + b.join()
};
println(total);
// Output: 8
```

A `Task` stays in its scope (R0909). A function that starts tasks for its caller takes a `Spawner` (R0904).

## What a task uses

From outside the scope, a task borrows, changes or moves, as it needs (R0917). What is declared inside the scope can end before the task, so it is copied or moved (R0918).

What one task changes, no other task uses (R0923), nor the block of the scope (R0924):

```tsootr compile_fail E0901
mut total = 0;
scope {
    spawn { total += 1; };
    spawn { total += 2; };      // changed by two tasks
}
```

Instead, let each task return its part, or share an `Atomic` or a `Mutex` (R0975).

Only a value whose type is `Send` goes from one task to another (R0926). Nearly all are. `Rc` and `Cell` aren't, because they count and change without protection (R0927); `Arc` is the one to share.

## When a task fails

An error goes to `join()` if the block surely calls it (R0935, R0936), and otherwise to the scope (R0937). Then the other tasks are cancelled (R0938), and the scope fails when all have ended (R0940):

```tsootr
@derive(Error, Debug) @{ msg: "no {name}" }
struct Missing { name: Str }
fn load(name: Str) -> Int fails Missing { fail Missing { name }; }
scope {
    spawn load("a");
    sleep(10s);
    println("never printed");
} catch { e => println(e) };
// Output: no a
```

A cancelled task isn't cut off anywhere: it stops where it waits (R0943), and cleans up (R0944, R0945).

`timeout(d) { … }` is a scope with a time limit (R0950), and `race` takes the first success (R0954):

```tsootr
val answer = timeout(5ms) { sleep(10s); "answer" } catch { TimedOut => "too late" };
println(answer);
println(race { spawn { sleep(10s); 1 }; spawn { 2 } });
// Output:
// too late
// 2
```

## Channels

A channel passes values from task to task (R0957). `send` waits while it is full (R0958), and a loop over the receiver ends when it is closed (R0960):

```tsootr
val (tx, rx) = channel<Int>(capacity: 2);
scope {
    spawn { for n in 1..4 { tx.send(n) catch {}; } tx.close(); };
    for n in rx { print("{n} "); }
}
println("end");
// Output: 1 2 3 end
```

`select` waits for the first of several channels (R0963, R0964):

```tsootr
val (tx, rx) = channel<Int>(capacity: 1);
println(select { n = rx.recv() => "{n:?}", after(2ms) => "nothing came" });
// Output: nothing came
```

## Parallel loops

`parallel for` runs each iteration as a task (R0968). An iteration changes only its own item (R0971):

```tsootr
mut squares = [0; 5];
parallel for i in 0..5 { squares[i] = i * i; }
println(squares);
// Output: [0, 1, 4, 9, 16]
```
