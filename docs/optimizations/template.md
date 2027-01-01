# ZXXXX A title that says what changes

- Topic: Passes of the optimiser
- Name: short-name
- Stability: draft
- Status: planned
- Since: 0.0.2
- Level: release
- Guarantee: permitted
- Targets: all
- Rules: R2914

## Transformation

What is replaced with what.

## Conditions

1. Everything that has to be true before it applies.

## When it must not apply

- The dangerous cases. Each has a test.

## Preserved behaviour

Why no program notices it: output, panics, their places, and the order of destruction.

## Example

```tsootr
println(1);
// Output: 1
```

The code before and after:

```text
w1 = w0 + w0
```

## Verification

- The test that shows that it was applied.
- The test for each case in which it must not apply.

## Notes

What it needs from other optimisations, and what it costs.

## Measurements

Programs with and without it, the computer and the date.

## References

Where the idea comes from.

## History

- 0.0.2: proposed.
