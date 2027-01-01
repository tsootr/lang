#!/bin/sh
# Makes the files of a release: pack.sh <tsootr> <folder>
# <tsootr> is a compiler that can build this one, such as that of `bootstrap`.
set -eu
first=$(realpath "$1")
mkdir -p "$2"
out=$(realpath "$2")
cd "$(dirname "$0")/../.."
version=$(sed -n 's/^version = "\(.*\)"$/\1/p' tsootr.toml | head -n 1)
name="tsootr-$version-linux-x64"
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

# One copy for everything, so that a change in the meantime can't get into a part of it.
mkdir "$work/source"
cp -r src std docs tsootr.toml LICENSE-MIT LICENSE-APACHE README.md CHANGELOG.md "$work/source"
date=$(git log -1 --format=%ct)
cd "$work/source"
export TSOOTR_STD="$work/source/std"

# The compiler builds itself twice. Both files have to be the same, so everybody can make this one again.
build() {
    (mkdir "$work/$2" && cp -r src std docs tsootr.toml "$work/$2" && cd "$work/$2" && "$1" build --release --strip > /dev/null)
}
build "$first" 1
build "$work/1/target/release/tsootr" 2
build "$work/2/target/release/tsootr" 3
cmp "$work/2/target/release/tsootr" "$work/3/target/release/tsootr"

mkdir -p "$work/$name/bin"
cp "$work/3/target/release/tsootr" "$work/$name/bin/"
cp -r std docs LICENSE-MIT LICENSE-APACHE README.md CHANGELOG.md "$work/$name/"
chmod -R u=rwX,go=rX "$work/$name"
tar -C "$work" --sort=name --owner=0 --group=0 --numeric-owner --mtime="@$date" -cf - "$name" | gzip -9n > "$out/$name.tar.gz"
(cd "$out" && sha256sum "$name.tar.gz" > "$name.tar.gz.sha256")
# The installer asks the newest release for this file.
echo "$version" > "$out/version"
ls -l "$out"
