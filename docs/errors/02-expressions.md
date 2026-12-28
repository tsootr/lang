# Errors about types, expressions and patterns

Most of the rules are in [expressions](../rules/02-expressions.md), [functions](../rules/04-functions.md) and [literals, numbers and operators](../rules/21-numbers-and-operators.md).

### E0201

A value of one type where another is expected, with no implicit conversion between them: an integer literal where a `Float` is expected, an `Int` where a newtype such as `UserId` is expected, or arguments that don't match explicit type arguments. Also a type argument of the wrong kind: a type where a [length](https://github.com/tsootr/reference/blob/main/types.md#length-parameters) is expected, or a length where a type is.

```text
error[E0201]: expected `Float`, found an integer literal
```

Write the value in the expected type (`3.0`) or convert it (`Float(n)`, `Path.from(name)`). Only a literal takes its type from context.

- Rules: R0107, R0139, R0209, R0211, R0213, R0229, R0235, R0254, R0255, R0265, R0276, R0341, R0368, R0429, R0431, R0458, R0459, R0461, R2038, R2103, R2113, R2114, R2115, R2128, R2144, R2147, R2148, R2149, R2160
- Rules without a number yet: [structs](https://github.com/tsootr/reference/blob/main/types.md#structs)
- Example: [chapter 2](https://github.com/tsootr/book/blob/main/02-basics.md#bindings), [chapter 5](https://github.com/tsootr/book/blob/main/05-structs-and-enums.md#newtypes)

### E0202

A `match` doesn't cover every value of the scrutinee's type. The message shows a value that no arm matches.

```text
error[E0202]: this `match` doesn't cover `.Square(_)`
  help: add an arm for it, or `_ => …` for every remaining case
```

- Rules: R0223, R0224

### E0203

The arguments of a call don't fit the parameters: one is missing, there is one too many, a name isn't a parameter, a parameter is given twice, or an argument that is neither named nor the name of a variable comes after one with a name.

```text
error[E0203]: missing argument `name` in the call of `User.new`
```

- Rules: R0414, R0416, R0463

### E0204

A field, a variant or a method that the type doesn't have: `user.nmae`, `User { nmae: … }`, `Shape.Triangle`, `xs.lenght()`. A method without its `(…)`, `xs.len`, is no field either. A method of a trait counts when the trait is in scope. Also a method with `self` that is called on the name of a type, `User.rename()`, and a function without `self` that is called through its trait, `Default.default()`, where nothing says for which type.

```text
error[E0204]: no field `nmae` on `User`
  help: did you mean `name`?
```

- Rules: R0139, R0446
- Rules without a number yet: [structs](https://github.com/tsootr/reference/blob/main/types.md#structs), [enums](https://github.com/tsootr/reference/blob/main/types.md#enums), [method resolution](https://github.com/tsootr/reference/blob/main/types.md#method-resolution)

### E0205

Something that isn't a function is called: a number, a struct with named fields, a variant without fields, an enum, a trait or a module.

```text
error[E0205]: `count` is an `Int`, not a function
```

- Rules: R0139, R0421

### E0206

The `else` block of a `guard` can reach its end. It must leave the enclosing block, with `return`, `fail`, `break`, `continue` or an expression of type `Never`.

```text
error[E0206]: the `else` block of `guard` must leave the enclosing block
  help: end it with `return`, `fail`, `break` or `continue`
```

- Rules: R0221

### E0207

`break` or `continue` outside a loop, or in a `defer` that it would leave, or `break` with a value in a `for` or `while` loop, whose value is always `()`. Or `return` in an expression that isn't in the body of a function, such as a `comptime` expression or a clause. Or a `return` or an error that would leave a `defer`.

```text
error[E0207]: `break` outside a loop
error[E0207]: `return` can't leave a `comptime` expression
error[E0207]: an error can't leave a `defer`
```

- Rules: R0257, R0262, R0266, R2022

### E0208

A refutable pattern, one that some values don't match, in `val`, in `for` or as a parameter of a closure. Or a pattern in a declaration without a value, which can only declare a name: `mut x: Int;`.

```text
error[E0208]: `val` needs a pattern that matches every value; `some(x)` doesn't match `none`
  help: use `guard … is some(x) else { … }` or `match`
```

- Rules: R0122, R0238

### E0209

The alternatives of a pattern `p1 | p2` don't bind the same names with the same types.

```text
error[E0209]: `r` is bound in one alternative of the pattern but not in the other
```

- Rules: R0239, R0241

### E0210

A struct literal leaves out a field that has no default, or gives a field twice. Or a struct or variant pattern without `..` leaves out a field, or has a different number of positional fields than the variant. Or a value of a struct whose fields [share their place](https://github.com/tsootr/reference/blob/main/system-layer.md#memory-layout) isn't written with exactly one field.

```text
error[E0210]: missing field `email` in the literal of `User`
error[E0210]: missing field `y` in the pattern of `Point`
  help: add `..` to skip the other fields
```

- Rules: R0231, R0378
- Rules without a number yet: [structs](https://github.com/tsootr/reference/blob/main/types.md#structs)

### E0211

An argument and its parameter disagree about `&`. An argument for a `mut` parameter is written `&place`, where the place is a variable, a field or an element; an argument for any other parameter has no `&`.

```text
error[E0211]: parameter `n` is `mut`: its argument is written with `&`
  help: write `&count`
```

A `&` anywhere else, except in `match &place` and `&place is pattern`, has the same code: a borrow can't be kept in a variable or returned. In these two, the place is a variable or a part of one.

- Rules: R0218, R0302, R0339, R0340, R0343

### E0212

`yield` is outside the body of a `subscript`, or what it yields isn't a part of `self` or of another parameter. The names of a pattern that looks into such a part can be yielded too. A `subscript` without a parameter besides `self` has the same code. A `subscript` that can end without a `yield`, or run two of them, has the same code.

```text
error[E0212]: `yield` needs a part of a value, such as `self.items[i]`
  help: a computed value has no place to lend: use a method instead
```

- Rules: R0358, R0360, R0361, R0364, R0369

### E0215

`break` or `continue` with a label, inside a closure or nested function, refers to a loop outside it.

```text
error[E0215]: `break search` is inside a closure; it can't leave the loop `search`
```

Use a `for` loop instead of the closure.

- Rules: R0261
- Example: [chapter 3](https://github.com/tsootr/book/blob/main/03-control-flow.md#rules)

### E0216

A type alias refers to itself, directly or through other aliases, so it names no type. Or a struct or an enum contains itself, directly or through other types, so its size has no end. Or the size of a struct is needed to find it, as the length of an array in it. Or an associated type is written with itself.

```text
error[E0216]: type alias `Tree` refers to itself
error[E0216]: the associated type `Out` needs itself
```

Use a struct or an enum for a recursive type: `enum Tree { Leaf, Node(Box<Tree>, Box<Tree>) }`. In a recursive type, `Box` or a collection holds the inner values.

- Rules without a number yet: [type aliases](https://github.com/tsootr/reference/blob/main/types.md#type-aliases), [enums](https://github.com/tsootr/reference/blob/main/types.md#enums)

### E0217

A value in a string has a format specifier that doesn't exist, or that its type can't be shown with.

```text
error[E0217]: `zz` isn't a format specifier
error[E0217]: the format specifier `.2` doesn't work on `Int`
  note: decimals are for floats; of a `Str`, they are the number of characters
```

The specifiers and their types: [str](https://github.com/tsootr/std-docs/blob/main/str.md#interpolation-and-formatting).

### E0218

Nothing in the function says what a type is: that of a variable or a value, or a type argument of a call. In `Page.count()`, it can be the one of `Page`: `Page<Int>.count()` says it. The type of a value before `.name`, `?.name`, `+` or `[…]`, of one that is called, that a `for` goes through or that a pattern takes apart, must be known at that place: in `val f = fn(x) => x.name;` the closure has to say it, `fn(x: User) => …`. A declaration without a value needs a type: `val x: Int;`. Or `.Red` stands where no type is expected, so nothing says which enum it belongs to.

```text
error[E0218]: nothing says what the type of `xs` is: only `List<_>` is known
  help: write its type: `xs: List<Int>`, for example
error[E0218]: nothing says which enum `.Red` belongs to
```

Each `_` is a part that isn't known. Later uses count too: after `mut xs = [];`, the call `xs.push(1)` says that `xs` is a `List<Int>`.

- Rules: R0121, R0132, R0133, R0429, R0430

### E0219

A whole number literal is too large or too small for its type, which it takes from its context, or which is `Int` when the context gives none.

```text
error[E0219]: 300 doesn't fit `Int8`
  help: `Int8` holds -128 to 127
```

Choose a type that holds the number. The argument of a conversion has no context, so a number above the largest `Int` needs `val n: UInt = 18446744073709551615;` instead of `UInt(18446744073709551615)`.

- Rules: R2105, R2107

### E0220

An arm of a `match` or a `catch` can never run, because the arms before it match all of its values. For a literal or a range, those are the ranges of the earlier arms.

```text
error[E0220]: this arm can never run
  help: the arms before it match all of its values: remove it or move it up
```

- Rules: R0225

### E0221

A pattern that tests a value has the name of a constant. A name in a pattern is a new variable and matches every value, so the pattern wouldn't compare with the constant.

```text
error[E0221]: `LOW` is a constant, and a name in a pattern is a new variable
  help: write `n if n == LOW` to compare with it, or choose another name
```

- Rules: R0237

### E0222

The result of a function with `@must_use` is ignored: the call is a statement, also with `try` or `catch` around it.

```text
error[E0222]: the result of `begin` must be used
  = help: write `_ = …;` if you really don't need it
```

- Rules without a number yet: [attributes read by the compiler](https://github.com/tsootr/reference/blob/main/attributes.md#attributes-read-by-the-compiler)
