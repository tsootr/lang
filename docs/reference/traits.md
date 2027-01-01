# Traits

What types have in common. This page explains the rules and shows one example for each idea. The exact rules are in [traits](../rules/06-traits.md) (`R06xx`). To learn the subject from the beginning, read [chapter 9](https://github.com/tsootr/book/blob/main/09-traits-and-generics.md) of the book.

## Declaring and implementing

A trait says what a type can do (R0601). A type has the trait only when an `impl` or a derive says so (R0608). The `impl` gives everything that has no default, with the same signature, and nothing else (R0609 to R0611).

```tsootr
trait Shape {
    val SIDES: Int;
    fn area(self) -> Int;
    fn describe(self) -> Str => "{Self.SIDES} sides, area {self.area()}";
}
struct Square(Int);
impl Shape for Square { val SIDES: Int = 4; fn area(self) -> Int => self.0 * self.0; }
println(Square(3).describe());
// Output: 4 sides, area 9
```

A trait can require others (R0604), and its contracts hold for every implementation (R0607). An `impl` can promise more, but never ask more of its callers (R0616).

An associated type is chosen by the `impl`, such as the `Item` of an `Iterator` (R0614).

## One implementation

In a whole program, a type implements a trait at most once (R0620). So `==` means the same everywhere. The place is limited too: the module of the trait or the module of the type (R0623).

| Written | Allowed | Rule |
|---|---|---|
| `impl From<Str> for A` and `impl From<Int> for A` | yes, these are two traits | R0621 |
| `impl<T: Eq> Text for T`, and `impl Text for A` where `A` has no `Eq` | yes, no type gets both | R0622 |
| `impl Show for List<Point>` in your module | no: put the list in a struct of your own | R0623 |

## Which method runs

The search has a fixed order: the methods of the type, then those of the traits in scope, then the same for the value inside a `SinglePtr`, `SharedPtr` or `SyncSharedPtr` (R0628). When two traits have the method, the call names one (R0633, R0634).

```tsootr
trait Metric { fn unit(self) -> Str; }
trait Imperial { fn unit(self) -> Str; }
struct Length(Int);
impl Metric for Length { fn unit(self) -> Str => "{self.0} m"; }
impl Imperial for Length { fn unit(self) -> Str => "{self.0 * 3} ft"; }
println("{Metric.unit(Length(2))} {Imperial.unit(Length(2))}");
// Output: 2 m 6 ft
```

A new import can therefore make a call an error, but never run another method in silence (R0637).

`copy` and `drop` are reserved, so that a reader always knows what they do (R0625, R0626).

## Traits as types

The name of a trait is also a type, for values of different types that share it (R0638):

```tsootr
trait Animal { fn sound(self) -> Str; }
struct Dog;
struct Duck;
impl Animal for Dog { fn sound(self) -> Str => "woof"; }
impl Animal for Duck { fn sound(self) -> Str => "quack"; }
val farm: List<Animal> = [Dog, Duck];
println(farm.map(fn(animal) => animal.sound()));
// Output: [woof, quack]
```

A value becomes an `Animal` where one is expected (R0641). A list doesn't: a `List<Dog>` isn't a `List<Animal>`, because a duck could be added to the second (R0644).

The type of the value isn't known any more, so some methods can't be called (R0645, R0647):

| Method | On a trait type |
|---|---|
| `fn sound(self) -> Str` | works |
| `fn grown(self) -> Self` | works, and gives an `Animal` (R0646) |
| `fn same(self, other: Self) -> Bool` | can't be called: the two could be different |
| `fn with<T>(self, x: T) -> Int` | can't be called |

For the same reason, a trait type has no `==` (R0653). `Iterator<Item = Int>` keeps the associated type, which a loop needs (R0649, R0651).

Use a type parameter, `fn f<T: Animal>(x: T)`, when all values have one type, and a trait type when they differ. A trait type can stand for such a `T` when all methods without a default work on it (R0652). Methods that don't work on a trait type run their default then (R0654).
