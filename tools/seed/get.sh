#!/bin/sh
# Downloads the compiler that builds this one: get.sh <folder>
# It is then <folder>/bin/tsootr, with its own library beside it.
set -eu
here=$(realpath "$(dirname "$0")")
read -r tag sum < "$here/seed"
file="tsootr-$tag-linux-x64.tar.gz"
mkdir -p "$1"
cd "$1"
if [ -n "$(ls -A)" ]; then echo "$1 isn't empty" >&2; exit 1; fi
curl -fsSL --retry 3 -o "$file" "${TSOOTR_RELEASES:-https://github.com/tsootr/lang/releases}/download/$tag/$file"
echo "$sum  $file" | sha256sum -c --quiet
tar -xzf "$file" --strip-components=1
rm "$file"
