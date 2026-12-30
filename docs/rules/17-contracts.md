# Contracts

What has to be true when a function is called, when it returns, and for every value of a type. The [reference](../reference/contracts.md) explains these rules with examples.

## Declaring a contract

### R1701 A contract is a condition with a name

`contract name(params) = expr;`, where `expr` is a `Bool`.

- Error: E0201

### R1702 A contract can have several clauses

In `contract name(params) { a; b; }`, each clause is a `Bool`, and the contract holds when all of them do. The block contains at least one, and no other statements.

- Error: E0002

### R1703 The result type of a contract isn't written

It is `Bool`.

- Error: E0002

### R1704 A contract can be generic and `pub`

Type parameters, bounds and visibility work as for a function.

- Error: E0604

### R1705 A contract can belong to a type or a trait

It is declared in an `impl` block or a trait, takes `self`, and is called as `x.name(…)`.

### R1706 `else` gives a message

`else` and an expression of type `Str` can follow each condition, usually a text such as `else "{n} is too big"`. It can use the parameters, and stands in the report.

### R1707 A contract is also a function

Outside a clause, it is called like one and gives a `Bool`.

### R1708 Such a call always runs

The mode of R1737 doesn't change it.

## What a condition can do

These rules hold for contracts, for the clauses `requires` and `ensures`, and for `invariant`.

### R1709 A condition uses no capability

A contract has no `with`, and no condition calls a function that has one.

- Error: E1701, E0002

### R1710 A condition can't fail

It calls no function that can fail, and uses neither `try` nor `fail`. A `catch` doesn't help.

- Error: E1701

### R1711 A condition changes nothing

It assigns to nothing, and passes neither a parameter nor `result` as `mut`.

- Error: E1701

### R1712 The parameters of a contract are borrowed

`mut` and `own` are errors.

- Error: E1702

### R1713 A contract can't give its parameters away

- Error: E0303
- See: R0326

### R1714 A contract doesn't call itself

Not through other contracts either.

- Error: E1703

### R1715 `return` can't leave a clause

- Error: E0207

### R1716 A panic in a condition breaks the contract

- See: R1747

## Clauses of a function

### R1717 `requires` says what is true before a call

`ensures` says what is true after it. Each takes conditions separated by commas. A condition is a `Bool` or the call of a contract.

### R1718 Several clauses of a kind work as one

### R1719 `result` is the value that the function returned

It exists in `ensures`. The clause only borrows it.

- Error: E0303
- See: R0326

### R1720 `old(e)` is the value from the start of the function

`e` is evaluated before the body. `old` exists in `ensures`, and takes one expression. The clause only borrows its value.

- Error: E0203, E0303

### R1721 `old(e)` uses only parameters

`result` and a variable of the clause are errors.

- Error: E0124

### R1722 `old` can't be in `comptime` or in a closure with a capture list

- Error: E0124

### R1723 `old` copies nothing by itself

A value that isn't copied implicitly needs `.copy()`: `old(self.items.copy())`.

- Error: E0303

### R1724 `ensures` is checked only after a success

When the function fails, it isn't.

### R1725 `ensures` can't use an `own` parameter

- Error: E0301
- Except: R1726
- Why: the function has taken the value and may have given it away.

### R1726 An `own` parameter that is copied implicitly can be used in `ensures`

`old(…)` keeps what the clause needs of the others.

### R1727 The order of the checks

1. `requires`, in the order of the source
2. the expressions in `old(…)`
3. the body with its `defer` actions
4. the invariant of `self`, after a `mut self` method
5. `ensures`, in the order of the source

## Invariants

### R1728 `invariant` says what is true for every value of a struct

It stands among the fields and has one condition. A struct can have several. Fields are named directly or through `self`.

### R1729 An invariant is checked when a value is made

### R1730 An invariant is checked after each `mut self` method

This holds also when the method fails, and when another method of the type called it.

### R1731 An invariant isn't checked elsewhere

Not after `drop`, not after a panic, and not after a field was assigned outside a `mut self` method.

## Contracts of traits

### R1732 The clauses of a trait hold for every call

It doesn't matter whether the method is called on the type itself, through a type parameter, on a trait type, or as a capability.

- See: R0607

### R1733 The clauses of the trait are around those of the implementation

- See: R0616

## Checking

### R1734 A contract that is broken panics

- See: R0758

### R1735 `catch` doesn't see a broken contract

It isn't an error of the function, and never part of `fails`.

### R1736 Who is blamed

| Clause | At fault |
|---|---|
| `requires` | the caller |
| `ensures` | the function |
| `invariant` | the module of the type |

### R1737 The mode says which clauses are checked

`tsootr build` and `tsootr run` take `--contracts=`:

| Mode | Checked | Default for |
|---|---|---|
| `all` | every clause | debug builds, `tsootr run`, `tsootr test`, `tsootr fuzz` |
| `pub` | `requires` of `pub` functions | |
| `none` | nothing | release builds |

A method of a trait counts as `pub` when the trait is.

### R1738 A release build checks no contract

`--release` and `--contracts` can't be used together.

### R1739 Leaving out the checks changes no correct program

`old(…)` is evaluated only where its clause is checked.

### R1740 During compilation every clause is checked

A broken one makes the constant an error.

- Error: E1302

### R1741 Contracts can be proved

- Planned: `tsootr verify` proves them without running the program. When it is ready, it replaces the checks. The declarations stay the same.

## The report

### R1742 The first line names the clause

It has the clause as it is written, with its function, trait method or type: ``contract violated: requires `n > 0` of `f` ``.

### R1743 `clause` shows the part of a contract that failed

It is there when the clause is the call of a contract, and names the condition in it, also through several contracts.

### R1744 `message` shows the texts of `else`

The innermost comes first.

### R1745 `values` shows what the clause used

It has the parameters in the first line, and `result`, as `Debug` shows them. A value without `Debug` is left out.

### R1746 The last lines show the place

| Clause | Line |
|---|---|
| `requires` | `caller`, the place of the call, and `callee` |
| `ensures` | `function` |
| `invariant` | `type` |

A caller in the standard library is replaced by the first one outside it.

### R1747 `panic` replaces the lines about the clause

When the condition itself panicked, this line has its message, and `clause`, `message` and `values` are missing.
