#!/usr/bin/env bash
# T-77: sign a locally built AWBAH APK exactly like CI does (old key → release key,
# with the lineage). Without this, Android refuses to install it over a published
# version and the only way out is uninstalling AWBAH, which loses the user's data.
#   bash tool/sign_local.sh build/app/outputs/flutter-apk/app-awbah-release.apk
set -euo pipefail
apk=${1:?usage: tool/sign_local.sh <apk>}
keys="$HOME/AWBAH-signing"
new=821d39f937539ee595d6fe5e114df74e6c66cee9
signer=$(ls -d "$HOME"/Library/Android/sdk/build-tools/*/apksigner | sort -V | tail -1)
"$signer" sign \
  --ks "$keys/old-sakina-debug.keystore" --ks-pass pass:android --ks-key-alias androiddebugkey \
  --next-signer --ks "$keys/awbah-release.jks" --ks-pass "file:$keys/password.txt" --ks-key-alias awbah \
  --lineage "$keys/awbah.lineage" --rotation-min-sdk-version 28 \
  --out "$apk.rotated" "$apk"
mv "$apk.rotated" "$apk"
rm -f "$apk.rotated.idsig"
got=$("$signer" verify --print-certs "$apk" | sed -n 's/.*SHA-1 digest: //p' | head -1 | tr -d ':' | tr '[:upper:]' '[:lower:]')
[[ "$got" == "$new" ]] || { echo "wrong certificate: $got" >&2; exit 1; }
echo "signed for updates over the published app: $apk"
