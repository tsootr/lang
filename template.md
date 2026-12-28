# Formats for template literals: `std/template`

Defining your own *template literals*: strings with a tag, such as `sql"…"` or `term"…"`, whose text is checked while the program is compiled and whose values are inserted safely. You need this module only to write a new format. To use one, import the module that declares it, such as [term](term.md) or [html](html.md).

```tsootr
import std/template.{TemplateFormat, Slot, TemplateError};
```

No capability is needed.

```tsootr
/// A path of a web address: `route"/users/{id}/posts"`.
struct route;

/// A part of a path, with every `/` in a value replaced.
@derive(Copy)
struct Part(Str);

impl From<Str> for Part {
    fn from(own x: Str) -> Part => Part(x.replace("/", "%2F"));
}

impl TemplateFormat for route {
    type Output = Str;
    type Plan = List<Str>;
    type Value = Part;

    comptime fn parse(text: Str, slots: List<Slot>) -> List<Str> fails TemplateError {
        if !text.starts_with("/") {
            fail TemplateError { at: 0, reason: "a route starts with `/`" };
        }
        if text.find(" ") is some(at) {
            fail TemplateError { at, reason: "a route has no spaces" };
        }
        // The text before each value, and the text after the last one.
        mut texts: List<Str> = [];
        mut from = 0;
        for s in slots {
            texts.push(text[from..s.at]);
            from = s.at;
        }
        texts.push(text[from..text.len()]);
        texts
    }

    fn build(plan: List<Str>, values: List<Part>) -> Str {
        mut out = plan[0];
        for (i, value) in values.enumerate() {
            out = "{out}{value.0}{plan[i + 1]}";
        }
        out
    }
}

val user = "a/b";
println(route"/users/{user}/posts/{42}");
// Output: /users/a%2Fb/posts/42
```

A mistake in the text is a compile error at its place in the literal:

```tsootr compile_fail E1308
val home = route"/my home";   // ERROR: a route has no spaces
```

Guide: [15 — Metaprogramming](https://github.com/tsootr/book/blob/main/15-metaprogramming.md#template-literals). Exact rules: [template literals](https://github.com/tsootr/lang/blob/main/docs/reference/compile-time.md#template-literals).

## `TemplateFormat`

The tag of a literal is the name of a type that implements this trait. The type has no values of its own, so it is usually a struct without fields, and it may have a lowercase name. When a module declares a format under the module's own name, importing the module is enough to use the tag.

| Member | Description |
|---|---|
| `type Output` | what a literal gives |
| `type Plan` | what `parse` finds out about the text. It is a constant of the program, so it can't hold a value that changes, such as a `Cell` |
| `type Value: Copy` | what each `{value}` of a literal becomes, before `build` gets it |
| `comptime fn parse(text: Str, slots: List<Slot>) -> Self.Plan fails TemplateError` | checks the text during compilation. `text` is the literal without its values, with escapes such as `\n` replaced |
| `fn build(plan: Self.Plan, values: List<Self.Value>) -> Self.Output` | makes the result when the program runs. `values` has one item for each slot |

`Value` decides which values a literal accepts:

| `Value` implements | A literal accepts |
|---|---|
| nothing | values of the type `Value` itself |
| `From<T>` | also values of the type `T` |
| `From<Str>` | also every value that an ordinary string accepts, as its text, and format specifiers such as `{price:.2}` |

A format that must treat numbers and text differently, as `sql` does, implements `From<T>` for each type it accepts, and rejects the others.

## `Slot`

| Field | Description |
|---|---|
| `at: Int` | where the value goes: before the byte of `text` with this number. Two values next to each other have the same place |
| `ty: Type` | the type of the value ([reflection](https://github.com/tsootr/lang/blob/main/docs/reference/compile-time.md#types-as-values)) |
| `spec: Str` | the format specifier, without its `:`; empty when there is none |

## `TemplateError`

| Field | Description |
|---|---|
| `at: Int` | the byte of `text` where the mistake is |
| `reason: Str` | what is wrong. The compiler shows it as the message of the error |

## Testing

A literal is tested like any other expression. `parse` runs only during compilation, so a function that does its work and isn't declared with `comptime` can be tested with wrong texts too.

```tsootr
test "a slash in a value doesn't start a new part" {
    val name = "x/y";
    expect_eq(route"/{name}", "/x%2Fy");
}
```

## See also

- [term](term.md) and [html](html.md), whose literals are formats like these.
- [str](str.md) for ordinary strings and format specifiers.

## Design rationale

- **Values become one type before `build`.** A list needs items of one type, and the conversion is where a format says what is safe to insert. The compiler checks it with the ordinary rules for `From`.
- **`parse` gets the text and the places apart.** A marker inside the text could be confused with text that looks like it.
