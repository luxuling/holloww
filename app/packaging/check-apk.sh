#!/usr/bin/env bash
set -euo pipefail

apk="$1"
# Android accepts an update only from the same key, so a release with another one could not be installed over it.
expected=9aad0323711f18c77c221dbf2aeb989a0e3ca46ff73d85bdd7eb6f212cf1de4e
max_bytes=25000000

tools=$(find "${ANDROID_HOME:?ANDROID_HOME is required}/build-tools" -mindepth 1 -maxdepth 1 | sort --version-sort | tail -1)

if ! "$tools/apksigner" verify --print-certs "$apk" 2>/dev/null | grep --quiet "certificate SHA-256 digest: $expected"; then
  echo "$apk is not signed with the holloww release key" >&2
  exit 1
fi
if ! "$tools/aapt2" dump badging "$apk" | grep --quiet "^package: name='dev.lxuu.holloww' "; then
  echo "$apk has the wrong app ID" >&2
  exit 1
fi

abis=$(unzip -Z1 "$apk" 'lib/*' | cut -d / -f 2 | sort --unique | paste --serial --delimiters ' ')
if [[ "$abis" != arm64-v8a ]]; then
  echo "$apk has libraries for '$abis', not only arm64-v8a" >&2
  exit 1
fi

size=$(stat --format %s "$apk")
if ((size > max_bytes)); then
  echo "$apk has $size bytes, more than $max_bytes" >&2
  exit 1
fi

echo "$apk: release key, arm64 only, $size bytes"
