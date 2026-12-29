# Tests

How a package tests itself: `test`, assertions, tables, properties and snapshots. The [reference](../reference/tests.md) explains these rules with examples. The functions are in [std/testing](../std/testing.md).

## Declaring a test

### R2401 `test "name" { … }` declares a test

It stands in any file, and sees the private items of its module. Its name isn't empty.

- Error: E0002

### R2402 A program doesn't contain its tests

### R2403 `test group "name" { … }` holds tests

It can also have functions and other groups, but nothing else. Its name isn't empty.

- Error: E0002

### R2404 The functions of a group are visible only in it

The groups inside it see them, too. Two functions of the same group have different names.

- Error: E0124, E1210

### R2405 The full name of a test has the names of its groups

They are joined with ` / `: `cart / total sums item prices`.

### R2406 Two tests of a module have different full names

- Error: E1210

### R2407 The body of a test can fail

It is that of a function `-> () fails Error`.

## When a test fails

### R2408 A test passes when nothing went wrong

It fails when an assertion doesn't hold, when its body gives an error, and when it panics. The report shows the error with its causes, or the panic with the functions that were active.

### R2409 A failed test doesn't change the others

## Assertions

### R2410 Assertions are visible only in tests

That is in the body of a test and in the functions of a group. A declaration with the same name hides one.

- Error: E0124

### R2411 A test goes on after a failed assertion

So one run shows every failure.

- Except: R2412

### R2412 `require`, `expect_ok` and `expect_some` stop the test

- Why: the code after them needs what they check.

### R2413 A failure shows the assertion and its values

It has the source, the line, and the values that implement `Debug`.

### R2414 `expect` and `require` show the parts of a condition

They are the operands of comparisons, `in` and `is`, and the receiver and arguments of a call, also under `!`, `&&` and `||`. Each part is evaluated once and in order. One that wasn't reached isn't shown.

### R2415 The second argument of `expect_err` and `expect_match` is a pattern

Its names aren't visible after the call.

- Error: E0124

### R2416 The pattern of `expect_err` is for the error

It follows the rules of an arm of `catch` (R0724). The first argument is a call that can fail, or a `Result`.

- Error: E0201

## Table tests

### R2417 A test with a table runs for each row

`test "name" for pattern in table { … }`. The table is anything that a `for` loop can go through, and is evaluated once.

### R2418 Each row is a test of its own

### R2419 The name of a row shows its values

They are those with `Debug`: `parse_port [input="8x"]`.

### R2420 `where` leaves out rows

`test "name" for x in table where condition { … }` skips the rows for which it is false.

### R2421 The body borrows its row

This holds for the input of a property test as well.

- Error: E0303

## Property tests

### R2422 A test for `any` runs with values that are made up

`test "name" for (x: Int) in any { … }`. Each variable has a type.

- Error: E0201

### R2423 The type of such a variable has `Arbitrary`

- Error: E0604

### R2424 A test can take its values from a `Gen`

`for x in g`, where `g` is a [`Gen<T>`](../std/testing.md#property-test-generators). With any other value, it is a table test.

### R2425 A property test runs 100 times

`@cases(n)` changes the number for a test, and `--cases <n>` for the run.

### R2426 The inputs begin with the simplest values

The first has `0`, `""`, `[]` and the like. In the others, small numbers and the ends of a range come up more often.

### R2427 `where` leaves out inputs

Others take their place.

### R2428 An input that breaks a `requires` is left out

This is for calls that are written in the test. A clause that is broken by a call elsewhere fails the test.

### R2429 A property test that leaves out too much fails

The limit is more than ten inputs for each one needed.

### R2430 A property test reports the smallest input

It stops at the first input that fails. Then it looks for a smaller one that fails in the same way: at the same assertion, with an error, or with a panic at the same place.

### R2431 A property test has the same inputs in every run

They depend only on its full name and on the seed. The seed is 0, or that of `--seed <n>`. `--seed random` chooses one. The report has the flags that repeat a failure.

### R2432 `@timeout` counts for all inputs together

### R2433 A property test has no snapshots

`expect_snapshot` fails in it.

- Why: its text would differ for each input.

## Attributes of tests

### R2434 The value of an attribute of a test is a literal

A number and a duration in it are greater than 0.

- Error: E1301

### R2435 `@cases` is only for property tests

- Error: E1301

### R2436 An attribute of a test is only for tests

- Error: E1301

### R2437 What the attributes of tests do

| Attribute | Effect |
|---|---|
| `@skip("reason")` | the test isn't run, and the report has the reason |
| `@only` | only the tests with this attribute run |
| `@slow` | the test runs after the others |
| `@integration` | the test runs only with `--integration` |
| `@timeout(5s)` | the test fails when it takes longer |
| `@flaky(retries: 2)` | the test gets so many more tries |
| `@cases(1000)` | a property test runs for so many inputs |
| `@deterministic` | its tasks take turns in the same order in every run |

### R2438 `@only` isn't left in by mistake

A run fails because of it when the environment variable `CI` is set.

- Lint: `committed-only`

### R2439 `@timeout` counts real time

In a table test, it counts for each row. When a row takes too long, those after it don't run.

### R2440 A test that passes in a later try is `flaky`

It doesn't make the run fail, and the report has its first failure. In a table test, only the rows that failed run again.

## Snapshots

### R2441 `expect_snapshot(x)` compares a text with a file

A `Str` is compared as it is. Another value is compared as `Debug` shows it, with each part on its own line.

### R2442 Where a snapshot is stored

The file is `__snapshots__/<name>.snap`, in the directory of the source file. `<name>` is the full name of the test or row, where every group of characters other than letters, digits, `-` and `.` is one `_`. The second snapshot of a test ends with `_2`.

### R2443 A missing snapshot is written

When `CI` is set, the assertion fails instead.

### R2444 A different text fails the test

With `--update-snapshots`, it is stored.

### R2445 Two tests don't share a snapshot

Both fail.

## Running tests

### R2446 `tsootr test` checks the package and runs its tests

It runs those of every module and those in `tests/`, if the check finds no error.

### R2447 `tsootr test <text>` chooses tests by name

It runs those whose full name contains the text. The text can choose the rows of a table.

### R2448 The clock of a test is virtual

`sleep` takes no real time.

- Except: R2449

### R2449 An `@integration` test with `Clock` has the real clock

### R2450 The exit status of `tsootr test`

It is 0 when no test failed, also when none was run. It is 1 when a test failed or the check found an error, and 2 when the tests couldn't run.
