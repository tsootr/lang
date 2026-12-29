# Modules and packages

How a program is divided into files, modules and packages, and what each can see of the others. The [reference](../reference/modules.md) explains these rules with examples.

## Modules

### R1201 A module is a directory

Every `.tsr` file in it belongs to the module, and all of them share their names. Nothing declares a module: its path is that of the directory.

### R1202 The order of declarations doesn't matter

A declaration can be used above the place where it stands.

### R1203 A name is declared once in a module

This holds for all its files together.

- Error: E1210
- Except: R1204

### R1204 Derives have names of their own

A derive and another declaration can have the same name.

## Imports

### R1205 An import is at the top of a file and holds for it alone

No other declaration stands before it.

- Error: E0002

### R1206 How the path of an import starts

| Start | Means |
|---|---|
| `std/` | the standard library |
| `~` | the directory `src/` of this package |
| the name of a package | a dependency in `tsootr.toml` |

Names of directories follow. Any other start is an error.

- Error: E1205

### R1207 The imported module exists

A module exists when its directory contains a `.tsr` file.

- Error: E1206

### R1208 `import a/b;` binds `b`

The items of the module are then `b.item`.

- See: R0632

### R1209 `as` gives another name

`import a/b as c;` binds `c` and not `b`. It works for an item as well: `import a/b.{C as D};`.

### R1210 A module whose name isn't an identifier needs `as`

- Error: E1211

### R1211 `import a/b.{C, d};` binds items

It binds `C` and `d`, and not the module. `import ~.{C};` takes them from the root module.

### R1212 An imported item exists

- Error: E1207

### R1213 A package imports its own modules with `~`

Its own name at the start of a path is an error.

- Error: E1201

### R1214 How messages name a module

Errors write `~/users` for a module of this package, and the full path for others. A stack trace writes the last part and the item: `users.find`.

### R1215 No import is relative, and none takes everything

There is no path from the current file, and no form that binds all items of a module.

### R1216 An import that the file doesn't use is an error

The import of a trait, or of a module with traits, is used when the file calls a method with the name of one of theirs. The same word as the name of something else, such as a field or a variable, isn't a use. An import whose list is empty, `import ~/users.{};`, is never used.

- Error: E1208
- Except: R1219

### R1217 Modules don't import each other in a circle

The error shows the circle. A module that imports itself is one.

- Error: E1209
- Except: R1218

### R1218 The imports of `*_test.tsr` files don't count for a circle

- Why: tests are compiled after the module that they test.

### R1219 A module of the prelude can be imported

`import std/log;` changes nothing and is never reported. `import std/log as l;` adds the name `l`.

- See: R2206

### R1220 An import can hide a name of the prelude

This is no error and gives no warning.

- See: R0138

### R1221 A name is bound once in a file

Two imports can't bind the same name, and an import can't bind the name of an item of the module.

- Error: E1210

## Visibility

### R1222 Who can see an item

| Written | Visible in |
|---|---|
| nothing | its module |
| `pub(pkg)` | its package |
| `pub` | every package |

Using it elsewhere is an error.

- Error: E1202

### R1223 The members of an `impl` have a visibility of their own

Methods, functions, constants and subscripts are private by default, also when the type is `pub`.

- Error: E1202
- See: R0504

### R1224 The members of a trait are as visible as the trait

So `pub` can't stand before them.

- Error: E0002

### R1249 A declaration in a function has no `pub`

Only this function sees it.

- Error: E0002

### R1225 An implementation is visible where its trait and its type are

### R1226 A private method hides nothing outside its module

Where it can't be seen, the method of a trait with the same name is found.

### R1227 A signature uses only types that its users can see

A type in the signature is at least as visible as the item. For a struct, this is about the fields that can be seen. A method counts as at most as visible as its type.

- Error: E1202
- Why: the users of the item couldn't name the type.

### R1228 `@internal` leaves a `pub` item out of the documentation

Its visibility doesn't change.

- Planned: `tsootr doc` doesn't exist yet.

### R1229 The files in `tests/` see only what is `pub`

### R1230 A directory in `tests/` is a module for tests

Its files share their names. No other module can import it.

### R1231 A directory in `tests/` with a `tsootr.toml` is a package of its own

## Packages

### R1232 A package is a directory with `tsootr.toml`

It has a library, one or more programs, or both.

### R1233 The name of a package is a path

It looks like an address: `github.com/acme/billing`.

### R1234 A build takes the lowest version that is enough

`tsootr.lock` records the versions and the hashes of their contents.

- Planned: packages can't be downloaded yet.

### R1235 Two major versions are two packages

`stripe` and `stripe/v2` can be used together. A build has at most one version of each.

- Planned: packages can't be downloaded yet.

### R1236 Installing a package runs none of its code

Code is generated only by `comptime`, which has no capabilities.

### R1237 The packages of a workspace share a lock file and a cache

- Planned: packages can't be downloaded yet, and there is no cache.

### R1250 Each member of a workspace has a package

A member that ends with `/*` names at least one. This also holds if the workspace is a package itself.

- Error: E1204

### R1238 `path` names the directory of a dependency

It is seen from the `tsootr.toml` that lists it. The dependency is listed with the name that it gives itself, and its version fits the `version` next to `path`, if there is one.

- Error: E1204

### R1239 A dependency without `path` can't be used yet

- Error: E1205
- Planned: packages can't be downloaded yet.

### R1240 Packages don't depend on each other in a circle

- Error: E1204

### R1241 A build has one package of each name

- Error: E1204

### R1242 A program contains what its dependencies need

That is their code, the files that they embed and the C libraries that they name, but not their tests and programs.

### R1243 Lints of a dependency aren't reported

Its errors are.

### R1244 Only tests use `[dev-dependencies]`

- Error: E1205

### R1245 The users of a package don't need its `[dev-dependencies]`

## Editions

### R1246 The `edition` of a package fixes its syntax

It also decides which lints are errors by default. A lint that only warns can come with any [version](30-versions.md#changes-of-the-core).

### R1247 A compiler knows every edition

Packages of different editions work together in one program.

### R1248 The prelude grows only with an edition

A package keeps the prelude of its edition.
