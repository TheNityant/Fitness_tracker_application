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

if ! command -v find >/dev/null 2>&1; then
  if ! command -v python3 >/dev/null 2>&1; then
    echo 'Flutter bootstrap requires findutils or Python 3.' >&2
    return 1
  fi
  mkdir -p "$PWD/.build-tools"
  cp tool/find.py "$PWD/.build-tools/find"
  chmod +x "$PWD/.build-tools/find"
  export PATH="$PWD/.build-tools:$PATH"
  echo 'Using Python for Flutter SDK permission normalization (native find absent).'
fi
if ! command -v which >/dev/null 2>&1; then
  if ! command -v python3 >/dev/null 2>&1; then
    echo 'Flutter executable discovery requires which or Python 3.' >&2
    return 1
  fi
  mkdir -p "$PWD/.build-tools"
  cp tool/which.py "$PWD/.build-tools/which"
  chmod +x "$PWD/.build-tools/which"
  export PATH="$PWD/.build-tools:$PATH"
  echo 'Using Python for Flutter executable discovery (native which absent).'
fi
missing=()
for required in which unzip find git curl mkdir cp chmod rm mv uname dirname basename readlink sed grep head tail tr cat touch sleep; do
  command -v "$required" >/dev/null 2>&1 || missing+=("$required")
done
if (( ${#missing[@]} )); then
  printf 'Missing build-host commands: %s\n' "${missing[*]}" >&2
  return 1
fi
