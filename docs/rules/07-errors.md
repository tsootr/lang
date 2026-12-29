# Errors

What a missing value is, how a function fails, and what its caller does about it. The [reference](../reference/errors.md) explains these rules with examples.

## Optional values

### R0701 An `Option` has a value or none

`Option<T>` is an enum with the variants `some(T)` and `none`.

### R0702 A value becomes an `Option` where one is expected

A `T` converts to `some(T)` where the type is known to be `Option<T>`. Nothing converts in the other direction.

- Error: E0201
- Except: R0341

### R0703 `a ?? b` gives a value for `none`

It is the value in `a`. When `a` is `none`, `b` is evaluated and is the value. `b` has the type of the value in `a`, or `Never`.

- Error: E0201

### R0704 `a?.f` reads through an `Option`

`a?.f` and `a?.m()` are `none` when `a` is `none`, and otherwise `some` of the field or the result. The arguments of `m` are evaluated only when `a` has a value.

### R0705 `?.` never nests an `Option`

When the field or the result is itself an `Option<U>`, `a?.f` is that `Option<U>`.

- Why: a chain such as `a?.b?.c` stays one level deep.

### R0706 `try` on an `Option` returns `none`

In a function that returns an `Option`, `try a` is the value in `a`. When `a` is `none`, the function returns `none`. In another function it is an error.

- Error: E0201

## Failing functions

### R0707 A function lists its errors in `fails`

The types in the clause are the *error set* of the function. Their order doesn't matter, and no type stands twice. Two type parameters can still become the same type.

- Error: E0702

### R0708 The return type describes success only

The end of a function `-> () fails E` is a success.

### R0709 `fail e` ends the function with an error

It has the type `Never`.

- See: R0202

### R0710 An error is in the error set, or converts to one type of it

This holds for `fail`, for `try`, and for each type of errors that can come from there. The conversion is an implementation of `From`. No such type in the set is an error, and so are two.

- Error: E0702

### R0711 The error set decides the open type arguments of an error

They come from the one type of the set that fits: with `fails Bad<Int>`, `fail Bad { value: 3 }` is a `Bad<Int>`. When no type fits, or several do, it is an error.

- Error: E0702

### R0712 `fail .Variant` finds the enum in the error set

Exactly one type of the set has a variant with this name.

- Error: E0703

### R0713 A function without `fails` can't fail

Its error set is `Never`.

- Error: E0702

### R0714 A new type in `fails` of a `pub` function breaks its users

- Planned: `tsootr semver` reports it.

## Calling a failing function

### R0715 A call that can fail is marked

It stands after `try`, or its error is handled with `catch`.

- Error: E0701
- Except: R0717, R0733

### R0716 `try` passes the error on

`try e` is the value of `e`. When `e` fails, the enclosing function fails with this error. That is so inside a block too: a `catch` after the block doesn't get the error.

The default value of a parameter or of a field has no enclosing function, so no error can leave it. For a constant, see R1309. `try e is p` means `(try e) is p`.

A `try` before something that can't fail and isn't an `Option` is reported.

- Error: E0702
- Lint: `needless-try`
- See: R0710

### R0717 An assertion about a result takes a failing call

A failing call that is directly an argument of `expect_ok`, `expect_err`, `expect_eq`, `expect_ne` or `expect_match` needs no mark. The assertion gets its `Result`.

### R0718 A closure passes no error to the function around it

Its errors go to the code that calls the closure.

### R0719 A function that takes a failing function passes its errors on

With `f: fn() -> T fails E`, a function that uses `try f()` declares `fails E` itself.

- Error: E0702
- See: R0462

### R0720 The argument decides whether such a call can fail

When the function that is passed can't fail, `E` is `Never`, and the call needs no mark.

- Error: E0701

## `catch`

### R0721 `e catch default` gives a value for an error

`default` is evaluated only when `e` fails. It has the type of `e`, or `Never`.

- Error: E0201
- Except: R0763

### R0722 `e catch name { … }` names the error

The name has the type of the error, or `Error` when `e` can fail with several types.

The value of the block has the type of `e`, or the block leaves the place.

- Error: E0201

### R0723 `e catch { … }` matches the error

Its arms work like those of `match` (R0223). They match the errors that `e` can give.

### R0724 What an arm of `catch` can name

| Pattern | Matches |
|---|---|
| `Low { missing }` | errors of the type `Low`, and binds its fields |
| `Low` | every error of the type `Low` |
| `e @ Low` | the same, and binds the error |
| `io.Low`, `io.Low { missing }` | the same for an error of another module |
| `.NotFound` | the variant of the one type in the set that has it; `Db.NotFound` when several do |
| `Bad<Int> { value }` | errors of this type, when the set has `Bad` with several type arguments |
| `e`, `_` | every remaining error; `e` has the type that R0722 says |

A name is a binding only when it isn't a type of the set or one of their variants. An arm that names anything outside the set is an error.

- Error: E0201

### R0725 `Error` hides which error it holds

When the set contains `Error`, no arm can name a type that `Error` holds.

- Error: E0201

### R0726 The arms of `catch` cover every error

- Error: E0202
- See: R0223

### R0727 An arm of `catch` that can never run is an error

So is an alternative of a pattern that the ones before it in this pattern match.

- Error: E0220
- See: R0225

### R0728 No guard on a name for errors of several types

- Error: E0003
- Planned: the arm needs a value whose type is the rest of the set.

### R0729 An arm of `catch` can fail again

The new error leaves the enclosing function, so R0710 holds for it.

- Error: E0702

### R0763 If there is never a value, the handler says the type

In `timeout(1s) { loop { … } } catch { TimedOut => 1 }`, the block has the type `Never`, so the `catch` gives an `Int`.

### R0730 `e catch {}` ignores every error

`e` has the type `()`.

- Error: E0202

### R0731 A `catch` that nothing needs is reported

- Lint: `needless-catch`

## `Result`

### R0732 A `Result` stores a success or a failure

`Result<T, E>` is an enum with the variants `ok(T)` and `err(E)`.

### R0733 `Result.of(f)` calls `f` and stores what happened

When `f` is a closure that is written there, the calls in it need no mark: in `Result.of(fn() => load(path))`, the closure fails with the errors of `load`.

### R0734 `r.get()` is a failing call again

It gives the value of `ok`, or fails with the error of `err`.

- Error: E0701

### R0735 A `Result` can have several types of errors

They are written after the first one: `Result<Int, ParseError, FsError>`. A value of each of them converts to the error of this `Result`. Each implements `Error`.

- Error: E0604

### R0736 An error set has the traits that all its types have

A call runs the implementation of the error that the value holds. The trait and those that it requires have only methods that can be called on a value and don't return `Self`, and no associated types or constants.

- Error: E0604
- Except: R0737

### R0737 An error set can be compared when its types can

When each type has `Eq`, the set has it. Errors of different types aren't equal.

## Error types

### R0738 A type in `fails` implements `Error`

A type parameter is allowed as well.

- Error: E0604

### R0739 `fail` and `try` give only errors

This holds also where the error set is `Error` or isn't written, as in a closure.

- Error: E0604

### R0740 What an error can say

| From | Method | Gives |
|---|---|---|
| `Show` | `show` | the message for users |
| `Debug` | `debug` | the text for programmers |
| `Error` | `source` | the error that caused this one, as an `Option`; `none` by default |
| `Error` | `code` | a name for programs that never changes; by default the name of the type, or of the variant of an enum, in `snake_case` |

- See: R2213

### R0741 `@derive(Error)` writes `Error` and `Show` from attributes

| Attribute | Required | Meaning |
|---|---|---|
| `msg` | yes | the message |
| `code` | no | the value of `code()`, if the default of R0740 isn't right |
| `source` | no | the field with the cause; when the struct or the variant has no other field, it also gives `From` for its type |

In an enum, each variant has its own. No `From` is written for a type that is the `source` of two variants, nor for an error that [keeps capabilities](10-capabilities.md#r1022-making-such-a-value-requires-the-capabilities).

### R0742 `@derive(Error)` doesn't write `Debug`

The type gets it from `@derive(Debug)` or an `impl`.

- Error: E0604
- Why: only the author knows whether a field is a secret.

### R0743 `msg` shows only fields

`{name}` stands for a field of the same struct or variant, and `{0}` for a positional one. Another expression is an error.

- Error: E1301

### R0744 A field in `msg` can be shown

`{name}` needs `Show`, and `{name:?}` needs `Debug`.

- Error: E0604

### R0745 `code` is a text without values

- Error: E1301

### R0746 The field of `source` is an error itself

- Error: E0604

### R0747 The attributes of an error stand on the struct or the variant

On a field or on a whole enum they are an error.

- Error: E1301

### R0748 The attributes of an error are checked

An unknown attribute, a missing `msg` and a value of the wrong type are errors.

- Error: E1301

### R0749 `fails Error` accepts every error

`Error` is a trait type, so every type that implements it converts.

- See: R0641

### R0750 `context` says what the program was doing

`try e context "text"` fails with a new error. Its message is the text, and its `source()` is the error of `e`. A failing call in the text has a mark of its own.

### R0751 `context` needs `Error` as the only error

The enclosing function fails with `Error` and nothing else.

- Error: E0702

### R0752 `context` isn't for an `Option`

- Error: E0201
- Why: `none` has no error to which the text could be added.

### R0753 A library names its errors

The lint reports a `pub` function or method with `fails Error` in a package without a `main` function. For the method of a trait, it reports the trait.

- Lint: `pub-error-type`
- Why: the users of the library couldn't tell the errors apart.

## Errors as HTTP responses

### R0754 `@derive(Problem)` makes a response of an error

It implements `IntoResponse`. The response has the type `application/problem+json` ([RFC 9457](https://www.rfc-editor.org/rfc/rfc9457)). The attribute `status` gives its status, by default 500.

### R0755 What a problem contains

| Member | Value |
|---|---|
| `type` | the code after the `problem_base` of the router, or `about:blank` without one |
| `title` | the message |
| `status` | the status |
| `code` | `code()` |
| each field | its value, as `@derive(Data)` writes it |

- See: [http](../std/http.md#problems)

### R0756 A problem leaves out what is private

The fields in the attribute `private`, a list of names, and the field of `source` aren't in the response.

### R0757 A problem of the server says nothing about it

From status 500 on, the response has only `type`, the title `internal error`, `status`, `code` and `request_id`. The log has the whole error with the same id.

## Panics

### R0758 A panic leaves every function of its task

The functions are left one after the other. Each runs its `defer` actions and destroys its values.

- See: R2009

### R0759 What panics

- an index or a range outside a collection (R0270, R0275);
- a number that doesn't fit, and a division of an integer by zero (R2123, R2125);
- `panic`, `todo`, `unreachable` and a failed `assert` (R2209, R2211);
- a contract that is broken where it is checked (R1734).

### R0760 A panic in a task leaves its `scope`

The `scope` cancels its other tasks, and then panics itself.

### R0761 `isolate` stops a panic

`isolate(f)` gives a `Result`: the value of `f`, or the panic with its message.

### R0762 A panic in `main` ends the process

The exit status is 101.
