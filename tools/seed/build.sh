#!/bin/sh
# Builds this compiler with the seed: build.sh <folder of the seed>
# The result is target/release/tsootr, built by itself with the library of this folder.
set -eu
seed=$(realpath "$1")
cd "$(dirname "$0")/../.."
# The seed uses its own library, which is the one that it knows.
(unset TSOOTR_STD; "$seed/bin/tsootr" build --release)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
cp target/release/tsootr "$work/tsootr"
TSOOTR_STD="$PWD/std" "$work/tsootr" build --release
