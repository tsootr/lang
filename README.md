# The standard library of Tsootr

The sources of the standard library, written in [Tsootr](https://github.com/tsootr/tsootr/blob/main/README.md): one folder for each module. The `tsootr` program contains them, so nobody has to install them.

What each module offers is described in [std-docs](https://github.com/tsootr/std-docs/blob/main/README.md). Some of the modules described there aren't written yet.

`runtime/` and `sys/` belong to the compiler: programs can't import them.

## Tests

The compiler in [bootstrap](https://github.com/tsootr/bootstrap/blob/main/README.md) tests the library, and has this repository as a submodule. There are no checks here.

## Licence

[MIT](LICENSE-MIT) or [Apache 2.0](LICENSE-APACHE), as you choose.
