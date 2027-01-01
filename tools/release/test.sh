#!/bin/sh
# Installs the files that pack.sh made, in a folder of its own, and uses them: test.sh <folder>
set -eu
files=$(realpath "$1")
script=$(realpath "$(dirname "$0")/install.sh")
version=$(cat "$files/version")
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
mkdir -p "$work/releases/latest" "$work/releases/download" "$work/home"
ln -s "$files" "$work/releases/latest/download"
ln -s "$files" "$work/releases/download/v$version"
unset TSOOTR_STD TSOOTR_HOME TSOOTR_BIN TSOOTR_VERSION
export HOME="$work/home" TSOOTR_RELEASES="file://$work/releases"

sh < "$script" > "$work/out"
grep -q "isn't in your PATH yet" "$work/out"
PATH="$HOME/.local/bin:$PATH"
[ "$(tsootr version)" = "tsootr $version" ]
cd "$work"
tsootr new hello > /dev/null
cd hello
tsootr build > /dev/null
[ "$(./target/debug/hello)" = "Hello, world!" ]
tsootr build --release > /dev/null
[ "$(./target/release/hello)" = "Hello, world!" ]
tsootr explain E0302 > /dev/null
[ -f "$HOME/.local/share/tsootr/$version/docs/rules/R0001.md" ] || [ -f "$HOME/.local/share/tsootr/$version/docs/rules/README.md" ]

# Again over the same version, and nothing is left behind.
sh "$script" > "$work/out"
if grep -q "isn't in your PATH yet" "$work/out"; then exit 1; fi
[ "$(ls -A "$HOME/.local/share/tsootr")" = "$version" ]

# What has to be refused, without a change to the installation.
refused() { if "$@" > "$work/out" 2>&1; then echo "not refused: $*"; exit 1; fi; [ "$(tsootr version)" = "tsootr $version" ]; [ "$(ls -A "$HOME/.local/share/tsootr")" = "$version" ]; }
refused env TSOOTR_VERSION=9.9.9 sh "$script"
refused env TSOOTR_VERSION=../x sh "$script"
mkdir "$work/bad"
cp "$files"/* "$work/bad/"
printf x >> "$work/bad/tsootr-$version-linux-x64.tar.gz"
ln -sfn "$work/bad" "$work/releases/download/v$version"
refused sh "$script"
grep -q "the download is damaged" "$work/out"
mkdir "$work/other"
echo mine > "$work/other/tsootr"
refused env TSOOTR_BIN="$work/other" sh "$script"
[ "$(cat "$work/other/tsootr")" = mine ]
echo "the installation works"
