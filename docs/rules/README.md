# The rules of Tsootr

Every rule of the language, with a number. A rule is stated here and nowhere else: the [reference](../reference/) explains the rules and shows examples, the [errors](../errors/) say what to do when one is broken, and both name the rule by its number. Where another page disagrees with a rule, the rule is right.

## Concerns

The first two digits of a number are its concern. Where a concern has error codes, both start with the same digits: `R03xx` and `E03xx` are about memory.

| Numbers | Concern | Page |
|---|---|---|
| `R01xx` | names: files, statements, variables and scopes | [01-names.md](01-names.md) |
| `R02xx` | expressions and control flow: order, conditions, patterns, loops, indexing | [02-expressions.md](02-expressions.md) |
| `R03xx` | memory: owning, copying, moving and borrowing values | [03-memory.md](03-memory.md) |
| `R04xx` | functions: declarations, arguments, closures, function types | [04-functions.md](04-functions.md) |
| `R05xx` | structs, enums, methods, and the layout of a type | [05-types.md](05-types.md) |
| `R06xx` | traits: implementations, the choice of a method, traits as types | [06-traits.md](06-traits.md) |
| `R07xx` | errors: optional values, `fails`, `try`, `catch`, `Result`, panics | [07-errors.md](07-errors.md) |
| `R09xx` | tasks: scopes, what a task uses, `Send`, cancelling, channels, parallel loops | [09-tasks.md](09-tasks.md) |
| `R10xx` | capabilities: requiring and providing them, the rights of a program | [10-capabilities.md](10-capabilities.md) |
| `R12xx` | modules, imports, visibility and packages | [12-modules.md](12-modules.md) |
| `R13xx` | compile-time code, reflection, derives, attributes, template literals | [13-compile-time.md](13-compile-time.md) |
| `R17xx` | contracts: conditions, invariants, checking, the report | [17-contracts.md](17-contracts.md) |
| `R19xx` | the system layer: marks, addresses, layouts, the order of accesses | [19-system-layer.md](19-system-layer.md) |
| `R20xx` | memory: the life of a value, from its destruction to shared values and functions that don't allocate | [20-life-of-a-value.md](20-life-of-a-value.md) |
| `R21xx` | literals, numbers and operators | [21-numbers-and-operators.md](21-numbers-and-operators.md) |
| `R22xx` | built-in types: what they implement, how they are shown, derives | [22-built-in-types.md](22-built-in-types.md) |
| `R23xx` | generics: type parameters, associated types, lengths | [23-generics.md](23-generics.md) |
| `R24xx` | tests: assertions, tables, properties, snapshots | [24-tests.md](24-tests.md) |
| `R25xx` | calling C | [25-calling-c.md](25-calling-c.md) |
| `R26xx` | programs without an operating system | [26-programs-without-a-system.md](26-programs-without-a-system.md) |
| `R27xx` | grammar: comments, literals, words, forms with two meanings | [27-grammar.md](27-grammar.md) |
| `R28xx` | the runtime: tasks, and the end of a program | [28-runtime.md](28-runtime.md) |
| `R29xx` | the tool `tsootr`: `tsootr.toml`, building, checking, lints | [29-tool.md](29-tool.md) |
| `R30xx` | versions, and what they promise | [30-versions.md](30-versions.md) |
| `R31xx` | the layout that `tsootr fmt` writes | [31-layout.md](31-layout.md) |

## An entry

```text
### R0326 Only an owner can give a value away

Moving out of something borrowed is an error.

- Error: E0303
- Except: R0327
- Why: the owner would be left without a value, and nothing in its code shows it.
```

1. The title is short. The text below it is the rule, complete: a reader needs no other page to know what is allowed.
2. An entry makes one claim, so that one test can show it.
3. These lines can follow, in this order:

| Line | Meaning |
|---|---|
| `Error:` | the [codes](../errors/) that report a program that breaks the rule |
| `Lint:` | the lint that reports it |
| `Except:` | the rules that take something away from this one |
| `See:` | rules that are needed to understand this one |
| `Planned:` | the compiler can't do it yet, and why |
| `Why:` | the reason for the rule, where it isn't obvious |

## Numbers

1. A number is never used again. A rule that is removed keeps its entry, which says since when it doesn't hold.
2. A new rule gets the next free number of its concern, and stands in the section where a reader looks for it. So the order of the numbers means nothing.
3. A concern that has used its 100 numbers gets a second range.
4. When the text of a rule changes, its meaning may change only as [versions and stability](30-versions.md#changes-of-the-core) allows.

## Tests

Every rule has an entry in the repository [tests](https://github.com/tsootr/tests), under its number, or a reason there why no test can show it. The word after the title there is made from the text of the rule. When a rule changes, `docs check` asks for a look at its tests, and prints the new word.
