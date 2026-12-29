# Literals, numbers and operators

What a literal is, how numbers are converted and computed, and what each operator does. The [reference](../reference/operators.md) explains these rules with examples and tables. The number types and their sizes are in [built-in types](22-built-in-types.md).

## Literals

### R2101 A whole number takes its type from the context

An integer literal takes any integer type that the context expects. It is an `Int` when the context expects none.

### R2102 A number with a fraction takes its type from the context

A float literal takes any float type that the context expects. It is a `Float` when the context expects none.

### R2103 A whole number never becomes a float

Where a `Float` is expected, `3` is an error and `3.0` is right.

- Error: E0201

### R2104 Literals of `Decimal` and `BigInt`

A literal takes these types from the context, too.

- Planned: they come with [std/math](../std/math.md). The core of the language has none.

### R2105 A literal fits its type

A literal that is too large or too small for its type is an error.

- Error: E0219

### R2106 A minus sign belongs to the literal after it

So `-128` is an `Int8`.

### R2107 The argument of a conversion has no context

In `UInt(18446744073709551615)`, the literal is an `Int`, and too large for it. `val n: UInt = 18446744073709551615;` is right.

- Error: E0219

### R2108 A literal becomes a type that is made from it

Where a type `T` is expected that implements `From` for the type of the literal, the literal becomes a `T`: `val p: Path = "a.txt";` means `Path.from("a.txt")`. This holds for literals of numbers (also after `-`), strings (also with interpolation), byte strings, characters, bytes, `Bool`, `Duration`, lists and maps.

### R2109 A literal becomes the type inside an `Option`

Where an `Option<T>` is expected, a literal can become a `T` by R2108.

### R2110 The items of a list or a map convert by the same rule

They take the types that the `From` of the expected type needs: `["id": 7]` can be a `Json` when `Json` implements `From<Map<Str, Json>>` and `From<Int>`.

### R2111 `From<Int>` and `From<Float>` come first

A number uses `From<Int>` or `From<Float>` when the type has it, and otherwise its only `From` of another integer or float type.

### R2112 A literal needs one way to convert

When several types remain possible, for a number, a list or a map, it is an error.

- Error: E0601

### R2113 Only a literal converts by itself

A variable or a call of type `Str` needs `Path.from(name)`.

- Error: E0201

### R2114 A literal in a pattern never converts

- Error: E0201

## Conversions

### R2115 No number is converted implicitly

- Error: E0201

### R2116 `T(x)` converts a number or panics

`T(x)` gives the number `x` as a `T`. It panics when the value doesn't fit.

### R2117 `T.try_from(x)` converts a number or gives `none`

It gives an `Option<T>`, which is `none` when the value doesn't fit.

### R2118 `T(x)` and `T.try_from(x)` drop the fraction of a float

### R2119 `truncate` keeps the lowest bits of an integer

`x.truncate<T>()` always gives a number. From an integer to a smaller integer type, the lowest bits stay: `300.truncate<UInt8>()` is `44`.

### R2120 `truncate` gives the nearest number for a float

From a float to an integer type, a value outside the type gives the smallest or the largest one, and `NaN` gives `0`.

### R2121 Every number fits a float type

It is rounded. So a conversion to a float type never panics and never gives `none`.

### R2122 Only number types convert this way

`T(x)`, `T.try_from(x)` and `x.truncate<T>()` convert between number types, and no others.

- Error: E0604

## Arithmetic

### R2123 Integer overflow panics

This holds in every build mode.

- Except: R2124
- Why: a wrong number that goes on unnoticed is worse than a program that stops, and a test build that differs from the release build hides mistakes.

### R2124 `+%`, `-%` and `*%` wrap around

### R2125 Division of an integer by zero panics

This holds for `/` and for `%`.

### R2126 `/` on integers rounds toward zero

### R2127 The sign of `%` follows the dividend

`-7 % 2` is `-1`, and `7 % -2` is `1`.

### R2128 `Int` and `Duration` aren't added

They don't combine with `+` or `-`.

- Error: E0201
- Why: a number doesn't say its unit.

### R2129 An integer times a `Duration` scales it

### R2161 What can be computed with a `Duration`

| Expression | Type |
|---|---|
| `d + d`, `d - d`, `-d`, `d % d` | `Duration` |
| `d / d` | `Float` |
| `d * n`, `d / n`, where `n` is an integer or a float | `Duration` |

On the left of `*`, only an integer can stand before a `Duration` (R2129).

- Error: E0201

### R2130 `Float` follows IEEE 754

So `NaN` isn't equal to itself, and a division by zero gives an infinity or `NaN`.

### R2131 A comparison with `NaN` is false

`<`, `<=`, `>` and `>=` are false when one side is `NaN`.

- Except: R2132

### R2132 In generic code, `NaN` comes after every number

Where an operator uses `Ord`, `NaN` comes after every number and equals itself.

- Why: sorting needs an order in which every value has a place.

### R2133 `total_cmp` orders every float

`a.total_cmp(b)` also tells `-0.0` from `0.0`.

### R2134 A float can't be a key

`Float` and `Float32` don't implement `Hash`, so they can't be the key of a map.

- Error: E0604

### R2135 `Decimal` has no `/`

It has `+`, `-` and `*`. A division states its scale and rounding: `a.div(b, scale: 2)`.

- Planned: with [std/math](../std/math.md#decimal).

## Precedence

### R2136 The precedence of the operators

From the operators that bind most tightly to those that bind least:

| Level | Operators | Associativity |
|---|---|---|
| 1 | `.` `?.` `()` `[]` | left |
| 2 | `-` `!` `~` `&` before an operand | right |
| 3 | `*` `/` `%` `*%` | left |
| 4 | `+` `-` `+%` `-%` | left |
| 5 | `<<` `>>` | left |
| 6 | `&` | left |
| 7 | `^` | left |
| 8 | `\|` | left |
| 9 | `..` `..=` | none |
| 10 | `==` `!=` `<` `<=` `>` `>=` `is` `in` | none |
| 11 | `&&` | left |
| 12 | `\|\|` | left |
| 13 | `??` | right |
| 14 | `catch` | left |
| 15 | `try` `fail` `return` `spawn` before an expression | right |

So `flags & MASK != 0` means `(flags & MASK) != 0`, `1 << n + 1` means `1 << (n + 1)`, and `!a == b` means `(!a) == b`.

- Why: in C, `flags & MASK != 0` compares first, which is a well-known source of mistakes.

### R2137 Operators without associativity don't chain

`a < b < c`, `a == b == c` and `a == b is c` are errors. Write `lo <= x && x <= hi`, or `x in lo..=hi`.

- Error: E0002

### R2138 The place of a symbol decides its meaning

Where a symbol has two meanings, types and spaces play no part in the choice.

### R2139 `&` between two operands is bitwise AND

Before an operand, it is the mark of R0343.

### R2140 `|` in a pattern separates alternatives

After `is`, `|` belongs to the pattern: `x is 1 | 2` tests for both values.

### R2141 `||` ends a pattern

`x is 1 | 2 || done` means `(x is 1 | 2) || done`.

### R2142 `>>` in type arguments closes two lists

`List<List<Int>>` needs no space. Everywhere else, `>>` is a shift.

### R2143 `~` in an import names the current package

At the start of the path of an import, `~` stands for the current package: `import ~/users;`. In an expression, it is bitwise NOT.

## Logical operators

### R2144 `!`, `&&` and `||` work on `Bool`

The operands and the result have the type `Bool`. No other type is accepted in its place.

- Error: E0201
- See: R0206

### R2145 There is no `&&=` and no `||=`

- Error: E0002

### R2146 `and`, `or` and `not` aren't operators

Written as one, they are an error that gives the symbol to use. They are ordinary names elsewhere, as in `opt.or(other)`.

- Error: E0001

## Bitwise operators

### R2147 The bitwise operators work on integers

`~`, `&`, `|`, `^`, `<<` and `>>` accept no other type, and so no `Bool`.

- Error: E0201
- Why: `&` written for `&&` is then always an error, and never a different program.

### R2148 `&`, `|` and `^` need two operands of one type

This is also the type of the result.

- Error: E0201

### R2149 A shift is by an `Int`

The right operand of `<<` and `>>` is an `Int`, whatever the type of the left one is. The result has the type of the left one.

- Error: E0201

### R2150 A shift by too many bits panics

So does a shift by a negative number. Too many are at least as many bits as the type has.

- Why: processors disagree about the result, so it is treated as a mistake, like an overflow.

### R2151 The bits that a shift moves out are lost

This isn't an overflow: for a `UInt8`, `0b1100_0001 << 1` is `0b1000_0010`.

### R2152 What a shift fills in

`<<` fills with zeros. `>>` fills with zeros for an unsigned type, and with copies of the sign bit for a signed one: `-8 >> 1` is `-4`.

### R2153 Other operations on bits are methods

`rotate_left`, `count_ones` and the others are in [std/math](../std/math.md#bits-and-bytes).

## Assignment

### R2154 An assignment has no value

It is a statement, so `if x = 5 { … }` is an error.

- Error: E0002

### R2155 `x op= e` means `x = x op e`

The place `x` is evaluated only once. The operators are `+=` `-=` `*=` `/=` `%=` `+%=` `-%=` `*%=` `&=` `|=` `^=` `<<=` `>>=`.

- See: R0208

### R2156 There is no `++` and no `--`

- Error: E0002

## Operators for other types

### R2157 A type gets an operator by implementing its trait

This holds for `+ - * / %`, `-` before an operand, `==`, the comparisons, `[]` and `in`. The traits are listed in [built-in types](22-built-in-types.md#core-traits).

- Error: E0604

### R2158 `!=` comes with `Eq`

It is the opposite of `==`, and can't be implemented by itself.

- Error: E0605

### R2159 The comparisons come with `Ord`

`<`, `<=`, `>` and `>=` use the `cmp` of the type.

### R2160 No other operator can be implemented

The logical and the bitwise operators work only on the types of R2144 and R2147.

- Error: E0201
