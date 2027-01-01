# Numbers and math: `std/math`

Everything for computing with numbers: the methods of the built-in integer and float types, mathematical constants, exact decimal numbers for money (`Decimal`), integers of any size (`BigInt`), rounding modes, and statistics.

The methods of `Int`, `Float` and the other number types are part of the prelude and need no import. The rest comes from the module:

```tsootr
import std/math.{Decimal, BigInt, Rounding};
import std/math/stats;
```

```tsootr
val price: Decimal = 19.99;                    // exact: no binary rounding
val qty = 3;
val net = price * Decimal.from(qty);           // 59.97
val vat = (net * 0.20).round(2, .HalfUp);      // 11.99 (11.994 rounded)
println("total {net + vat}");
// Output: total 71.96
```

Guide: [02 — Arithmetic and overflow](https://github.com/tsootr/book/blob/main/02-basics.md#arithmetic-and-overflow).

## Integers

The integer types are `Int` (64-bit, the default), `Int8` … `Int128`, `UInt` and `UInt8` (`Byte`) … `UInt128` ([built-in types](../reference/L0103.md)). Every method below exists on each of them; `T` stands for the type itself.

**Constants:** `T.MIN`, `T.MAX`, `T.BITS` (`Int32.MAX` is 2147483647, `UInt8.BITS` is 8).

### Conversions

These two exist on every number type, integer or float. `S` stands for any other number type.

| Signature | Description |
|---|---|
| `fn T.try_from(x: S) -> Option<T>` | `T(x)`, or `none` where that panics |
| `fn truncate<S>(self) -> S` | never panics: an integer keeps its lowest bits; a float outside the type gives the smallest or the largest value, and `NAN` gives `0` |

```tsootr
val total = 300;
println("{UInt8.try_from(total)} {Int16.try_from(total)} {total.truncate<UInt8>()} {(-2.9).truncate<Int>()} {(1e30).truncate<Int32>()}");
// Output: none some(300) 44 -2 2147483647
```

### Arithmetic

Ordinary `+ - *` panic when the result doesn't fit the type ([02](https://github.com/tsootr/book/blob/main/02-basics.md#arithmetic-and-overflow)). These methods choose another behaviour on purpose:

| Signature | Description |
|---|---|
| `fn checked_add(self, b: T) -> Option<T>` | `none` on overflow; also `checked_sub`, `checked_mul`, `checked_div` (`none` when dividing by zero), `checked_pow` |
| `fn saturating_add(self, b: T) -> T` | stops at `T.MAX` or `T.MIN`; also `saturating_sub`, `saturating_mul` |
| `fn wrapping_add(self, b: T) -> T` | wraps around, like `+%`; also `wrapping_sub` (`-%`), `wrapping_mul` (`*%`), `wrapping_neg`, and `wrapping_shl`, which is `<<` but gives 0 instead of a panic when it moves by more bits than there are |
| `fn mul_wide(self, b: T) -> (T, T)` | the full product, twice as wide, as `(high, low)` halves; never overflows. Only on `UInt8` to `UInt64`: for signed numbers, `Int128(a) * Int128(b)` gives the product |
| `fn abs(self) -> T` | panics on `T.MIN`; `unsigned_abs()` returns the unsigned type and never panics. Only on signed types |
| `fn signum(self) -> T` | `-1`, `0` or `1` |
| `fn pow(self, exp: Int) -> T` | panics on overflow |
| `fn min(self, b: T) -> T`, `fn max(self, b: T) -> T`, `fn clamp(self, lo: T, hi: T) -> T` | the smaller; the larger; `self` limited to `lo..=hi` (panics if `lo > hi`) |

```tsootr
val stock: UInt8 = 250;
println(stock.checked_add(10));
println(stock.saturating_add(10));
println(stock.wrapping_add(10));
println(UInt32.MAX.mul_wide(4));
println((-7).rem_euclid(3));
println(10.div_ceil(3));
// Output:
// none
// 255
// 4
// (3, 4294967292)
// 2
// 4
```

### Division

`/` truncates toward zero and `%` takes the sign of the left operand: `-7 / 2` is `-3` and `-7 % 2` is `-1`. For computations where the result must never be negative (a position in a circular buffer, a day of the week), use the *Euclidean* forms:

| Signature | Description |
|---|---|
| `fn div_euclid(self, b: T) -> T` | `(-7).div_euclid(2)` is `-4` |
| `fn rem_euclid(self, b: T) -> T` | always between `0` and `b - 1` for a positive `b`: `(-7).rem_euclid(2)` is `1` |
| `fn div_ceil(self, b: T) -> T` | rounds up: 10 with `div_ceil(3)` is `4` (pages needed for 10 items, 3 per page) |

### Roots, logarithms and number theory

| Signature | Description |
|---|---|
| `fn isqrt(self) -> T` | the largest `r` with `r * r <= self`; panics on a negative value |
| `fn ilog2(self) -> Int`, `fn ilog10(self) -> Int` | the integer part of the logarithm: `1000.ilog10()` is `3`; panics on `0` or less |
| `fn gcd(self, b: T) -> T`, `fn lcm(self, b: T) -> T` | greatest common divisor, least common multiple |
| `fn is_power_of_two(self) -> Bool`, `fn next_power_of_two(self) -> T` | whether `self` is 1, 2, 4, 8…; the smallest power of two `>= self` (panics if it doesn't fit) |

### Bits and bytes

A number is stored as a row of bits (binary digits). The operators `&`, `|`, `^`, `~`, `<<` and `>>` work on that row directly ([operators](../reference/L0099.md)), and so do these methods. They are used by hashes, checksums, compression and binary formats ([18](https://github.com/tsootr/book/blob/main/18-writing-libraries.md)).

| Signature | Description |
|---|---|
| `fn rotate_left(self, n: Int) -> T`, `fn rotate_right(self, n: Int) -> T` | like a shift, but the bits that fall off one end come back at the other |
| `fn count_ones(self) -> Int`, `fn count_zeros(self) -> Int` | the number of one bits; of zero bits |
| `fn leading_zeros(self) -> Int`, `fn trailing_zeros(self) -> Int` | zero bits before the first one bit, from the top or from the bottom |
| `fn swap_bytes(self) -> T`, `fn reverse_bits(self) -> T` | the bytes in reverse order; the bits in reverse order |
| `fn to_le_bytes(self) -> [Byte; N]`, `fn to_be_bytes(self) -> [Byte; N]` | the bytes in little-endian order (lowest byte first) or big-endian order (highest byte first); `N` is `T.BITS / 8` |
| `T.from_le_bytes(b: [Byte; N]) -> T`, `T.from_be_bytes(b: [Byte; N]) -> T` | the reverse of `to_le_bytes` and `to_be_bytes` |

```tsootr
val flags: UInt8 = 0b1011_0000;
println(flags.count_ones());
println(flags.leading_zeros());
println(flags.trailing_zeros());
println(flags.rotate_left(2));
println(UInt16(0x1234).to_be_bytes());
// Output:
// 3
// 0
// 4
// 194
// [18, 52]
```

To read numbers at a position in a `Bytes` value, use `b.u32_le(at)` and its siblings ([str](str.md#bytes-and-bytesbuilder)).

## Floats

`Float` (64 bits) and `Float32` follow the IEEE 754 standard, which nearly all processors implement: a float stores about 16 significant decimal digits (7 for `Float32`) and an exponent, so it covers both tiny and huge values, but most decimal fractions are stored as the nearest binary value, not exactly.

**Constants:** `Float.INFINITY`, `Float.NEG_INFINITY`, `Float.NAN` ("not a number", the result of `0.0 / 0.0` or `(-1.0).sqrt()`), `Float.EPSILON` (the gap between `1.0` and the next float), `Float.MAX`, `Float.MIN_POSITIVE`. Float division by zero gives an infinity or `NAN`; it doesn't panic.

### Float is approximate

```tsootr
println(0.1 + 0.2 == 0.3);
println("{0.1 + 0.2}");
// Output:
// false
// 0.30000000000000004
```

Neither `0.1` nor `0.2` has an exact binary form, and the small errors add up. That is fine for measurements, physics, graphics and statistics, where values are approximate anyway. It is **wrong for money**: use [`Decimal`](#decimal) for prices, taxes and balances. To compare floats, use `approx_eq` (below) or `expect_approx` in tests.

### Rounding

| Signature | Description |
|---|---|
| `fn floor(self) -> Float`, `fn ceil(self) -> Float` | down, up |
| `fn round(self) -> Float` | to the nearest integer; halves go away from zero (`2.5` → `3.0`, `-2.5` → `-3.0`) |
| `fn round_even(self) -> Float` | halves go to the even neighbour (`2.5` → `2.0`, `3.5` → `4.0`) |
| `fn round_with(self, mode: Rounding) -> Float` | any [rounding mode](#rounding-modes) |
| `fn trunc(self) -> Float`, `fn fract(self) -> Float` | the integer part and the fractional part: `(-2.7).trunc()` is `-2.0` |
| `fn to_int(self) -> Option<Int>` | the integer part; `none` for `NAN`, infinities and values beyond `Int`; `x.truncate<Int>()` saturates instead |

### Functions

| Signature | Description |
|---|---|
| `fn sqrt(self) -> Float`, `fn cbrt(self) -> Float` | square and cube root |
| `fn pow(self, e: Float) -> Float`, `fn powi(self, e: Int) -> Float` | `powi` is faster for an integer exponent |
| `fn exp(self) -> Float`, `fn ln(self) -> Float` | e to the power `self`; natural logarithm |
| `fn log2(self) -> Float`, `fn log10(self) -> Float`, `fn log(self, base: Float) -> Float` | logarithms in base 2, 10 and `base`; `NAN` for negative values, `NEG_INFINITY` for `0.0` |
| `fn hypot(self, b: Float) -> Float` | `(self² + b²).sqrt()` without overflow on large values |
| `fn sin(self) -> Float`, `cos`, `tan`, `asin`, `acos`, `atan` | angles in radians |
| `fn atan2(self, x: Float) -> Float` | the angle of the point `(x, self)`, in the right quadrant |
| `fn sinh(self) -> Float`, `cosh`, `tanh` | hyperbolic functions |
| `fn to_radians(self) -> Float`, `fn to_degrees(self) -> Float` | converts an angle between degrees and radians |
| `fn fma(self, a: Float, b: Float) -> Float` | `self * a + b` with a single rounding: more precise, and one instruction on most processors |
| `fn abs(self) -> Float`, `fn signum(self) -> Float`, `fn copysign(self, sign: Float) -> Float` | the value without its sign; `-1.0`, `1.0` or `NAN`; `self`'s size with `sign`'s sign |

The results of `exp`, `ln`, `log2`, `log10`, `pow`, `sin`, `cos` and `tan` are less than one unit in the last digit away from the exact ones, and the same on every computer. For `Float32`, they are calculated as `Float` and then rounded. This is also true for very large angles: `(1e22).sin()` is `-0.8522008497671888`. For an infinite angle, the result is `NAN`.

`pow` has a result for every pair of numbers: `x.pow(0.0)` and `(1.0).pow(y)` are `1.0`, even with `NAN`. A negative number to a power that isn't whole is `NAN`.

### Comparing and checking

| Signature | Description |
|---|---|
| `fn is_nan(self) -> Bool`, `fn is_finite(self) -> Bool`, `fn is_infinite(self) -> Bool` | whether the value is `NAN`; neither `NAN` nor an infinity; an infinity |
| `fn approx_eq(self, b: Float, rel: Float = 1e-9, abs: Float = 0.0) -> Bool` | true when the difference is at most `abs`, or at most `rel` times the larger of the two values |
| `fn min(self, b: Float) -> Float`, `fn max(self, b: Float) -> Float` | if one value is `NAN`, returns the other |
| `fn clamp(self, lo: Float, hi: Float) -> Float` | `NAN` stays `NAN`; panics unless `lo <= hi` |
| `fn total_cmp(self, b: Float) -> Ordering` | an order of all values, for sorting: `-0.0` comes before `0.0`, and `NAN` after every number and equal to itself: `xs.sort_by(fn(a, b) => a.total_cmp(b))` |
| `fn to_bits(self) -> UInt64`, `Float.from_bits(b: UInt64) -> Float` | the raw IEEE 754 bits, for binary formats. The bits of `NAN` are always the same |

`NAN` is not equal to anything, itself included, so `x == x` is false when `x` is `NAN` ([operators](../reference/L0097.md)).

## Constants

| Name | Value |
|---|---|
| `math.PI` | π, 3.141592653589793 |
| `math.TAU` | 2π, a full turn in radians |
| `math.E` | e, 2.718281828459045 |
| `math.SQRT_2` | √2 |
| `math.LN_2`, `math.LN_10` | natural logarithms of 2 and 10 |

## Rounding modes

Rounding throws away digits, and a rule must say which way to go. Laws, tax authorities and accounting standards each prescribe one, so `Decimal` and `Float.round_with` take the rule as a value:

```tsootr fragment
// declared in std/math
variant Rounding { HalfEven, HalfUp, HalfDown, Up, Down, Ceiling, Floor }
```

| Mode | Rule | 2.5 | 3.5 | -2.5 | 2.45 → 1 digit | 2.41 → 1 digit |
|---|---|---|---|---|---|---|
| `HalfEven` | nearest; a tie goes to the even digit ("banker's rounding") | 2 | 4 | -2 | 2.4 | 2.4 |
| `HalfUp` | nearest; a tie goes away from zero (the rule taught at school) | 3 | 4 | -3 | 2.5 | 2.4 |
| `HalfDown` | nearest; a tie goes toward zero | 2 | 3 | -2 | 2.4 | 2.4 |
| `Up` | away from zero | 3 | 4 | -3 | 2.5 | 2.5 |
| `Down` | toward zero (cut off the digits) | 2 | 3 | -2 | 2.4 | 2.4 |
| `Ceiling` | toward plus infinity | 3 | 4 | -2 | 2.5 | 2.5 |
| `Floor` | toward minus infinity | 2 | 3 | -3 | 2.4 | 2.4 |

```tsootr
println(2.5.round_with(.HalfEven));
println(2.5.round_with(.HalfUp));
println((-2.5).round_with(.Floor));
val d: Decimal = 2.45;
println(d.round(1, .HalfEven));
println(d.round(1, .Up));
// Output:
// 2.0
// 3.0
// -3.0
// 2.4
// 2.5
```

`HalfEven` is the default where a mode can be left out: over many roundings, ties go up as often as down, so totals don't drift.

## `Decimal`

A `Decimal` is an exact base-10 number: `19.99` is stored as the digits `1999` with a *scale* of 2 (two digits after the point). Sums and products of decimals are exact, so `0.1 + 0.2 == 0.3` holds. It has no size limit: very large or very precise values simply use more memory. Use it for money, quantities with a fixed number of decimals, and SQL `numeric` columns ([sql](sql.md#mapping-rows-deriverow)).

### Creating

| Signature | Description |
|---|---|
| a float or integer literal where a `Decimal` is expected | `val price: Decimal = 19.99;` is exact: the literal's digits are used, never a float. `19.90` has the scale 2, `1e-3` the scale 3 and `1e3` the scale 0. A pattern can't be such a literal; compare with `==` instead |
| `Decimal.parse(s: Str, max_digits: Int = 1000) -> Decimal fails ParseDecimalError` | `"12.50"`, `"-3"`, `"1e-3"`; no spaces and no thousands separators. More than `max_digits` digits is an error, so hostile input can't make a number with millions of digits. The zeros that an exponent adds count too: `"1e5000"` is an error. `"12.50".parse<Decimal>()` is the same with the usual limit |
| `Decimal.from(i: Int) -> Decimal` | from any integer type; scale 0 |
| `Decimal.from_float(f: Float) -> Option<Decimal>` | the exact value of the float, which is rarely what you want: `Decimal.from_float(0.1)` is `0.1000000000000000055511151231257827…`; round it afterwards. `none` for `NAN` and infinities |
| `Decimal.ZERO`, `Decimal.ONE` | 0 and 1, scale 0 |

There is no implicit conversion between `Float` and `Decimal` in either direction.

### Arithmetic

`+`, `-`, `*`, unary `-`, `==` and the comparisons work between two `Decimal` values. `Decimal` also implements `Hash`, `Show`, `Debug`, `Copy` and `Data`. It is not `Plain`, because a large value lives on the heap, so a duplicate is made with `.copy()`, which is cheap. An integer variable must be converted first: `price * Decimal.from(qty)`. `Default` is 0, so `sum()` works on a list of decimals. Equal values have the same hash, also with different scales.

The scale of a result follows fixed rules, so it never depends on the values:

| Operation | Scale of the result | Example |
|---|---|---|
| `a + b`, `a - b` | the larger of the two scales | `1.5 + 2.25` is `3.75` |
| `a * b` | the sum of the two scales | `19.99 * 0.20` is `3.9980` |
| `a.pow(n)` | `n` times the scale; `n` is 0 or more | `1.035` with `pow(3)` is `1.108717875` |
| `a == b`, `a < b` | compares values, ignoring scale | `2.5 == 2.50` is true |

**There is no `/` operator.** One divided by three has no exact decimal result, so a division must say how many digits to keep and how to round. Writing `a / b` on decimals is a compile error that suggests `div`:

| Signature | Description |
|---|---|
| `fn div(self, b: Decimal, scale: Int, rounding: Rounding = .HalfEven) -> Decimal` | 10.00 divided by 3 with `scale: 2` is `3.33`; panics when `b` is zero, like integer division |
| `fn checked_div(self, b: Decimal, scale: Int, rounding: Rounding = .HalfEven) -> Option<Decimal>` | `none` when `b` is zero |
| `fn div_rem(self, b: Decimal) -> (Decimal, Decimal)` | the integer quotient and the exact remainder: for 10.00 and 3 it is `(3, 1.00)` |

### Rounding and scale

| Signature | Description |
|---|---|
| `fn round(self, scale: Int, mode: Rounding = .HalfEven) -> Decimal` | 2.345 rounded with `round(2, .HalfUp)` is `2.35`; the result has exactly `scale` digits after the point (2.5 with `round(2)` is `2.50`). A negative `scale` panics, here and in `div` |
| `fn trunc(self) -> Decimal` | drops the fraction: `-2.7` → `-2` |
| `fn scale(self) -> Int` | `2` for `12.50` |
| `fn normalize(self) -> Decimal` | removes trailing zeros: `12.50` → `12.5` |
| `fn abs(self) -> Decimal`, `fn signum(self) -> Int`, `fn is_zero(self) -> Bool` | the value without its sign; `-1`, `0` or `1`; whether the value is 0 at any scale |
| `fn to_int(self) -> Option<Int>` | `none` if there is a fraction other than 0 or the value doesn't fit `Int` |
| `fn to_float(self) -> Float` | the nearest float: lossy, for charts and statistics |

```tsootr
val total: Decimal = 10.00;
println(total.div(3, scale: 2));
println(total.div_rem(3));
println(total.scale());
println(total.normalize());
println(Decimal.from_float(0.1)?.round(3) ?? Decimal.ZERO);
// Output:
// 3.33
// (3, 1.00)
// 2
// 10
// 0.100
```

### Splitting an amount

Dividing 100.00 among three people with `div` gives 33.33 three times, and a cent disappears. `allocate` splits an amount into shares, at the amount's scale, that always add up exactly to the original:

| Signature | Description |
|---|---|
| `fn allocate(self, parts: Int) -> List<Decimal>` | equal shares; the leftover units of the last digit go to the first shares: 100.00 with `allocate(3)` gives `[33.34, 33.33, 33.33]`. A negative amount gives the same shares with a minus; panics unless `parts` is 1 or more |
| `fn allocate_by(self, weights: List<Int>) -> List<Decimal>` | shares in proportion to `weights`: 10.00 with `allocate_by([1, 1, 2])` gives `[2.50, 2.50, 5.00]`. Each share is rounded down first, and the leftover units go one by one to the first shares whose weight isn't 0; panics if the weights are empty, all zero or if one is negative |

```tsootr
val bill: Decimal = 100.00;
println(bill.allocate(3));
println(bill.allocate_by([1, 1, 2]));
// Output:
// [33.34, 33.33, 33.33]
// [25.00, 25.00, 50.00]
```

### Text

`Show` writes the plain digits with the scale kept: `"12.50"`, `"-0.003"`, never an exponent. A format specifier rounds for display only, with `HalfEven`: `"{d:.2}"`. `d.to_str()` gives the same text as `"{d}"`. Use `d.round(2, mode)` when the rounded value matters (an invoice total), and format it after.

In JSON, TOML and YAML, a `Decimal` is written as a number with its exact digits (`12.50`) and decoded from the number's text, never through a `Float`; a string such as `"12.50"` is accepted too ([json](json.md#the-data-derive)).

A type such as `Money` usually wraps a `Decimal` with a currency and implements `Add` and `Sub` ([09](https://github.com/tsootr/book/blob/main/09-traits-and-generics.md#operator-traits)).

## `BigInt`

An integer with no size limit, for exact computations on very large numbers: big identifiers, rational arithmetic, number theory, public-key cryptography written in Tsootr.

| Signature | Description |
|---|---|
| an integer literal where a `BigInt` is expected | any size: `val n: BigInt = 340282366920938463463374607431768211457;` |
| `BigInt.parse(s: Str, radix: Int = 10, max_digits: Int = 10_000) -> BigInt fails ParseBigIntError` | reads digits in `radix` (2 to 36), with an optional leading `-`; the digit limit protects against hostile input |
| `BigInt.from(i: Int) -> BigInt` | from any integer type |
| `BigInt.from_bytes_be(b: Bytes, signed: Bool = false) -> BigInt` | the number whose bytes are `b`, the highest first; with `signed: true` as two's complement, where the highest bit is the sign |
| `fn to_bytes_be(self, signed: Bool = false) -> Bytes` | the reverse, with as few bytes as possible and at least one; panics on a negative number without `signed: true` |
| `BigInt.ZERO`, `BigInt.ONE` | 0 and 1 |
| `fn to_str(self, radix: Int = 10) -> Str` | `Show` uses radix 10 |
| `fn to_int(self) -> Option<Int>`, `fn to_float(self) -> Float` | `none` if it doesn't fit; the nearest float, which is an infinity for a number beyond `Float.MAX` |
| `fn abs(self) -> BigInt`, `fn signum(self) -> Int`, `fn is_zero(self) -> Bool` | the value without its sign; `-1`, `0` or `1`; whether it is 0 |
| `fn div_rem(self, b: BigInt) -> (BigInt, BigInt)` | the results of `/` and `%` with a single division |
| `fn pow(self, e: Int) -> BigInt`, `fn isqrt(self) -> BigInt`, `fn gcd(self, b: BigInt) -> BigInt` | the same as on the fixed-size integers, without overflow |
| `fn mod_pow(self, e: BigInt, m: BigInt) -> BigInt` | `self` to the power `e`, modulo `m`, without building the huge power; the result is never negative. Panics unless `m` is positive and `e` at least 0 |
| `fn mod_inverse(self, m: BigInt) -> Option<BigInt>` | the `x` from 0 to `m - 1` with `self * x % m == 1`, if it exists |
| `fn bits(self) -> Int` | the number of bits needed to write the value without its sign; 0 for 0 |

`+ - * / %` follow the integer rules (`/` truncates toward zero, division by zero panics) and never overflow. `BigInt` implements `Eq`, `Ord`, `Hash`, `Show`, `Debug`, `Copy`, `Default`, `Parse` and `Data` (as a JSON number with all its digits). The bit operators aren't available. `"{n:e}"` and zeros in front (`"{n:030}"`) work as for other integers; for another base, there is `to_str(16)`.

Numbers that fit `Int` need no memory on the heap. Multiplying two numbers with `n` digits takes about n^1.6 steps for large ones, and dividing or writing them about n² steps: that is fast for thousands of digits and slow for millions.

```tsootr
val big: BigInt = 2;
println(big.pow(100));
println(BigInt.from(255).to_str(16));
println(BigInt.from(4).mod_pow(BigInt.from(13), BigInt.from(497)));
println(BigInt.from(3).mod_inverse(BigInt.from(11)));
// Output:
// 1267650600228229401496703205376
// ff
// 445
// some(4)
```

`BigInt` operations take more time on some values than on others, which can leak secrets through timing. Cryptographic code uses the constant-time operations of [crypto](crypto.md#constant-time-operations) instead.

## Statistics: `std/math/stats`

Summaries of a list of measurements, such as response times or order values. Each function takes a `List<Float>` and fails with `EmptyInput` when there are no values; values that are `NAN` are a panic.

| Signature | Description |
|---|---|
| `stats.mean(xs) -> Float fails EmptyInput` | the average |
| `stats.median(xs) -> Float fails EmptyInput` | the middle value; the mean of the two middle values for an even count |
| `stats.percentile(xs, p: Float) -> Float fails EmptyInput` | the value below which `p` percent of the values fall (`p` from 0 to 100), interpolating linearly between the two nearest ranks: `percentile(xs, 95.0)` is "p95" |
| `stats.variance(xs, sample: Bool = true) -> Float fails EmptyInput` | how spread out the values are. `sample: true` divides by `n - 1` (the values are a sample of a larger set), `false` by `n` (they are the whole set). One value has the variance 0 |
| `stats.stddev(xs, sample: Bool = true) -> Float fails EmptyInput` | the square root of the variance, in the unit of the values |
| `stats.min_max(xs) -> (Float, Float) fails EmptyInput` | the smallest and largest value, in one pass |
| `stats.histogram(xs, bounds: List<Float>) -> List<Int>` | counts per bucket: `bounds: [10.0, 50.0, 100.0]` gives counts for `< 10`, `10..<50`, `50..<100`, `>= 100`; never fails |

```tsootr
val times = [12.0, 15.0, 11.0, 240.0, 14.0, 13.0];      // milliseconds
println("median {try stats.median(times)} ms, p95 {try stats.percentile(times, 95.0):.0} ms");
// Output: median 13.5 ms, p95 184 ms
```

Integers and decimals are converted first: `stats.mean(orders.map(fn(o) => o.total.to_float()))`.

## Errors

```tsootr fragment
// declared in std/math
@derive(Error, Debug)
variant ParseDecimalError {
    @{ msg: "invalid decimal at position {pos}" }      Invalid(pos: Int),
    @{ msg: "decimal has more than {max} digits" }     TooLong(max: Int),
}
```

`pos` is the number of the character that can't be there, counted from 0; it is the length of the text when something is missing at the end. `ParseBigIntError` has the same cases. A `radix` outside 2 to 36 is a bug and panics. `stats.EmptyInput` is a struct with no fields ("no values"). Overflow, division by zero and a `NAN` given to `stats` are bugs and panic ([08](https://github.com/tsootr/book/blob/main/08-errors.md)).

## Testing

Floats are compared with a tolerance, decimals exactly:

```tsootr
import std/testing/gen;

fn tax(net: Decimal) -> Decimal => (net * 0.20).round(2, .HalfUp);

test "VAT is rounded half up to the cent" {
    expect_eq(tax(net: 10.05), 2.01);                     // `Decimal` literals: exact
    expect_approx(try stats.stddev([2.0, 4.0, 4.0, 4.0, 5.0, 5.0, 7.0, 9.0], sample: false), 2.0);
}

test "allocation never loses a cent" for (cents: Int) in gen.range(0..1_000_000) {
    val total = Decimal.from(cents).div(100, scale: 2);
    for n in 1..50 {
        expect_eq(total.allocate(n).iter().sum(), total);
    }
}
```

## See also

- [built-in types](../reference/L0103.md) for the number types and their literals.
- [operators](../reference/README.md#numbers-and-operators) for arithmetic, wrapping and bitwise operators.
- [simd](simd.md) to compute on many numbers at once, and [gpu-ops](gpu-ops.md) for tensors.
- [sql](sql.md#mapping-rows-deriverow) for `numeric` columns as `Decimal`.

## Design rationale

- **Decimal has no size limit.** A fixed-size decimal (about 28 digits in 128 bits) can be copied implicitly and needs no allocation, but it can overflow and can't hold every SQL `numeric` value. Correctness of money and database round trips wins; small values are still stored inline, so the common case doesn't allocate.
- **No `/` on decimals.** Every division of money needs a decision about digits and rounding. Making it explicit removes a whole class of "the totals are off by a cent" bugs, and `allocate` covers the most common reason to divide.
- **Literals take their type from context.** `val price: Decimal = 19.99` reads like the number on the invoice and is exact. A constructor taking a string would hide typos until run time; a float would already have lost the exact value.
- **HalfEven by default.** It is the IEEE 754 default and doesn't bias sums. Where a law requires another rule, the mode is one argument away.
- Prior art: the General Decimal Arithmetic specification and IEEE 754-2008 decimal types, and the decimal types of several languages ([design and research](https://github.com/tsootr/bootstrap/blob/main/docs/internals/research/design-and-research.md#prior-art-behind-each-decision)).
