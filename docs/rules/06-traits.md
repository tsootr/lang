# Traits

What a trait declares, how a type implements it, which method a call runs, and traits as types. The [reference](../reference/traits.md) explains these rules with examples. Bounds and type parameters are in [generics](23-generics.md), and the traits of the language in [built-in types](22-built-in-types.md).

## Declaring a trait

### R0601 What a trait declares

It declares methods, associated types, constants and [contracts](https://github.com/tsootr/reference/blob/main/contracts.md). It has no fields.

- Error: E0002

### R0602 A method of a trait can have a body

It is the default, for every type that gives none of its own.

### R0603 What a trait declares has different names

So has what an `impl` of it gives.

- Error: E1210

### R0604 A trait can require other traits

A type that implements `trait Entity: Eq + Show { … }` implements `Eq` and `Show`, too.

- Error: E0604

### R0605 An associated type can have bounds

The type that an `impl` gives for `type Iter: Iterator;` meets them.

- Error: E0604

### R0606 A constant of a trait has a type, and may have a value

It is written `val LIMIT: Int;` or `val LIMIT: Int = 10;`. An `impl` can replace the value.

### R0607 Contracts of a trait hold for every implementation

These are the clauses `requires` and `ensures` of its methods.

## Implementing a trait

### R0608 A type implements a trait only when it says so

It does so with `impl Trait for Type { … }`, or with `@derive`.

- Error: E0604
- Except: R2222
- Why: methods with the right names don't mean the right thing by accident.

### R0609 An `impl` gives everything that has no default

These are the methods without a body, the associated types without a default, and the constants without a value.

- Error: E0605

### R0610 An `impl` gives nothing else

It can't declare what the trait doesn't.

- Error: E0605

### R0611 A method has the signature of the trait

It has the same receiver, conventions, types, errors and type parameters, and no bounds that the trait's method doesn't have. A method that can't fail still repeats the `fails` clause.

- Error: E0605
- See: R0419

### R0612 The names of parameters may differ

So may the names of type parameters.

### R0613 A constant has the type of the trait

- Error: E0605

### R0614 `Self` and `Self.Item` stand for what the `impl` gives

So do the type parameters of the trait. `Self.Item` and the type that it stands for are the same type.

### R0615 An associated type can't be made from itself

Neither directly nor through others.

- Error: E0216

### R0616 An `impl` can promise more, but not ask for more

It can add `ensures` clauses, and no `requires` clauses.

- Error: E1704
- Why: a caller that knows only the trait can't know what else is asked.

## Constants

### R0617 A constant is read through a type

As `Account.LIMIT`, `Self.LIMIT`, or `T.LIMIT` with the bound `T: Trait`.

### R0618 A type's own constant hides the one of a trait

- See: R0629

### R0619 Two traits with the same constant are ambiguous

When two traits in scope give the type a constant with one name, reading it is an error.

- Error: E0601

## Coherence

### R0620 A type implements a trait at most once

This holds for the whole program, and counts a derive.

- Error: E0606
- Except: R0621
- Why: what `a == b` does can't depend on the place where it is written.

### R0621 A trait with other type arguments is another trait

A type can implement both `From<Str>` and `From<Int>`. An argument that is left out stands for its default, so `Sub` and `Sub<Self>` are the same.

- Error: E0606

### R0622 The bounds of an implementation count

`impl<T: Data> Page for T` is for the types that implement `Data`. A type without `Data` can have an implementation of its own beside it.

- Error: E0606

### R0623 An implementation is with the trait or the type

`impl Trait for Type` stands in the module that declares `Trait` or in the one that declares `Type`.

- Error: E0607
- Why: two packages can't implement the same trait for the same type without knowing of each other.

### R0624 An `impl` isn't for an associated type

The type of an `impl` block contains none, such as `A.Item` or `T.Item`. The arguments of the trait can: `impl From<T.Item> for Holder<T>`.

- Error: E0124
- Why: which type it is depends on the blocks themselves.

## Reserved method names

### R0625 Only `Copy` has a method `copy`

No other trait and no type can declare one.

- Error: E0602
- Why: `x.copy()` always means the same, and its cost is visible.

### R0626 Only `Drop` has a method `drop`

- Error: E0602
- See: R2015, R2019

### R0627 Other things can be called `copy` and `drop`

These are variables, parameters and functions outside `impl` blocks and traits.

## Which method a call runs

### R0628 The order of the search

For `x.name(…)`, these are tried in order: the methods of the type (R0629), those of the traits in scope (R0631), and the same again for the value inside a `Box`, `Rc` or `Arc` (R2031).

### R0629 A method of the type comes first

It is one that an `impl T` block declares, without a trait.

### R0630 An array has the reading methods of a list

`[T; N]` also has the methods that the `impl` blocks of `List<T>` declare with a plain `self`.

- Error: E0204, for one with `mut self` or `own self`

### R0631 A method of a trait needs the trait in scope

The trait is one of the module, an imported one, or one of the prelude.

- Error: E0204

### R0632 An imported module brings its traits for their methods

After `import std/term;`, the methods of every trait of this module that the file can see are available. As a name, the trait is still `term.Style`.

- Error: E0124

### R0633 Two traits with the same method are ambiguous

When two traits in scope give the type a method with this name, the call is an error that lists them.

- Error: E0601

### R0634 `Trait.name(x)` calls the method of one trait

With type arguments, it is the method of this implementation: `Convert<Int>.convert(x)`.

### R0635 Several implementations of one trait are chosen by types

When a type implements a trait with different type arguments, the types of the arguments and of the result choose. The same holds for two bounds with one trait, `T: Convert<Int> + Convert<Str>`. It is an error when they don't decide.

- Error: E0601

### R0636 A method that isn't found is an error

- Error: E0204

### R0637 An import never changes which method runs

It leaves a call as it is, or makes it an error.

- See: R0629, R0633

## Traits as types

### R0638 The name of a trait is a type

Where a type is expected, `Shape` is a *trait type*: its values are those of every type that implements `Shape`. In a bound, among required traits, and after `impl`, the name is the trait itself.

### R0639 `A + B` is the type of what implements both

- Error: E0604

### R0640 A trait type doesn't depend on its values

A `List<Shape>` that holds only circles is still a `List<Shape>`.

- Error: E0201

### R0641 A value becomes a trait type where one is expected

A value of a type that implements `Shape` converts to `Shape`.

- See: R0341

### R0642 A trait type becomes a smaller one

A value of a trait type converts to the trait type of some of its traits, or of traits that they require.

### R0643 No other value converts by itself

- Error: E0201
- Except: R2108

### R0644 What contains a value doesn't convert

A `List<Circle>` isn't a `List<Shape>`. A list literal is one where that type is expected, because its items convert.

- Error: E0201

### R0645 Every trait can be a type

A method that needs to know the type can't be called on it: one with type parameters, without `self`, or with `Self` as a parameter. The error is at the call.

- Error: E0608

### R0646 A method that returns `Self` gives the trait type

On a `Shape`, `Self` is a `Shape`, and `Option<Self>` an `Option<Shape>`.

### R0647 `Self` inside another type can't be returned

A method with `Self` elsewhere in its return type, such as `List<Self>`, or in its `fails` clause, can't be called on a trait type.

- Error: E0608

### R0648 `.copy()` on a trait type needs a trait that requires `Copy`

- Error: E0204

### R0649 A trait type can say what an associated type is

`Iterator<Item = Int>` accepts only a value whose `Item` is `Int`.

- Error: E0604

### R0650 The trait itself declares this associated type

Not one that it requires.

- Error: E0124

### R0651 An associated type that isn't given is unknown

It is equal to no other type. A method whose signature uses it can't be called, and a `for` can't go through the value.

- Error: E0608

### R0652 When a trait type meets its own bound

`Shape` satisfies `T: Shape` when every method without a default can be called on a trait type, and every constant has a value. The traits that `Shape` requires count, too.

- Error: E0604
- Why: generic code may call every method of a bound.

### R0653 A trait type has no `Eq`, `Ord` or `Hash`

Also when the trait requires them.

- Error: E0604
- Why: the two values of `a == b` could have different types.

### R0654 Generic code runs the default where it must

When `T` is a trait type, a method that can't be called on one runs the default body of the trait, also when the type of the value has its own. Every other method runs as that type defines it.

### R0655 The constant of a trait type is the one of the trait

When `T` is a trait type, `T.LIMIT` is the value that the trait gives.

### R0656 A trait type has no `impl` block

Neither `impl Named for Shape` nor `impl Shape { … }` is allowed, also not through an alias.

- Error: E0124

### R0657 An `impl` for all types of a trait covers the trait type

`impl<T: Shape> Named for T` is for every type that implements `Shape`, and for `Shape` itself when R0652 holds. Its methods then run with `Shape` as `T`.

- Error: E0204, for a trait type without R0652
