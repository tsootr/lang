# The standard library

The sources, written in Tsootr: one folder for each module. What a module offers is described on its page in [docs/std](../docs/std/README.md). Some of the modules there aren't written yet.

`runtime/` and `sys/` belong to the compiler: programs can't import them.

`TSOOTR_STD` tells a compiler to use this folder, so a change here needs no new compiler. [bootstrap](https://github.com/tsootr/bootstrap/blob/main/README.md) has the tests of the library.
