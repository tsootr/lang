# Errors

How a program deals with what is missing and what goes wrong. This page explains the rules and shows one example for each idea. The exact rules are in [errors](../rules/07-errors.md) (`R07xx`). To learn the subject from the beginning, read [chapter 8](https://github.com/tsootr/book/blob/main/08-errors.md) of the book.

## Three kinds of trouble

| What happens | What the language has | Who deals with it |
|---|---|---|
| a value isn't there | `Option<T>` | the code that wants the value |
| something can fail, and the program goes on | `fails E` | the caller |
| the program itself is wrong | a panic | nobody: the task ends |

The type of a function shows the first two. A panic isn't in the type, because no caller could repair a mistake in the program.

## Optional values

A value becomes an `Option` where one is expected (R0702). The way back always says what happens for `none`:

| Written | For `none` | Rule |
|---|---|---|
| `a ?? b` | the value is `b` | R0703 |
| `a?.name` | the result is `none` | R0704 |
| `try a` | the function returns `none` | R0706 |
| `if a is some(x) { … }` | the block is skipped | |

```tsootr
struct User { name: Str, boss: Option<Str> }
fn boss_of(user: Option<User>) -> Str => user?.boss ?? "nobody";
println(boss_of(User { name: "Ann", boss: "Bo" }));
println(boss_of(none));
// Output:
// Bo
// nobody
```

`user?.boss` is one `Option` and not two (R0705).

## Failing functions

The return type describes success, and `fails` lists the errors (R0707, R0708). A call that can fail always shows it: `try` passes the error on, and `catch` deals with it (R0715).

```tsootr
@derive(Error, Debug) @{ msg: "{age} is too young" } struct TooYoung { age: Int }
fn check(age: Int) -> Int fails TooYoung { if age < 18 { fail TooYoung { age }; } age }
fn both(a: Int, b: Int) -> Int fails TooYoung => try check(a) + try check(b);
println(both(20, 30) catch 0);
both(20, 9) catch e { println(e); 0 };
// Output:
// 50
// 9 is too young
```

An error that isn't in the error set of the caller can convert to one type that is, through `From` (R0710). `@derive(Error)` with the attribute `source` writes this conversion.

## `catch`

| Written | Use |
|---|---|
| `f() catch 0` | a value for every error (R0721) |
| `f() catch e { … }` | code that looks at the error (R0722) |
| `f() catch { NotFound => …, e => … }` | a different answer for each error (R0723) |
| `f() catch {}` | nothing to do (R0730) |

The arms cover every error, as in `match` (R0726). A new error in `fails` therefore shows every place that has to deal with it.

## `Result`

A `Result` is an outcome that is stored, for example in a list (R0732). `Result.of` makes one of a failing call, and `get` goes back (R0733, R0734).

```tsootr
val texts = ["4", "x"];
val numbers = texts.map(fn(text) => Result.of(fn() => text.parse<Int>()));
for number in own numbers { println(number.get() catch -1); }
// Output:
// 4
// -1
```

## Error types

A type is an error when it implements `Error` (R0738). `@derive(Error)` writes that from attributes (R0741):

```tsootr
@derive(Error, Debug) @{ msg: "disk {name} is full" } struct Full { name: Str }
@derive(Error, Debug)
enum SaveError {
    @{ msg: "no name" } NoName,
    @{ msg: "can't save", source: cause } Disk(cause: Full),
}
val e = SaveError.Disk(cause: Full { name: "a" });
println("{e}, code {e.code()}");
if e.source() is some(cause) { println(cause); }
// Output:
// can't save, code disk
// disk a is full
```

Programs, unlike libraries, often don't need to tell errors apart. For them, `fails Error` accepts every error (R0749), and `context` says what the program was doing (R0750). A library names its errors (R0753).

## Errors as HTTP responses

With `@derive(Problem)`, an error is also a response (R0754). The fields go to the client unless they are `private` (R0756). From status 500 on, the client learns only an id, and the log has the rest (R0757).

## Panics

A panic says that the program is wrong: an index outside a list, a number that doesn't fit, a broken contract (R0759). It leaves every function of the task and cleans up on the way (R0758). A `scope` passes it on (R0760), `isolate` turns it into a value (R0761), and in `main` it ends the process (R0762).

```tsootr
val result = isolate(fn() => [1, 2][5]);
if result is err(panic) { println(panic.message); }
// Output: index 5 is out of bounds for length 2
```
