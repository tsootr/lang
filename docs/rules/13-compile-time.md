# Compile-time code and attributes

What runs while a program is compiled: `comptime`, reflection, derives, attributes and template literals. The [reference](../reference/compile-time.md) explains these rules with examples.

## `comptime`

### R1301 `comptime e` is evaluated during compilation

The value of a `val` of a module is, too. `return`, `break` and `continue` can't leave a `comptime` expression.

- Error: E0207

### R1302 What compile-time code can name

It uses the names of the module, `comptime` parameters, lengths, and names that it declares itself.

- Error: E0410

### R1303 Any function without capabilities can run during compilation

A `comptime fn` can't have a `with` clause.

- Error: E1001
- Why: a build gives the same result everywhere.

### R1304 `comptime.embed_file` puts a file into the program

It gives the text as a `Str`, and `comptime.embed_bytes` gives any file as `Bytes`. The path is written as a text without values, and starts at the directory of `tsootr.toml`. The file is in the package, and for `embed_file` it is UTF-8. `comptime` has no other functions.

- Error: E1309, E0204

### R1305 Compile-time code has a budget of steps

Each evaluation starts with the whole budget, `comptime_steps` in `tsootr.toml`. A large text, list or array counts as many steps.

- Error: E1303
- Why: a compilation ends, and doesn't use up the memory.

### R1306 `comptime assert` is checked during compilation

In a function with `comptime` parameters, it is checked for each copy, and the error is at the call.

- Error: E1302

### R1307 `if comptime` compiles one branch

- See: R1308

### R1308 Both branches of `if comptime` are checked

- Error: E0201
- Why: whether a program is correct doesn't depend on the target.

### R1309 A panic during compilation is an error

So is an error that `try` passes out of a constant or a `comptime` expression. The message shows the functions that were running.

- Error: E1302

### R1310 A constant can't change

- Error: E0120

### R1311 What a constant can't contain

Its type has no `CheckedPtr`, `SharedPtr`, `SyncSharedPtr`, `WeakPtr`, closure, trait type or `Type`, nothing with `Drop`, and nothing that keeps a capability. The same holds for the value of a `comptime` expression.

- Error: E1304
- Why: a constant is never destroyed, and every use sees the same value.

### R1312 A constant isn't too deep

It has at most 1000 values inside each other.

- Error: E1304

### R1313 A `comptime fn` runs only during compilation

It is called by a `comptime` expression, a constant, a derive or another `comptime fn`.

- Error: E1307

### R1314 A constant doesn't need itself

Not through other constants or functions either. The same holds for a `comptime` expression.

- Error: E1305

### R1315 `comptime` expressions aren't too deep

At most 100 need each other in a row.

- Error: E1305

## Reflection

### R1316 The name of a type is a value of `Type`

This is so in compile-time code, where a `Type` is expected. The name of a trait is one, too. In a generic function, `T` is the type of this copy. A generic type needs its type arguments: `List<Int>`.

- Error: E0201

### R1317 Types are values only during compilation

A program can't use a `Type`, nor a function that takes one.

- Error: E1307

### R1318 What a `Type` can tell

| Member | Value |
|---|---|
| `name()` | the name without type arguments |
| `kind()` | `.Struct`, `.Enum`, `.Trait`, `.Primitive`, `.Tuple`, `.Array` or `.Function` |
| `fields()` | the fields of a struct, in order; empty for others |
| `variants()` | the variants of an enum, in order; empty for others |
| `args()` | the type arguments |
| `package()` | the name of the package that declares it |
| `implements(Trait)` | whether it has the trait |
| `attributes()` | the names of its attributes, in order |

### R1319 What is a primitive type

The numbers, `Bool`, `Char`, `Duration`, `()` and `Never`.

### R1320 A `Type` can be compared and shown

Two are equal when they are the same type with the same arguments. `Type` has `Eq`, `Copy`, `Show` and `Debug`, and is shown with its arguments: `List<Int>`.

### R1321 What a `Field` can tell

`name`, `ty`, `is_pub` and `has_default`. A positional field is named `0`, `1` and so on.

### R1322 `f.default()` gives the code of a default value

It panics when the field has none.

- Error: E1302

### R1323 What a `Variant` can tell

`name` and `fields`. `v.pattern()` gives the code of a pattern that binds each field to its name, and positional ones to `_0`, `_1` and so on.

### R1324 `doc()` gives the text of the documentation

A type, a field and a variant have it. It is the text of the `///` lines without the `///` and one space, and `""` without any.

## Derives

### R1325 `derive` declares a derive

`derive Name(ty: Type) -> Impl { … }`. Its body runs during compilation and gives the code of `impl` blocks.

- Error: E1306, E0002

### R1326 The names of derives are only in `@derive`

A name there means a derive, and a name elsewhere never does.

- Error: E0124
- See: R1204

### R1327 The derives of the standard library need no import

A derive of the module with the same name hides them.

### R1328 `@derive(A, B)` runs each derive for a type

It stands on a struct, an enum or a trait. The derive gets the type or trait as `ty`. Each is listed once.

- Error: E1301

### R1329 A derive gives only `impl` blocks

It can't change the declaration, nor add others.

- Error: E1306

### R1330 The code of a derive is checked like written code

An error shows the derive and the type.

- Error: E0201

### R1331 Names in the code of a derive

They are looked up in the module of the derive, and then in that of the type.

### R1332 A derive doesn't see the code of other derives

It sees written `impl` blocks, and those of the derives in the compiler: `Eq`, `Ord`, `Hash`, `Show`, `Debug`, `Copy`, `Plain`, `Default` and `Error`.

- Error: E0204
- Why: no derive can wait for another.

### R1333 A derive for a generic type gets its parameters

They are added, with their bounds, to an `impl` that has none of its own. When it is for a trait without type arguments, each parameter needs this trait as well.

- Error: E0604

### R1334 `tsootr expand` shows the code of the derives

## Code in a `quote`

### R1335 `quote { … }` is code as a value

Its type is `Code`. `Impl` is another name for `Code`, for the result of a derive.

### R1336 The code in a `quote` isn't checked there

Only its brackets are balanced. It is checked when a derive gives it back.

- Error: E0002, E1306

### R1337 `{` without a space inserts a value

`{ty}` stands for the value of `ty`. A `{` before a space, a line break or `}` is a brace of the code. In a text, `{ty}` stays as it is, and belongs to the text.

- See: R3148

### R1338 What an inserted value becomes

| Value | Code |
|---|---|
| `Code` | the code |
| `List<Code>` | the items, one after the other |
| `Type` | this type, whatever its name means there |
| number, `Bool`, `Char`, `Str`, `Duration`, `()` | a literal; a negative number is in parentheses |
| tuple, array, `List`, `Option`, struct, enum | an expression that makes the value |

Another value, such as a closure or a `Map`, makes the derive panic.

- Error: E1302

### R1339 `ident(text)` makes a name

It panics when the text isn't an identifier.

- Error: E1302

### R1340 `quote` runs only during compilation

- Error: E1307

## Attributes

### R1341 An attribute stands before what it describes

That is an item, a variant, a field, a block or an `impl`, but not a parameter.

- Error: E1301

### R1342 The forms of an attribute

`@name`, `@name(value)` and `@name(a, b: c)`. A block holds several and means the same: `@{ name, name: value }`.

### R1343 An attribute is written once on a declaration

- Error: E1301

### R1344 The value of an attribute is a constant

### R1345 An attribute that nothing reads is an error

Either the compiler reads it, or a derive on the type.

- Error: E1301

### R1346 A wrong or missing value of an attribute is an error

- Error: E1301

### R1347 The attributes that the compiler reads

| Attribute | On | Rules |
|---|---|---|
| `@derive` | struct, enum, trait | R1328 |
| `@repr` | enum, struct | R0520, R0541, R1939 |
| `@open` | struct | R0513 |
| `@tailrec` | function | R0409 |
| `@no_alloc` | function | R2041 |
| `@must_use` | function | R1349 |
| `@deprecated` | item | R1350 |
| `@inline`, `@inline(never)`, `@cold` | function | R1348 |
| `@internal` | `pub` item | R1228, R1351 |
| `@skip`, `@only`, `@slow`, `@integration`, `@timeout`, `@flaky`, `@cases`, `@deterministic` | test | R2437 |
| `@extern`, `@blocking` | function without a body | R2501, R2522 |
| `@system`, `@supplies`, `@interrupt`, `@extern_callback` | system code | R1907, R2617, R2641, R1968 |
| `@builtin` | items of the standard library | R2207 |

On anything else, each of them is an error.

- Error: E1301

### R1348 `@inline` and `@cold` are advice

They never change what a program does.

### R1349 The result of a `@must_use` function is used

A call as a statement is an error, also with `try` or `catch`. `_ = f();` says that the result isn't needed.

- Error: E0222

### R1350 A use of something deprecated is reported

`@deprecated("text")` gives the text. A pattern and a struct literal aren't reported, because they have to name everything. Code that is deprecated itself isn't either.

- Lint: `deprecated`

### R1351 `@internal` stands only on something `pub`

- Error: E1301

### R1352 An attribute that isn't built yet is an error

- Error: E0003
- Planned: `@kernel`, `@tile_kernel`, `@tune`, `@multiversion` and `@secret`.
- Why: a program never does something else than it says.

### R1364 A function for a GPU has a mark

`@kernel` marks one that runs once for each thread of a launch, and `@tile_kernel` one that works on parts of a tensor.

- Planned: both, with the rules about what such a function can do.

## Attributes of derives

### R1353 A derive names its attributes in `attrs`

`attrs { name: Type = default }`. One without a default is required on the struct, or on each variant.

- Error: E1301

### R1354 The attributes of a derive are for its types

They stand on a type that lists the derive, and on its variants and fields.

- Error: E1301

### R1355 How the value of an attribute is written

| Type | Value |
|---|---|
| `Bool` | a `Bool`; `@skip` alone means `true` |
| `Option<T>` | a `T` |
| `Field`, `Option<Field>` | the name of a field |
| `List<Field>` | names of fields: `[id, email]` |
| a struct with named fields | its fields by name: `(short: 'p', env: "PORT")` |
| any other type | a constant |

In the form for a struct, `positional` alone means `positional: true`, and a field with a default can be left out.

- Error: E1301

### R1356 `attr` reads an attribute

`ty.attr(name)`, `f.attr(name)` and `v.attr(name)` give the value, or the default. `has_attr(name)` says whether it is written.

### R1357 Only the body of the derive reads its attributes

`attr` and `has_attr` can't be called in another function, and their argument is a text that `attrs` declares.

- Error: E1301

## Template literals

### R1358 A tag before a text makes a template literal

`html"…"`. The tag names a type that implements `TemplateFormat`, or a module with such a type of the same name: after `import std/term;`, `term"…"` is one.

- Error: E0124, E0604
- See: [std/template](../std/template.md)

### R1359 The text of a template is checked during compilation

The `parse` of the format gets the text, and for each `{value}` its place, its type and its format. Its error is at that place in the literal. Its result, the plan, is a constant.

- Error: E1308

### R1360 The values of a template have the type of its format

A value of the type `Value` of the format stays as it is. One with `Value: From<T>` is converted. Any other becomes text if `Value` has `From<Str>`, and is an error otherwise.

- Error: E0604

### R1361 A value with a format becomes text

`{x:.1}` does, whatever the type of `x`.

### R1362 `build` makes the value of the literal

It runs in the program, with the plan and the values, which are evaluated from left to right.

### R1363 A template literal isn't a `Str`

A `Str` isn't accepted for one either.

- Error: E0201
- Except: a text that is written there, if the type has `From<Str>`.
- Why: a text from elsewhere could contain code.
