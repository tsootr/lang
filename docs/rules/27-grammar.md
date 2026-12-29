# Grammar

How the text of a program is read: comments, literals, words, and forms that could mean two things. The [grammar](../reference/grammar.md) itself is a page of the reference. How statements end and what an identifier is, is in [names](01-names.md).

## The text

### R2701 A program follows the grammar

The [grammar](../reference/grammar.md) lists every form.

- Error: E0002

### R2702 A line break is a space

A program means the same with other line breaks, except in a `//` comment and in a text.

- Why: code that loses or gains line breaks, for example when it is copied, keeps its meaning.

### R2742 A mark at the start of a file is ignored

It is the character U+FEFF, with which some editors begin a file. This holds for `tsootr.toml` as well.

### R2746 Code nests at most 200 levels deep

A chain, such as `a + b + c`, `f().g().h()` or `if … else if …`, isn't nested, and has at most 1000 parts.

- Error: E0002

### R2703 `//` begins a comment until the end of the line

### R2704 `/*` and `*/` can be inside each other

`/* a /* b */ c */` is one comment.

- Error: E0002

### R2705 `///` documents the declaration after it

`//!` documents the file or module that it stands in.

### R2744 `///` without a declaration after it has no effect

## Numbers

### R2706 A whole number has one of four forms

Decimal, or with a prefix `0x`, `0o` or `0b`. The prefix is in lower case. `007` is 7.

- Error: E0002

### R2707 `_` separates digits

One `_` can stand between two digits: `1_000`.

- Error: E0002

### R2708 A number with a fraction has digits on both sides

`1.5`, and not `1.` or `.5`. An exponent can follow: `1.5e-3`. It can also follow a whole number, as in `1e3`, which then is a float.

- Error: E0002

### R2709 A decimal number with a unit is a `Duration`

The units are `ns`, `us`, `ms`, `s`, `m`, `h` and `d`, without a space: `1.5s`. `1d` is 24 hours. Every other suffix is an error.

- Error: E0002

### R2743 A `Duration` is rounded to nanoseconds

`0.4ns` is `0s`, and `0.5ns` is `1ns`.

## Texts

### R2710 A text in `"` ends on its line

- Error: E0002

### R2711 The escapes in a text

`\n`, `\t`, `\r`, `\0`, `\\`, `\"`, `\'`, `\{`, `\}`, and `\u{…}` with the number of a character in hexadecimal.

- Error: E0002

### R2712 `{…}` in a text inserts a value

`{{` and `}}`, or `\{` and `\}`, are braces of the text. The expression can contain texts itself.

- Error: E0002

### R2713 A format can follow the value

`{x:.1}`. The formats and their types are in [std/str](https://github.com/tsootr/std-docs/blob/main/str.md).

- Error: E0217

### R2714 `"""` begins a text that can have several lines

It ends at the next `"""`. A `"` in it needs no escape.

### R2715 The indentation of such a text isn't part of it

When a line break follows the opening `"""`, it isn't part of the text, and neither is the indentation that all lines have in common. The line with the closing `"""` counts, too.

### R2745 A tab in the indentation counts as one character

A space does, too.

### R2741 A line break in a text is `\n`

This holds also when the file has the line ends of Windows.

### R2716 `r"…"` and `r"""…"""` contain no escapes and no values

`\` and `{` are ordinary characters there.

### R2717 `re"…"` is read like `r"…"`

- Why: `\d` and `{3}` keep their meaning in the pattern.

### R2718 A tag touches its text

`html"…"`, without a space.

- See: R1358

## Characters and bytes

### R2719 A `Char` is one character in `'`

- Error: E0002

### R2720 `b"…"` is a `Bytes`, and `b'…'` a `Byte`

They have ASCII characters and escapes. `{` and `}` are ordinary characters.

- Error: E0002

### R2721 `\x` is one byte

`b"\xE0"`, with two digits. It isn't allowed in a text, where `\u{…}` says which character is meant. `b'…'` takes `\u{…}` only up to `7F`.

- Error: E0002

## Forms that could mean two things

### R2722 When `<` opens type arguments in an expression

It stands after a name, and a matching `>` follows with only types and whole numbers between them. After this `>` comes one of `(` `.` `{` `?.` `)` `]` `,` `;` `}`. In every other expression, `<` compares. The `>` has to be among the next 64 tokens.

`f(a < b, c > (d))` is a call with type arguments. Write `f((a < b), c > (d))` to compare.

- Lint: `ambiguous-angle`
- Planned: the lint.

### R2723 `[` never opens type arguments

### R2724 A `{` after a condition opens the block

This holds after the head of `if`, `while`, `for`, `match`, `guard`, `using`, an arm of `select`, and a contract. A struct literal there needs parentheses: `if p == (Point { x: 0 }) { … }`.

- Error: E0002
- Except: R2725

### R2725 A `{…}` before another `{` is a struct literal

`using Users = Fake {} { … }` needs no parentheses. In `using`, it is also one before `, name =`.

### R2726 A statement that ends with a block ends there

The next line is a new statement or arm, also when it begins with `-`. Only a `.name` or `?.name` goes on: `spawn { … }.join()`. To calculate with an `if` or a `match`, put it after `=` or in parentheses.

### R2727 `.Name` after an arm with a block is a new arm

- See: R0111

### R2728 The list after `fails` or `with` in a function type

It goes on at each `,`, unless a name with `:` or a closing bracket follows: `fn apply(f: fn(Int) -> Int fails A, n: Int)`.

### R2729 `break name` is a label if there is a loop with it

Otherwise, `name` is a value.

### R2730 `fn` before `(` or `[` begins a closure

Before a name, it begins a declaration.

### R2731 The body of a short closure goes as far as it can

It ends at `,`, `)`, `;` or `}`.

### R2732 `s.spawn` starts a task, and `s.spawn(…)` calls a method

### R2733 The clauses of a function have a fixed order

`fails`, `with`, `where`, then `requires` and `ensures`.

- Error: E0002

### R2734 `!` stands before a value or in `!=`

No operator stands after a value, and there is no `T?` or `T!`.

- Error: E0002

### R2740 The parts of an import path

A part can join words with `.` and `-`, without spaces: `import github.com/acme/my-lib as lib;`. A word there can be a reserved one.

- Error: E0002

## Words

### R2735 The reserved words

`as` `bench` `break` `capability` `catch` `comptime` `continue` `contract` `defer` `derive` `else` `enum` `errdefer` `fail` `fails` `false` `fn` `for` `fuzz` `guard` `if` `impl` `import` `in` `is` `loop` `match` `mut` `none` `own` `parallel` `pub` `quote` `return` `scope` `select` `self` `Self` `spawn` `struct` `subscript` `test` `trait` `true` `try` `type` `using` `val` `where` `while` `with` `yield`

- Error: E0002
- See: R0118, R0119

### R2736 Some words are special in one place only

Elsewhere, they are ordinary names.

| Word | Where |
|---|---|
| `requires`, `ensures` | after the signature of a function |
| `old`, `result` | in `ensures` |
| `invariant` | in a struct |
| `group` | after `test` |
| `any` | after `in` in a property test |
| `timeout`, `race` | before a block |
| `after`, `default` | in an arm of `select` |
| `pkg` | in `pub(pkg)` |
| `context` | after an expression with `try` |
| `measure` | in a `bench` |

### R2737 Words of other languages are ordinary names

`async` `await` `class` `extends` `macro` `unsafe` `gen` `actor` `effect` `static` `const` `let` `var` `inout` `sink` `dyn` `and` `or` `not`

### R2738 A form of another language is an error that helps

| Written | In Tsootr |
|---|---|
| `let x = 1`, `var x = 1` | `val x = 1`, or `mut x = 1` if it changes |
| `if let some(x) = value` | `if value is some(x)` |
| `static X = 1`, `const X = 1` | `val X = 1` outside functions |
| `static fn` | a function without `self` in an `impl` |
| `class A` | `struct A`, `impl A` and `trait` |
| `struct A extends B` | a field of type `B`, or a `trait` |
| `trait A extends B` | `trait A: B` |
| `async fn`, `await f()`, `f().await` | `fn` and `f()` |
| `async { … }` | `spawn { … }` in a `scope` |
| `actor A` | a task that receives from a channel |
| `effect A` | `capability trait A` |
| `macro a` | a function, a `comptime` function or a `derive` |
| `gen fn` | a type that implements `Iterator` |
| `unsafe { … }`, `unsafe fn` | nothing, or `@system` in system code |
| `inout x: T`, `sink x: T` | `mut x: T`, `own x: T` |
| `dyn Shape` | `Shape` |
| `a and b`, `a or b`, `not a` | `a && b`, `a \|\| b`, `!a` |

- Error: E0001

### R2739 `bench` and `fuzz` aren't checked yet

- Lint: `unchecked-block`
- Planned: running them.
