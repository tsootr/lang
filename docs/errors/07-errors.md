# Errors about failing functions

The rules are in [errors](../rules/07-errors.md).

### E0701

A call to a failing function is neither marked with `try` nor handled with `catch`.

```text
error[E0701]: unhandled failure: `parse_port` fails with `ParseError`
```

- Rules: R0462, R0715, R0720, R0734, R0908, R0941, R0959, R0965
- Example: [chapter 8](https://github.com/tsootr/book/blob/main/08-errors.md#propagating-with-try)

### E0702

An error can't leave the function: `fail e`, `try` or a `catch` arm produces an error whose type isn't in the function's error set and converts through `From` to none of its types, or to more than one. A function without a `fails` clause has an empty error set. It is also the error for `context` in a function that fails with something else than `Error`, for an error that leaves a default value, and for a type that stands twice in a `fails`.

```text
error[E0702]: `ParseError` isn't in the error set of `load_config`
  note: `load_config` fails with `IoError`
  help: add it to the `fails` clause, or implement `From<ParseError>` for `IoError`
```

- Rules: R0429, R0707, R0710, R0711, R0713, R0716, R0719, R0729, R0751, R0936, R0937

### E0703

`fail .Variant` names a variant that no type of the error set has, or that two of them have.

```text
error[E0703]: `.NotFound` is a variant of both `DbError` and `HttpError`
  help: write `DbError.NotFound` or `HttpError.NotFound`
```

- Rules: R0712
