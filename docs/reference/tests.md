# Tests

How a package tests itself. This page explains the rules and shows one example for each idea. The exact rules are in [tests](../rules/24-tests.md) (`R24xx`), the functions in [std/testing](https://github.com/tsootr/std-docs/blob/main/testing.md). To learn the subject from the beginning, read [chapter 11](https://github.com/tsootr/book/blob/main/11-testing.md) of the book.

## A test

A test stands next to the code and sees all of its module (R2401). `tsootr test` runs it, and the program doesn't contain it (R2402).

```tsootr
fn total(prices: List<Int>) -> Int => prices.iter().sum();

test group "total" {
    fn prices() -> List<Int> => [2, 3];

    test "adds the prices" { expect_eq(total(prices()), 5); }
    test "is 0 without prices" { expect(total([]) == 0); }
}
```

After a failed assertion the test goes on, so one run shows every failure (R2411). `require`, `expect_ok` and `expect_some` stop it (R2412).

A failing function needs no `try` in an assertion (R0717), and `try` works in every test (R2407):

```tsootr
test "numbers" {
    expect_eq("8080".parse<Int>(), ok(8080));
    expect_err("x".parse<Int>(), _);
    val n = try "12".parse<Int>();
    expect(n > 10);
}
```

A test has no capabilities. It provides them with `using`, or is an `@integration` test (R1032). Its clock is virtual, so `sleep` takes no time (R2448).

## Many inputs

A table gives a test for each row (R2417, R2418). With `any`, the inputs are made up (R2422), and the smallest one that fails is reported (R2430):

```tsootr
test "length" for (text, n) in [("", 0), ("abc", 3)] {
    expect_eq(text.len(), n);
}
test "reversing twice changes nothing" for (xs: List<Int>) in any {
    expect_eq(xs.reversed().reversed(), xs);
}
```

```text
── reversing twice changes nothing ── src/main.tsr:12
  fails for:
    xs: [0, 1]
  expect_eq(xs.reversed().reversed(), xs)  (line 13)
    actual:   [1, 0]
    expected: [0, 1]
  input 4 of 100, made smaller in 31 steps
```

The inputs are the same in every run (R2431).

## Snapshots

`expect_snapshot(x)` compares a long text with a file (R2441). The first run writes the file (R2443), and `--update-snapshots` accepts a change (R2444). Read the difference before you commit it.
