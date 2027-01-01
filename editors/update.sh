#!/bin/sh
# Generates the files that depend on the grammar: the parser in C, and the queries of the other
# editors. With `--check`, it also fails if one of them was out of date.
# Needs tree-sitter (https://github.com/tree-sitter/tree-sitter/releases), 0.27 or newer.
set -eu
cd "$(dirname "$0")"
(cd tree-sitter-tsootr && "${TREE_SITTER:-tree-sitter}" generate)
q=tree-sitter-tsootr/queries
cp $q/highlights.scm $q/injections.scm nvim/queries/tsootr/
# Zed has other names for some colours, and its own way to name an injected language.
sed -e '/^(interpolation (_) @none)$/d' \
    -e 's/@variable\.builtin/@variable.special/; s/@comment\.documentation/@comment.doc/; s/@module/@namespace/' \
    -e 's/@string\.special/@string.special.symbol/; s/@character/@string/' \
    -e 's/@keyword\.[a-z]*/@keyword/; s/@function\.[a-z.]*call/@function/' $q/highlights.scm \
  | sed 's/(case_identifier) @constant/(case_identifier) @variant/' > zed/languages/tsootr/highlights.scm
cp $q/injections.scm zed/languages/tsootr/
if [ "${1:-}" = --check ]; then git diff --exit-code --stat -- .; fi
