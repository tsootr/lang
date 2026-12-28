# Errors about functions

The rules are in [functions](../rules/04-functions.md).

### E0410

The argument of a `comptime` parameter isn't known during compilation. Or the name of the field in `sys.offset_of` isn't written as a text. Or the length of an array is negative.

```text
error[E0410]: `n` is not known at compile time
```

Pass a literal, a module-level `val`, a constant such as `Account.LIMIT` or another `comptime` parameter. A larger expression of those needs `comptime`: `f(comptime LIMIT + 1)`.

- Rules: R0268, R0422, R1302, R1948, R2330, R2331, R2332, R2336
- Example: [chapter 4](https://github.com/tsootr/book/blob/main/04-functions.md#compile-time-parameters)

### E0411

A `comptime` parameter has a type other than `Int`, `Bool`, an enum without data or a fixed-size array of those. Or a `comptime` parameter in a list of type parameters, a length, has another type than `Int`.

```text
error[E0411]: a `comptime` parameter can't have type `Str`
  help: use `Int`, `Bool`, an enum without data, or a fixed-size array of those
```

- Rules: R0423, R2326, R2327

### E0412

A function with `@tailrec` calls itself in a way that can't be a jump. Something is left to do after the call, or the call borrows a value that the function still holds. A function with `@tailrec` that never calls itself has this error too.

```text
error[E0412]: this call isn't the last thing that `sum` does
  = note: `+` needs its result
```

- Rules: R0410, R0412, R0413
