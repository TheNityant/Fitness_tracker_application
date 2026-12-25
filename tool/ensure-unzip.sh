#!/usr/bin/env bash
# Source this file so its PATH adjustment remains active during Flutter bootstrap.
if ! command -v unzip >/dev/null 2>&1; then
  if ! command -v python3 >/dev/null 2>&1; then
    echo 'Flutter bootstrap requires unzip or Python 3. Install unzip on the build host.' >&2
    return 1
  fi
  mkdir -p "$PWD/.build-tools"
  cp tool/unzip.py "$PWD/.build-tools/unzip"
  chmod +x "$PWD/.build-tools/unzip"
  export PATH="$PWD/.build-tools:$PATH"
  echo 'Using the Python ZIP extractor for Flutter SDK bootstrap.'
fi
