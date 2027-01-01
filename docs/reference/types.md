# Structs, enums and methods

How a program declares its own types. This page explains the rules and shows one example for each idea. The exact rules are in [structs, enums and methods](../rules/05-types.md) (`R05xx`). To learn the subject from the beginning, read [chapter 5](https://github.com/tsootr/book/blob/main/05-structs-and-enums.md) of the book.

## Structs

A struct has fields with names (R0501). A literal gives each of them a value, except those with a default (R0502, R0505). It can take the rest from another value (R0507).

```tsootr
@derive(Debug) struct Window { title: Str, width: Int = 80, height: Int = 24 }
val small = Window { title: "log" };
val wide = Window { width: 200, ..small };
println("{wide:?}");
// Output: Window { title: "log", width: 200, height: 24 }
```

Fields are private to the module (R0504). When a struct has a private field, only its module can make a value of it (R0508), so the module decides which values exist. `@open` makes every field as visible as the struct (R0513).

### Structs without names, or without fields

A tuple struct has fields by position (R0509). With one field, it gives a number or a text a meaning of its own, because nothing converts by itself (R0512):

```tsootr compile_fail E0201
struct UserId(Int);
struct OrderId(Int);
fn load(id: UserId) -> () {}
load(OrderId(5));
```

A struct without fields has one value, and its name stands for it (R0511).

## Enums

A value of an enum is one of its variants, and each variant can have data of its own (R0516). Where the type is known, the name of the enum is left out (R0517).

```tsootr
enum Shape { Dot, Circle(radius: Int), Rect(Int, Int) }
fn width(shape: Shape) -> Int => match shape { Dot => 1, Circle(r) => r * 2, Rect(w, _) => w };
val shapes: List<Shape> = [.Dot, .Circle(radius: 3), .Rect(5, 1)];
println(shapes.map(width));
// Output: [1, 6, 5]
```

With `@repr(Int)`, each variant is stored as a number (R0520, R0521), and `from_int` checks a number that comes from elsewhere (R0524):

```tsootr
@repr(Int) enum Level { Low = 1, High }
println("{Level.High.to_int()} {Level.from_int(9) is none}");
// Output: 2 true
```

A type can't contain itself, because its size would have no end. `SinglePtr` or a collection stores the inner value elsewhere (R0525).

## Methods

Methods stand in `impl` blocks, in the module of the type (R0528, R0529).

| In the block | Called or read as | Rules |
|---|---|---|
| `fn area(self)` | `shape.area()` | R0530, R0532 |
| `fn new(n: Int)` | `Shape.new(1)` | R0531 |
| `val LIMIT: Int = 5;` | `Shape.LIMIT` | R0534 |

`Self` is the type of the block (R0535). A method can have the name of a field, because the parentheses tell them apart (R0539).

## Layout

The compiler orders the fields as it likes (R0540). Two attributes fix the layout, for bytes that something else reads (R0541):

```tsootr fragment
@repr(C)
struct Padded { kind: Byte, size: UInt32 }          // 8 bytes: `size` starts at 4

@repr(packed)
struct Tight { kind: Byte, size: UInt32 }           // 5 bytes: `size` starts at 1
```

`@repr(C)` follows the rules of a C compiler (R0543), and `@repr(packed)` leaves no space (R0544). The space in `Padded` can contain anything, so a struct that leaves the program names it as a field (R0550).
