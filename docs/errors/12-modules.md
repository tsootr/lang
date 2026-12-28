# Errors about modules and packages

The rules are in [modules and packages](../rules/12-modules.md).

### E1201

A package imports one of its own modules through its package name instead of `~`.

```text
error[E1201]: a package imports its own modules with `~`
```

`tsootr fix` rewrites the import.

- Rules: R1213
- Example: [chapter 10](https://github.com/tsootr/book/blob/main/10-modules-and-packages.md#importing-your-own-modules-)

### E1202

An item or a struct field is used outside the places that can see it: a private field is read, set or given in a struct literal in another module, or an item without `pub` is named from another module.

```text
error[E1202]: field `email` of `User` is private to module `~/users`
  help: add `pub` to the field `email`, or `@open` to the struct `User`
```

For a tuple struct, built as `T(…)` or read as `.0`, the help suggests only `@open`, because a positional field can't be marked `pub`:

```text
error[E1202]: the field of `Email` is private to module `~/users`
  help: add `@open` to the struct `Email`, or use a function of `~/users` such as `Email.parse`
```

A signature that more places can see than a type in it is the same error, because its users couldn't name that type:

```text
error[E1202]: `make` is `pub`, but it uses `Hidden`, which is private to module `~/users`
  help: add `pub` to `Hidden`, or let fewer places see `make`
```

The `@open` suggestion appears only when the struct has no `invariant`. If the field is private on purpose, use a function of its module instead, such as a constructor.

- Rules: R0232, R0504, R0508, R1222, R1223, R1227
- Example: [chapter 10](https://github.com/tsootr/book/blob/main/10-modules-and-packages.md#visibility)

### E1203

`@open` used where it can't apply: on a struct without `pub` or `pub(pkg)`, on a struct with a field that has its own visibility modifier, or on a struct that declares an `invariant`.

```text
error[E1203]: `@open` struct `Range` declares an invariant
  help: an open field can be set from any module, so the invariant can't be kept; remove `@open` and make the fields private
```

- Rules: R0514
- Example: [chapter 5](https://github.com/tsootr/book/blob/main/05-structs-and-enums.md#field-visibility)

### E1204

`tsootr.toml` isn't valid: it isn't valid TOML, a required field is missing, a value has the wrong type or form, a section, a field or a [lint](https://github.com/tsootr/reference/blob/main/cli.md#lints) is unknown, a `[[bin]]` names a `main` file that doesn't exist or doesn't declare `main`, or two of them have the same name.

```text
error[E1204]: unknown field `editon` in `[package]`
  help: did you mean `edition`?
```

- Rules: R1238, R1240, R1241
- Rules without a number yet: [tsootrtoml](https://github.com/tsootr/reference/blob/main/cli.md#tsootrtoml)

### E1205

An import path starts with a name that is neither `std`, `~` nor a package listed in `[dependencies]` or `[dev-dependencies]`. The same code is reported when a file that isn't a test imports a package of `[dev-dependencies]`, and for a package without a `path`, whose code can't be downloaded yet.

```text
error[E1205]: no package `stripe` in the dependencies of this package
  help: add it to `[dependencies]` in `tsootr.toml`
```

- Rules: R1206, R1239, R1244

### E1206

An import path names a module that doesn't exist: no directory at that path contains `.tsr` files.

```text
error[E1206]: no module `~/user` in this package
  help: did you mean `~/users`?
```

The lowercase names of the prelude, such as `log`, stand for modules of the standard library, so using one whose module doesn't exist gives the same error.

- Rules: R1207

### E1207

A name listed in an import, `import path.{Name}`, isn't an item of that module.

```text
error[E1207]: no item `Usr` in module `~/users`
  help: did you mean `User`?
```

- Rules: R1212

### E1208

An import that nothing in the file uses. The import of a trait, or of a module that declares one, is used when the file calls a method with the name of one of its methods. `tsootr fmt` removes an unused import.

```text
error[E1208]: unused import `json`
```

Importing a module that the prelude already provides, such as `import std/log;`, is never reported.

- Rules: R1216

### E1209

The modules of a package import each other in a cycle. The message lists the cycle, with the import that closes it.

```text
error[E1209]: import cycle: ~/billing -> ~/users -> ~/billing
  help: move what both modules need into a third module that both import
```

A module that imports itself is the shortest cycle; its items can be used in all its files without an import. Imports in `*_test.tsr` files don't count.

- Rules: R1217

### E1210

A name is declared twice: two items of one module have the same name, two fields, variants, methods, constants or associated types of one type or trait do, two type parameters of one item do, a method has a type parameter with the name of one of its trait or `impl` block, an import binds a name that another import or an item of the module already binds in the file, two `subscript`s of one type have the same number of parameters, or two tests of one module have the same full name. A derive and an item that isn't a derive may share a name (R1204).

```text
error[E1210]: `area` is declared twice in this `impl` block
error[E1210]: `User` is declared twice in module `~/users`
  --> src/users/admin.tsr:3:12
  note: the other declaration is at src/users/user.tsr:5:12
```

- Rules: R0359, R0405, R0503, R0519, R0522, R0536, R0538, R0603, R1203, R1221, R2302
- Rules without a number yet: [test declarations](https://github.com/tsootr/reference/blob/main/testing.md#test-declarations)

### E1211

The last segment of an import path isn't an identifier, so the module needs a name given with `as`.

```text
error[E1211]: `zstd-sys` isn't a name a module can be bound to
  help: write `import github.com/acme/zstd-sys as zstd;`
```

- Rules: R1210
