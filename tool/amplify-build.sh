#!/usr/bin/env bash
set -euo pipefail
source tool/ensure-unzip.sh
SDK_DIR="$PWD/.flutter-sdk"
node app/tool/prepare-web-release.cjs validate-api "${API_BASE_URL:-}"
cd app
"$SDK_DIR/bin/flutter" build web --release --no-web-resources-cdn --dart-define="API_BASE_URL=${API_BASE_URL:-}"
