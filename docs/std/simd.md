# Vector instructions: `std/simd`

> **Not frozen.** This module doesn't belong to [the core](../rules/README.md#versions--the-core), and can change with every version.

Modern processors have instructions that work on several numbers at once: one addition instruction can add 8 pairs of 32-bit floats, or compare 32 bytes with 32 others. This is called SIMD ("single instruction, multiple data"). Code that processes large amounts of bytes or numbers (searching a buffer, checksums, image filters, statistics) can run several times faster with it.

`std/simd` gives a portable vector type, `Simd`: the same code compiles to the vector instructions of the processor, or to several narrower ones where it has none that wide. Like everything else in Tsootr, it is checked: loads and stores are bounds-checked and integer lanes follow the overflow rules.

```tsootr
import std/simd.{F32x4, I16x8, Mask, Simd, U32x4, U8x16, U8x32};
```

```tsootr
/// Counts how many times `needle` appears in `data`, 32 bytes at a time.
fn count_byte(data: Bytes, needle: Byte) -> Int {
    val target = U8x32.splat(needle);
    val full = data.len() - data.len() % 32;
    mut count = 0;
    for chunk in data.slice(0..full).chunks_exact(32) {
        count += U8x32.load(chunk, 0).lanes_eq(target).count();
    }
    for b in data.slice(full..data.len()).iter() {        // the last, shorter part
        if b == needle { count += 1; }
    }
    count
}

println(count_byte(Bytes.from("a,b,c\n".repeat(20)), b','));
// Output: 40
```

Guide: [18 — Writing libraries](https://github.com/tsootr/book/blob/main/18-writing-libraries.md) for fast, checked library code.

**What is built:** the first two steps, and the beginning of the third one. The rest of it is *planned*:

1. Vectors with the instructions that every x86-64 processor has: loading and storing, arithmetic, comparisons and masks, `sum`, `min` and `max`.
2. `@multiversion`, 256-bit instructions, table lookup, `permute`, `shuffle`, widening and narrowing.
3. `dot_pairs`, `dot_quads`, `mul_high` and `average`; `interleave` and the functions for pixels. Later: the functions only for floats.

## The `Simd` type

A `Simd<T, N>` holds `N` values of the number type `T`, called *lanes*. `T` is an integer type with 8 to 64 bits, `Float32` or `Float` (the trait `Lane`), `N` is 2, 4, 8, 16, 32 or 64, and the whole vector is at most 512 bits. It is a plain value, like a `[T; N]` array. `N` is a length parameter ([09](https://github.com/tsootr/book/blob/main/09-traits-and-generics.md#length-parameters)), so a function can be generic over the width: `fn count_eq<comptime N: Int>(a: Simd<UInt8, N>, b: Simd<UInt8, N>) -> Int`.

Every operation has an ordinary version, written in Tsootr as a loop over the lanes. A compiled program uses instructions instead, and the vector lives in a register of the processor. Some operations stay loops: `shl_lanes`, `shr_lanes`, `cast`, `cast_saturating`, and those that combine all lanes, such as `sum`. So do products of integers with 64 bits, except `wrapping_mul`. Vectors with less than 16 bytes are always loops. The interpreter runs the loops, so vectors are slow there, but give the same results.

A program uses the instructions for 128 bits, and a wider vector is several of them. A function with [`@multiversion`](#processor-levels-and-multiversion) also gets a version with instructions for 256 bits.

Aliases name the common shapes: `U8x16`, `U8x32`, `U8x64`, `I8x16`, `I8x32`, `U16x8`, `U16x16`, `I16x8`, `I16x16`, `I32x4`, `I32x8`, `U32x4`, `U32x8`, `U64x2`, `U64x4`, `F32x4`, `F32x8`, `F32x16`, `F64x2`, `F64x4`, `F64x8`.

| Signature | Description |
|---|---|
| `Simd.splat(x: T) -> Simd<T, N>` | every lane set to `x`; `N` comes from the expected type or the alias |
| `Simd.from_array(a: [T; N]) -> Simd<T, N>` / `fn to_array(self) -> [T; N]` | a vector holding the array's values; the lanes as an array |
| `Simd.load(src: S, at: Int) -> Simd<T, N>` | reads `N` values starting at index `at`; `src` is a `List<T>`, a `[T; M]` or, for `T = Byte`, `Bytes`. Panics if out of bounds |
| `Simd.try_load(src: S, at: Int) -> Option<Simd<T, N>>` | the same as `load`, with `none` instead of a panic |
| `fn store(self, mut dst: List<T>, at: Int) -> ()` | writes the lanes into `dst`; also into a `mut [T; M]`. Panics if out of bounds |
| `fn append_to(self, mut out: BytesBuilder) -> ()` | for `T = Byte`: appends the lanes; encoders write their output this way |
| `fn lane(self, i: Int) -> T`, `fn with_lane(self, i: Int, x: T) -> Simd<T, N>` | one lane |
| `fn cast<U>(self) -> Simd<U, N>` | converts each lane, with the rules of the scalar conversion `U(x)` (range-checked) |
| `fn cast_saturating<U>(self) -> Simd<U, N>` | converts each lane, clamping to the range of `U`. Floats to integers round to the nearest one, halves away from zero, and `NAN` becomes 0 |
| `fn bitcast<U, comptime M: Int>(self) -> Simd<U, M>` | the same bits seen as other lanes (`U8x32` as `U32x8`); `M` must make the same total size |

## Arithmetic

Operators work lane by lane: `a + b` adds lane 0 to lane 0, lane 1 to lane 1, and so on.

| Operation | Lanes | Notes |
|---|---|---|
| `+ - *`, unary `-` | all | integer lanes panic on overflow, like scalars |
| `wrapping_add(b)`, `wrapping_sub(b)`, `wrapping_mul(b)` | integers | wrap around. The operators `+%`, `-%` and `*%` are only for single numbers ([R2124](../rules/R2124.md)) |
| `/` | floats | for integers, divide the lanes one by one: integer vector division isn't faster |
| `bit_and`, `bit_or`, `bit_xor`, `bit_not`, `shl(n)`, `shr(n)`, `rotate_left(n)`, `rotate_right(n)` | integers | the same shift for every lane. Like for single numbers, `n` of `shl` and `shr` must be smaller than the lane has bits; a rotation takes any `n` |
| `shl_lanes(b)`, `shr_lanes(b)` | integers | lane `i` shifted by lane `i` of `b` |
| `mul_high(b)` | integers | the upper half of each double-width product, for division by a constant and fixed-point scaling. For 16 bits, it is `a * b / 65536`, rounded down |
| `average(b)` | unsigned integers | `(a + b + 1) / 2` per lane, without overflow: image scaling. Signed lanes are an error during compilation (E1302) |
| `count_ones()` | integers | per lane: how many of its bits are 1. The result has the same type, so it is a vector, too |
| `lanes_min(b)`, `lanes_max(b)`, `abs()`, `saturating_add(b)`, `saturating_sub(b)` | all | lane by lane: the smaller, the larger, the absolute value, addition and subtraction that stop at the type's limits (integers only) |
| `sqrt()`, `floor()`, `ceil()`, `round()`, `fma(a, b)` | floats | lane by lane, for float vectors, with the same results as the scalar methods ([math](math.md#floats)) |

```tsootr
val a = F32x4.from_array([1.0, 4.0, 9.0, 16.0]);
val b = F32x4.splat(2.0);
println((a.sqrt() * b).to_array());
println(a.lanes_max(F32x4.splat(5.0)).to_array());
println(a.max());
// Output:
// [2.0, 4.0, 6.0, 8.0]
// [5.0, 5.0, 9.0, 16.0]
// 16.0
```

`mul_high` divides by a constant, for which a processor has no instruction with vectors:

```tsootr
import std/simd.{U16x8};

/// A tenth of each lane, rounded down: 52429 / 65536 / 8 is a little more than 1 / 10.
fn tenths(x: U16x8) -> U16x8 => x.mul_high(U16x8.splat(52429)).shr(3);

println(tenths(U16x8.from_array([0, 9, 10, 99, 100, 12345, 65529, 65535])).to_array());
println(U8x16.splat(250).average(U8x16.splat(255)).lane(0));
// Output:
// [0, 0, 1, 9, 10, 1234, 6552, 6553]
// 253
```

## Comparisons and masks

`==` compares whole vectors and gives one `Bool`. To compare lane by lane, use the `lanes_` methods, which give a `Mask<N>`: one true-or-false value per lane.

| Signature | Description |
|---|---|
| `fn lanes_eq(self, b: Simd<T, N>) -> Mask<N>` | also `lanes_ne`, `lanes_lt`, `lanes_le`, `lanes_gt`, `lanes_ge` |
| `fn any(self) -> Bool`, `fn all(self) -> Bool` | on `Mask` |
| `fn count(self) -> Int` | the number of true lanes |
| `fn first_set(self) -> Option<Int>` | the lowest true lane: where a searched byte is |
| `fn select(self, a: Simd<T, N>, b: Simd<T, N>) -> Simd<T, N>` | lane by lane, from `a` where the mask is true and from `b` elsewhere |
| `fn and(self, m: Mask<N>) -> Mask<N>`, `or`, `not` | combine masks lane by lane |
| `fn to_bits(self) -> UInt64`, `Mask.from_bits(b: UInt64) -> Mask<N>` | one bit per lane, lane 0 in the lowest bit. Parsers combine the masks of several characters with integer operations (`trailing_zeros` finds the next one) |

## Widening and narrowing

Image and audio code reads 8-bit samples, computes in 16 or 32 bits so sums don't overflow, and writes 8-bit results again.

| Signature | Description |
|---|---|
| `fn widen_low<U, comptime M: Int>(self) -> Simd<U, M>`, `widen_high` | the lower or upper half of the lanes, converted to a type twice as wide (`U8x32` → `Simd<UInt16, 16>`); `M` is `N / 2` |
| `fn narrow<U, comptime M: Int>(self, b: Simd<T, N>) -> Simd<U, M>` | the lanes of `self` then `b`, each converted to a type half as wide; panics if a value doesn't fit, as `cast` does. `M` is `N * 2` |
| `fn narrow_saturating<U, comptime M: Int>(self, b: Simd<T, N>) -> Simd<U, M>` | the same, clamping values that don't fit: the last step of an image filter |

The result has as many bits as `self`. Which types go together:

| From | `widen_low`, `widen_high` | `narrow`, `narrow_saturating` |
|---|---|---|
| `UInt8`, `UInt16`, `UInt32` | the unsigned or the signed type twice as wide | the unsigned or the signed type half as wide |
| `Int8`, `Int16`, `Int32` | the signed type twice as wide | the unsigned or the signed type half as wide |
| `UInt64`, `Int` | none | the unsigned or the signed type half as wide |
| `Float32` | `Float` | none |
| `Float` | none | `Float32`, rounded. Both functions do the same |

`UInt8` and `Int8` have no type half as wide. So widening always keeps the value, and can't panic. Other types, and a wrong `M`, are errors during compilation (E1302).

```tsootr
/// Makes each byte of an image brighter or darker by `by`.
fn brighter(pixels: U8x16, by: Int16) -> U8x16 {
    val (low, high): (I16x8, I16x8) = (pixels.widen_low(), pixels.widen_high());
    low.wrapping_add(I16x8.splat(by)).narrow_saturating(high.wrapping_add(I16x8.splat(by)))
}

val pixels = U8x16.splat(100).with_lane(1, 250).with_lane(15, 3);
println(brighter(pixels, 20).to_array());
println(brighter(pixels, -20).lane(15));
// Output:
// [120, 255, 120, 120, 120, 120, 120, 120, 120, 120, 120, 120, 120, 120, 120, 23]
// 0
```

These use instructions on every processor. Clamping is the cheapest for `Int16`, and for `Int32` to `Int16`; for other types, it takes several instructions.

The result length is written as a parameter because types can't compute with lengths; the compiler checks it ([09](https://github.com/tsootr/book/blob/main/09-traits-and-generics.md#length-parameters)) and the aliases make it rarely needed: `val lo: U16x16 = px.widen_low();`.

## Sums of products

Filters, matrices and neural networks multiply many small numbers and add the products. These functions do both at once, and the result has wider lanes, which have room for the sums.

| Signature | Description |
|---|---|
| `fn dot_pairs<U, comptime M: Int>(self, b: Simd<T, N>) -> Simd<U, M>` | multiplies lane by lane and adds the products in pairs: lane `i` of the result is `a[2i] * b[2i] + a[2i + 1] * b[2i + 1]`. For lanes of 8 and 16 bits; `U` is twice as wide, and `M` is `N / 2` |
| `fn dot_quads<U, comptime M: Int>(self, b: Simd<T, N>) -> Simd<U, M>` | the same with four products in each lane. For lanes of 8 bits; `U` has 32 bits, and `M` is `N / 4` |

`U` has to hold every value of `T`, as for `widen_low`: for `UInt8` and `UInt16` it is unsigned or signed, and for `Int8` and `Int16` signed. Other types, and a wrong `M`, are errors during compilation (E1302).

```tsootr
import std/simd.{I32x4};

/// The sum of all products of two lists of bytes, whose length is a multiple of 16.
fn dot(a: Bytes, b: Bytes) -> Int {
    mut sums = I32x4.splat(0);
    for i in (0..a.len()).step_by(16) {
        sums = sums + U8x16.load(a, i).dot_quads(U8x16.load(b, i));
    }
    Int(sums.sum())
}

val samples = I16x8.from_array([1, 2, 3, 4, 5, 6, 7, 8]);
val weights = I16x8.from_array([10, 1, 10, 1, 10, 1, 10, 1]);
val pairs: I32x4 = samples.dot_pairs(weights);
println(pairs.to_array());
println(dot(Bytes.from("a".repeat(32)), Bytes.from("b".repeat(32))));
// Output:
// [12, 34, 56, 78]
// 304192
```

A sum that doesn't fit `U` is a panic, as with `+`:

| Function and lanes | When a sum doesn't fit |
|---|---|
| `dot_quads` | never |
| `dot_pairs` of `Int16` or `Int8` | only if all four numbers are the smallest one, such as -32768 |
| `dot_pairs` of `UInt8` or `UInt16` | with large numbers: 200 * 200 + 200 * 200 is more than a `UInt16` holds. For bytes, `dot_quads` is the better choice |

`dot_quads`, and `dot_pairs` of `Int16`, are the fastest, because processors have an instruction for pairs of `Int16`. The others take several instructions.

## Table lookup

Parsers and encoders classify bytes by looking each one up in a small table: "is this a JSON special character", "which base64 value is this letter". A lookup instruction does it for 16 or 32 bytes at once.

| Signature | Description |
|---|---|
| `fn lookup(self, table: U8x16) -> Simd<Byte, N>` | for byte lanes: lane `i` of the result is `table.lane(self.lane(i))`, or 0 if that index is 16 or more. The indices come from the data, at run time |
| `fn lookup32(self, table: U8x32) -> Simd<Byte, N>`, `lookup64(table: U8x64)` | the same with larger tables: 0 if the index is 32 or more, or 64 or more |
| `fn permute(self, idx: Simd<Byte, N>) -> Simd<T, N>` | rearranges the lanes with indices known only at run time: lane `i` of the result is lane `idx.lane(i)` of `self`, or 0 if that index is `N` or more |

An index that is too large is never an error, and gives 0 on every processor.

```tsootr
/// The lower four bits of each byte as a hexadecimal digit.
fn low_digits(data: U8x16) -> U8x16 {
    val digits = U8x16.load(b"0123456789abcdef", 0);
    data.bit_and(U8x16.splat(15)).lookup(digits)
}

val data = U8x16.load(b"Tsootr is simple", 0);
println(low_digits(data).lane(0));        // `T` is 0x54
println(data.lookup(U8x16.splat(7)).max());        // no letter is less than 16
// Output:
// 52
// 0
```

## Reductions and rearranging

| Signature | Description |
|---|---|
| `fn sum(self) -> T`, `fn product(self) -> T` | all lanes combined; integers panic on overflow, `wrapping_sum()` wraps. Float sums are added in a fixed tree order, so the result is the same on every target |
| `fn min(self) -> T`, `fn max(self) -> T` | the smallest or largest lane. As for single numbers, a `NAN` loses |
| `fn shuffle(self, comptime idx: [Int; N]) -> Simd<T, N>` | lane `i` of the result is lane `idx[i]` of `self`; `idx` is a compile-time parameter ([04](https://github.com/tsootr/book/blob/main/04-functions.md#compile-time-parameters)), which lets the compiler pick the cheapest instruction. A lane can be there several times or not at all. An index that isn't a lane is an error during compilation (E1302). For indices computed at run time, use `permute` |
| `fn reverse(self) -> Simd<T, N>` | the lanes in reverse order |

```tsootr
val v = U32x4.from_array([10, 20, 30, 40]);
println(v.shuffle([1, 1, 0, 3]).to_array());
println(v.reverse().to_array());
println(v.permute(Simd.from_array([3, 0, 9, 1])).to_array());        // there is no lane 9
// Output:
// [20, 20, 10, 40]
// [40, 30, 20, 10]
// [40, 10, 0, 20]
```

## Interleaving and pixels

An image in memory has the channels of each pixel side by side: `r0, g0, b0, r1, g1, b1, …`. A filter computes with one vector per channel. These functions change between the two orders:

| Signature | Description |
|---|---|
| `fn interleave(self, b: Simd<T, N>) -> (Simd<T, N>, Simd<T, N>)` | the lanes of both in turns: `a0, b0, a1, b1, …`. The first vector has the first `N` of them, and the second one the others |
| `fn deinterleave(self, b: Simd<T, N>) -> (Simd<T, N>, Simd<T, N>)` | the reverse: of the lanes of `self` and then `b`, those with even numbers, and those with odd ones |
| `Simd.load_deinterleave3(src: S, at: Int) -> (Simd<T, N>, Simd<T, N>, Simd<T, N>)` | reads `3 * N` values from index `at` on, such as RGB pixels, into one vector per channel. `src` is the same as for `load` |
| `Simd.store_interleave3(v: (Simd<T, N>, Simd<T, N>, Simd<T, N>), mut dst: D, at: Int) -> ()` | the reverse: writes `3 * N` values. `dst` is the same as for `store` |
| `Simd.append_interleave3(v: (Simd<T, N>, Simd<T, N>, Simd<T, N>), mut out: BytesBuilder) -> ()` | for `T = Byte`: appends them instead |

The last three also exist for two channels, such as the left and the right side of sound (`load_deinterleave2`, `store_interleave2`, `append_interleave2`), and for four, such as RGBA (`load_deinterleave4`, `store_interleave4`, `append_interleave4`).

They work with every type of lane. If a part of the values would be out of bounds, `load_…` and `store_…` panic, and nothing is written. So a loop ends before the last pixels that don't fill the vectors, and these follow one by one:

```tsootr
/// Changes the order of the channels from RGB to BGR.
fn to_bgr(rgb: Bytes) -> Bytes {
    mut out = BytesBuilder.new();
    val full = rgb.len() - rgb.len() % 48;        // 16 pixels at a time
    for at in (0..full).step_by(48) {
        val (r, g, b): (U8x16, U8x16, U8x16) = Simd.load_deinterleave3(rgb, at);
        Simd.append_interleave3((b, g, r), &out);
    }
    for at in (full..rgb.len()).step_by(3) {        // the last, shorter part
        for channel in [2, 1, 0] { out.write_byte(rgb[at + channel]); }
    }
    out.finish()
}

val pixels = Bytes.from("rgb".repeat(15) + "RGB" + "xyz");
println(Str.from_utf8_lossy(to_bgr(pixels)).skip(42));

val (low, high) = U32x4.from_array([1, 2, 3, 4]).interleave(U32x4.from_array([10, 20, 30, 40]));
println("{low.to_array()} {high.to_array()}");
// Output:
// bgrBGRzyx
// [1, 10, 2, 20] [3, 30, 4, 40]
```

`interleave` and `deinterleave`, and the functions for two and four channels, use instructions on every processor. Three channels need table lookup for lanes of 8 and 16 bits. So for these, use `@multiversion` with `x86-64-v2` at least; without it, they are a loop over the lanes.

## Processor levels and `@multiversion`

Processors of one family gain instructions over the years: an x86-64 processor from 2015 has 256-bit vector instructions that the oldest x86-64 processors lack. A program built for the oldest level runs everywhere but can't use the newer instructions; a program built for a newer level crashes on older machines.

A program runs on every x86-64 processor, and uses newer instructions only where the processor has them. `@multiversion` on a function asks for that:

```tsootr
@multiversion(levels: ["x86-64-v3"])
fn count_newlines(data: Bytes) -> Int => count_byte(data, b'\n');

println(count_newlines(b"one\ntwo\nthree\n"));
// Output: 3
```

1. The function is compiled once for every processor, and once more for each level in the list.
2. So are the functions that it calls, if they compute with vectors. In the example, `count_byte` also gets a version with 256-bit instructions. Calls through a closure or a trait value lead to the ordinary version.
3. The first call finds out which version is the best one for this processor. After that, a call costs one more jump than an ordinary one. So put `@multiversion` on the function with the loop, and not on one that the loop calls.
4. All versions give the same results.

| Level | New instructions | Processors |
|---|---|---|
| `x86-64-v2` | table lookup: `lookup`, `permute`, `shuffle` and `count_ones` | nearly all since 2009 |
| `x86-64-v3` | 256 bits | most since 2013 |

The oldest processors have no instruction for table lookup. So these operations depend on the level more than others:

| Operation | Every processor | `x86-64-v2` and newer |
|---|---|---|
| `lookup`, `lookup32`, `lookup64`, `permute` | a loop over the lanes | instructions |
| `shuffle`, `reverse` | instructions for lanes of 32 and 64 bits that stay within their 16 bytes, otherwise a loop | instructions |
| `count_ones` | several instructions | fewer |

A function that looks up many bytes should have `@multiversion` with `x86-64-v2` at least.

Another level is an error. *Planned:* `x86-64-v4` with 512 bits, the levels of `arm64`, and `[build] cpu` in `tsootr.toml` for programs that need a newer processor.

## Testing

- `tsootr test --cpu=all` runs the tests once for each level that the processor has, so every version is tested and not only the fastest ([R3158](../rules/R3158.md)).
- `tsootr test --cpu=baseline` runs them as on the oldest processor, and `--cpu=x86-64-v2` at that level. For a finished program, the environment variable [`TSOOTR_CPU`](../rules/R3157.md) does the same. It takes `baseline` or a level.
- A property test that compares the vector code with a simple loop on random input is the usual way to test it ([11](https://github.com/tsootr/book/blob/main/11-testing.md#property-based-tests), [18](https://github.com/tsootr/book/blob/main/18-writing-libraries.md#worked-example-crc-32c)).

## What libraries build on it

The operations above are chosen so that the fast paths of the standard library can be written with them, in Tsootr:

| Library | Operations it relies on |
|---|---|
| [str](str.md) (UTF-8 validation), [json](json.md) (finding quotes, backslashes and structural characters) | `lookup`, `lanes_eq`, `Mask.to_bits`, `trailing_zeros` |
| [encoding](encoding.md) (base64, hex) | `lookup`, `shl_lanes`, `shuffle`, `permute`, `append_to` |
| [compress](compress.md) (comparing and copying data, checksums) | `load`, `lanes_eq`, `first_set`, `Mask.to_bits`, wrapping arithmetic |
| [image](image.md) (resizing, colour conversion, filters) | `load_deinterleave3`/`4`, `widen_low`, `dot_pairs`, `mul_high`, `narrow_saturating`, `store_interleave4` |
| [crypto](crypto.md) | ChaCha20, Poly1305 and SHA-2 with ordinary lanes and rotations; AES, carry-less multiplication (GCM, CRC) and SHA instructions from [crypto/raw](crypto-raw.md) |

There is no way to issue a specific processor instruction from Tsootr code, and no inline assembly. When a library needs an instruction that these operations don't cover, the instruction is added to this module or to `std/crypto/raw` as a new operation with a portable fallback.

## See also

- [19 — GPU programming](https://github.com/tsootr/book/blob/main/19-gpu-programming.md): for work parallel enough to use thousands of GPU threads instead of a few vector lanes.

## Design rationale

- **One portable type instead of per-processor instructions.** Code written with `Simd` stays readable, compiles for every target, and can't execute an instruction the processor lacks. Libraries that need a specific instruction (carry-less multiply for some checksums, AES rounds) get it through dedicated std functions, those of [crypto/raw](crypto-raw.md), not through raw processor instructions.
- **`N` is a length parameter**, the one kind of value a generic can take ([09](https://github.com/tsootr/book/blob/main/09-traits-and-generics.md#length-parameters)). It lets libraries be generic over the vector width without making values general type parameters. The aliases keep everyday code short.
- **Run-time table lookup is an operation, not a shuffle.** `shuffle` with a compile-time pattern compiles to the cheapest instruction; `lookup` and `permute` take indices from the data, which byte-classification code needs. Keeping them apart makes the cost visible.
- **Wrapping has methods, not operators.** `+%` works on single numbers only, and no type can give it a meaning of its own. So vectors have `wrapping_add`, a name that numbers have too.
- **Lanes keep the scalar rules.** Integer lanes panic on overflow and loads are bounds-checked, so vector code is as safe as the loop it replaces; the wrapping methods are there when wrapping is the intent.
- Prior art: portable vector types of several languages and compilers, and function multiversioning in C compilers ([design and research](https://github.com/tsootr/bootstrap/blob/main/docs/internals/research/design-and-research.md#prior-art-behind-each-decision)).
