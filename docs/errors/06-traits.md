# Errors about traits and generics

The rules are in [traits](../rules/06-traits.md), [generics](../rules/23-generics.md) and [built-in types](../rules/22-built-in-types.md).

### E0601

A method call matches methods of two or more traits in scope, and no method of the type itself. Or a type implements one trait with several type arguments, and nothing says which method, function or constant is meant, or which `From` a literal goes through.

```text
error[E0601]: `name` is ambiguous: `Named.name` and `Shape.name` both apply
error[E0601]: `convert` is ambiguous: `Convert<Int>.convert` and `Convert<Str>.convert` both apply
error[E0601]: `Id` implements `From` for several types of this literal
error[E0601]: `T.Out` is ambiguous: the bounds `Join<T>` and `Join<Int>` both declare it
error[E0601]: `Money.Out` is ambiguous: the traits `Join` and `Split` both declare it
```

Call it through the trait: `Named.name(c)`, `Convert<Int>.convert(c)`. A constant, or a function without `self`, is used in a generic function whose type parameter has only the trait that is meant. A literal is stored in a `val` with its type first.

- Rules: R0619, R0633, R0635, R2112, R2308, R2309
- Example: [chapter 9](https://github.com/tsootr/book/blob/main/09-traits-and-generics.md#method-resolution)

### E0602

A method named `copy` or `drop` outside `impl Copy` or `impl Drop`, or a call of `drop`.

```text
error[E0602]: `copy` is reserved for the `Copy` trait
```

Choose another name (`copy_to`). In place of `x.drop()`, write `discard(x)`.

- Rules: R0625, R0626, R2015, R2019
- Example: [chapter 9](https://github.com/tsootr/book/blob/main/09-traits-and-generics.md#reserved-method-names)

### E0603

`@derive(Show)` on a struct, or on an enum with a variant that carries data.

```text
error[E0603]: `Show` can only be derived for an enum whose variants have no data
  help: write `impl Show for Money { fn show(self) -> Str => … }`, or derive `Debug` for developer output
```

Text for users needs choices a derive can't make.

- Rules: R2226

### E0604

A type doesn't implement a trait that is required of it: by a bound of a generic function or type, by an operator, by `for`, or by string interpolation. Or an associated type isn't the one that a bound gives, such as `Item = Int` in `I: Iterator<Item = Int>`. A trait used as a type, such as `a: Ord`, doesn't satisfy a bound whose methods can't be called on its values, such as `Ord` itself; a note names the method, and the help suggests a type parameter (R0652). `@derive` requires traits too: of each field, `Eq` of a type that derives `Ord` or `Hash`, and `Debug` of a type that derives `Error` (R2227, R2230). So does an `impl`: of the type, the traits that its trait requires, and of each associated type, the bounds that the trait declares (R0604, R0605). A `fails` clause requires `Error` of the types that it names ([errors](https://github.com/tsootr/reference/blob/main/errors.md#error-types)).

```text
error[E0604]: `Money` doesn't implement `Ord`
  --> src/main.tsr:12:9
  note: `max` requires `T: Ord`
error[E0604]: `Money` doesn't implement `Eq`
  --> src/main.tsr:7:22
  note: `@derive(Eq)` on `Order` requires it of every field
error[E0604]: `Ticket` doesn't implement `Eq`
  --> src/main.tsr:15:1
  note: `Ord` requires `Eq`
error[E0604]: `I.Item` doesn't implement `Debug`
  --> src/main.tsr:21:9
  note: `{x:?}` requires `Debug`
  help: add `where I.Item: Debug`
```

Implement the trait (`impl Ord for Money { … }`), or derive it when a derive exists.

- Rules: R0241, R0242, R0250, R0267, R0269, R0273, R0304, R0307, R0313, R0314, R0355, R0604, R0605, R0608, R0639, R0649, R0652, R0653, R2029, R2030, R2058, R2122, R2134, R2157, R2213, R2215, R2216, R2218, R2227, R2229, R2230, R2231, R2232, R2320, R2321, R2322, R2323, R2324

### E0605

An `impl Trait for Type` block doesn't match the trait: it leaves out a method that has no default body, an associated type that has no default or a constant that has no value, it defines a method, an associated type or a constant that the trait doesn't declare, a constant has another type than the trait declares, or one of its methods has another signature than the trait declares: a different receiver, parameter, convention (`own`, `mut`), return type, `fails` clause or number of type parameters, a bound that the trait's method doesn't have, a default for a parameter or a type parameter, or a capability in its `with` clause that the trait's method doesn't declare. Or an `impl` of `Iterator` defines a method other than `next`. A call uses the default values that the trait declares. Such a capability belongs on the block: `impl Drop for TempFile with Stdio`.

```text
error[E0605]: `impl Show for Money` doesn't define `show`
  help: add `fn show(self) -> Str { … }`
error[E0605]: `next` of `impl Iterator for Countdown` doesn't match the trait: `fn next(mut self) -> Option<Self.Item>`
  note: it returns `Option<Str>`, and the trait's method returns `Option<Int>`
error[E0605]: `impl Iterator for Countdown` can't replace `count`
  note: an `impl` of `Iterator` defines only `Item` and `next`
error[E0605]: the parameter `times` can't have a default value in the `impl` of a trait
  help: a call uses the default value that the trait declares: write it there
```

- Rules: R0419, R0456, R0609, R0610, R0611, R0613, R2016, R2158, R2212, R2315

### E0606

Two implementations of the same trait apply to one type, including one written by hand and one produced by `@derive`.

```text
error[E0606]: `Eq` is implemented twice for `Money`
  note: the other implementation is at src/money.tsr:20:1
```

- Rules: R0620, R0621, R0622, R2326

### E0607

An `impl Trait for Type` block is in a module that declares neither the trait nor the type. Or an `impl Type` block is in another module than the type.

```text
error[E0607]: `impl Show for List<Point>` must be in the module of `Show` or of `List`
  help: wrap the type in a struct of this module: `struct Points(List<Point>)`
```

- Rules: R0529, R0623

### E0608

A method is called on a value of a trait type, such as `s: Shape`, that can't be called on one: it has type parameters, no `self` parameter, `Self` in a parameter type or in the `fails` clause, a return type with `Self` inside another type than `Option`, or an associated type that the type doesn't give. A `for` loop over such a value is the same error.

```text
error[E0608]: `merge` can't be called on `Shape`: it takes `Self` as a parameter
error[E0608]: `next` can't be called on `Iterator`: the type doesn't say what `Item` is
  help: give it in the type: `Iterator<Item = …>`
```

- Rules: R0645, R0647, R0651

### E0609

`@derive(Plain)` on a type with a field that isn't plain, such as a `Str` or a `List`; or on a type whose values keep an implementation of a capability ([capabilities](https://github.com/tsootr/reference/blob/main/capabilities.md#implementations-that-need-capabilities)); or `Plain` implemented by hand. A plain value is copied bit by bit, so it can't own memory. Also `Send` implemented by hand: the compiler finds out from the fields which types are `Send`. Only [system code](https://github.com/tsootr/reference/blob/main/system-layer.md#addresses-and-tasks) can write `@system impl Send`, for every type with that name, and when everything but its addresses is `Send`.

```text
error[E0609]: `@derive(Plain)` requires every field to be plain; `name: Str` is not
  help: use `@derive(Copy)` and call `.copy()` where you need a duplicate
```

- Rules: R0305, R0306, R0308
- Rules without a number yet: [send](https://github.com/tsootr/reference/blob/main/concurrency.md#send)
