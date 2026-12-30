# Expressions and control flow

What an expression gives, in which order its parts are computed, and how conditions, patterns and loops work. The [reference](../reference/expressions.md) explains these rules with examples. The operators are in [literals, numbers and operators](21-numbers-and-operators.md).

## Values

### R0201 Control flow gives values

`if`, `match`, `loop`, `scope` and blocks are expressions, so they have a value.

- See: R0106

### R0202 What leaves a place has the type `Never`

`return`, `fail`, `break`, `continue` and `panic(…)` have the type `Never`, which converts to every type. So they can stand where a value of any type is expected.

## Order

### R0203 Parts are computed from left to right

Operands, items, fields, and the receiver and arguments of a call are evaluated in this order, each one completely before the next.

- Except: R0206

### R0204 Arguments and fields are computed as they are written

Their order in the source decides, also when they have names.

### R0205 Default values are computed last

The default values of the parameters and fields that are left out come after the written ones, in the order of the declaration.

### R0206 Some right sides are computed only when they are needed

`a && b` evaluates `b` only when `a` is `true`, and `a || b` only when `a` is `false`. `a ?? b` evaluates `b` only when `a` is `none`, and `a?.f(b)` only when `a` has a value.

### R0207 An assignment computes its place first

It evaluates the parts of the place on its left, such as the `i` of `xs[i]`, then the value, and writes last.

### R0208 `x += e` computes `e` before it reads `x`

This holds for every operator of R2155.

## Conditions

### R0209 A condition is a `Bool`

This holds for `if`, `while`, `guard` and the guard of an arm. No other type is accepted in its place.

- Error: E0201

### R0210 The branches of an `if` have braces

- Error: E0002

### R0211 An `if` that is used as a value has an `else`

- Error: E0201
- Except: R0212

### R0212 An `if` without `else` has the value `()`

### R0213 The branches of an `if` have one type

This holds when the `if` is used as a value.

- Error: E0201
- See: R0202

## Pattern tests

### R0214 `is` tests a pattern and gives a `Bool`

### R0215 The names of a test exist where it is true

The variables of the pattern in `expr is pattern` can be used in the rest of an `&&` chain, in the branch of an `if` that runs when the test is true, and in the code after a `guard`.

### R0216 The names of a test don't exist elsewhere

They can't be used in an `else` branch, after `||`, after `!`, or in the `else` block of a `guard`.

- Error: E0121, E0124

### R0217 `&` lets a pattern change the value

`match &place` and `&place is pattern` borrow the place to change it. A name written `mut x` in the pattern is then a part of the place, and changing it changes the place.

- Error: E0120, without `&`
- See: R0332, R0343

### R0218 The place after `&` can change

It is a variable or a part of one, and declared as changing.

- Error: E0120, E0211

### R0219 The place stays borrowed as long as its names are used

- Error: E0310

## `guard`

### R0220 `guard` runs its `else` when the condition is false

### R0221 The `else` of a `guard` leaves the block around it

It does so on every path, by `return`, `fail`, `break`, `continue` or an expression of type `Never`.

- Error: E0206
- Why: the code after a `guard` can rely on its condition.

### R0222 The names of a `guard` exist until the end of the block

- Error: E0121

## `match`

### R0223 A `match` covers every value

Every value of the type matches at least one arm. The error names a value that is missing.

- Error: E0202
- Why: when an enum gets a new variant, the compiler shows every place that has to handle it.

### R0224 An arm with a guard may not match

So it doesn't count for R0223, whatever its condition is.

- Error: E0202

### R0225 An arm that can never run is an error

This is an arm whose values are all matched by the arms before it. For a literal or a range, the ranges of the earlier arms are taken together. The same holds within one pattern, for an alternative (`p1 | p2`) whose values are all matched by the ones before it, and for a range without values, such as `5..1`.

An arm `_` at the end is allowed when the arms before it match all numbers or characters of the type.

- Error: E0220

### R0226 The first arm that matches runs

Arms are tried in order, and only one of them runs.

### R0227 Variants in patterns need no enum name

They are looked up in the type of the value that is matched.

### R0228 An arm has an expression or a block

- See: R0111

### R0229 The arms of a `match` have one type

This holds when the `match` is used as a value.

- Error: E0201
- See: R0202

## Patterns

### R0230 What a pattern matches

| Pattern | Matches |
|---|---|
| literal: `0`, `"GET"`, `'a'`, `true` | an equal value |
| range: `1..=9`, `1..10`, `'a'..='z'` | a value in the range; `..` leaves out the end, and both ends are written |
| name: `x` | any value, and `x` stands for it |
| `_` | any value |
| variant: `Card(last4, _)`, `Card(brand: .Visa, ..)` | this variant, when its fields match |
| struct with positional fields: `Rgb(r, _, 0)` | a struct whose fields match, in their order |
| struct: `User { name, age: 18..=25, .. }` | a struct whose fields match; the name of a field alone stands for its value |
| tuple: `(0, y)` | a tuple of the same length whose parts match |
| list: `[]`, `[first, ..]`, `[.., last]`, `[a, b]` | a list or an array whose length and items match |
| `none`, `some(p)` | an `Option` |
| `ok(p)`, `err(p)` | a `Result` |
| alternatives: `p1 \| p2` | what one of the patterns matches |
| guard: `p if cond` | what `p` matches, when `cond` is true |
| name with a pattern: `name @ p` | what `p` matches, and `name` stands for the whole value |

The pattern of a list has at most one `..`. A variant without fields is written without parentheses: `Cash`, not `Cash()`.

- Error: E0002, for a range without one of its ends and for a second `..`; E0201, for a pattern of another type and for `Cash()`

### R0231 A pattern names every field or ends with `..`

`..` skips the other fields of a struct or a variant, and stands after the fields that the pattern names. Without it, every field has a pattern. No field has two patterns.

- Error: E0210; E0002, for a `..` before other fields
- Why: a new field shows every place that takes the value apart.

### R0232 The fields in a pattern are visible

- Error: E1202

### R0233 A struct without fields is matched through its module

`stats.EmptyInput` matches the struct. `EmptyInput` alone is a new variable.

- See: R0236

### R0234 A pattern can leave out type arguments

`Pair { a, b }` matches a `Pair<Int>`.

### R0235 The length of an array is known

`[a, b]` matches every `[Int; 2]`. A pattern for another length is an error.

- Error: E0201

### R0236 A name in a pattern is a new variable

It matches every value. It never compares with a variable or a constant that exists already.

- See: R0136

### R0237 A pattern that tests doesn't have the name of a constant

In `match`, `catch`, `is` and the [assertions](24-tests.md#assertions), a name in a pattern can't be the one of a constant that the file declares or imports. To compare with a constant, write a guard: `n if n == LOW`.

- Error: E0221
- Why: `LOW => …` looks like a comparison, but would match everything.

### R0238 Some places need a pattern that always matches

`val`, `mut`, `for`, also behind the name of a test, and the parameter of a closure accept only a pattern that every value of the type matches. `is`, `match` and `catch` accept every pattern.

- Error: E0208

### R0239 Alternatives have the same names

Each alternative of `p1 | p2` has the same names, with the same types.

- Error: E0209

### R0240 A name can stand for different parts in the alternatives

In `Name(s) | Entry(_, s)`, `s` is another field in each one. In an arm of a `match` or a `catch`, it is used like every other name.

- Except: R0241

### R0241 After `is`, such a name is a copy

So its type is one that is copied implicitly (R0309, R0315, R0316), and the name can't be `mut`.

- Error: E0604, E0209

## Loops

### R0242 `for` goes through an `Iterable`

The type of the value after `in` implements `Iterable` ([std/iter](../std/iter.md)).

- Error: E0604

### R0243 `for x in xs` borrows the collection

It is borrowed to read during the whole loop, so the body can't change it.

- Error: E0310

### R0244 `for mut x in xs` changes the elements in place

It borrows a list, a map or an array to change it. Each `x` is an element where it lies. The collection is a variable that can change.

- Error: E0120

### R0245 `for x in own xs` takes the elements out

Each element of a list or an array is moved out, and each entry of a map, with its key. The elements that the loop doesn't reach are destroyed when it ends.

### R0278 `for x in it` takes an iterator

An iterator is used up by the loop, so it is moved into it. A range such as `a..b` is an iterator too. `it.copy()` keeps it.

- Error: E0301, E0302, E0303

### R0246 `for mut` over another value has a variable

When the value after `in` isn't a collection of R0244, or stands after `own`, each `x` is a variable of the loop, and changing it changes nothing else.

### R0247 The variable of a loop is assigned only with `mut`

- Error: E0120

### R0248 A loop over a map gives the key and the value

In `for (key, value) in map`, both are borrowed where they are, and nothing is copied.

### R0249 The keys of a map don't change in a loop

With `for mut (key, value) in map`, the value can change and the key can't.

- Error: E0120
- Why: the place of an entry depends on its key.

### R0250 One name for an entry of a map is a copy

In `for entry in map`, `entry` is a tuple with copies, so the types of the key and the value implement `Copy`.

- Error: E0604

### R0251 One name for an entry can't be `mut`

`for mut entry in map` is an error.

- Error: E0120

### R0252 `while` tests before each pass

### R0253 `loop` repeats until something leaves it

This is a `break`, a `return` or a `fail`.

### R0254 `for` and `while` have the value `()`

- Error: E0201, where another value is expected

### R0255 A `loop` has the type of its `break` values

All of them have one type. A `break` without a value gives `()`. A `loop` without a `break` has the type `Never`.

- Error: E0201

## `break`, `continue` and labels

### R0256 `break` leaves the innermost loop

`continue` starts its next pass.

- Except: R0259

### R0257 `break` and `continue` stand in a loop

- Error: E0207
- See: R2022

### R0258 A label stands before a loop

It is written as `name:` before `for`, `while` or `loop`, and nowhere else. Its name has the style of a variable.

- Error: E0002

### R0259 `break name` and `continue name` mean the loop with this label

The loop is one of those around them.

- Error: E0124

### R0260 A loop can't have the label of a loop around it

- Error: E0123

### R0261 A label isn't visible inside a function in the loop

A `break` or `continue` can't leave a closure or a nested function.

- Error: E0215

### R0262 `break value` gives a value to a `loop`

So does `break name value`, for the loop with this label. In a `for` or a `while`, both are errors.

- Error: E0207

### R0263 How a value after a label begins

In `break name value`, the value begins with a name, a literal, a keyword or `!`. Any other sign goes on with the name instead: `break outer - 1` computes `outer - 1`.

### R0264 A label is used

- Lint: `unused-label`

## `return`

### R0265 `return` ends the function with a value

`return e` gives `e`, which has the return type of the function. `return` alone gives `()`.

- Error: E0201

### R0266 `return` stands in the body of a function

It can't leave a `comptime` expression, a contract or another clause, or the value of a constant, a field or a parameter.

- Error: E0207
- See: R2022

## Arrays of one value

### R0267 `[value; count]` repeats a value

`value` is evaluated once, and every item is a copy of it. So its type implements `Copy`.

- Error: E0604
- Except: R0269

### R0268 The count is a length

It is known during compilation, and isn't negative ([lengths](23-generics.md#lengths)).

- Error: E0410

### R0269 `[none; count]` works for every type

Where `none` itself is written, the type needs no `Copy`. This holds for no other value, also not for a variable that contains `none`.

- Error: E0604

## Indexing

### R0270 An index outside a collection panics

`xs[i]` on a list, an array or a `Bytes` panics when `i` isn't in `0..len`.

- See: R0352, for maps

### R0271 The compiler leaves out checks that can't fail

Every other check is performed. The compiler is required to leave out these:

1. the ones of `for`, and of an iterator over a collection, `chunks_exact(n)` included;
2. `xs[i]` in `for i in 0..xs.len()`, when `xs` isn't changed in the loop;
3. a constant index into an array;
4. an index whose range follows from its type or a mask: a `Byte` into a `[T; 256]`, `x & 255`, `x >> 24` for a `UInt32`;
5. an access that an earlier `guard` or `assert` on the same index and length covers;
6. a constant position below `n` in a chunk of `chunks_exact(n)`.

- Planned: the list isn't guaranteed yet.

### R0272 There is no index without a check

- Planned: `tsootr build --report=bounds` lists the checks that stay inside loops.

### R0273 `xs[a..b]` is a new list

On a list or an array, it is a `List` with copies of the elements in the range, so their type implements `Copy`.

- Error: E0604

### R0274 `s[a..b]` is a part of the text

On a `Str`, it is the text between two positions, counted in bytes.

### R0275 A range outside the length panics

### R0276 Between the brackets, a range can leave out an end

`xs[1..]`, `xs[..n]` and `xs[..]` go from the start or to the end. In every other expression, a range has both ends.

- Error: E0201

### R0277 Nothing changes through a part of a list

`xs[1..3].sort()` and `xs[1..3] = ys` are errors.

- Error: E0120
- Why: the part is a new value, so the change would be lost.
