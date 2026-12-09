#!/usr/bin/env bash
# Release builds with the size and startup settings we want. Run from the repo root.
#   tools/build_release.sh android   -> Play Store bundle (per-ABI delivery by Google Play)
#   tools/build_release.sh apk       -> split APKs for side-loading/testing
#   tools/build_release.sh ios       -> iOS archive (macOS only)
# Debug symbols go to build/symbols (keep them per release: needed to read crash stacks).
set -euo pipefail
export PATH="/opt/flutter/bin:$PATH"
FLAGS=(--release --dart-define-from-file=env/prod.json
       --obfuscate --split-debug-info=build/symbols)
case "${1:-android}" in
  android) flutter build appbundle "${FLAGS[@]}" ;;
  apk)     flutter build apk --split-per-abi "${FLAGS[@]}" ;;
  ios)     flutter build ipa "${FLAGS[@]}" ;;
  *) echo "usage: $0 android|apk|ios" >&2; exit 2 ;;
esac
