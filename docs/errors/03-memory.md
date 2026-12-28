# Errors about memory

The rules are in [owning and borrowing](../rules/03-memory.md) and [the life of a value](../rules/20-life-of-a-value.md).

### E0301

A variable is used after its value was moved, and its type doesn't implement `Copy`. For a type that does, the error is `E0302`, at the earlier use.

```text
error[E0301]: `file` was moved on line 3
```

Move the value at its last use, or let both uses borrow it.

- Rules: R0323, R0324, R0325, R0330, R0333
- Example: [chapter 6](https://github.com/tsootr/book/blob/main/06-memory.md#moves-implicit-on-last-use)

### E0302

A use that needs ownership isn't the last use of the variable, so the value can't be moved there.

```text
error[E0302]: `names` is used later (line 4)
  help: write `names.copy()` to keep an independent copy
```

The other use can be in the same call. The message is then `` `names` is also lent to this call ``.

- Rules: R0313, R0319, R0322, R0324, R0379
- Example: [chapter 6](https://github.com/tsootr/book/blob/main/06-memory.md#moves-implicit-on-last-use)

### E0303

A value is moved out of something that is only borrowed, or a field is moved out of a type that implements `Drop`.

```text
error[E0303]: cannot move out of `user`: it is borrowed
  help: write `user.copy()`, or declare the parameter as `own user`
```

- Rules: R0303, R0326, R0327, R0328, R0331, R0335, R0349, R2037
- Example: [chapter 6](https://github.com/tsootr/book/blob/main/06-memory.md#only-an-owner-can-give-a-value-away)

### E0304

A variable is used on a path that hasn't assigned it, or a `val` is assigned a second time.

```text
error[E0304]: `status` isn't assigned on every path to here
```

- Rules: R0376, R0377, R0378
- Example: [chapter 6](https://github.com/tsootr/book/blob/main/06-memory.md#zero-initialisation-no-definite-initialisation)

### E0305

A closure that escapes, or one in a chain of iterators, changes a variable of the enclosing function, or a task changes its own copy of a variable.

```text
error[E0305]: this closure outlives the call, so it can't change `total`
```

Return the value from the closure, or share it with `Rc<Cell<T>>`. In a chain of iterators, write a `for` loop or use `fold`. A task returns the value to its `join()`.

- Rules without a number yet: [captures](https://github.com/tsootr/reference/blob/main/functions.md#captures), [chains](https://github.com/tsootr/reference/blob/main/functions.md#closures-in-a-chain), [captures of tasks](https://github.com/tsootr/reference/blob/main/concurrency.md#captures)
- Example: [chapter 4](https://github.com/tsootr/book/blob/main/04-functions.md#capture)

### E0310

A value is mutated while it is borrowed, for example a list changed inside a `for` loop over it.

```text
error[E0310]: cannot mutate `xs` while it is borrowed by the `for` loop (line 2)
```

- Rules: R0310, R0321, R0354, R0370, R0371, R0374
- Example: [chapter 6](https://github.com/tsootr/book/blob/main/06-memory.md#the-law-of-exclusivity)

### E0311

The same variable is passed to two `mut` parameters of one call.

```text
error[E0311]: `xs` passed as `mut` twice in the same call
```

- Rules: R0372, R0374
- Example: [chapter 6](https://github.com/tsootr/book/blob/main/06-memory.md#the-law-of-exclusivity)

### E0312

A function with [`@no_alloc`](../reference/memory.md#functions-that-dont-allocate) can reach an allocation, or a call that the compiler can't follow: of a C function, or of a method without the mark on a value of a trait type or a capability. The error shows the calls that lead there. Also the attribute on a C function, a `comptime fn` or `main`.

```text
error[E0312]: `next_slot` can't allocate, and this does
  --> src/ring.tsr:31:14
   = note: the calls: `next_slot`, `describe`
```

- Rules: R2041, R2044, R2048, R2049, R2051, R2052, R2053, R2054
