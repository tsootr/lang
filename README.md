# The compiler in Tsootr

The place for a compiler of [Tsootr](https://github.com/tsootr/tsootr/blob/main/README.md) that is written in Tsootr itself. Nothing is here yet: the language comes first ([plan](https://github.com/tsootr/bootstrap/blob/main/docs/internals/plans/core-self-hosting-os.md#stage-h-the-compiler-in-tsootr)). Until then, [bootstrap](https://github.com/tsootr/bootstrap) has the compiler, written in Rust.

It will be a package like any other, and each of its parts a module:

```text
tsootr.toml
src/
  main.tsr
  syntax/      imported as `~/syntax`
```

## Licence

[MIT](LICENSE-MIT) or [Apache 2.0](LICENSE-APACHE), as you choose.
