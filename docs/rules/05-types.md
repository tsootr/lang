# Structs, enums and methods

The types that a program declares, what they contain, and how methods belong to them. The [reference](../reference/types.md) explains these rules with examples. What a type can do through traits is in [traits](06-traits.md), and type parameters are in [generics](23-generics.md).

## Structs

### R0501 A struct has named fields

They are written `name: Type`, separated by commas.

### R0502 A field can have a default value

In `name: Type = expr`, `expr` is evaluated each time a literal leaves the field out.

- See: R0205

### R0503 The fields of a struct have different names

- Error: E1210

### R0504 A field is private to its module

Outside the module, a private field can't be read, set or named. `pub` and `pub(pkg)` make a field visible ([visibility](12-modules.md#visibility)).

- Error: E1202
- Except: R0513

### R0505 A struct literal gives every field once

`T { field: value, … }` gives a value to every field that has no default, and to none twice.

- Error: E0210
- Except: R0507

### R0506 A variable can stand for the field with its name

`T { name }` means `T { name: name }`.

### R0507 A literal can take the other fields from a value

`T { field: value, ..base }` takes the fields that it doesn't name from `base`. They are moved or copied as in every other use that needs ownership.

- Error: E0302

### R0508 A struct with a private field is made in its module

Outside the module, a literal can't be written, also not when the private field has a default.

- Error: E1202
- Why: the module can then promise something about every value of the type.

### R0509 A tuple struct has positional fields

`struct Pair(Int, Str);` has the fields `.0` and `.1`. A value is written `Pair(1, "a")`, and a pattern `Pair(n, _)`.

### R0510 A positional field has no visibility of its own

It is private to the module.

- Error: E0002
- Except: R0513

### R0511 A struct can have no fields

`struct Marker;` declares one. Its name is also its only value.

### R0512 A struct is a type of its own

A struct with one field isn't the type of that field. No conversion between them is implicit.

- Error: E0201
- Except: R2108
- Why: a `UserId` can't be passed where another number is expected.

### R0513 `@open` makes all fields as visible as the struct

It holds for named and positional fields.

### R0514 Where `@open` stands

The struct is `pub` or `pub(pkg)`, no field has a visibility of its own, and it declares no `invariant`.

- Error: E1203

### R0515 Only fields that exist can be named

This holds in a literal, in a pattern and after `.`.

- Error: E0204

## Enums

### R0516 An enum has variants

A variant has no data, named fields `V(name: T)`, or positional fields `V(T)`.

An enum without variants is a type that has no values.

### R0517 How a variant is written

It is written `Type.Variant`, or `.Variant` where the expected type is known.

- Error: E0218, where no type is expected
- See: R0227

### R0518 Only variants that exist can be named

- Error: E0204

### R0519 Variants have different names

So do the fields of one variant.

- Error: E1210

### R0520 `@repr(Int)` stores each variant as a number

It stands on an enum whose variants have no data.

- Error: E1301

### R0521 The number of a variant

A variant can give its number: `Low = 1` or `Below = -1`. It is written out, so no other expression stands there. Otherwise it is the number of the variant before it plus one, and 0 for the first one. It fits into an `Int`.

- Error: E0002, E0202

### R0522 Variants have different numbers

- Error: E1210

### R0523 Only `@repr(Int)` allows numbers

- Error: E1301

### R0524 A number can become a variant again

An enum with `@repr(Int)` has the functions `fn from_int(n: Int) -> Option<Self>`, which gives `none` for a number that no variant has, and `fn to_int(self) -> Int`.

### R0525 A type can't contain itself

A recursive struct or enum reaches itself only through a type that stores its value elsewhere, such as `SinglePtr<T>`, `List<T>` or `Map<K, V>`.

- Error: E0216
- Why: its size would have no end.

## Type aliases

### R0526 An alias is another name for a type

After `type Name = Type;`, both are the same type.

### R0527 An alias can't refer to itself

Neither directly nor through other aliases.

- Error: E0216

## Methods

### R0528 Methods stand in `impl` blocks

A type can have several blocks `impl T { … }`.

### R0529 The blocks of a type are in its module

- Error: E0607

### R0530 `self` is the first parameter of a method

It is written `self`, `mut self` or `own self`. It stands nowhere else, and only in an `impl` block or a trait.

- Error: E0124
- See: R0344

### R0531 A function without `self` is called on the type

It is called as `T.name(…)`, and not on a value.

- Error: E0204

### R0532 A method needs a value

`T.name(…)` can't call a method with `self`.

- Error: E0204
- Except: R0533

### R0533 The name of a struct without fields calls both

It is a type and a value, so `Marker.name()` can call a function without `self` and a method.

### R0534 An `impl` block can declare constants

`val NAME: T = expr;` always has its type. It is read as `T.NAME`.

- Error: E0002
- See: R0127

### R0535 `Self` is the type of the block

It can stand wherever the name of the type can: `Self { … }`, `Self.NAME`, and `Self` alone as the value of a struct without fields.

- Error: E0124, for `Self` as a value of another type

### R0536 What the blocks of a type declare has different names

This holds for methods, functions and constants together, also in different blocks.

- Error: E1210
- Except: R0537

### R0537 Blocks for other type arguments are separate

`impl Id<Int>` and `impl Id<Str>` can declare the same name, because they are for different types.

### R0538 A variant's name isn't used again

A function without `self` or a constant can't have the name of a variant of the type.

- Error: E1210

### R0539 A method can have the name of a field or a variant

`p.size` is the field, and `p.size()` calls the method.

## Layout

### R0540 The compiler chooses the layout

It chooses the order of the fields, the space between them, and how an enum is stored. A program can't observe it.

- Except: R0541

### R0541 `@repr(C)` and `@repr(packed)` fix the layout of a struct

They are for bytes that something else reads or writes: a file format, a device, the operating system.

### R0542 The types with a fixed layout

These are the integer and float types, `Bool`, `Char`, `sys.Ptr` and `sys.PtrMut`, arrays of such types, and structs with `@repr(C)` or `@repr(packed)`. Their layout is the same on every target.

### R0543 `@repr(C)` lays out the fields like C

They keep the order of the declaration. Each one starts at the next multiple of its alignment, and the size of the struct is rounded up to a multiple of its own:

| Type | Size | Alignment |
|---|---|---|
| a number, `Bool`, `Char`, an address | 1, 2, 4, 8 or 16 bytes; `Bool` has 1, `Char` 4, an address 8 | its size |
| `[T; N]` | `N` times the size of `T` | that of `T`, also when `N` is 0 |
| a struct with `@repr(C)` | as above; 0 without fields | the largest one of its fields; 1 without fields |
| a struct with `@repr(packed)` | the sum of its fields | 1 |

### R0544 `@repr(packed)` leaves no space between fields

They keep the order of the declaration, and can start at any byte.

### R0545 A packed field is used like every other

It can be read, changed and lent.

### R0546 The fields of a fixed layout have fixed layouts

This holds for every field of a struct with one of these attributes.

- Error: E1301

### R0547 A struct with a fixed layout has no type parameters

It can have lengths, such as `comptime N: Int`.

- Error: E1301

### R0548 An enum has no fixed layout

- Error: E1301
- Why: bytes from elsewhere may be no variant of it. An integer with `from_int` checks that.

### R0549 The size of a struct can't depend on itself

As in `struct A { x: [Byte; sys.size_of<A>()] }`.

- Error: E0216

### R0550 The space between fields has no defined value

A struct that leaves the program declares it as fields, such as `unused: [Byte; 3]`, and sets them to 0.

- Why: otherwise, it may give away what was in memory before.

### R0551 Bytes can be viewed as values of a type

This needs a type with a fixed layout for which all bytes are right, so one without `Bool`, `Char` and addresses.

- Planned: with `std/gpu` (`Buffer.view<U>`).
