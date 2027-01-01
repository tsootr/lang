# Tsootr for Visual Studio Code

Syntax highlighting and editor support for Tsootr source files (`.tsr`).

## Features

- **Highlighting** of keywords, types, functions, attributes (`@derive`, `@{ … }`), numbers with duration units (`30s`, `150ms`), every string form (interpolation `{x:?}`, escapes, raw `r"…"` and `r"""…"""`) and nested block comments.
- **Template literals:** the contents of `sql"…"` and `html"…"` (and `xml"…"`) are highlighted as SQL and HTML, and `{…}` stays Tsootr.
- **Markdown:** ```` ```tsootr ```` blocks in `.md` files are highlighted, including blocks with markers such as `fragment`, `no_run`, `compile_fail E0301` or `file=src/main.tsr`. Doc-test hidden lines (`# …`) are shown as comments.
- **Editing:** comment toggling, bracket matching, auto-closing pairs, indentation, and `///` doc comments that continue on Enter.
- **Errors:** the problem matcher `$tsootr` for a task with `tsootr check` ([an example](../README.md#visual-studio-code)).
- **Snippets:** `fn`, `pfn`, `struct`, `rstruct` (`export readonly struct`), `variant`, `impl`, `implfor`, `match`, `guard`, `for`, `test`, `scope`.

## Build and install

```console
$ cd editors/vscode
$ npm install
$ npm test                       # grammar tests
$ npm run package                # builds tsootr-0.3.0.vsix
$ code --install-extension tsootr-0.3.0.vsix
```

Reload the VS Code window after installing.

## Tests

`tests/*.test.tsr` and `tests/*.test.md` hold scope assertions run by [vscode-tmgrammar-test](https://github.com/PanAeon/vscode-tmgrammar-test). An assertion line starts with the file's comment token, then `^` under the columns it checks (or `<-` for the start of the line), then the expected scopes; `- scope` asserts that a scope is absent.

`tests/grammars/` holds copies of VS Code's built-in Markdown, SQL and HTML grammars ([licences](tests/grammars/LICENSES.txt)), used only by the tests and not packaged.

## Where the rules come from

The grammar follows the [language reference](https://github.com/tsootr/lang/blob/main/docs/reference/README.md): [grammar](https://github.com/tsootr/lang/blob/main/docs/reference/README.md#grammar) (lexical section), [words](https://github.com/tsootr/lang/blob/main/docs/reference/L0092.md), [operators](https://github.com/tsootr/lang/blob/main/docs/reference/README.md#numbers-and-operators) and [built-in types](https://github.com/tsootr/lang/blob/main/docs/reference/README.md#built-in-types). When one of those pages changes, update `syntaxes/tsootr.tmLanguage.json` and add a test.
