# Literals, numbers and operators

How numbers are written, converted and computed, and how operators combine. This page explains the rules and shows one example for each idea. The exact rules are in [literals, numbers and operators](../rules/21-numbers-and-operators.md) (`R21xx`). To learn the subject from the beginning, read [chapter 2](https://github.com/tsootr/book/blob/main/02-basics.md#arithmetic-and-overflow) of the book.

## Literals

A literal has no fixed type. It takes the one that is expected, and otherwise `Int` or `Float` (R2101, R2102). It has to fit (R2105), and a whole number never becomes a float (R2103).

This also works for types that are made from a literal, such as `Path` (R2108). Only the literal converts by itself. A variable needs `Path.from(name)` (R2113).

```tsootr
import std/fs.{Path};
val small: UInt8 = 200;
val path: Path = "notes.txt";
println("{small} {path}");
// Output: 200 notes.txt
```

## Conversions

Numbers are never converted silently (R2115). There are three ways to ask for it:

| Written | When the value doesn't fit | Rules |
|---|---|---|
| `Int8(n)` | panics | R2116 |
| `Int8.try_from(n)` | is `none` | R2117 |
| `n.truncate<Int8>()` | gives a number anyway | R2119, R2120 |

```tsootr
val n = 300;
println("{Int16(n)} {UInt8.try_from(n)} {n.truncate<UInt8>()}");
// Output: 300 none 44
```

## Arithmetic

An overflow panics, in every build (R2123). `+%`, `-%` and `*%` wrap around, for hashes and counters that need it (R2124). A division of integers by zero panics (R2125). `/` rounds toward zero, and `%` has the sign of the left number (R2126, R2127).

`Float` follows IEEE 754 (R2130). A comparison with `NaN` is false (R2131), but in generic code `NaN` has a place after all numbers, so that sorting works (R2132).

## Precedence

The table is in R2136. In short, from tight to loose: signs before an operand, arithmetic, shifts, `&` `^` `|`, ranges, comparisons, `&&`, `||`, `??`, `catch`. A comparison doesn't chain (R2137).

```tsootr
val (flags, mask, n) = (6, 2, 2);
println("{flags & mask != 0} {1 << n + 1} {n in 1..=3}");
// Output: true 8 true
```

This is the order of Rust. In C, `flags & mask != 0` compares first.

## Logic and bits

`!`, `&&` and `||` work only on `Bool` (R2144), and `~`, `&`, `|`, `^`, `<<` and `>>` only on integers (R2147). So `&` written for `&&` is always an error.

| Operator | Result |
|---|---|
| `~a` | every bit of `a` changed |
| `a & b` | the bits set in both |
| `a \| b` | the bits set in one or both |
| `a ^ b` | the bits set in exactly one |
| `a << n`, `a >> n` | the bits of `a` moved up or down by `n` |

A shift takes an `Int` on its right (R2149) and panics when it moves by more bits than there are (R2150). Bits that fall out are lost, which isn't an overflow (R2151).

```tsootr
val (read, write) = (1 << 0, 1 << 1);
val flags = read | write;
println("{flags & write != 0} {flags & ~write} {0x5432 >> 12}");
// Output: true 1 5
```

## Symbols with two meanings

The place of a symbol decides, and never a type or a space (R2138).

| Symbol | Between two operands | Elsewhere | Rules |
|---|---|---|---|
| `&` | bitwise AND | before an operand: the call or pattern may change it | R2139, R0343 |
| `\|` | bitwise OR | in a pattern: alternatives | R2140, R2141 |
| `>>` | a shift | in type arguments: closes two lists | R2142 |
| `~` | | before an operand: bitwise NOT; in an import: this package | R2143 |

These symbols are no operators:

| Symbol | Use |
|---|---|
| `->` | return type |
| `=>` | arm of `match`, `select` or `catch`; body of a function or a closure |
| `@` | attribute; name for a whole pattern (`p @ Point { .. }`) |
| `..` | range; the rest in a pattern and in a struct literal |
| `< >` | type parameters and type arguments |
| `[ ]` | list, map, index, capture list, array type `[T; N]` |
| `{ }` | block, struct literal, value in a string |
| `_` | matches or discards anything |

## Assignment

An assignment is a statement without a value (R2154), so `if x = 5` can't happen by mistake. `x += 1` is `x = x + 1`, with the place looked up once (R2155). There is no `++` (R2156).

## Operators for your own types

A type gets an operator by implementing its trait (R2157). `!=` comes with `==`, and the four comparisons with `Ord` (R2158, R2159). The logical and bitwise operators keep their one meaning (R2160).

```tsootr
@derive(Eq, Debug) struct Money { cents: Int }
impl Add for Money { fn add(self, other: Money) -> Money => Money { cents: self.cents + other.cents }; }
val sum = Money { cents: 150 } + Money { cents: 50 };
println("{sum:?} {sum != Money { cents: 0 }}");
// Output: Money { cents: 200 } true
```
