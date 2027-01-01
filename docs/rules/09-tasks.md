# Tasks

How parts of a program run at the same time, what they share, and how they end. The [reference](../reference/tasks.md) explains these rules with examples. The functions and types are in [std/task](../std/task.md) and [std/sync](../std/sync.md).

## Tasks and scopes

### R0901 `spawn` starts a task

`spawn expr` and `spawn { … }` have the type `Task<T, E>`: `T` is the type of the expression, and `E` its error set. It is `Never` when the task can't fail.

### R0902 The whole expression runs in the task

In `spawn f(g())`, the task calls `g` too.

### R0903 A task is started in a `scope`

`spawn` stands inside a `scope { … }`, or after a `Spawner`: `s.spawn …`. Not even `main` has a scope of its own.

- Error: E0903

### R0904 `scope as s` names the `Spawner` of the scope

A function that gets it as an argument can start tasks in the scope.

### R0905 A `Spawner` can't be kept

It is passed as an argument, but not stored or returned. No type of a parameter has one inside, such as `List<Spawner>`.

- Error: E0903

### R0906 A scope ends after its tasks

### R0907 The value of a scope is that of its block

When the block ends with a `Task`, the value is `()`.

### R0908 `join` waits for a task

`t.join()` gives the value of the task, or fails with its error.

- Error: E0701

### R0909 A `Task` can't leave its scope

It can't be stored in a type, returned, or put into a variable from outside. A parameter can be a `Task`, but not something with one inside, such as `List<Task<Int, Never>>`.

- Error: E0903

### R0910 A task need not be joined

The scope waits for it all the same.

### R0911 The body of a task is like that of a closure

`try` and `return` end the task. `break` and `continue` can't leave it.

- Error: E0207

### R0912 The block of a scope belongs to the function

`try`, `return`, `break` and `continue` in it leave the scope and go on in the function.

### R0913 The body of a task or a closure isn't in the scope

A `spawn` directly in it is an error. It opens a scope of its own, or uses the `Spawner` of the other one.

- Error: E0903

### R0914 An error in the block of a scope cancels its tasks

So does a panic in it. The scope waits for them before it is left.

### R0915 Leaving a scope early waits for its tasks

`return`, `break` and `continue` cancel nothing.

### R0916 A program in which every task waits for another ends

This is so when none waits for a time or for input or output. The error shows where each task waits.

## What a task uses

### R0917 A task takes a variable as it needs it

A variable from outside the scope is borrowed when the task only reads it, borrowed exclusively when the task changes it, and moved when the task needs to own it.

### R0918 A task borrows no variable of its scope

A variable that is declared inside the scope is copied when its type is copied implicitly, and otherwise moved into the task.

- Error: E0302
- Except: R0919
- Why: the variable can end before the task does.

### R0919 A task can borrow a part of something outside the scope

This is for names that a `for` loop or a pattern gives to a part of such a variable. The items of a list that the scope makes itself have to be moved: `for x in own …`.

### R0920 A task of a `Spawner` borrows nothing of its function

R0918 holds for all variables of the function, parameters too.

- Error: E0303
- Why: the task can outlive the function.

### R0921 A task can't change its copy of a variable

- Error: E0305
- Why: nobody would see the change.

### R0922 Only the tasks of a scope use its `Task` and `Spawner`

A task of a scope inside it can use them as well.

- Error: E0903

### R0923 What one task changes, no other task uses

A `spawn` in a loop starts several tasks.

- Error: E0901
- Except: R0925

### R0924 What a task borrows, the scope doesn't change

What a task changes, the block of the scope doesn't use, until the scope ends.

- Error: E0310

### R0925 Tasks can change different items of a list

Each task of a `for mut` loop changes its own item.

## `Send`

### R0926 Only a `Send` value goes from one task to another

This holds for what a task captures, and for its result. A `Sender` or a `Receiver` is `Send` only if its values are. The error names the type, and the field that is the reason.

What a task makes itself and keeps can have any type, as the argument in `spawn f(SharedPtr.new(1))` ([R0902](#r0902-the-whole-expression-runs-in-the-task)). So can the values of a channel that only one task uses.

- Error: E0902

### R0927 Most types are `Send`

These aren't: `SharedPtr`, `WeakPtr`, `CheckedPtr`, the [addresses](19-system-layer.md#addresses-and-tasks) of system code, and every type that contains one of them.

- Error: E0604

### R0928 The compiler decides which types are `Send`

An `impl` of it is an error.

- Error: E0609
- Except: system code can declare it for a type with [addresses](19-system-layer.md#addresses-and-tasks).

### R0929 A type parameter is `Send` only with a bound

- Error: E0902

### R0930 A function type is `Send`

### R0931 A closure that isn't `Send` can't be kept

A closure that captured something that isn't `Send` can be called, held by a local variable, and passed to a default or `mut` parameter of a function type. It can't be stored, returned, sent, or passed to an `own` parameter or one of a generic type.

- Error: E0902

### R0932 A task can use a function parameter only with `own`

- Error: E0902
- Why: the others may have got a closure of R0931.

### R0933 A trait type is `Send` when the trait requires it

- Error: E0902

### R0934 An `Error` is always `Send`

So only an error whose type is `Send` converts to it.

- Error: E0902

## Errors in tasks

### R0935 When a task is surely joined

The block of the scope calls `join()` on it in a statement that isn't in an `if`, an arm, a loop or a closure, and nothing before it leaves the scope. A `return` in another task, in a closure, in the block of a `timeout` or in a `parallel for` leaves only that.

### R0936 The errors of a task that is surely joined go to its `join`

- Error: E0702

### R0937 The errors of the other tasks go to the scope

The scope fails with them, as if `try` were written before it. A `catch` directly after the scope gets them.

- Error: E0702

### R0938 A failed task cancels the rest of its scope

So does a task that panics. The other tasks and the block of the scope are cancelled.

- Except: R0936

### R0939 A failed task cleans up first

What it kept is destroyed before the others are cancelled, and nothing cuts that off.

### R0940 The scope passes on the first failure

It does so when every task has ended.

### R0941 A task of a `Spawner` deals with its errors itself

It can't fail, unless the function surely joins it.

- Error: E0701
- Why: the scope is in another function, whose type doesn't show the error.

## Cancelling

### R0942 `t.cancel()` cancels a task

It uses up the handle, so the task can't be joined.

- Error: E0301

### R0943 A cancelled task stops where it waits

It stops at the next input or output, `sleep`, operation of a channel, `join`, lock or `check_cancel()`.

### R0944 A cancelled task cleans up

It is left as after a panic: its `defer` actions run, and its values are destroyed.

### R0945 A cleanup is never cut off

A `defer` action or a `drop` that has begun runs to its end, also at the normal end of a block. The task stops at the first place after it. A scope that is opened in such an action can still stop its own block.

### R0946 Giving back a lock always works

A cancelled task keeps no lock.

### R0947 Nothing stops a cancellation

Neither `catch` nor `isolate` does. It isn't a failure of the scope.

### R0948 A cancellation loses no data

A read that waits ends at once, and what comes later isn't lost. Any other operation is finished first, so a `write` is never cut in half.

### R0949 `catch` doesn't stop a panic

- See: R0761

## Time limits and races

### R0950 `timeout(d) { … }` is a scope with a time limit

After `d`, its tasks and its block are cancelled, and it fails with `TimedOut`. It can also fail with the errors of its block.

### R0951 The block of a `timeout` is a body of its own

`try` in it makes the `timeout` fail, and `return` ends only the block. It isn't another task, so what it uses needn't be `Send`.

### R0952 `timeout` requires `Clock`

- Error: E1001

### R0953 A time limit inside another isn't later

The outer one stops both.

### R0954 `race { … }` gives the first success

The other tasks are cancelled. When all fail, it fails with the error of the first that did.

### R0955 A `race` contains only `spawn`

It has at least one.

- Error: E0904

### R0956 The tasks of a `race` have the same type

- Error: E0201

## Channels

### R0957 `channel<T>(capacity: n)` gives both ends of a channel

They are a `Sender<T>` and a `Receiver<T>`.

### R0958 `send` waits while the channel is full

With the capacity 0, it waits until the value is received.

### R0959 `send` fails without a receiver

The error is `Closed`.

- Error: E0701

### R0960 `recv` gives `none` at the end

It gives `some(x)` for each value, and `none` when the channel is closed and empty. A `for` loop over the receiver ends there.

### R0961 When a channel closes

`tx.close()` closes it, and so does the end of the last `Sender`.

### R0962 A `Sender` can be copied, a `Receiver` can't

- Error: E0604

### R0963 `select` runs the first arm that is ready

It waits until an operation is ready, and runs that one only. When several are ready, one is chosen at random.

### R0964 What an arm of `select` waits for

| Arm | Ready |
|---|---|
| `x = rx.recv() => …` | when there is a value, a task that waits to send one, or the end |
| `_ = tx.send(x) catch {} => …` | when there is room |
| `after(d) => …` | when `d` has passed |
| `default => …` | when no other arm is |

A `select` has at least one arm, and at most one `default`.

- Error: E0904

### R0965 A `send` in `select` deals with its error

- Error: E0701

### R0966 `after` requires `Clock`

- Error: E1001

### R0967 `select` evaluates each part once

The channels, the values and the times are evaluated in order before it waits. A value that isn't sent is destroyed.

### R0977 The pattern in an arm of `select` always matches

- Error: E0208
- See: R0238

### R0978 The arms of a `select` have one type

- Error: E0201

## Parallel loops

### R0968 `parallel for` runs its iterations as tasks

It ends when all have ended.

### R0969 An iteration is like the body of a task

`return` ends it, and `break` and `continue` can't leave it. An error cancels the others and leaves the loop.

- Error: E0207

### R0970 What a parallel loop uses is `Send`

- Error: E0902

### R0971 An iteration changes only its own item

It is the variable of `for mut`, or `out[i]`, where `i` is the variable of a loop over a range or the first name of a loop over `xs.enumerate()`.

- Error: E0901

### R0972 A loop that changes `out[i]` uses `out` for nothing else

- Error: E0901

### R0973 `chunk` and `workers` don't change the result

In `parallel(chunk: 7, workers: 2) for …`, `chunk` is how many iterations a worker takes at once, and `workers` how many there are. A number below 1 counts as 1, and each is given at most once.

- Error: E0203
- Planned: that they have an effect. So far, both are only evaluated.

## Shared values

### R0974 Tasks share a value through a `SyncSharedPtr`

It can't be changed through it.

- Error: E0120

### R0975 A shared value is changed through a lock or an `Atomic`

They are in [std/sync](../std/sync.md).

### R0976 A lock is held for one call

`m.lock(f)` calls `f` with the value and gives the lock back.
