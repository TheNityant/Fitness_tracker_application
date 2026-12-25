#!/usr/bin/env bash
set -euo pipefail
# Build-host only. Pinned SDK; never execute dependency restore in an agent workspace.
source tool/ensure-unzip.sh
SDK_DIR="$PWD/.flutter-sdk"
if [[ ! -x "$SDK_DIR/bin/flutter" ]]; then
  git clone --depth 1 --branch 3.41.5 https://github.com/flutter/flutter.git "$SDK_DIR"
fi
"$SDK_DIR/bin/flutter" --version
cd app
"$SDK_DIR/bin/flutter" pub get
