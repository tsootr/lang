# Errors about tasks

The rules are in [tasks](../rules/09-tasks.md).

### E0901

A variable is mutated by one task and used by another task of the same scope. A `spawn` in a loop starts several tasks.

```text
error[E0901]: `total` is mutated by two tasks in the same scope
  help: use `Atomic<Int>`, a channel, or return values with `join()`
```

- Rules: R0923, R0971, R0972
- Example: [chapter 13](https://github.com/tsootr/book/blob/main/13-concurrency.md#captures-what-tasks-can-see)

### E0902

A value whose type isn't `Send` would cross into another task, or a closure that captured one is stored, returned or given away as a function value, which any task may use.

```text
error[E0902]: `SharedPtr<Cache>` can't be sent to another task
  help: use `SyncSharedPtr<Cache>` to share it between tasks
```

- Rules: R0445, R0455, R0926, R0929, R0931, R0932, R0933, R0934, R0970, R1925
- Example: [chapter 13](https://github.com/tsootr/book/blob/main/13-concurrency.md#send)

### E0903

`spawn` outside a `scope` block and without a `Spawner`, or directly in the body of a task or a closure; or a `Task` or a `Spawner` that is stored, returned, or captured by a closure that outlives the call it is given to, or by a task of another scope.

```text
error[E0903]: `spawn` outside a `scope`
```

- Rules: R0903, R0905, R0909, R0913, R0922
- Example: [chapter 13](https://github.com/tsootr/book/blob/main/13-concurrency.md#rules)

### E0904

An arm of a `select` that doesn't wait for a channel, or a statement in a `race` that isn't a `spawn`.

```text
error[E0904]: a `select` arm waits for `recv` or `send` of a channel
  help: do this work in a task that sends its result through a channel
```

- Rules: R0955, R0964
