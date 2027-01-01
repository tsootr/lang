# Values that must not be shown: `std/secret`

A text that is hidden wherever it is shown: passwords, tokens, and addresses that contain a password. `Secret` hides itself in every message, log and debug output, so nobody has to remember to leave it out. It needs no capability.

```tsootr
import std/secret.{Secret};

@derive(Debug)
struct Settings { host: Str, token: Secret }

val s = Settings { host: "api.example.com", token: Secret.new("t0p-s3cret") };
println("{s:?}");
println("token {s.token}");
println("Authorization: Bearer {s.token.reveal()}".len());
// Output:
// Settings { host: "api.example.com", token: *** }
// token ***
// 32
```

## `Secret`

| Signature | Description |
|---|---|
| `Secret.new(text: Str) -> Secret` | hides a text |
| `fn reveal(self) -> Str` | the text itself. Every place where a secret can become visible contains this word |
| `fn is_empty(self) -> Bool` | whether the text is empty |

`Secret` implements:

| Trait | What it does |
|---|---|
| `Show`, `Debug` | always `***`, whatever the length of the text |
| `Eq` | compares in a time that depends only on the lengths of the two texts, so that an attacker can't guess a secret one character after the other |
| `Parse` | takes any text, so a `Secret` can be an option of a command line ([cli](cli.md#secrets)) |
| `Copy` | |

It has no `Data`, so a struct with a `Secret` can't be written as JSON by accident, and no `Ord` or `Hash`.

## What it doesn't do

`Secret` protects against showing a value by mistake. The text is still in the memory of the process, and it isn't overwritten at the end. Store passwords of users as hashes, and keys in the key types of [crypto](crypto.md).

## See also

- [cli](cli.md#secrets) for secrets on a command line.
- [crypto](crypto.md) for password hashes, keys and tokens.

## Design rationale

- **The type hides the value, not the struct that contains it.** With an attribute on the field, the value is a plain `Str` again as soon as it is passed on, and the next function can log it.
- **`reveal` is the only way out.** Searching for that word finds every place to check in a review.
