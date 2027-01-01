# Changelog

## 0.3.0

- The extension is in the repository [lang](https://github.com/tsootr/lang/tree/main/editors/vscode) now.
- `variant` is highlighted instead of `enum`.
- `b"…"`, `b'…'`, `re"…"` as a raw text, days (`5d`) and `timeout(…) { … }` are highlighted.
- The problem matcher `$tsootr` finds the errors of `tsootr check` in a task.
- `export`, `export(package)`, `readonly`, `opaque` and `helper` are highlighted, instead of `pub` and `pub(pkg)`. The snippet `rstruct` replaces `ostruct`.
- `SinglePtr`, `SharedPtr`, `SyncSharedPtr`, `WeakPtr` and `CheckedPtr` are highlighted, instead of the old names `Box`, `Rc`, `Arc`, `Weak` and `Cell`.

## 0.2.0

- The language is now called Tsootr. The extension knows `.tsr` files and ```` ```tsootr ```` blocks.
- `\xE0` in texts and bytes is highlighted as an escape.
- `Byte`, `DateTime` and `TimeZone` are highlighted as built-in types, `race { … }` and `measure { … }` as keywords.
- The extension has the new identifier `tsootr.tsootr`: remove the old one, `cslug.cslug`.

## 0.1.0

- First version: grammar for source files, embedded SQL/HTML/XML in template literals, code blocks in Markdown, language configuration and snippets.
