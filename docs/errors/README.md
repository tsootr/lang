# The errors of Tsootr

Every error code that the compiler reports: what it means, what the message looks like, and how to repair the program. `tsootr explain E0302` prints the same entry. Each entry names the [rules](../rules/README.md) that the program breaks.

The first two digits are the concern, as in the numbers of the rules. A code is never used again: one that isn't reported any more keeps its entry, with a note.

| Codes | Concern | Page |
|---|---|---|
| `E03xx` | memory | [03-memory.md](03-memory.md) |

The other codes are still in [diagnostics](https://github.com/tsootr/reference/blob/main/diagnostics.md). They move here together with their rules.
