# The errors of Tsootr

Every error code that the compiler reports: what it means, what the message looks like, and how to repair the program. `tsootr explain E0302` prints the same entry. Each entry names the [rules](../rules/README.md) that the program breaks.

The first two digits are the concern, as in the numbers of the rules. A code is never used again: one that isn't reported any more keeps its entry, with a note.

| Codes | Concern | Page |
|---|---|---|
| `E00xx` | the text of a program | [00-general.md](00-general.md) |
| `E01xx` | names | [01-names.md](01-names.md) |
| `E02xx` | types, expressions and patterns | [02-expressions.md](02-expressions.md) |
| `E03xx` | memory | [03-memory.md](03-memory.md) |
| `E04xx` | functions | [04-functions.md](04-functions.md) |
| `E06xx` | traits and generics | [06-traits.md](06-traits.md) |
| `E07xx` | failing functions | [07-errors.md](07-errors.md) |
| `E09xx` | tasks | [09-tasks.md](09-tasks.md) |
| `E10xx` | capabilities | [10-capabilities.md](10-capabilities.md) |
| `E12xx` | modules and packages | [12-modules.md](12-modules.md) |
| `E13xx` | compile-time code and attributes | [13-compile-time.md](13-compile-time.md) |
| `E14xx`, `E15xx`, `E16xx` | texts of HTML, wire formats and regular expressions | [14-formats.md](14-formats.md) |
| `E17xx` | contracts | [17-contracts.md](17-contracts.md) |
| `E19xx` | system code and calls of C | [19-system-layer.md](19-system-layer.md) |
