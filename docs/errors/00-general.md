# General errors

What the text of a program can get wrong before its meaning is looked at.

### E0001

A construct from another language that Tsootr doesn't have, such as `class`, `let` or `async fn`. The message says what to write instead.

```text
error[E0001]: Tsootr has no `let`
  = help: write `val x = …`, or `mut x = …` for a variable that changes
```

- Rules: R2146, R2738

### E0002

The code doesn't follow the [grammar](../reference/grammar.md): a token is missing or out of place, or the text isn't a valid token, such as a string with no closing quote or a number with an unknown suffix. The message says what was expected at that position. Parsing goes on after the mistake, so one mistake gives one error. A default for a type parameter of something other than a trait or a function has this code too.

- Rules: R0103, R0105, R0109, R0112, R0118, R0119, R0134, R0140, R0210, R0230, R0231, R0258, R0302, R0401, R0402, R0403, R0424, R0435, R0457, R0464, R0510, R0521, R0534, R0601, R1205, R1224, R1249, R1325, R1336, R1702, R1703, R1709, R2137, R2145, R2154, R2156, R2204, R2312, R2326, R2401, R2403, R2701, R2704, R2706, R2707, R2708, R2709, R2710, R2711, R2712, R2719, R2720, R2721, R2724, R2733, R2734, R2735, R2740, R2746, R2935

### E0003

The reference describes this part of the language, and the compiler can't do it yet. It says so, because ignoring it would give a program that does something else.

```text
error[E0003]: `@kernel` isn't built yet
```

- Rules: R0728, R1352, R2945
