# أَوْبَة · AWBAH — Visual Design Brief (Figma, Canva & After Effects 2027)

> **Owner Scope:** `T-23` First App Launch Media Kit (`docs/marketing/`).  
> **Brand Mandate (`AGENTS.md §2`):** Every visual asset MUST derive 100% of its color palette, Liquid Glass refraction, 8-point celestial geometry, and `ThmanyahSans` typography directly from the AWBAH app (`lib/theme.dart`, `docs/cover-v2.jpg`, `docs/widgets.jpg`).

---

## 1. Core Brand Tokens (Verified from `lib/theme.dart`)

| Token | Hex / Value | Usage |
| :--- | :--- | :--- |
| **OLED Sky Background** | `#000000` | Primary canvas background (pure OLED black) |
| **Charcoal Slate Surface** | `#363946` | Elevated cards, device bezel shadow, dark pill fill |
| **Misty Sage-Teal (Accent)** | `#819595` | Primary brand accent, active pills, radial halo glow |
| **Soft Sage (Highlight)** | `#AEC0C0` | Secondary highlight, rim reflection, sub-badges |
| **Deep Sage** | `#5C7070` | Subtle gradient tail, divider accent |
| **Smoky Slate** | `#696773` | Hairline dividers (`0.24` opacity), muted metadata |
| **Crystal Rim Stroke** | `#C4D6D6` (`60%` opacity, `1.5px`) | iOS 26 Liquid Glass outer border + diagonal top-left sheen (`#FFFFFF @ 18% → 0%`) |
| **Pearl Ink (Primary Text)** | `#F2F5F5` | Headlines, `AWBAH` uppercase lockup, Arabic copy |
| **Subtext Ink** | `#9C9AA6` | Captions, platform strip, URLs |
| **Light Mode Reference** | `#F3F5F5` bg / `#101218` ink / `#435B5B` accent | Optional daylight contrast slide |

### Typography Rules
- **Display / Wordmark:** `AWBAH` in **ALL CAPS**, `ThmanyahSans-Bold` (`assets/fonts/ThmanyahSans-Bold.otf`), letter-spacing `+0.22em` to `+0.28em` (matching `docs/cover-v2.jpg`).
- **Arabic Headlines:** `ThmanyahSans-Bold` (`assets/fonts/ThmanyahSans-Bold.otf`), tight line-height `1.22`.
- **Arabic Body / Differentiators:** `ThmanyahSans-Regular` & `ThmanyahSans-Medium` (`assets/fonts/`).
- **Font Pre-Flight on macOS:** Install `assets/fonts/ThmanyahSans-{Light,Regular,Medium,Bold}.otf` into Font Book before opening `build_awbah_promo.jsx` in Adobe After Effects 2027 or Figma Desktop. (In Canva Pro, upload the 4 `.otf` files under **Brand Kit → Fonts**.)

---

## 2. Verified Source Assets Available in Repo

| Asset | Dimensions | Best Use |
| :--- | :--- | :--- |
| `assets/brand/icon.png` | `1024×1024` | App icon lockup, corner watermark, badge |
| `docs/phone-mockups/today.jpg` | `920×1980` | Hero Mihrab + Living Sun/Moon + Liquid Glass |
| `docs/phone-mockups/quran.jpg` | `920×1980` | 114 Surahs + 604 pages + 55 reciters |
| `docs/phone-mockups/mushaf.jpg` | `920×1980` | Full-screen Madinah Mushaf + geometric medallions |
| `docs/phone-mockups/adhkar.jpg` | `920×1980` | Hisn al-Muslim + hardware haptics |
| `docs/phone-mockups/qibla.jpg` | `920×1980` | Compass + Qibla distance |
| `docs/phone-mockups/khatma.jpg` | `920×1980` | Smart Khatma Mihrab |
| `docs/phone-mockups/adhan.jpg` | `920×1980` | 243+ Adhan callers & custom audio |
| `docs/phone-mockups/notifications.jpg` | `920×1980` | Prayer alerts + Side Dhikr |
| `docs/widgets.jpg` | `2400×4251` | 13 themeable animated Android widgets showcase |
| `docs/watch/home.png`, `prayers.png`, `tasbih.png`, `adhkar.png`, `qibla.png`, `reader.png` | `360×360` | Wear OS 3+ standalone watch highlights |
| `docs/cover-v2.jpg` | `1600×820` | Master style benchmark for spacing, starfield & glow |

---

## 3. Multi-Format Layout Specifications (Figma & Canva)

### Format A — `1:1` Square (`1080 × 1080 px`) — Instagram Feed / LinkedIn / Telegram
- **Canvas:** `#000000` solid fill + subtle radial gradient centered at `(540, 620)` (`#819595 @ 18%` → `#000000 @ 0%`, radius `520 px`) + 24 sparse `1.5–2.5 px` star dots (`#F2F5F5 @ 15–45%`).
- **Top Zone (`y: 64–250`):**
  - Centered `assets/brand/icon.png` (`76×76 px`, corner radius `18 px`) at `(540, 102)` OR horizontal lockup with `AWBAH` (`44 px`, `ThmanyahSans-Bold`, `#F2F5F5`, tracking `+26%`).
  - Arabic headline below (`34 px`, `#F2F5F5`): **الصلاة والقرآن والأذكار، بهدوء.**
  - Sage pill badge (`#363946 @ 45%` fill, `1.2 px` `#C4D6D6 @ 55%` stroke, radius `999 px`): `إصدار أولي · صفر إعلانات وصفر تتبّع` / `FIRST LAUNCH · ZERO ADS · ZERO TRACKING`.
- **Hero Mockup Zone (`y: 280–970`):**
  - Center phone: `docs/phone-mockups/today.jpg` scaled to `h = 740 px` (`w ≈ 344 px`), centered at `x = 540`, overlapping bottom edge slightly or floating above a `12 px` soft ground glow.
  - Flanking angled phones (`±8°` rotation, `h = 620 px`, `82%` opacity): left `docs/phone-mockups/mushaf.jpg` (`x = 250`), right `docs/phone-mockups/quran.jpg` (`x = 830`).
  - Optional Wear OS accent: `docs/watch/home.png` (`148×148 px`) overlapping lower-right of center phone with a `2 px` `#819595` ring.
- **Footer Strip (`y: 990–1040`):**
  - Hairline divider `#696773 @ 35%` (`w = 420 px`) + `ANDROID · WEAR OS · iOS · WEB   |   awbah.pages.dev` (`16 px`, `#AEC0C0`).

### Format B — `4:5` Portrait (`1080 × 1350 px`) — 5-Slide Launch Carousel (Instagram / LinkedIn)
Keep a shared header/footer frame (`y: 0–160` header, `y: 1220–1350` footer with slide dots `1..5` + `awbah.pages.dev`) so swiping feels like one continuous Liquid Glass canvas:
1. **Slide 1 (Hook — Why AWBAH?):** `today.jpg` (`h = 840 px`) + `AWBAH` + *"Why Choose AWBAH? Zero Ads. Zero Tracking. Pure OLED."*
2. **Slide 2 (Living Sky & Eclipses):** `today.jpg` cropped/zoomed to solar halo + `qibla.jpg` (`h = 760 px`), callout cards for **Real-Time Sun & Moon Phases**, **24h Eclipse Alerts**, and **33,809 GeoNames Towns**.
3. **Slide 3 (604-Page Mushaf & Audio):** `mushaf.jpg` + `quran.jpg` + `adhan.jpg`, callouts for **6 Scripts**, **Pinch-to-Zoom**, **QuranEnc Tafsir**, **55 Reciters**, and **243+ Adhan Recordings**.
4. **Slide 4 (13 Widgets + Wear OS + Hardware Haptics):** `docs/widgets.jpg` (top 60% crop inside rounded Liquid Glass frame `r = 28 px`) + `docs/watch/home.png` & `docs/watch/tasbih.png`, callouts for **13 Themeable Widgets**, **Hardware Haptics**, and **Floating Side Dhikr**.
5. **Slide 5 (All Platforms CTA):** `docs/cover-v2.jpg` cropped hero + QR / link `https://awbah.pages.dev` + `ANDROID · WEAR OS · iOS · WEB`.

### Format C — `9:16` Vertical (`1080 × 1920 px`) — Reels Cover / Stories / Shorts
- **Safe Zones:** Keep all text and CTA pills inside `x: 90–990`, `y: 260–1580` (avoids Instagram/TikTok top profile bar and bottom caption/action icons).
- **Top (`y: 260–540`):** `icon.png` (`96×96 px`), `AWBAH` (`56 px`, uppercase, `+26%` tracking), bilingual subtitle (`32 px`), Liquid Glass 3-chip differentiator stack (`0 Ads & Tracking`, `604-Page Mushaf · 55 Reciters`, `13 Widgets · Wear OS · PWA`).
- **Center/Lower (`y: 590–1500`):** Full-height `docs/phone-mockups/today.jpg` (`w = 430 px`, `h = 925 px`) centered, flanked subtly by `mushaf.jpg` (left) and `docs/watch/prayers.png` (bottom-right badge).
- **Bottom CTA (`y: 1520–1600`):** Glass pill button (`w = 560 px`, `h = 76 px`, `#819595 @ 24%`, border `#AEC0C0 @ 70%`) reading `جرّب أَوْبَة الآن · awbah.pages.dev`.

### Format D — `16:9` Widescreen (`1920 × 1080 px`) — YouTube Thumbnail / X Banner / Hero Card
- **Split Composition (matches `docs/cover-v2.jpg` balance):**
  - **Left 48% (`x: 80–920`):** Tilted 3-phone fan (`qibla.jpg`, `today.jpg`, `quran.jpg`, center `h = 880 px`) + `docs/watch/home.png` (`180×180 px`) resting at bottom-right of `today.jpg`.
  - **Right 46% (`x: 980–1820`):**
    - `icon.png` (`116×116 px`)
    - `AWBAH` (`96 px`, `ThmanyahSans-Bold`, `#F2F5F5`, `+24%` tracking)
    - Arabic Headline (`48 px`): **الصلاة والقرآن والأذكار، بهدوء**
    - Glass Differentiator Pills (2×2 grid): `Zero Ads & Tracking` · `Liquid Glass + Living Sky` · `604-Page Mushaf + 55 Reciters` · `13 Widgets + Wear OS + Web`
    - Platform strip (`22 px`, `#AEC0C0`): `ANDROID  ·  WEAR OS  ·  iOS  ·  WEB (awbah.pages.dev)`

---

## 4. Visual Research & Export Checklist (Primary Browser + Adobe 2027)

Because Figma, Canva, Pinterest, and Instagram require the user's logged-in browser session, and Adobe After Effects 2027 requires its desktop UI session to build an `.aep` from ExtendScript without stealing focus during background agent work, complete these quick interactive steps on your machine:

1. **Visual Inspiration Pass (Primary Browser — 5 min):**
   - Open **Pinterest** & **Instagram** in your primary browser and review search queries: `"minimalist dark oled mobile app promo motion"`, `"iOS glassmorphism UI showcase reel"`, `"luxury monochrome app launch carousel"` — verify lighting contrast and pacing against `docs/cover-v2.jpg`.
2. **Install Brand Font on macOS:**
   - Open `assets/fonts/` and install `ThmanyahSans-Light.otf`, `ThmanyahSans-Regular.otf`, `ThmanyahSans-Medium.otf`, and `ThmanyahSans-Bold.otf` in Font Book.
3. **Generate After Effects 2027 Project & Render MP4:**
   - Open **Adobe After Effects 2027**, then choose **File → Scripts → Run Script File…** and select `docs/marketing/build_awbah_promo.jsx` (or run via Terminal once AE is open: `osascript -e 'tell application "Adobe After Effects 2027" to DoScriptFile (POSIX file "/tmp/awbah_build/docs/marketing/build_awbah_promo.jsx")'`).
   - Verify `docs/marketing/AWBAH_First_Launch.aep` is saved, then either render inside AE or hand off to **Adobe Media Encoder 2027** (`H.264 — Match Source High Bitrate`) to export `AWBAH_Promo_16x9_4K.mp4`, `AWBAH_Reel_9x16.mp4`, and `AWBAH_Square_1x1.mp4` into `docs/marketing/renders/`.
4. **Figma / Canva Static Poster Export:**
   - Duplicate the 4 artboards (`1080×1080`, `1080×1350`, `1080×1920`, `1920×1080`) using Section 3 specs + `docs/marketing/launch_copy.md` headlines, and export PNG/JPGs into `docs/marketing/exports/`.
