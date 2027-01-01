#!/bin/sh
# Checks the grammar, the plugin for Neovim and the extension for VS Code. CI runs it, too.
# Needs tree-sitter 0.27, a C compiler, Neovim 0.11 and Node.js.
set -eu
cd "$(dirname "$0")"
t="${TREE_SITTER:-tree-sitter}"
./update.sh --check
(
  cd tree-sitter-tsootr
  "$t" test > /dev/null
  # Every Tsootr file has to be understood, except for those with mistakes on purpose.
  find ../../src ../../std ../../tools -name target -prune -o -name '*.tsr' -not -name 'error-*' -print > files.tmp
  "$t" parse --quiet --paths files.tmp > out.tmp || true
  if grep -E 'ERROR|MISSING' out.tmp; then exit 1; fi
  echo "the grammar understands $(wc -l < files.tmp) files"
  rm files.tmp out.tmp
  for q in queries/*.scm ../nvim/queries/tsootr/*.scm ../zed/languages/tsootr/*.scm; do
    "$t" query --quiet "$q" ../../src/main.tsr > /dev/null
  done
)
(cd nvim && nvim --headless --clean -l tests/run.lua)
(cd vscode && npm ci --no-audit --no-fund > /dev/null && npm test > /dev/null && echo "the extension for VS Code is ok")
