#!/usr/bin/env bash
# AWBAH post-release check (AGENTS.md §10) — run after EVERY release (Stable or Beta):
#   bash tool/verify_release.sh v1.2.6.5
# Checks:
#   1. The GitHub release exists, has the -awbah-mobile-universal.apk asset, right prerelease flag.
#   2. The live web (awbah.pages.dev) serves THIS version (CI skips the deploy silently when
#      the Cloudflare secrets are missing → deploy by hand: see the printed command).
#   3. Play Protect: the APK is signed with AWBAH's known certificate, and prints the APK
#      SHA-256 to record in docs/play-protect.md (the Appeal form needs it per version).
set -uo pipefail
TAG="${1:?usage: tool/verify_release.sh vX.Y.Z.W}"
VER="${TAG#v}"
REPO="Morfi28i/Awbah"
CERT_SHA256="c0d300826480649fcbd68ecaadbb0cbf2a8e00a6061af74b58d72dc9ffdf345d"
WORK="${TMPDIR:-/tmp}/awbah-verify-$VER"
fail=0
ok()  { echo "✅ $*"; }
bad() { echo "❌ $*"; fail=1; }

echo "== 1. GitHub release $TAG"
assets=$(gh release view "$TAG" -R "$REPO" --json assets --jq '.assets[].name' 2>/dev/null) || { bad "release $TAG not found"; exit 1; }
grep -q -- "-awbah-mobile-universal.apk$" <<<"$assets" && ok "mobile-universal APK attached" || bad "no *-awbah-mobile-universal.apk (old installs will miss the update)"
pre=$(gh release view "$TAG" -R "$REPO" --json isPrerelease --jq .isPrerelease)
if [[ "$TAG" == *-beta* ]]; then [[ "$pre" == true ]] && ok "Beta is a prerelease" || bad "Beta not marked prerelease"
else [[ "$pre" == false ]] && ok "Stable (not prerelease)" || bad "Stable marked prerelease"
  latest=$(gh release list -R "$REPO" --limit 20 --json tagName,isLatest --jq '.[]|select(.isLatest).tagName')
  [[ "$latest" == "$TAG" ]] && ok "marked Latest" || bad "Latest is $latest, not $TAG"
  # the website and «Share AWBAH» link to these names, so they always serve the newest build
  for f in AWBAH-Android.apk AWBAH-iPhone.ipa AWBAH-Watch.apk; do
    code=$(curl -sIL -o /dev/null -w '%{http_code}' "https://github.com/$REPO/releases/latest/download/$f")
    [[ "$code" == 200 ]] && ok "latest/download/$f" || bad "latest/download/$f answers $code (the website's download button is broken)"
  done
fi

echo "== 2. Live web (awbah.pages.dev)"
if [[ "$TAG" == *-beta* ]]; then echo "ℹ️  Beta: web stays on the Stable build"
else
  # read the whole bundle first: `curl | grep -q` fails under pipefail (SIGPIPE)
  bundle=$(curl -s "https://awbah.pages.dev/main.dart.js?v=$RANDOM")
  if grep -qF "$VER" <<<"$bundle"; then ok "web serves $VER"
  else bad "web does NOT serve $VER — deploy it:"
    echo "    gh release download $TAG -R $REPO -p 'AWBAH-$TAG-web-pwa.zip' -D $WORK/web && unzip -oq $WORK/web/*.zip -d $WORK/site"
    echo "    npx wrangler pages deploy $WORK/site --project-name awbah --branch main"
  fi
fi

echo "== 3. Play Protect: signature + APK fingerprint"
mkdir -p "$WORK"
apk="$WORK/AWBAH-$TAG-awbah-mobile-universal.apk"
[[ -s "$apk" ]] || gh release download "$TAG" -R "$REPO" -p "AWBAH-$TAG-awbah-mobile-universal.apk" -D "$WORK" --clobber
signer=$(ls -d "$HOME"/Library/Android/sdk/build-tools/*/apksigner 2>/dev/null | sort -V | tail -1)
certs=$("$signer" verify --print-certs "$apk" 2>&1)
grep -qi "$CERT_SHA256" <<<"$certs" && ok "signed with AWBAH's certificate (CN=AWBAH)" || { bad "UNKNOWN signing certificate — do not ship"; echo "$certs" | head -5; }
sha=$(shasum -a 256 "$apk" | cut -d' ' -f1)
echo "📌 APK SHA-256 ($TAG): $sha"
grep -qF "$sha" docs/play-protect.md 2>/dev/null && ok "fingerprint recorded in docs/play-protect.md" || bad "add this SHA-256 to docs/play-protect.md (Appeal form data)"

echo
[[ $fail == 0 ]] && echo "ALL POST-RELEASE CHECKS PASSED for $TAG" || echo "SOME CHECKS FAILED for $TAG — fix them before calling the release done"
exit $fail
