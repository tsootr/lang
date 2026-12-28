# The compiler in Tsootr

The place for a compiler of [Tsootr](https://github.com/tsootr/tsootr/blob/main/README.md) that is written in Tsootr itself, and for the documents that define the language. The compiler doesn't exist yet ([plan](https://github.com/tsootr/bootstrap/blob/main/docs/internals/plans/core-self-hosting-os.md#stage-h-the-compiler-in-tsootr)). Until then, [bootstrap](https://github.com/tsootr/bootstrap) has one, written in Rust.

| Folder | What is in it |
|---|---|
| [docs/rules/](docs/rules/README.md) | every rule of the language, with a number |
| [docs/errors/](docs/errors/README.md) | every error code, with the rules behind it |
| [docs/reference/](docs/reference/) | the explanation of the rules, with examples and tables |

So far, these pages have the rules about names, expressions, numbers and operators, memory, functions, types, traits, generics, errors, capabilities, modules and contracts. The others are in the [language reference](https://github.com/tsootr/reference/blob/main/README.md), and move here one after the other.

## Licence

[MIT](LICENSE-MIT) or [Apache 2.0](LICENSE-APACHE), as you choose.
