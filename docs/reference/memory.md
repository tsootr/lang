# Memory

How Tsootr knows who owns a value, who may use it, and when it is destroyed. This page explains the rules and shows one example for each idea. The exact rules are in [owning and borrowing](../rules/03-memory.md) (`R03xx`) and [the life of a value](../rules/20-life-of-a-value.md) (`R20xx`). To learn the subject from the beginning, read [chapter 6](https://github.com/tsootr/book/blob/main/06-memory.md) of the book. How the runtime gets memory is in [runtime](runtime.md).

## Values

Every variable owns its value (R0301). When `b` gets a copy of `a`, a change of `b` never shows in `a`. There are no addresses (R0302), and a function gives back a value of its own, never a borrow (R0303).

```tsootr
val a = [1];
mut b = a.copy();
b.push(2);
println("{a} {b}");
// Output: [1] [1, 2]
```

## Plain types and copies

Some values are copied without a word, others only by `.copy()`:

| Type | A second use that needs ownership | Rules |
|---|---|---|
| plain: numbers, `Bool`, `Char`, `Duration`, `Time`, `()`, and what is made of them | copies it | R0304 to R0309 |
| `Str`, `Bytes`, `SharedPtr`, `SyncSharedPtr`, and an `Option` or a tuple of them | copies it, and shares what is on the heap | R0315 to R0318 |
| any other type that implements `Copy`: lists, maps, structs | is an error, until `.copy()` is written | R0313, R0319 |
| something that exists once: a file, a connection, a lock, a task | is an error | R0314 |

A struct or an enum becomes plain with `@derive(Plain)`. All its fields have to be plain, and it has at most 64 bytes (R0305, R0312).

```tsootr
@derive(Plain) struct Point { x: Int, y: Int }
val p = Point { x: 1, y: 2 };
mut q = p;
q.x = 9;
println("{p.x} {q.x}");
// Output: 1 9
```

## Moves

The last use of a variable that needs ownership moves the value (R0320). Nothing is copied, and the variable has no value any more. When there is a later use, the error depends on the type:

- If it can be copied, the earlier use is the error, because `.copy()` repairs it (R0322).
- If it can't, the later use is the error, because the value is gone (R0323).

```tsootr compile_fail E0302
fn take(own xs: List<Int>) -> () {}
val names = [1];
take(names);
println(names.len());
```

The compiler looks at every way through the function. A move in one branch counts after all branches (R0325), and a move in a loop meets the next pass (R0324).

Only an owner can give a value away (R0326). A `mut` parameter is a special case: it may be taken out when a new value follows at once, so that the caller always finds one (R0327, R0328).

```tsootr
struct Slot { text: List<Str> }
fn swap(mut s: Slot) -> Slot { val old = s; s = Slot { text: ["new"] }; old }
mut slot = Slot { text: ["old"] };
val before = swap(&slot);
println("{before.text} {slot.text}");
// Output: [old] [new]
```

A field can be moved on its own, and the others stay usable (R0329, R0330).

### Moves out of patterns

A pattern borrows the value it looks at (R0332). When nobody needs that value afterwards, the parts that an arm needs are moved out of it (R0333), and the rest is destroyed as usual (R0334). A guard only looks (R0335).

## Parameter conventions

| Convention | Declared as | The callee gets | The caller writes | Rules |
|---|---|---|---|---|
| default | `x: T` | a read-only borrow | `f(x)` | R0336, R0346 |
| `mut` | `mut x: T` | an exclusive mutable borrow of the caller's variable | `f(&x)` | R0337, R0339 to R0341 |
| `own` | `own x: T` | ownership | `f(x)`, a move on the last use, or `f(x.copy())` | R0338, R0342 |

`&` isn't an address. It says that the call may change the variable, and stands nowhere else but in `match &place` and `&place is pattern` (R0343). A method takes its receiver by the convention of `self`, without `&` (R0344).

```tsootr
fn add(mut total: Int, n: Int) -> () { total += n; }
mut sum = 1;
add(&sum, 2);
println(sum);
// Output: 3
```

## Borrows

A borrow is temporary: it ends with the call, the loop or the block that made it (R0348), and nothing can keep it (R0349). So a struct has no field that refers to a value of somebody else. It owns the value, shares it with `SharedPtr` or `SyncSharedPtr`, or keeps a position.

A call borrows its arguments until it returns, so it can't also take one of them (R0379).

### Projections

A field `v.f` and an element `v[i]` are borrows of a part of `v`. They are read, changed, lent and gone through in place (R0350, R0351).

The entry `m[k]` of a map may be missing. Where the program only looks at it, as in `match` and `is`, it is borrowed (R0352), and with `&` it can be changed in place (R0353). Everywhere else it is a copy (R0355).

```tsootr
mut stock = ["apples": [1]];
if &stock["apples"] is some(mut boxes) { boxes.push(2); }
println(stock["apples"] ?? []);
// Output: [1, 2]
```

A type gets projections of its own with `subscript`. It lends a part with `yield`, once on every path (R0357 to R0364). The code after the `yield` runs when the access ends (R0367).

```tsootr
struct Grid { cells: List<Int>, width: Int }
impl Grid {
    subscript(self, x: Int, y: Int) -> Int { yield self.cells[y * self.width + x]; }
}
mut grid = Grid { cells: [1, 2, 3, 4], width: 2 };
grid[1, 1] = 9;
println(grid.cells);
// Output: [1, 2, 3, 9]
```

## Exclusivity

While something may change a value, nothing else looks at it (R0370). While something looks at it, nothing changes it (R0371). Two fields are two values (R0373), and two elements of a list are not (R0374). All of this is checked during compilation, one function at a time (R0375).

```tsootr compile_fail E0310
mut xs = [1];
for x in xs { xs.push(x); }
```

What is copied implicitly is copied before the call begins, so `self.set(self.n)` is allowed (R0310).

## Destruction

A value is destroyed when its owner goes out of scope (R2001). The order is fixed:

| What | Order | Rule |
|---|---|---|
| the variables and `defer` actions of a scope | the last one first | R2003, R2004 |
| a struct | its `drop`, then its fields as declared | R2005 |
| a list | from front to back | R2006 |
| a value without a variable | after the call that uses it, or after the `match`, test or loop | R2007, R2008 |

A panic destroys everything in scope, exactly once (R2009, R2010). If a `drop` panics as well while this happens, the program ends at once (R2012).

### `drop`

A type that holds a resource releases it in `drop`, which only `impl Drop for T` can define (R2015). The compiler calls it, never the program (R2019). `discard(x)` destroys a value early (R2020).

### `defer` and `errdefer`

`defer` runs an action when its scope is left, in whatever way (R2021). `errdefer` does so only after an error (R2023). Neither can leave the function itself (R2022).

```tsootr
fn work() -> () with Stdio {
    defer println("first");
    defer println("second");
    println("work");
}
work();
// Output:
// work
// second
// first
```

## Initialisation

There are no zero values (R0378). A variable can be declared without a value, and then gets one exactly once on every path (R0376, R0377).

```tsootr
fn sign(n: Int) -> Str { val text: Str; if n < 0 { text = "-"; } else { text = "+"; } text }
println(sign(3));
// Output: +
```

## Shared ownership

`SharedPtr<T>` shares a value within a task, `SyncSharedPtr<T>` also between tasks (R2026, R2029, R2030). Neither lets anyone change the value (R2027). For that, a `CheckedPtr`, a `Mutex`, a `RwLock` or an `Atomic` goes inside (R2028). `make_mut` changes the value for one owner only, which gets a copy when there are others (R2058).

### Reading through `SinglePtr`, `SharedPtr` and `SyncSharedPtr`

Reading needs no special syntax: `b.field`, `b.method()` and a pattern all look at the value inside (R2031, R2034). Changing it works for a `SinglePtr` only (R2036). Giving it away doesn't work through a wrapper (R2037): `into_inner()` takes it out of a `SinglePtr` (R2039).

## Functions that don't allocate

Some code must not ask for memory: code that an interrupt enters, code that holds a lock of the allocator, or a loop that has to take the same time in every round. `@no_alloc` on a function makes the compiler check this (R2041).

```tsootr fragment
/// The place for the next item. The scheduler calls it with a lock held.
@no_alloc
fn next_slot(mut ring: Ring) -> Option<Int> {
    if ring.used == ring.slots.len() { return none; }
    val at = (ring.first + ring.used) % ring.slots.len();
    ring.used += 1;
    some(at)
}
```

The compiler follows the calls, so the functions that `next_slot` calls need no mark (R2042). Where it can't know which function will run, the declaration has to promise it: a method of a trait needs the mark (R2051), and a C function can't be called at all (R2053). A panic may allocate once it has begun (R2047), but not the text that is built for it (R2048).
