#!/usr/bin/env bash
set -euo pipefail

if [[ "${1:-}" == --linux ]]; then
  sudo apt-get update --quiet
  sudo apt-get install --quiet --yes clang cmake ninja-build pkg-config libgtk-3-dev libsecret-1-dev
fi

git clone --quiet --depth 1 --branch 3.50.4 https://github.com/flutter/flutter.git "$RUNNER_TEMP/flutter"
echo "$RUNNER_TEMP/flutter/bin" >> "$GITHUB_PATH"
"$RUNNER_TEMP/flutter/bin/flutter" pub get --enforce-lockfile
