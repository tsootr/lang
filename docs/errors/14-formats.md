# Errors about texts of a format

The rules are on the pages of [std/html](https://github.com/tsootr/std-docs/blob/main/html.md), [std/wire](https://github.com/tsootr/std-docs/blob/main/wire.md) and [std/regex](https://github.com/tsootr/std-docs/blob/main/regex.md).

### E1401

Malformed HTML: an unclosed, misnested or unknown element, or a duplicate attribute. See [errors of `std/html`](https://github.com/tsootr/std-docs/blob/main/html.md#errors).

### E1402

A value that isn't `ToHtml` inserted in text. See [errors of `std/html`](https://github.com/tsootr/std-docs/blob/main/html.md#errors).

### E1403

A value inserted inside `<script>`, `<style>` or an event attribute. See [errors of `std/html`](https://github.com/tsootr/std-docs/blob/main/html.md#errors).

### E1404

A URL attribute given a `Str` instead of a `Url`. See [errors of `std/html`](https://github.com/tsootr/std-docs/blob/main/html.md#errors).

### E1405

A component call with a missing, unknown or mistyped attribute or slot. See [errors of `std/html`](https://github.com/tsootr/std-docs/blob/main/html.md#errors).

### E1501

A change to a `Wire` type that `wire.lock` records, which old readers or writers can't handle: a field number reused, a field's type changed, a required field added. See [the compatibility check](https://github.com/tsootr/std-docs/blob/main/wire.md#the-compatibility-check).

### E1601

A `re"…"` literal that isn't a valid pattern, uses an unknown group name, or uses an unsupported feature. See [the `re` literal](https://github.com/tsootr/std-docs/blob/main/regex.md#the-re-literal).
