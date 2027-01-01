# Errors about names

The rules are in [names](../rules/01-names.md).

### E0120

A `val` binding is reassigned or mutated, a `mut self` method is called on it, or it is passed to a `mut` parameter with `&`. The same holds for a parameter without `mut` or `own`, for a loop variable, for the value inside a `SharedPtr` or `SyncSharedPtr`, and for a constant such as `Account.LIMIT`. `for mut x in xs`, `match &x` and `&x is …` need an `xs` or `x` that can change. A name for a whole `map[key]` can't change, because the entry may be missing. A name in a pattern changes only with `mut`, and it changes the matched value only with `&` before that value. Something that isn't a variable or a part of one, such as the result of a call or the part `xs[1..3]` of a list, can't be assigned at all.

```text
error[E0120]: `xs` is a `val`
error[E0120]: `Account.LIMIT` is a constant, so it can't be changed
```

Declare the variable with `mut`.

- Rules: R0123, R0125, R0127, R0129, R0217, R0218, R0244, R0247, R0249, R0251, R0277, R0336, R0339, R0345, R0356, R0362, R0363, R0433, R0439, R0974, R1310, R2027, R2036, R2058
- Example: [chapter 2](https://github.com/tsootr/book/blob/main/02-basics.md#bindings)

### E0121

A variable, or a function in a function, is used outside the block that declares it, or before the end of its declaration, as in `val b = b + 1;`.

```text
error[E0121]: `msg` is not in scope here
```

Declare it in the enclosing block, before its first use.

- Rules: R0135, R0216, R0222, R0406
- Example: [chapter 2](https://github.com/tsootr/book/blob/main/02-basics.md#scoping-rules)

### E0122

An assignment `x = e` to a name that was never declared. Declarations always use `val` or `mut`.

```text
error[E0122]: `total` is not declared
```

- Rules: R0128
- Example: [chapter 2](https://github.com/tsootr/book/blob/main/02-basics.md#bindings)

### E0123

A name visible from an enclosing block of the same function is declared again, a capture list has the same name twice, or a loop has the label of a loop around it.

```text
error[E0123]: `total` is already declared on line 2, in an enclosing block
  help: choose another name, or assign to it without `val`
```

Names from the prelude are not affected: a declaration may hide them (R0138).

- Rules: R0136, R0260, R0443
- Example: [chapter 2](https://github.com/tsootr/book/blob/main/02-basics.md#scoping-rules)

### E0124

A name that isn't declared in an enclosing block, in the module, by an import or in the prelude; `self` outside a method, or as a parameter that isn't the first one of a method; or a name that refers to the wrong kind of thing, such as a function or a module where a type is expected, a name in `@derive(…)` that isn't a derive, a trait as the type of an `impl`, an associated type in it, a trait that isn't a capability after `with` or `using`, a variable of the function around a nested function, or an associated type such as `A.Item` that the type doesn't have. The message suggests a similar name in scope.

```text
error[E0124]: no type `Usr` in scope
  help: did you mean `User`?
```

- Rules: R0117, R0143, R0144, R0216, R0259, R0406, R0407, R0442, R0530, R0535, R0624, R0632, R0650, R0656, R1003, R1011, R1326, R1358, R1721, R1722, R2305, R2309, R2404, R2410, R2415

### E0125

`main` has a form that a program can't start with: it returns a value (`()` and `Never` have none), it has type parameters, it is a `comptime fn`, it takes something else than the arguments of the command line, or its `with` clause names a capability that the program declares itself, which no system provides. The clause of an `@integration` test can't name such a capability either.

```text
error[E0125]: `main` can't return a value
  help: write `fn main() -> ()`, `fn main(args: List<Str>) -> ()`, or one of them with `fails`
```

To end a program with an exit code, call `os.exit(code)`.

- Rules: R0146, R0148, R0149, R0151, R1033, R2604

### E0126

A name isn't in the style of what it names: `UpperCamel` for types, traits, variants and type parameters, `snake_case` for functions, variables, parameters, fields and modules, and `SCREAMING_SNAKE` for constants.

```text
error[E0126]: `maxSize` isn't in the style of a variable, which is `snake_case`
  help: call it `max_size`
```

A `_` at the start doesn't count. A `val` inside a function is a variable, and only one outside functions is a constant.

- Rules: R0113, R0114
