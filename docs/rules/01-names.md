# Names: files, statements, variables and scopes

How the text of a program is divided into statements, how things are named, and where a name can be used. The [reference](../reference/names.md) explains these rules with examples. Which tokens and forms exist is in the [grammar](../reference/grammar.md).

## Source files

### R0101 A source file is UTF-8 text

The name of a source file ends in `.tsr`.

### R0102 There is one layout

The layout that `tsootr fmt` produces is the only accepted one: indentation by 4 spaces, lines of about 100 columns at most, and a comma after the last item of a list that has several lines. `tsootr fmt --check` fails on any other layout.

- See: the [rules of the layout](31-layout.md)
- Why: nobody has to discuss or learn a style, and a change shows only what changed.

## Statements

### R0103 A statement ends with `;`

This holds for declarations with `val` and `mut`, assignments, expressions, `return`, `fail`, `break`, `continue`, `defer expr;` and `import`, and for items without a block: `val X = …;`, `type T = …;`, `fn f(x: Int) -> Int => x * 2;`, `contract c(n: Int) = n > 0;` and the signature of a method in a trait.

- Error: E0002
- Except: R0104, R0108

### R0104 A statement that ends with a block needs no `;`

These are `if`, `match`, `for`, `while`, `loop`, `scope`, `using`, `guard … else { }`, `defer { }`, and items that end with `}`.

### R0105 A declaration ends with `;` also after a block

In `val y = if c { 1 } else { 2 };`, the `;` belongs to the declaration.

- Error: E0002

### R0106 The value of a block is its last expression

The last expression of a block, written without `;`, is the value of the block.

### R0107 A block that ends with `;` has the value `()`

- Error: E0201, where another value is expected

### R0108 Where `()` is expected, the last `;` may be left out

When the expected type of a block is `()`, its last expression is treated as a statement, whatever its type is.

### R0109 Commas separate the parts of a list

They stand between the fields of a struct, the variants of an enum, the arms of `match`, `select` and `catch`, arguments, the items of a list, and the fields of a struct literal.

- Error: E0002
- Except: R0111

### R0110 A comma may follow the last part

This holds for every list of R0109.

### R0111 The comma after an arm with a block is optional

An arm whose body is a block `{ … }` needs no comma after it.

## Identifiers

### R0112 An identifier has letters, digits and `_`

It matches `[A-Za-z_][A-Za-z0-9_]*`.

- Error: E0002

### R0113 The style of a name says what it names

| Kind | Style |
|---|---|
| types, traits, enum variants | `UpperCamel` |
| functions, variables, parameters, fields, modules | `snake_case` |
| constants, which are declared with `val` outside functions | `SCREAMING_SNAKE` |
| type parameters | a single capital letter or `UpperCamel` |

A `_` at the start doesn't count.

- Error: E0126
- Except: R0115
- Why: a reader sees what a name stands for without looking it up.

### R0114 What a function declares is a variable

A `val` inside a function has the style of a variable, also when its value is known at compile time. So has a parameter that is `comptime` or has the type `Type`.

- Error: E0126

### R0115 Four variants and the tags of templates are in lower case

The variants `some`, `none`, `ok` and `err` of the standard library are in lower case. A type that implements `TemplateFormat` is the tag of a [template literal](../std/template.md), and its name is in `snake_case`.

### R0116 A name that starts with `_` is unused on purpose

### R0117 `_` alone discards a value

It declares nothing, and it can't be read.

- Error: E0124

### R0118 A reserved word isn't an identifier

- Error: E0002
- Except: R0119
- See: R2735

### R0119 A reserved word can name a function, a method or a field

Such a name is always written after `.` or `?.`, or with a `:` after it in a struct literal, a pattern or an argument: `Token { type: 1 }`.

- Error: E0002

## Variables

### R0120 `val` and `mut` declare a variable

A variable declared with `val` keeps its value. One declared with `mut` can change.

### R0121 A declaration has a value or a type

A declaration without a value writes the type: `val x: Int;`.

- Error: E0218
- See: R0376

### R0122 A declaration without a value declares one name

It can't have a pattern.

- Error: E0208

### R0123 Only what is declared as changing is assigned again

These can't be assigned: a `val` that has a value, an imported name, a constant, the name of a function, the variable of a `for` loop, and a parameter without `mut` or `own`.

- Error: E0120
- Except: R0247, R0377

### R0124 A parameter with `mut` or `own` can be assigned

- See: R0337, R0342

### R0125 Nothing inside a `val` changes

Nothing that is reachable from a `val` can be changed: no field, no element, and nothing inside them.

- Error: E0120
- Except: R0126

### R0126 A type that guards its value changes it through a `val`

The methods of `Mutex`, `RwLock`, `Atomic` and `CheckedPtr` that change the value take `self` read-only, so they work on a `val`.

- See: R2028

### R0127 Nothing inside a constant changes

- Error: E0120

### R0128 Only a declared variable can be assigned

`x = e` never declares `x`.

- Error: E0122
- Why: a mistyped name can't become a new variable.

### R0129 Only a variable or a part of one can be assigned

On the left of `=` stands a variable, a field or an element of one. `f() = 3` is an error.

- Error: E0120

### R0130 A variable has the type of its value

The type of a variable is inferred from its value when it isn't written.

### R0131 Later uses complete a type

Where the value leaves a part of the type open, later uses in the same function decide: after `mut xs = [];`, the call `xs.push(1)` makes `xs` a `List<Int>`.

### R0132 A type that nothing decides is an error

This holds for the type of a variable, of any other value, and for a type argument.

- Error: E0218

### R0133 Some uses need the type at once

The type of a value must be known where it stands before `.name`, `?.name`, `+` or `[…]`, where it is called, where a `for` goes through it, and where a pattern takes it apart. Later uses don't help there.

- Error: E0218

### R0152 The parts of an expression are looked at from left to right

What is known about a type at a part comes from the expected type and from the parts before it. So `app("abc", fn(x) => x.len())` is right, and `app(fn(x) => x.len(), "abc")` isn't, because the type of `x` isn't known yet at `x.len()`. The first item of a list decides its type.

- Error: E0218, E0201
- Why: with one simple order, the reader finds the types as the compiler does.

### R0153 A result that nothing uses can be `()`

When a call is a statement, its result is a type parameter, and nothing decides this parameter, then it is `()`. So `make();` is right for `fn make<T: Default>() -> T`. For a result such as `List<T>` it is an error.

- Error: E0218

### R0134 Signatures and fields write their types

The types of parameters, results and struct fields are always written.

- Error: E0002
- See: R0401

## Scopes

### R0135 A variable exists until the end of its block

It exists from the end of its declaration to the end of the enclosing block. So `val b = b + 1;` can't use the new `b`.

- Error: E0121

### R0136 A visible name of the function can't be declared again

A name that is visible from an enclosing block of the same function can't be declared a second time, by any declaration, parameter, loop or pattern. A name that starts with `_` can.

- Error: E0123
- Why: a name means one thing in a place, and `val x = …` can't be mistaken for an assignment.

### R0137 Blocks beside each other can use the same name

### R0138 A declaration can hide a name of the prelude

The item of the prelude isn't available in the scope of the declaration.

- Why: the prelude can grow without breaking programs that already use a name.

### R0139 An error says what a name hides

When a name that hides an item of the prelude is used in a way that doesn't fit its type, the error says what it hides.

- Error: E0201, E0204, E0205

### R0140 Outside functions there is only `val`

A `mut` outside a function is an error: there are no global variables that change.

- Error: E0002
- Why: what a function can change is in its signature.

### R0141 The value of a constant is computed at compile time

- Error: E1302, when the computation fails

### R0142 Where a name is looked up

A name is looked up in this order, and the first place that has it decides:

1. the enclosing blocks, from the innermost outwards;
2. the items of the module and the imports of the file;
3. the prelude.

### R0143 A name that isn't found is an error

The message suggests a similar name in scope.

- Error: E0124

### R0144 A name must refer to the right kind of thing

A function can't stand where a type is expected, nor a type where a value is.

- Error: E0124

## The entry point

### R0145 A program starts with `main`

### R0146 `main` returns nothing

Its return type is `()`, or `Never` when it doesn't end by itself.

- Error: E0125

### R0147 `main` may fail

It may have a `fails` clause. When it fails, the error is printed, and the process exits with status 1.

### R0148 `main` takes nothing or the arguments

It has no parameter, or one for the arguments of the command line: `fn main(args: List<Str>)`.

- Error: E0125

### R0149 `main` is an ordinary function

It has no type parameters, and isn't a `comptime fn`.

- Error: E0125

### R0150 `main` holds the capabilities of the program

These are the ones that its `with` clause names, or every standard one when it has no such clause.

- See: [the rights of a program](10-capabilities.md#the-rights-of-a-program)

### R0151 `main` names only standard capabilities

A capability that the program declares itself can't stand in the `with` clause of `main`, because no system provides it.

- Error: E0125
