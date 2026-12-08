# AWBAH (`أَوْبَة`) — Red-Team Security Audit, Hardening & Zero-Regression Report (`T-09` + `T-01` Step 9)

**Audit Date:** 2026-12-07  
**Role:** Red-Team Penetration Tester & AppSec Lead  
**Scope:** Native Android IPC/Services/Receivers/Overlays, Flutter Route & Backup Parsers, Web PWA Security Headers, `beta/awbah-beta.apk` Binary & Manifest Scan, `T-01` Step (9) Dialogs/Sheets/Snackbars Review, and Zero-Regression Verification Matrix.

---

## 1. Executive Summary

A full adversarial Red-Team source audit, compiled binary scan of [`beta/awbah-beta.apk`](../../beta/awbah-beta.apk), and `T-01` step (9) modal/dialog/snackbar review was performed across AWBAH's codebase.

- **3 exploitable / crash-prone input validation gaps were identified and hardened directly** in owned files:
  1. **`WearSync.kt` (`WearListener`)**: Added strict UTF-8 byte-length cap (`<= 16` bytes), `adhan:` normalization, and obligatory-prayer allowlist (`fajr`, `dhuhr`, `asr`, `maghrib`, `isha`) on `WearSync.PRAYED` and `WearSync.adhanNow`, plus size cap (`<= 64` bytes) on `WearSync.HELLO`, preventing rogue payloads from injecting arbitrary keys or bloating `Settings.prayedToday` / `Adhan.inbox`.
  2. **`AdhanService.kt` (`Adhan`, `AdhanReceiver`, `AdhanService`)**: Added `Adhan.ownedSoundFile()` (`canonicalPath` confined to `filesDir` / `cacheDir` + `isFile`) for `file:` adhan URIs, `Adhan.safeRawSound()` (`^[a-z0-9_]{1,64}$`) for `raw:` resources and fallback notification channels, `Adhan.safePrayer()` allowlist, `Adhan.inbox()` action/payload validation with a `MAX_INBOX = 100` cap, and `try/catch` guards around `JSONObject` parsing in `Adhan.arm`, `AdhanReceiver.onReceive`, and `AdhanService.onStartCommand`.
  3. **`lib/main.dart` (`_route`)**: Added strict payload validation on `EXTRA_ROUTE` / notification payloads (`<= 64` chars, `tab:0..4` checked *before* `popUntil`, `adhan:` restricted to obligatory `Prayer` names, and `quran:<s>[:<a>]` strictly bounded to `s` in `1..114` and `a` in `1..286`), eliminating a `RangeError` crash vector in `SurahReader` (`v[widget.n - 1]`) via exported `MainActivity`.
- **Binary Scan (`beta/awbah-beta.apk`)**: 0 leaked secrets/private keys/API keys across 734 entries, `classes.dex`, and `lib/arm64-v8a/libapp.so`; 0 cleartext `http://` app endpoints; `allowBackup=false`, `usesCleartextTraffic=false`, and release `debuggable` disabled.
- **`T-01` Step (9) Findings (for UI owner follow-up)**: Found **4 `SnackBar`s in `lib/screens/profile.dart` missing `backgroundColor: SK.plum`** (plus no `snackBarTheme` in `lib/theme.dart`) causing **light-on-light text in Dark Mode and dark-on-dark text in Light Mode**, plus 1 remaining Sakina-style grab-pill sheet (`pickCity` in `lib/screens/onboarding.dart`) and 2 raw Material `AlertDialog`s (`profile.dart`).

---

## 2. Adversarial Attack Surface & Defense Verification

### 2.1 `MainActivity.kt` — MethodChannels, FileProvider & Exported Activity Entry Points
| Attack Vector | Target & Location | Defense Verified / Observation | Status |
| :--- | :--- | :--- | :--- |
| **Path traversal (`../`) & symlink escape via `installApk` / `soundUri`** | [`MainActivity.kt#L266-L273`](../../android/app/src/main/kotlin/app/sakina/app/MainActivity.kt#L266-L273) (`ownedFile`) | Canonicalizes path via `File(path).canonicalFile` and requires prefix match against `filesDir.canonicalPath + File.separator` or `cacheDir.canonicalPath + File.separator` before FileProvider URI minting (`L159`, `L181`). | **Verified Strong** |
| **Untrusted / spoofed APK passed to `installApk`** | [`MainActivity.kt#L277-L296`](../../android/app/src/main/kotlin/app/sakina/app/MainActivity.kt#L277-L296) (`sameAppAndSigner`) | Verifies `info?.packageName == packageName` and non-empty certificate intersection across `signingCertificateHistory` / `apkContentsSigners` (API 28+) or `signatures` (pre-28). On mismatch, deletes APK (`L164`) and returns `UNTRUSTED_APK`. | **Verified Strong** |
| **Resource-name injection in `rawFile`** | [`MainActivity.kt#L193-L204`](../../android/app/src/main/kotlin/app/sakina/app/MainActivity.kt#L193-L204), [`L298`](../../android/app/src/main/kotlin/app/sakina/app/MainActivity.kt#L298) | Strictly enforces `RAW_NAME = Regex("^[a-z0-9_]{1,64}$")` before `resources.getIdentifier` and writes into `cacheDir/$name.mp3`. | **Verified Strong** |
| **Third-party `Intent` triggering `renderPreviews()`** | [`MainActivity.kt#L33-L34`](../../android/app/src/main/kotlin/app/sakina/app/MainActivity.kt#L33-L34) | Gated behind `(applicationInfo.flags and ApplicationInfo.FLAG_DEBUGGABLE) != 0`; unreachable in release builds. | **Verified Strong** |
| **Arbitrary `EXTRA_ROUTE` injection via exported `MainActivity`** | [`MainActivity.kt#L29`](../../android/app/src/main/kotlin/app/sakina/app/MainActivity.kt#L29), [`L92`](../../android/app/src/main/kotlin/app/sakina/app/MainActivity.kt#L92) → [`lib/main.dart#L100-L156`](../../lib/main.dart#L100-L156) | `MainActivity` is `android:exported="true"` (`AndroidManifest.xml#L33`). Previously, `quran:999` caused an uncaught `RangeError` in `SurahReader` and `tab:999` still ran `popUntil`. **Hardened in `lib/main.dart` `_route()`** (see §3.3). | **Hardened** |
| **URI grant scope in `soundUri`** | [`MainActivity.kt#L186-L190`](../../android/app/src/main/kotlin/app/sakina/app/MainActivity.kt#L186-L190), [`sound_paths.xml`](../../android/app/src/main/res/xml/sound_paths.xml) | Grants read-only `FileProvider` URI permission exclusively to `com.android.systemui`, `android`, and `com.samsung.android.app.aodservice` with `FileProvider` `exported="false"`. | **Verified Strong** |

### 2.2 `SideDhikr.kt` — `SYSTEM_ALERT_WINDOW` Overlay & Clickjacking / Tapjacking Resistance
| Attack Vector | Target & Location | Defense Verified / Observation | Status |
| :--- | :--- | :--- | :--- |
| **Lock-screen / background overlay abuse** | [`SideDhikr.kt#L93-L95`](../../android/app/src/main/kotlin/app/sakina/app/SideDhikr.kt#L93-L95) | Refuses to render unless `pm.isInteractive && !kg.isKeyguardLocked && canDraw(ctx)` and `on` is enabled (or explicit in-app preview). | **Verified Strong** |
| **Input hijacking / keylogging via overlay** | [`SideDhikr.kt#L140-L145`](../../android/app/src/main/kotlin/app/sakina/app/SideDhikr.kt#L140-L145) | Uses `FLAG_NOT_FOCUSABLE or FLAG_NOT_TOUCH_MODAL` + `WRAP_CONTENT` capsule (`maxWidth = 0.62 * widthPixels`), semi-transparent auto-dismiss (`3–30s`), tap only dismisses capsule. | **Verified Strong** |
| **Unbounded text / UI parameter / asset font injection** | [`SideDhikr.kt#L45,L66,L87,L99-L104,L181-L192`](../../android/app/src/main/kotlin/app/sakina/app/SideDhikr.kt#L45) | Pool text capped at `MAX_CHARS = 160`; `every` clamped `60s..24h`; `size` `12..22sp`; `lines` `1..4`; `pos` `0.08..0.80`; `alpha` `0.6..1.0`; `secs` `3..30`; font loaded strictly from `FONTS` allowlist map. | **Verified Strong** |
| **Spoofed broadcast triggering overlay** | [`AndroidManifest.xml#L179`](../../android/app/src/main/AndroidManifest.xml#L179) | `SideDhikrReceiver` is `android:exported="false"`. | **Verified Strong** |

### 2.3 `Buzz.kt` — Hardware Vibrator DoS / Abuse Limits
| Attack Vector | Target & Location | Defense Verified / Observation | Status |
| :--- | :--- | :--- | :--- |
| **Unbounded vibration waveform / battery DoS** | [`Buzz.kt#L18-L44`](../../android/app/src/main/kotlin/app/sakina/app/Buzz.kt#L18-L44) | Hard caps `MAX_SEGMENTS = 8`, per-segment duration `0..200ms`, total waveform budget `MAX_TOTAL_MS = 400L`, amplitude `0..255`, null/no-vibrator safe returns, and `Settings.I.haptics` checked in Dart. | **Verified Strong** |

### 2.4 `WearSync.kt` — Wearable Data Layer Input Validation
| Attack Vector | Target & Location | Finding & Fix | Status |
| :--- | :--- | :--- | :--- |
| **Malformed / oversized / arbitrary key injection on `WearSync.PRAYED`** | [`WearSync.kt#L17-L27,L65-L77`](../../android/app/src/main/kotlin/app/sakina/app/WearSync.kt#L17-L27) | Previously, `WearListener.onMessageReceived` passed raw `String(e.data)` straight to `Adhan.inbox(this, "prayed", ...)` with no size cap or allowlist. Since `Settings.markPrayed(p, true)` accepts arbitrary map keys, a rogue/corrupted payload could pollute `prayedToday`, increment `totalPrayed`, or bloat prefs. **Hardened** with `parsePrayedPayload`: `1..16` byte cap, UTF-8 trim, optional `adhan:` strip, and strict `VALID_PRAYERS` (`fajr`, `dhuhr`, `asr`, `maghrib`, `isha`) check. | **Hardened** |
| **Oversized `HELLO` message flood / invalid `adhanNow` string** | [`WearSync.kt#L19,L41-L48,L72-L75`](../../android/app/src/main/kotlin/app/sakina/app/WearSync.kt#L41-L48) | Added `MAX_HELLO_BYTES = 64` guard on `WearSync.HELLO` and `prayer in VALID_PRAYERS` guard on `adhanNow`. Note: `WearableListenerService` in AndroidManifest (`exported="true"`) is bound by Google Play Services for paired same-package/same-signer nodes, and now also validates all message bytes defensively. | **Hardened** |

### 2.5 `AdhanService.kt` — Service Extras, File/Resource URIs & Inbox Queue
| Attack Vector | Target & Location | Finding & Fix | Status |
| :--- | :--- | :--- | :--- |
| **Arbitrary `file:` path passed to `MediaPlayer.setDataSource`** | [`AdhanService.kt#L55-L64,L310-L319`](../../android/app/src/main/kotlin/app/sakina/app/AdhanService.kt#L55-L64) | Previously, `sound.startsWith("file:")` passed any path directly to `File(...)` and `mp.setDataSource(...)` without canonicalization. **Hardened** with `Adhan.ownedSoundFile(ctx, rawPath)` restricting `file:` sources to regular files inside canonical `filesDir` or `cacheDir` (matching `MainActivity.ownedFile`). | **Hardened** |
| **Unvalidated `raw:` sound URI / channel ID in `fallback()` and `start()`** | [`AdhanService.kt#L49-L52,L231-L243,L315`](../../android/app/src/main/kotlin/app/sakina/app/AdhanService.kt#L49-L52) | Previously, `raw` could contain `../`, `?`, or `#` when interpolated into `android.resource://${ctx.packageName}/raw/$raw`. **Hardened** with `Adhan.safeRawSound()` (`^[a-z0-9_]{1,64}$`, fallback `adhan_jazi`). | **Hardened** |
| **Uncaught `JSONException` crashes in `AdhanReceiver` / `AdhanService` / `Adhan.arm`** | [`AdhanService.kt#L90-L92,L202-L211,L259-L276`](../../android/app/src/main/kotlin/app/sakina/app/AdhanService.kt#L259-L276) | Wrapped `JSONObject` parsing in `try/catch` and switched `Adhan.arm` loop to `optJSONObject`/`optLong` so malformed extras cannot crash foreground service startup or `BOOT_COMPLETED`. | **Hardened** |
| **Unbounded `flutter.sakina.inbox.native` growth / invalid `inbox()` entries** | [`AdhanService.kt#L177-L196`](../../android/app/src/main/kotlin/app/sakina/app/AdhanService.kt#L177-L196) | Added action/payload allowlist (`prayed`, `prayed_set`, `tasbih` `1..1000`, `read_morning`/`read_evening` `<=64` chars) and bounded queue to `MAX_INBOX = 100`. `AdhanService` & `AdhanReceiver` remain `exported="false"`. | **Hardened** |

### 2.6 `local_backup.dart` — JSON Backup Key Whitelist, Path Safety & Size Caps
| Attack Vector | Target & Location | Defense Verified / Observation | Status |
| :--- | :--- | :--- | :--- |
| **Preference key poisoning (`awbah.*`, `drive.*`, `sakina.inbox*`)** | [`local_backup.dart#L21-L29,L396-L415`](../../lib/services/local_backup.dart#L21-L29) | `_applyPrefs` strictly filters keys against `_keys` (`sakina.settings.v1`, `read.mark`, `khatma.plan`, `quran.size2`, `mushaf.size2`, `mushaf.last`, `quran.last`) plus `sakina.f.*` (verified used solely by `features.dart:29-35`). | **Verified Strong** |
| **Memory exhaustion / OOM via oversized JSON** | [`local_backup.dart#L32-L35,L330-L337`](../../lib/services/local_backup.dart#L32-L35) | Enforces `_maxImportBytes = 64 MiB` before `readAsBytes()` and after read before `utf8.decode`/`jsonDecode`. Individual voice cap `8 MiB` (`40 MiB` total), profile photo `2 MiB`. | **Verified Strong** |
| **Path traversal on restored photo / audio filenames** | [`local_backup.dart#L180-L181,L356-L365`](../../lib/services/local_backup.dart#L180-L181), [`audio.dart#L1355-L1357`](../../lib/services/audio.dart#L1355-L1357) | Photo extension stripped to `[a-z0-9]` (`<= 5` chars) under `getApplicationSupportDirectory()`. Voice destination derived exclusively via `localFile(v.id)` which sanitizes key to `[a-zA-Z0-9_-]`. | **Verified Strong** |
| **Legacy `v.path` audio copy fallback** | [`local_backup.dart#L194,L231-L254`](../../lib/services/local_backup.dart#L194) (`_copyOwnedLegacyVoice`), [`test/backup_voices_test.dart#L72-L127`](../../test/backup_voices_test.dart#L72-L127) | Hardened with `_copyOwnedLegacyVoice()`: rejects `..` segments, rejects symlinks via `FileSystemEntity.typeSync(..., followLinks: false) == FileSystemEntityType.file`, resolves `resolveSymbolicLinks()`, verifies target remains inside `appSupportDir` (`dest.parent.parent`) with allowed audio extension (`mp3/m4a/aac/ogg/wav/opus`) and `256B..8MiB` size. Regression tests added in `test/backup_voices_test.dart` covering `/data/data/com.other.app`, `..` traversal, symlink escape, non-audio file, and disallowed preference keys. | **Verified Strong** |

### 2.7 `web/_headers` & Web PWA Surface
| Check | Target & Location | Finding | Status |
| :--- | :--- | :--- | :--- |
| **Clickjacking & MIME sniffing** | [`web/_headers#L2-L7`](../../web/_headers#L2-L7) | `X-Frame-Options: DENY`, `frame-ancestors 'none'`, `X-Content-Type-Options: nosniff`, `Referrer-Policy: strict-origin-when-cross-origin`, `Strict-Transport-Security: max-age=31536000; includeSubDomains`. | **Verified Strong** |
| **Script / Object / Base-URI XSS hardening** | [`web/_headers#L7`](../../web/_headers#L7), [`web/index.html`](../../web/index.html) | `script-src` omits `'unsafe-inline'` and `'unsafe-eval'` (only `'self'`, `'wasm-unsafe-eval'` required for Flutter Web WASM/CanvasKit, and Google GSI scripts); `object-src 'none'`; `base-uri 'self'`; `form-action 'self'`; `upgrade-insecure-requests`. | **Verified Strong** |
| **Permissions & Network** | [`web/_headers#L5,L7`](../../web/_headers#L5) | `Permissions-Policy: camera=(), microphone=(), geolocation=(self)`. `connect-src 'self' https:` is intentionally HTTPS-wide due to 55+ Quran/Adhan audio CDNs and `quranenc.com` / `api.github.com` / `googleapis.com`. | **Verified** |

---

## 3. Code Changes Implemented (`WearSync.kt`, `AdhanService.kt`, `lib/main.dart`)

1. **`android/app/src/main/kotlin/app/sakina/app/WearSync.kt`**
   - Added `VALID_PRAYERS`, `MAX_PRAYED_BYTES = 16`, `MAX_HELLO_BYTES = 64`, and `parsePrayedPayload(data: ByteArray?)`.
   - Enforced `parsePrayedPayload` in `WearListener.onMessageReceived` for `WearSync.PRAYED`, bounded `WearSync.HELLO` to `64` bytes, and guarded `WearSync.adhanNow` with `prayer in VALID_PRAYERS`.
2. **`android/app/src/main/kotlin/app/sakina/app/AdhanService.kt`**
   - Added `safePrayer()`, `safeRawSound()` (`^[a-z0-9_]{1,64}$`), `ownedSoundFile()` (`canonicalPath` inside `filesDir`/`cacheDir` + `isFile`), and `MAX_INBOX = 100`.
   - Hardened `Adhan.arm` (`optJSONObject`/`optLong`), `Adhan.inbox` (action + payload validation + 100-item FIFO cap), `AdhanReceiver.onReceive` & `fallback` (safe JSON parse, `safeRawSound`, `safePrayer`), `AdhanService.onStartCommand` (safe JSON parse), and `AdhanService.start` (`ownedSoundFile` for `file:`, `safeRawSound` for `raw:`).
3. **`lib/main.dart` (`_route` only)**
   - Enforced `payload.isNotEmpty && payload.length <= 64`, `tabIndex` in `0..4` before `nav.popUntil`, `adhan:` restricted to obligatory `Prayer` names (`Prayer.sunrise` excluded), and `quran:<s>[:<a>]` strictly validated (`s` in `1..114`, optional `a` in `1..286`).

---

## 4. `beta/awbah-beta.apk` Binary, Manifest & Secret Scan

- **Artifact:** [`beta/awbah-beta.apk`](../../beta/awbah-beta.apk) (`77,257,799` bytes)
- **SHA-256 (verified via `shasum -a 256`):** `132fff9d18074e5365fa4530687bcdee2471f4c5b960109e000fed175995e5e8` (matches [`beta/README.md`](../../beta/README.md))
- **Manifest (`aapt2 dump badging` & `aapt2 dump xmltree`):**
  - `package='app.awbah.app'`, `versionCode='72'`, `versionName='1.2.5'`, `minSdkVersion='26'`, `targetSdkVersion='36'`
  - `android:allowBackup=false`, `android:usesCleartextTraffic=false`
  - `AdhanService`, `AdhanReceiver`, `SideDhikrReceiver`, `FileProvider` (`app.awbah.app.sounds`), `ShareFileProvider`, `WebViewActivity`, `CredentialProviderMetadataHolder`, `GeolocatorLocationService` all `exported=false`.
  - Exported components reviewed: `MainActivity` (launcher, hardened `_route`), `WearListener` (Play Services Wearable listener, hardened in §3.1), `WidgetThemeActivity` (`WidgetThemeActivity.kt#L30` verifies `info?.provider?.packageName == packageName`), 13 `AppWidgetProvider` receivers (action-signed via `AwbahWidgets.signed/trusted`), `RevocationBoundService` (protected by `REVOCATION_NOTIFICATION` permission), `ProfileInstallReceiver` (protected by `android.permission.DUMP`).
- **Binary String Scan (734 ZIP entries + `classes.dex` + `lib/arm64-v8a/libapp.so`):**
  - **Secrets / Private Keys / Client Secrets:** `0` matches (`AIza*`, `GOCSPX-*`, `ghp_*`, `github_pat_*`, `AKIA*`, `sk-*`, PEM keys, `client_secret`).
  - **OAuth Client IDs:** Only public Web Client ID `103200137243-03tlce8iu5rvt9bhjqdo8atamtmge77q.apps.googleusercontent.com` in `libapp.so` (public identifier by OAuth design; no secret).
  - **Cleartext `http://` URLs:** `0` non-XML-namespace `http://` URLs (`323` `https://` endpoints in `libapp.so`, `15` in `classes.dex`).
  - **Perf Flag Info:** `PerfHarness` (`AWBAH_PERF`) is dormant unless built with `--dart-define=AWBAH_PERF=true` or `/sdcard/Android/data/app.awbah.app/files/awbah_perf` (app-scoped external files dir) is manually created via `adb`, restores in-memory settings after run, and deletes the flag first.

---

## 5. `T-01` Step (9) — Remaining Dialogs, Sheets & Snackbars Audit

Audited all `showDialog`, `showModalBottomSheet`, `Sheet(`, and `SnackBar(` usages across `lib/` for remaining Sakina UI patterns and Dark/Light contrast defects:

1. **Contrast Bug — 4 `SnackBar`s Missing `backgroundColor: SK.plum` (High Priority UI Fix):**
   - `lib/theme.dart` (`SK.theme`) defines no `snackBarTheme`. Under Material 3 (`useMaterial3: true`), a `SnackBar` without an explicit `backgroundColor` defaults to `colorScheme.inverseSurface` (light `#E6E1E5` in Dark Mode, dark `#313033` in Light Mode), while `SK.t(13)` sets `color: SK.pearl` (`#F2F5F5` light in Dark Mode, `#101218` dark in Light Mode) — creating **unreadable light-on-light in Dark Mode and dark-on-dark in Light Mode**.
   - **Affected locations (all in `lib/screens/profile.dart`):**
     - `lib/screens/profile.dart#L74` (`LocalBackup.I.error!` snackbar)
     - `lib/screens/profile.dart#L148` (backup skipped snackbar in `_moveToAwbah`)
     - `lib/screens/profile.dart#L166` (AWBAH download unavailable snackbar in `_moveToAwbah`)
     - `lib/screens/profile.dart#L452` (`Couldn't read the picture` snackbar in `_pickProfilePhoto`)
   - *All other 18 `SnackBar`s across `about.dart`, `profile.dart`, `quran_reader.dart`, `settings_screen.dart`, `hisn.dart`, `today.dart`, `adhan_voices.dart`, `onboarding.dart`, `main.dart`, and `quran_share.dart` explicitly pass `backgroundColor: SK.plum`. Adding `snackBarTheme` to `SK.theme()` + `backgroundColor: SK.plum` on those 4 fixes it globally.*

2. **Remaining Sakina-Resembling Modals / Dialogs:**
   - **City Picker Modal (`lib/screens/onboarding.dart#L652-L685`, `pickCity`):** Still uses a plain `ClipRRect(borderRadius: BorderRadius.vertical(top: Radius.circular(36)))` + `44×4.5` rounded grab-pill (`L682-L685`) — the legacy Sakina sheet chrome — instead of AWBAH's `Sheet` with `_CrownClipper` mihrab crown and 8-point star (`lib/theme.dart#L841-L925`).
   - **Two Raw `AlertDialog`s (`lib/screens/profile.dart#L103-L140` `_moveToAwbah`, `L418-L436` `_rename`):** Use standard Material `AlertDialog(backgroundColor: SK.plum)` rather than AWBAH's Mihrab `Sheet` or custom glass modal. Text contrast inside them is legible (`SK.t` on `SK.plum` works in both Dark and Light), so this is a visual-identity polish item (`T-01` step 9).
   - **Minor Light-Mode Chip Tint (`lib/screens/side_dhikr_sheet.dart#L95`):** Unselected chip background uses `Colors.white.withValues(alpha: 0.03)` over `SK.sheetTop` (invisible fill in Light Mode, though `SK.glassBorder` keeps the border crisp; `SK.surfaceSoft` or `SK.chipTint` is cleaner).
   - **Already AWBAH-Native (`Sheet` + `SK.*`):** `about.dart:_privacy` (`L614`), `adhan_voices.dart` rename (`L176`), `features.dart` khatma intention (`L571`), `today.dart:showMuteSheet` (`L961`), `quran_reader.dart` (`_show`, `showAyahMenu`, `showSizeSheet`, `pickReciter`, `showSleepSheet`), `hisn.dart:showDhikrTypeSheet` (`L1397`), `side_dhikr_sheet.dart` (`L39`), `updates.dart:showUpdateSheet` (`L508`), `quran_share.dart` (`L295`).

---

## 6. Zero-Regression Verification Matrix

| Feature Pair | Interaction Boundary Checked | Code / Architecture Evidence | Status |
| :--- | :--- | :--- | :--- |
| **Mushaf (`_FitPage` + Fullscreen) ↔ 2-Finger Pinch-to-Zoom** | Gesture & size persistence (`mushaf.size2` / `quran.size2`) | Independent `ScaleGestureDetector` + `ValueNotifier`/`_sp` keys; untouched by security edits; covered by `test/quran_pinch_test.dart`. | **Verified Compatible** |
| **Living Sky (`living_bg.dart`) ↔ Performance & Widgets** | `SkyFrostSource` + `_skyFps = 20` vs native `AppWidgetProvider` | Native widgets draw independently via `AwbahWidgets` + `ViewFlipper`; `PerfHarness` disabled unless `AWBAH_PERF=true` or adb flag. | **Verified Compatible** |
| **Local JSON Backup ↔ Optional Google Drive** | `LocalBackup` (`buildBackup`/`restoreBackup`) ↔ `DriveBackup` | Both share exact `_applyPrefs` whitelist (`_keys` + `sakina.f.*`), `restoreVoices`, and `awbah.local_snapshot` without touching `drive.*` tokens. | **Verified Compatible** |
| **«صلّيت» Sync ↔ App, Widgets, Notifications & Wear OS** | `WearSync.PRAYED` / `Adhan.ACTION_PRAYED` / `PrayedWidget` → `Adhan.inbox` → `Inbox.drain` | Hardened `WearSync.parsePrayedPayload` & `Adhan.inbox` preserve `fajr`, `dhuhr`, `asr`, `maghrib`, `isha`, `prayed_set`, `tasbih` (`1..1000`), and `read_*` formats expected by `Inbox.apply` (`lib/services/notify.dart#L92-L126`). | **Verified (`@qa-verifier` #74: Kotlin compile + 114/114 tests)** |
| **`legacy` (`1.2.1.1`) ↔ `awbah` (`1.2.2.0` / `1.2.5`)** | Flavor `applicationId`, `FileProvider` authority (`${applicationId}.sounds`), `UpdateChecker` | `AdhanService.kt` & `MainActivity.kt` use `packageName` / `${applicationId}.sounds` dynamically; `UpdateChecker` enforces `https://github.com/Morfi28i/Awbah/releases/download/` + `sameAppAndSigner` cert check. | **Verified (`@qa-verifier` #74: `AwbahRelease` + `LegacyRelease` + `wear` Kotlin compile + `flutter analyze`)** |

---

## 7. Post-Edit Verification

- `flutter analyze --no-pub --no-fatal-infos lib/services/local_backup.dart test/backup_voices_test.dart lib/main.dart`: **No issues found!** (`3.1s`, exit `0`, run after final `local_backup.dart` / `backup_voices_test.dart` edits).
- `flutter test --no-pub test/backup_voices_test.dart`: **3/3 passed** (exit `0`, run after final `local_backup.dart` / `backup_voices_test.dart` edits — covers legacy sandbox re-homing, traversal/symlink/external `v.path` rejection, and non-whitelisted preference key rejection).
- Full-suite verification (`@qa-verifier` #88 post-all-edits, & #74 Kotlin compile):
  - `flutter analyze --no-pub --no-fatal-infos`: **No issues found!** (`5.5s`, exit `0`).
  - `TZ=Africa/Cairo flutter test --no-pub`: **116/116 tests passed** (`01:38`, exit `0`, zero `RenderFlex` overflows).
  - `cd android && ./gradlew :app:compileAwbahReleaseKotlin :app:compileLegacyReleaseKotlin :wear:compileAwbahDebugKotlin`: **BUILD SUCCESSFUL** (`3s`, exit `0`, #74).
- **Live Emulator Adversarial Check (`emulator-5554`, verified `2026-12-08`):**
  - Malformed deep-link routes (`quran:999`, `quran:1:999`, `tab:999`, `adhan:sunrise`, `javascript:alert(1)`) sent via `adb shell am start` (`--es awbah.route` and `--es sakina_route`): cleanly ignored by `_route()`, **zero** navigation leakage and **zero** crashes in `logcat -b crash`.
  - Unsigned spoofed broadcasts (`WIDGET_CYCLE` on `NightTimesWidget`/`WirdWidget`/`AyahWidget`, `WIDGET_PRAYED_TOGGLE` on `PrayedWidget`, `WIDGET_TASBIH` on `TasbihWidget`): rejected by `AwbahWidgets.trusted()`, `tasbih_delta=0` and zero `face_*` / `local_prayed_*` keys created or mutated.
  - Signed `WIDGET_CYCLE` broadcasts carrying `awbah.k` token incremented `face_night=1`, `face_wird=1`, `face_ayah=1` cleanly.
  - Layout inflation check across all 13 `AppWidgetProvider` layouts after replacing `<View>` spacers with `<FrameLayout>`: **zero** `InflateException` errors during `renderPreviews` on `emulator-5554`.
