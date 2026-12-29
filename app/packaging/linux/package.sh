#!/bin/sh
# Packs the built Linux release: package.sh <version>
set -eu

version="$1"
cd "$(dirname "$0")/../.."

name="holloww-$version-linux-x64"
rm -rf "build/$name"
cp -r build/linux/x64/release/bundle "build/$name"
cp packaging/linux/install.sh packaging/linux/dev.lxuu.holloww.desktop "build/$name/"
cp packaging/icon.svg "build/$name/dev.lxuu.holloww.svg"
tar -C build --owner=0 --group=0 -czf "build/$name.tar.gz" "$name"
echo "build/$name.tar.gz"
