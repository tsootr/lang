# RXXXX A title that says the rule in a few words

- Topic: Memory / Copies
- Stability: draft
- Since: 0.0.2
- Errors: EXXXX

## Rule

The rule, complete: a reader needs no other page to know what is allowed. It makes one claim, so that one example can show it.

## Exceptions

- The rules that take something away from this one.

## Examples

Accepted:

```tsootr
val a = 1;
println(a);
// Output: 1
```

Rejected (E0201):

```tsootr compile_fail E0201
val a: Str = 1;
```

## Verification

Only for a rule that no example shows: where its test is, or why there is none.

## Notes

Special cases, and what isn't built yet. Not binding.

## Rationale

Why the rule exists, where it isn't obvious. Not binding.

## See also

- The pages that are needed to understand this one.

## History

- 0.0.2: added.
