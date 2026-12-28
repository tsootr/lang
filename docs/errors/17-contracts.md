# Errors about contracts

The rules are in [contracts](../rules/17-contracts.md).

### E1701

A contract or a clause has an effect: it calls a function that requires a capability or can fail, uses `try` or `fail`, or changes a parameter or `result`.

```text
error[E1701]: the contract `known_user` calls `load_user`, which requires capability `Db`
```

- Rules: R1709, R1710, R1711

### E1702

A parameter of a contract has the convention `mut` or `own`.

```text
error[E1702]: a contract's parameters can't be `mut` or `own`
```

- Rules: R1712

### E1703

A contract calls itself, directly or through other contracts. This includes contracts declared in an `impl` block or a trait.

```text
error[E1703]: the contract `balanced` calls itself through `even`
```

- Rules: R1714

### E1704

An implementation of a trait method adds `requires` clauses.

```text
error[E1704]: `impl Store for Disk` adds `requires` to `put`
  help: put the requirement on the trait's method, or check it in the body
```

- Rules: R0616
