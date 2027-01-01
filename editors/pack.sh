#!/bin/sh
# Makes a package for each editor: pack.sh <folder>
# The names have no version, so that the address of the newest one stays the same. Needs Node.js and zip.
set -eu
mkdir -p "$1"
out=$(realpath "$1")
cd "$(dirname "$0")"
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
# copy <folder here> <new folder>: what git has of it
copy() { mkdir -p "$2" && git -C .. archive "HEAD:editors/$1" | tar -x -C "$2"; }
pack() { tar -C "$work" --sort=name --owner=0 --group=0 --numeric-owner --mtime="@$(git log -1 --format=%ct)" -cf - "$2" | gzip -9n > "$out/$1"; }

(cd vscode && npm ci --no-audit --no-fund --loglevel=error > /dev/null && npx --no-install vsce package --skip-license --out "$out/tsootr-vscode.vsix" > /dev/null)

# Neovim and Vim load everything in `pack/*/start`. The parser is built from the folder beside the plugin.
copy nvim "$work/tsootr/start/tsootr"
rm -r "$work/tsootr/start/tsootr/tests"
copy tree-sitter-tsootr/src "$work/tsootr/start/tree-sitter-tsootr/src"
cp zed/LICENSE-* "$work/tsootr"
pack tsootr-nvim.tar.gz tsootr

copy sublime "$work/sublime"
rm -r "$work/sublime/tests"
cp zed/LICENSE-* "$work/sublime"
rm -f "$out/Tsootr.sublime-package"
(cd "$work/sublime" && zip -qrX "$out/Tsootr.sublime-package" .)

copy zed "$work/tsootr-zed"
pack tsootr-zed.tar.gz tsootr-zed
