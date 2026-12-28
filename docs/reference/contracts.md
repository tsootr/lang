# Contracts

What a function needs and what it promises, checked while a program is developed. This page explains the rules and shows one example for each idea. The exact rules are in [contracts](../rules/17-contracts.md) (`R17xx`). To learn the subject from the beginning, read [chapter 16](https://github.com/tsootr/book/blob/main/16-contracts.md) of the book.

## Three clauses

| Clause | True | At fault when it isn't |
|---|---|---|
| `requires` | before a call | the caller |
| `ensures` | after a success | the function |
| `invariant` | for every value of a struct | the module of the type |

```tsootr
struct Account { balance: Int, invariant balance >= 0, }
impl Account {
    fn withdraw(mut self, amount: Int) -> ()
        requires amount > 0
        ensures self.balance == old(self.balance) - amount
    {
        self.balance -= amount;
    }
}
val result = isolate(fn() { mut account = Account { balance: 5 }; account.withdraw(9); });
if result is err(panic) { println(panic.message.contains("invariant `balance >= 0`")); }
// Output: true
```

In `ensures`, `result` is the value that is returned (R1719), and `old(…)` a value from before the body (R1720).

A contract isn't an error to be handled. `fails` is for what can happen in a correct program, and a broken contract is a mistake in it: it panics, and `catch` doesn't see it (R1734, R1735).

## Contracts with a name

`contract` gives a condition a name and a message (R1701, R1706). It can be used in clauses and as a function (R1707):

```tsootr
contract sorted(xs: List<Int>) = xs.windows(2).all(fn(w) => w[0] <= w[1]) else "{xs} isn't sorted";
fn smallest(xs: List<Int>) -> Int requires xs.len() > 0, sorted(xs) => xs[0];
println("{smallest([1, 4])} {sorted([4, 1])}");
// Output: 1 false
```

## What a condition can do

It looks and changes nothing: no capability, no error, no assignment (R1709 to R1711). That is why leaving the checks out can't change a correct program (R1739).

## Traits

The clauses of a trait hold for all its implementations, however they are called (R1732). An implementation can promise more in `ensures`, but can't ask for more in `requires` (R0616), because the caller knows only the trait.

## When they are checked

Debug builds, `tsootr run` and `tsootr test` check everything, and release builds nothing (R1737, R1738).

A broken contract gives a report (R1742 to R1747):

```text
panic: contract violated: requires `positive(amount)` of `Account.withdraw`
  clause:   n > 0 (contract `positive`, src/contracts.tsr:1)
  values:   amount = -5
  caller:   src/api/payments.tsr:48:17  <- blamed
  callee:   src/bank/account.tsr:22:8
```
