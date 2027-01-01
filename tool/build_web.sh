#!/usr/bin/env bash
# Builds the AWBAH web app exactly as it is published (CI uses this file too).
#   bash tool/build_web.sh [--define=... extra flutter flags]
# Output: build/web. Nothing is uploaded.
set -euo pipefail
cd "$(dirname "$0")/.."
OUT=build/web

# T-54: dart2wasm + Skwasm, with the dart2js build beside it as the automatic
# fallback for browsers without WasmGC.
flutter build web --wasm --release --source-maps --base-href "/" \
  --dart-define=AWBAH_LAZY_FONTS=true "$@"

mkdir -p "$OUT/sounds"
cp android/app/src/main/res/raw/*.mp3 "$OUT/sounds/"
cp android/app/src/main/res/raw/*.wav "$OUT/sounds/" 2>/dev/null || true

# T-107: only the interface font before the first frame
SDK="$(flutter --version --machine | python3 -c 'import json,sys; print(json.load(sys.stdin)["flutterRoot"])')"
ROBOTO="$SDK/bin/cache/artifacts/material_fonts/Roboto-Regular.ttf"
[ -f "$ROBOTO" ] || flutter precache --universal
python3 -I tool/web_fonts.py "$OUT" "$ROBOTO"
