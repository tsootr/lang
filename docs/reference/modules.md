# Modules and packages

How code is divided, and what each part sees of the others. This page explains the rules and shows one example for each idea. The exact rules are in [modules and packages](../rules/12-modules.md) (`R12xx`). To learn the subject from the beginning, read [chapter 10](https://github.com/tsootr/book/blob/main/10-modules-and-packages.md) of the book.

## Modules

A directory is a module, and all its files belong together (R1201):

```text
shop/
  tsootr.toml
  src/
    main.tsr          the root module, `~`
    users/
      user.tsr        the module `~/users`
      admin.tsr       the same module
      user_test.tsr   its tests
  tests/
    orders.tsr        sees only what is `pub`
```

So a file can be split without a change anywhere else. The order of the declarations doesn't matter either (R1202).

## Imports

```tsootr fragment
import std/http;                            // `http.Request`
import ~/users.{User};                      // `User`, from this package
import github.com/acme/zstd-sys as zstd;    // from another package, with another name
```

An import holds for its file (R1205). The start of the path says where the module is (R1206). What a file imports and doesn't use is an error (R1216), so the imports always show what a file depends on.

Modules can't import each other in a circle (R1217). What two of them need goes into a third. Their tests can, because they are compiled later (R1218).

## Visibility

An item is visible in its module unless it says more: `pub(pkg)` for the package, `pub` for everybody (R1222). Fields and methods have their own visibility (R0504, R1223).

```tsootr fragment
pub struct Account {
    pub owner: Str,
    balance: Int,           // only this module can change it
}
impl Account {
    pub fn open(owner: Str) -> Account => Account { owner, balance: 0 };
    fn check(self) -> () {}
}
```

A signature can't use a type that its users can't see (R1227).

## Packages

A directory with `tsootr.toml` is a package (R1232). Its name looks like an address (R1233). A dependency is another directory for now (R1238), because packages can't be downloaded yet (R1239).

What only the tests need is listed under `[dev-dependencies]` (R1244), and the users of the package don't need it (R1245).

A package chooses an `edition`, and keeps its syntax and its prelude when the language moves on (R1246, R1248).
