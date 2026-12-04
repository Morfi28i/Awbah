# أَوْبَة · Awbah — سجل المهام والتسليم الحي (Handoff & Live Tracker)

> **قاعدة إلزامية لكل مطوّر أو Agent:** أضِف كل مهمة وطلب أولاً بأول فور وروده، وراجع هذا الملف قبل البدء وقبل أي تسليم للتأكد من أن **كل المهام مكتوبة ومفصّلة نقطة بنقطة وبروابط الملفات والأسطر** ([`AGENTS.md §٣`](AGENTS.md)).
> **قاعدة تجميع التحديثات (جديد — إلزامي):** عندما تحتوي دفعة العمل على **أكثر من تاسك أو ميزة**، يجب تنفيذها واختبارها بالكامل معاً وإطلاقها في **تحديث واحد مجمّع (`One Unified Release`)**؛ **ممنوع إصدار تحديث منفصل لكل ميزة** ([`AGENTS.md §٣`](AGENTS.md)).
> **منهجية التنفيذ الموصى بها:** حدّد في كل مهمة **المسمى الوظيفي الدقيق (`Job Title`)** وطبق معاييره المهنية، واستنفد كل السبل المشروعة لإتمام كل مهمة 100% دون الإخلال بأي شرط ([`AGENTS.md §٦`](AGENTS.md))، وفعّل العمل المتوازي عبر **`@[plugin:swarm]` (`/swarm`)**، واستخدم **العصف الذهني (`Brainstorming`)** في الحوارات والقرارات التصميمية/المعمارية التي تحتاجه، وابحث واستخدم أفضل **البلاجنز والإكستنشنز و`MCP Servers` (سواء من المتجر أو المشاريع مفتوحة المصدر على GitHub والمجتمع)** بجانب **المكتبات والمشاريع مفتوحة المصدر** المناسبة لكل مهمة ([`AGENTS.md §٥`](AGENTS.md)).
> آخر تحديث: 2026-12-04 (مراجعة وتدقيق شامل بعد `v1.2.5.1` — فرز التجربة الفعلية vs غير الفعلية وإعادة الترتيب الصارم `P0 → P1 → P2`)
> قنوات Android الجاهزة للبناء:
> - المسار الانتقالي الأخير للهوية القديمة (`legacy`): `app.sakina.app` · الإصدار الظاهر `1.2.1.1` (`versionCode = 19`) — آخر تحديث يصل لمستخدمي `1.2.0` وما قبله بنفس شهادة التوقيع لحفظ البيانات ثم تتوقف إشعارات التحديث اللاحقة لهذه الهوية.
> - المسار الأساسي الدائم (`awbah`): `app.awbah.app` · الإصدار الحالي **`1.2.5.1`** (`versionCode = 20 + GITHUB_RUN_NUMBER` في CI) — موقّع بمفتاح release خاص (`821d39f9…`) بتدوير مفتاح v3 من المفتاح القديم (`9e1318fc…`) فالتحديث يركب فوق أي نسخة سابقة ببياناتها. الويب: <https://awbah.pages.dev> (Cloudflare Pages).
> - صيغة `pubspec.yaml` هي `1.2.5+24` (pubspec لا يقبل ٤ مقاطع)، والإصدار الظاهر `AWBAH_APP_VERSION` من CI (`--dart-define`) والافتراضي في `lib/screens/about.dart` = `1.2.5.1`؛ `android/app/build.gradle.kts` (`productFlavors`: `legacy` و`awbah`) يضبط `applicationId`.
> المستودع الرسمي: <https://github.com/Morfi28i/Awbah> · المسار النشط محلياً: `/Users/morphine/Desktop/أَوْبَة · Awbah` (رابط رمزي ASCII للبناء: `/tmp/awbah_build`).

---

## ⚡ اختصارات سريعة للتعديل المباشر (`SHORTCUTS.md` Quick-Jump)

> **قاعدة دائمة:** قبل البحث اليدوي، افتح [**دليل الاختصارات الشامل `SHORTCUTS.md`**](SHORTCUTS.md) (١٠٤ اختصارات عبر ١١ قسماً بأرقام أسطر اتراجعت آلياً 2026-12-04) أو استخدم الجدول المختصر التالي، وحدّث أرقام الأسطر فور تعديل أي ميزة:

| القسم | الوصول السريع المباشر |
| :--- | :--- |
| ١. الثيم والزجاج السائل والخطوط | [`SHORTCUTS.md §١`](SHORTCUTS.md#L9-L22) · [`lib/theme.dart`](lib/theme.dart#L210-L1055) · [`lib/screens/home.dart`](lib/screens/home.dart#L18-L243) · [`lib/widgets/living_bg.dart`](lib/widgets/living_bg.dart#L16-L683) |
| ٢. شاشة البداية والبسملة والذكر المتجدد | [`SHORTCUTS.md §٢`](SHORTCUTS.md#L25-L33) · [`lib/screens/splash.dart`](lib/screens/splash.dart#L18-L383) · [`lib/main.dart`](lib/main.dart#L25-L66) |
| ٣. المواقيت والمدينة والقبلة | [`SHORTCUTS.md §٣`](SHORTCUTS.md#L36-L48) · [`lib/data/prayer.dart`](lib/data/prayer.dart#L11-L284) · [`lib/services/location.dart`](lib/services/location.dart#L7-L67) · [`lib/screens/today.dart`](lib/screens/today.dart#L26-L950) |
| ٤. المصحف والزوم بإصبعين والـ ٥٣ قارئاً | [`SHORTCUTS.md §٤`](SHORTCUTS.md#L51-L64) · [`lib/screens/quran_reader.dart`](lib/screens/quran_reader.dart#L2057-L3245) · [`lib/services/audio.dart`](lib/services/audio.dart#L128-L1299) · [`lib/widgets/quran_share.dart`](lib/widgets/quran_share.dart#L16-L239) |
| ٥. الأذكار والسبحة والختمة والزكاة | [`SHORTCUTS.md §٥`](SHORTCUTS.md#L67-L77) · [`lib/screens/hisn.dart`](lib/screens/hisn.dart#L18-L440) · [`lib/screens/features.dart`](lib/screens/features.dart#L44-L754) · [`lib/screens/more.dart`](lib/screens/more.dart#L21-L736) |
| ٦. أصوات الأذان (٢٤٣) والمنبّه والصامت | [`SHORTCUTS.md §٦`](SHORTCUTS.md#L79-L93) · [`lib/screens/adhan_voices.dart`](lib/screens/adhan_voices.dart#L21-L978) · [`lib/services/notify.dart`](lib/services/notify.dart#L24-L826) · [`AdhanService.kt`](android/app/src/main/kotlin/app/sakina/app/AdhanService.kt#L31-L315) |
| ٧. الحفظ المحلي (JSON) والملف الشخصي واللغة | [`SHORTCUTS.md §٧`](SHORTCUTS.md#L96-L104) · [`lib/services/local_backup.dart`](lib/services/local_backup.dart#L15-L256) · [`lib/screens/profile.dart`](lib/screens/profile.dart#L22-L791) · [`lib/data/l10n.dart`](lib/data/l10n.dart#L7-L34) |
| ٨. نظام التحديث الداخلي (`1.2.1.1` / `1.2.2.0`) | [`SHORTCUTS.md §٨`](SHORTCUTS.md#L107-L116) · [`lib/services/updates.dart`](lib/services/updates.dart#L19-L410) · [`android/app/build.gradle.kts`](android/app/build.gradle.kts#L34-L69) |
| ٩. الويدجتس الـ ١٠ المتحركة (`ViewFlipper` + `Today 4×4`) | [`SHORTCUTS.md §٩`](SHORTCUTS.md#L119-L135) · [`SakinaWidget.kt`](android/app/src/main/kotlin/app/sakina/app/SakinaWidget.kt#L47-L1788) · [`sakina_widget_img.xml`](android/app/src/main/res/layout/sakina_widget_img.xml#L1-L35) |
| ١٠. الساعة Wear OS والأيفون وCI والموكابس | [`SHORTCUTS.md §١٠`](SHORTCUTS.md#L138-L150) · [`wear/MainActivity.kt`](android/wear/src/main/kotlin/app/sakina/app/MainActivity.kt#L89-L488) · [`.github/workflows/build.yml`](.github/workflows/build.yml#L1-L212) |
| ١١. الويب وCloudflare والتوقيع وDrive والتخصيص | [`SHORTCUTS.md §١١`](SHORTCUTS.md#L167-L190) · [`lib/services/web_routes.dart`](lib/services/web_routes.dart) · [`lib/services/drive_backup.dart`](lib/services/drive_backup.dart) · [`web/index.html`](web/index.html) · [`.github/workflows/build.yml`](.github/workflows/build.yml#L108-L150) |

---

## 🔄 ١. تاسكات شغالين عليها حالياً (In Progress — مهام قيد التنفيذ الفعلي الآن)

### ما زال مفتوحاً الآن (مرتب صارمًا `P0 → P1 → P2`)
- [ ] **P1 — قرارات وموافقات منتظرة من المستخدم (قبل التنفيذ في الدفعة المجمّعة القادمة):**
  1. أسرار `CLOUDFLARE_API_TOKEN` + `CLOUDFLARE_ACCOUNT_ID` في GitHub لتفعيل النشر التلقائي للويب من CI (النشر حالياً يدوي من الماك — راجع `SHORTCUTS.md §١١`).
  2. اتجاه إعادة التصميم الجذرية بعيداً عن `amirmhmdart/Sakina` + مراجعة ترخيص **GPL-3.0** (اسم الحزمة في `pubspec.yaml` لا يزال `sakina` ولا يوجد ملف `LICENSE` في المستودع).
  3. تذكير الأذكار العائم فوق التطبيقات (`SYSTEM_ALERT_WINDOW` وقيود سياسة Google Play) مقابل اعتماد بديل إشعار «ذكر» دوري قابل للتخصيص.
  4. مصدر تفسير أو ترجمة مختصرة مرخّص لبطاقة مشاركة الآيات (`quran_share.dart`).
  5. إتاحة جهاز هاتف Android حقيقي للتجربة الفعلية (سحب الإشعارات وسكرين شوت، لانشرات متعددة، واقتران ساعة Wear OS مع الهاتف).
  6. مصير الملفين غير المتتبعين في Git (`docs/AWBAH_Architecture_Repo_and_Stack.html` و`.pdf`): إضافتهما للمستودع أم تجاهلهما/حذفهما.
- [ ] **P1 — تفعيل Google Drive الاختياري (`appDataFolder`) — (الكود جاهز ومخفي بانتظار الـ Client IDs):**
  - **حالة التحقق الحالية:** 🧪 تم اختباره على المحاكي فقط بـ Client ID تجريبي (فتح شاشة الحساب وإلغاء نظيف)، ولم يُختبر بعد برفع/استرجاع فعلي عبر OAuth حقيقي.
  1. Google Cloud ← مشروع AWBAH ← **Google Auth Platform** ← Audience = External + test users ← Data access: scope `https://www.googleapis.com/auth/drive.appdata` ← تفعيل **Google Drive API**.
  2. Clients: **Web** (origins `https://awbah.pages.dev` و`http://localhost:8095`)، **Android** `app.awbah.app` بالـ SHA-1 الجديد `82:1D:39:F9:37:53:9E:E5:95:D6:FE:5E:11:4D:F7:4E:6C:66:CE:E9` + client ثانٍ بالقديم `9E:13:18:FC:B0:95:40:9D:E9:91:5D:EC:9E:B7:40:57:85:38:8D:FE`، **iOS** bundle `app.sakina.sakina`.
  3. بعد استلام الـ IDs: `gh variable set AWBAH_GOOGLE_WEB_CLIENT_ID --body <web>` و`gh variable set AWBAH_GOOGLE_IOS_CLIENT_ID --body <ios>` ثم تضمينها ضمن التحديث المجمّع القادم (CI يحقنهما via `--dart-define` ويحدّث `GIDClientID` + URL scheme في `ios/Runner/Info.plist`).
  4. إضافة زر «استرجاع من Drive» جنب «استرجاع نسخة» في [`lib/screens/onboarding.dart`](lib/screens/onboarding.dart)، وترجمة عبارة الترحيب «بلا حساب» إلى «الحساب اختياري»، ثم تجربة الرفع/الاسترجاع/الفصل فعلياً على Android وiOS والويب.
- [ ] **P2 — قرار اتجاه تقليب صفحات المصحف:** على iOS/أندرويد السحب من اليمين للشمال ينتقل للصفحة التالية (عكس المصحف الورقي العربي الذي يقلب من اليسار لليمين). ينتظر تأكيد المستخدم قبل تعديله حتى لا يتفاجأ المستخدمون المعتادون.

## ⏭️ ٢. تاسكات هنشتغل عليها بعد كده (Up Next / Queued — مرتبة صارمًا `P0 → P1 → P2` وبتمييز التجربة الفعلية vs غير الفعلية)

> **تذكير تنفيذي إلزامي ([`AGENTS.md §٣`](AGENTS.md)):** عندما تتضمن دفعة العمل أكثر من تاسك أو ميزة، يجب إنهاء كل التاسكات وتجربتها وإخراجها معاً في **تحديث واحد مجمّع**؛ **ممنوع إطلاق تحديث منفصل لكل ميزة**.

---

### 🔴 أولاً: `P0` — المهام الحرجة وبوابات التحقق والأمان الإلزامية

- [ ] **P0 — التحقق الفعلي على هاتف حقيقي من الأداء وسحب شريط الإشعارات والـ `Tickers` المتبقية (`lib/screens/quran_reader.dart`, `lib/screens/onboarding.dart`):**
  - **✅ تم بالتنفيذ والقياس (`emulator-5554 --profile` 2026-12-03):** إصلاح سبب التشبع الرئيسي للـ GPU في [`LivingBackground`](lib/widgets/living_bg.dart) (`_skyFps = 20` + إيقاف عند الخلفية/التغطية/`reduceMotion`) + تقليص [`LiquidShimmer`](lib/widgets/motion.dart) + مشاركة الضبابية عبر `BackdropGroup`/`BackdropFilter.grouped` في [`lib/theme.dart`](lib/theme.dart) (تخفيض CPU للترحيب `-53%` وتكلفة الإطار `-24%`).
  - **🧪 تجربة غير فعلية على هاتف متوسط حقيقي / ⬜ المتبقي للتسليم:**
    1. اختبار سحب شريط الإشعارات ولقطة الشاشة + شاشة قص السكرين شوت يدوياً أثناء فتح التطبيق على **هاتف Android متوسط حقيقي** (`adb` / يدوي — المحاكي لا يمثّل سلوك SystemUI الفعلي).
    2. مراجعة ووقف أي `Tickers` غير لازمة على [`lib/screens/quran_reader.dart`](lib/screens/quran_reader.dart) (`BackdropFilter` في `L1147`/`L1328`) و[`lib/screens/onboarding.dart#L473`](lib/screens/onboarding.dart#L473).

- [ ] **P0 — اختبار نهاية لنهاية على هاتف حقيقي لاستعادة أصوات الأذان بعد النسخة الاحتياطية (`JSON Backup & Restore`):**
  - **🧪 تم بالكود واختبار الوحدة فقط (`test/backup_voices_test.dart` 2026-12-03):** تضمين أصوات الهاتف (`my_*`) بـ `base64` (`8MB` ملف / `40MB` إجمالي) في `_collectVoices` + إعادة التوطين وتنزيل الكتالوج و`forgetVoice` و`Notify.rescheduleAll()` + whitelist المفاتيح في [`lib/services/local_backup.dart`](lib/services/local_backup.dart).
  - **⬜ المتبقي (تجربة فعلية 100%):** تنفيذ دورة كاملة على **هاتف حقيقي**: اختيار صوت أذان مخصص + صوت من الكتالوج ← تصدير JSON ← حذف التطبيق وتثبيته نظيفاً ← استعادة JSON ← تشغيل المعاينة وتأكيد رنين منبّه الأذان الفعلي بالصوت المستعاد.

- [ ] **P0 — فحص أصالة وتجربة `amirmhmdart/Sakina` حيّاً + إعادة التصميم البريميوم البسيط لـ أَوْبَة + حسم ترخيص `GPL-3.0`:**
  - **✅ تم بالكود والفحص الثابت:** استنساخ المستودع إلى `~/src-refs/Sakina` (ترخيص `GPL-3.0`) + التحقق من تطابق خطوطه بايت ببايت مع خطوط أوبة (`IBMPlexSansArabic-*`, `NotoNaskhArabic`) + إضافة `Glass(glow:)` على بطاقة الصلاة القادمة و`GlowRing` ثابت بدون ticker في [`lib/theme.dart`](lib/theme.dart).
  - **🧪 غير مُجرّب فعلياً حتى الآن / ⬜ المتبقي للتسليم:**
    1. بناء وتشغيل `~/src-refs/Sakina` فعلياً على المحاكي/الهاتف وأخذ لقطات مقارنة شاشة بشاشة مع أوبة (`Splash`, `Today`, `Quran`, `Mushaf`, `Adhkar`, `Tasbih`, `Qibla`, `Khatma`, `Profile`, `More`, `Widgets`).
    2. عقد جلسة **عصف ذهني (`Brainstorming`)** مع المستخدم لحسم اتجاه إعادة التصميم الجذرية الأصلية لـ **أَوْبَة** (جمع الفخامة الاحترافية بالبساطة الشاملة مع استلهام أفضل أفكار التخصيص وتناسق الثيمات والـ Glow).
    3. **مراجعة قانونية/ترخيص:** `pubspec.yaml` لا يزال يحمل `name: sakina` والمشروع مشتق من `Sakina (GPL-3.0)` بدون ملف `LICENSE` في المستودع — حسم إضافة `LICENSE` ومطابقة اسم الحزمة.

- [ ] **P0 — تفاعلية وفيجوالز الويدجتس غير التفاعلية + إعادة توليد المعاينات الـ ٩ القديمة بالأسود `#000000` + مطابقة الجهاز الحقيقي:**
  - **✅ تم بالتجربة الفعلية على `emulator-5554` (2026-12-03):** تعميق الأسود في `drawLivingCard` ([`SakinaWidget.kt`](android/app/src/main/kotlin/app/sakina/app/SakinaWidget.kt))، تحويل `TodayWidget` إلى `4×3` مبسّط مع سطر ذكر يتغير كل ١٠ دقائق ولمس تفاعلي + `fitXY` ومعاينته الحية الجديدة، وتطبيق `#navSeg` في [`lib/screens/home.dart`](lib/screens/home.dart) + إصلاح ثيم الـ Dock وتحديث تباين الداكن والفاتح في [`lib/theme.dart`](lib/theme.dart).
  - **⬜ لم يُنفّذ بعد / غير مُجرّب على هاتف فعلي:**
    1. جعل الويدجتس غير التفاعلية حالياً تفاعلية بالكامل باللمس المباشر والفيجوالز و`ViewFlipper`/`Chronometer` (طبقة `FrameLayout` + `SakinaWidgets.signed()` لـ `FivePrayersWidget` و`SunPathWidget` و`HijriWidget` و`TransparentLineWidget` و`WirdWidget` و`SakinaWidget`، ومراجعة بقية الـ ١٣ ويدجت).
    2. إعادة توليد **المعاينات الـ ٩ القديمة (`widget_preview_*.png`)** ولوحة [`docs/widgets.jpg`](docs/widgets.jpg) بالأسود الأعمق `#000000` (في `1.2.5.0` تم توليد معاينات `Today 4×3` و`Ayah` و`NightTimes` و`Qibla` فقط، بينما المعاينات القديمة ما زالت بالدرجة الرمادية الأفتح).
    3. التحقق الحي من مطابقة التصميم وخط `ThmanyahSans` لكل الـ ١٣ ويدجت ومطابقة `#navSeg` والـ `Liquid Glass` على **هاتف حقيقي** (وليس المحاكي فقط).

- [ ] **P0 (بوابة ختام إلزامية قبل أي تحديث مجمّع — [`AGENTS.md §٤`](AGENTS.md)) — اختبار السلاسة والأداء الشامل عبر المنصات الخمس (`End-to-End Cross-Platform Smoothness Gate`):**
  - تُنفّذ هذه البوابة قبل إطلاق **التحديث الواحد المجمّع** بعد انتهاء جميع تاسكات الدفعة (ولا يُصدر تحديث لكل ميزة وحدها):
    1. **Android Mobile (`app.awbah.app`):** قياس `flutter run --profile` + `gfxinfo` لـ 60fps، سحب الإشعارات وسكرين شوت النظام على هاتف فعلي، التمرير في المصحف والأذكار، التوتوريال، التخصيص والـ Glow، والوضعين الداكن والفاتح.
    2. **Home-Screen Widgets (١٣ ويدجت × ٤ ثيمات + `Today 4×3`):** فحص حي عبر `adb` + لانشرات متعددة للتأكد من `100% Fit` وسلاسة `ViewFlipper` وتجديد الذكر كل ١٠ دقائق وقفل التسجيل قبل الوقت.
    3. **Wear OS Watch (`app.awbah.app`):** اختبار السلاسة والمزامنة الحية مع الهاتف، المواقيت، «صلّيت؟»، السبحة، والـ Tile/Complication.
    4. **iOS (`IPA / Simulator & Device`):** فحص الأداء والتنقل والتلاوة والمصحف والتخصيص بعد آخر تعديلات الدفعة.
    5. **Web App (`Flutter Web / awbah.pages.dev`):** اختبار السلاسة في متصفحات الديسكتوب والموبايل، التلاوة، التخزين/المشاركة، وتجربة PWA.
    6. **الإصلاح والاختتام:** حل كل لاج أو خلل مرصود وإعادة التحقق قبل إغلاق البوابة.

- [ ] **P0 (بوابة أمان وتكامل إلزامية قبل أي تحديث مجمّع) — فحص عدم التعارض (`Zero-Regression`) + اختبار الاختراق الدفاعي الكامل (`Red-Team / Pentest Self-Audit`):**
  - **✅ ثغرات تم سدّها بالفعل في `1.2.5.x`:** (١) Whitelist مفاتيح JSON ومنع حقن المسارات في `_applyPrefs` (`local_backup.dart` + `backup_voices_test.dart`)، (٢) توقيع `PendingIntent` بتوكن لكل تثبيت [`SakinaWidgets.signed`](android/app/src/main/kotlin/app/sakina/app/SakinaWidget.kt#L69) وإزالة exported widget action filters، (٣) تدوير مفتاح release خاص بتوقيع v3 (`821d39f9…`) لـ `app.awbah.app`، (٤) تفعيل `android:usesCleartextTraffic="false"` في [`AndroidManifest.xml#L25`](android/app/src/main/AndroidManifest.xml#L25).
  - **⬜ لا يزال مفتوحاً ومطلوباً سده وفحصه قبل الإصدار المجمّع القادم (تم التحقق منه في الكود بتاريخ 2026-12-04):**
    1. **حماية [`MainActivity.kt#L105-L152`](android/app/src/main/kotlin/app/sakina/app/MainActivity.kt#L105-L152) من Path Traversal والتحقق من التوقيع:** إضافة تحقق `canonicalPath` داخل مسار التطبيق لـ `soundUri` (`L133`) و`rawFile` (`L142`) لمنع `../`، والتحقق البرمجي من `signingInfo` ومعرّف الحزمة في `installApk` (`L105`).
    2. **تقييد النسخ التلقائي وتصغير الكود:** ضبط `android:allowBackup="false"` صراحةً في [`AndroidManifest.xml#L20-L26`](android/app/src/main/AndroidManifest.xml#L20-L26)، وتفعيل `isMinifyEnabled = true` + قواعد ProGuard/R8 (حالياً `isMinifyEnabled = false` في [`android/app/build.gradle.kts#L66`](android/app/build.gradle.kts#L66)).
    3. **فحص الثنائي والويب والشبكة:** فحص APK النهائي بـ `apktool` / `strings` لتأكيد عدم تسرب أي أسرار، اختبار `Zero-Regression` عبر المصحف/الزوم/السماء/الباك أب/الصلاة/الساعة، تدقيق `CSP` و`XSS/DOM Injection` على الويب، وأمن `SYSTEM_ALERT_WINDOW` / OAuth إذا فُعّلا.

---

### 🟠 ثانياً: `P1` — استكمال المزايا والتجربة الحية على الأجهزة

- [ ] **P1 — استكمال مركز تخصيص الواجهة ([`lib/screens/customize.dart`](lib/screens/customize.dart)):**
  - **✅ تم بالتنفيذ واختبار الوحدة (`customize_test.dart` + `1.2.4.0`):** المظهر، لون الهوية، السماء، الزجاج، حجم الخط، شاشة البداية، أسماء الشريط، الأرقام (`Settings.digits`)، ترتيب بطاقات اليوم (`Settings.todayOrder`)، الاهتزاز (`Settings.haptics`)، وتقليل الحركة.
  - **⬜ المتبقي للتسليم:**
    1. إضافة إمكانية **إخفاء/إظهار** كل كارت من بطاقات شاشة «اليوم» فردياً (الترتيب فقط متاح حالياً).
    2. استبدال `onReorder` المهمل بـ `onReorderItem` في `lib/screens/customize.dart:110` (ظاهر في `flutter analyze`) والتحقق الفعلي من التخصيص كاملًا على هاتف حقيقي.

- [ ] **P1 — التحقق النهاري الفعلي من الشمس والمسار السماوي (`astro.dart` + `living_bg.dart`):**
  - **🧪 تم بالكود واختبار الوحدة (`test/astro_test.dart`):** محرك Meeus الفلكي + جدول NASA للكسوف والخسوف 2026–2040 محلياً لكل مدينة، ربط السماء بالوقت الحقيقي لا الثيم، طور القمر على ويدجت الهجري، وتنبيه `PingKind.eclipse` قبل الحدث بـ ٢٤ ساعة.
  - **⬜ المتبقي (تجربة فعلية):** أخذ وفحص لقطة نهارية حية للشمس ومراحلها أثناء النهار على جهاز فعلي.

- [ ] **P1 — الأذكار (`lib/screens/hisn.dart`): حسم وتنفيذ تذكير الأذكار العائم فوق التطبيقات (`Floating Dhikr Reminder`):**
  - **✅ تم وتأكد (`2026-12-03`):** هزة الكارت الجيبية (`_shake` 420ms) والهابتيك المتدرج التنازلي مع العداد والفصل (وتصحيح استدعاء ذاتي لا نهائي أثناء الفحص).
  - **⬜ لم يُنفّذ بعد (بانتظار قرار المستخدم):** دراسة آلية `amirmhmdart/Sakina` وتنفيذ تذكير الأذكار العائم فوق التطبيقات (`SYSTEM_ALERT_WINDOW` مع حماية Overlay Abuse) أو بديله الخفيف كإشعار «ذكر» دوري مخصص في [`settings_screen.dart#L72`](lib/screens/settings_screen.dart#L72).

- [ ] **P1 — التحقق الحي لتعدد الثيمات عبر الـ ١٣ ويدجت × ٤ ثيمات على لانشرات حقيقية (`WidgetThemeActivity.kt` + `SakinaWidget.kt`):**
  - **✅ تم بالكود والمعاينات (`2026-12-03 / 1.2.5.0`):** محرك الـ ٤ ثيمات لكل `appWidgetId` (`OLED` / `Crystal Light` / شفاف / سماء ليلية) + [`WidgetThemeActivity.kt`](android/app/src/main/kotlin/app/sakina/app/WidgetThemeActivity.kt) + ويدجتس `AyahWidget` و`NightTimesWidget` و`QiblaWidget` و`WirdWidget` ومعايناتها.
  - **⬜ المتبقي (تجربة فعلية):** تجربة وضع كل من الـ ١٣ ويدجت بكل الثيمات الأربعة وإعادة تهيئتها على هاتف حقيقي عبر عدة لانشرات (Pixel / OneUI / MIUI / AOSP).

- [ ] **P1 — مشاركة الآيات (`lib/widgets/quran_share.dart`): إضافة التفسير/الترجمة المختصرة بمصدر مرخّص + تجربة مشاركة فعلية:**
  - **✅ تم بالتنفيذ (`2026-12-03` + `1.2.4.0`):** اختيار خط المصحف، الحجم ٧٠–١٦٠٪، المحاذاة، المقاسات (`1:1`, `4:5`, `9:16`, تلقائي)، الزخارف وعلامة أوبة، وخلفية «سماء أوبة».
  - **⬜ المتبقي:** إضافة خيار عرض تفسير أو ترجمة مختصرة فور حسم مصدر موثوق ومرخّص من المستخدم، وتجربة تصدير ومشاركة الصورة فعلياً على Android وiOS.

- [ ] **P1 — ساعة Wear OS (`app.awbah.app`): اختبار الاقتران والمزامنة الحية ساعة↔موبايل:**
  - **🧪 تم بالكود وCI فقط (`2026-12-03`):** فصل نكهتي `legacy` و`awbah` في [`android/wear/build.gradle.kts`](android/wear/build.gradle.kts) وتأكيد `aapt` (`app.awbah.app` مطابقة لشهادة الموبايل وإصداره) وإرفاق `AWBAH-${TAG}-awbah-watch-wearos.apk` في [`build.yml`](.github/workflows/build.yml).
  - **⬜ المتبقي (تجربة فعلية):** اختبار اقتران فعلي بالبلوتوث بين ساعة Wear OS حقيقية وهاتف مثبّت عليه `app.awbah.app` لمزامنة المواقيت والمدينة وعلامات «صلّيت؟» ([`WearSync.kt`](android/app/src/main/kotlin/app/sakina/app/WearSync.kt) ↔ [`PhoneLink.kt`](android/wear/src/main/kotlin/app/sakina/app/PhoneLink.kt)).

- [ ] **P1 — تجهيز بوابة `Play Protect` + تجربة `SAF DocumentsUI` الحية + لوحة `SWARM` (`4788`):**
  - **✅ تم التوقيع (`v1.2.5.0`):** تدوير مفتاح release (`821d39f9…`) بتوقيع v3 lineage في `~/AWBAH-signing/`.
  - **⬜ المتبقي:** معالجة أثر `isMinifyEnabled = false` و`REQUEST_INSTALL_PACKAGES`، إعداد خطوات الاستئناف وفحص Play Protect الفعلي على هاتف، أتمتة/تجربة Save As وRestore التفاعلية على Android `DocumentsUI`، وربط حالة المراحل الحقيقية بلوحة `SWARM` على `http://127.0.0.1:4788` وقت تشغيل `/swarm`.

---

### 🔵 ثالثاً: `P2` — الويب المتكامل وحزمة الإطلاق التسويقية الموحدة

- [ ] **P2 — استكمال النواقص المتبقية في تطبيق الويب (`PWA / https://awbah.pages.dev`):**
  - **✅ تم والتجربة الحية (`1.2.4.0`–`1.2.5.1` على Chrome Desktop/Mobile وSafari iPhone):** النشر على Cloudflare Pages، الروابط المباشرة لكل شاشة ([`web_routes.dart`](lib/services/web_routes.dart))، بث التلاوات والأذانات (`/sounds/*.mp3`)، عمود 520px والـ safe areas.
  - **⬜ المتبقي (مكشوف وغير منفذ/مختبر بعد على الويب):**
    1. **الأذان والتنبيهات على الويب:** حالياً `Notify` يطبّق no-op على `kIsWeb` ([`lib/services/notify.dart`](lib/services/notify.dart)) — المطلوب دعم Web Notifications وتنبيه داخل التبويب المفتوح.
    2. **النسخ الاحتياطي JSON على الويب:** `_collectPayload`/`_collectVoices` ما زالت تعتمد على `dart:io File` ولم تُختبر/تُبدَّل بتنزيل ورفع المتصفح.
    3. **مشاركة صورة الآية على الويب:** تعتمد حالياً على `path_provider` + `dart:io File` ولم تُبدَّل بتنزيل Blob/Share API للمتصفح.
    4. **صفحة/عرض تفاعلي للويدجتس داخل الويب** + تفعيل النشر التلقائي من CI فور إضافة أسرار Cloudflare (`CLOUDFLARE_API_TOKEN` + `CLOUDFLARE_ACCOUNT_ID`).

- [ ] **P2 (بوابة نشر موحّدة للتحديث المجمّع الواحد — بصيغة «إصدار أولي للتطبيق» للدفعة القادمة فقط، ثم «تحديث» لما بعدها) — التغذية البصرية + موشن جرافيك `After Effects 2027` + صور `Figma & Canva` + إعلان نصي:**
  - تُنتج الحزمة التسويقية الكاملة **مرة واحدة لكل تحديث مجمّع** (لا لكل ميزة منفردة) مع إبراز قيمة التفرد («ليه يختار أَوْبَة عن غيرها»، [`AGENTS.md §٢`](AGENTS.md)):
    1. **التغذية البصرية أولاً من متصفح الجهاز الأساسي:** **Pinterest** و**Instagram** (مع Behance/Dribbble عند الحاجة) لدراسة أحدث أساليب موشن جرافيك التطبيقات والموكابس الفاخرة.
    2. **فيديو موشن جرافيك موكاب احترافي وبريميوم على `Adobe After Effects 2027` و`Adobe Media Encoder 2027`:** حفظ `.aep` وتصدير `MP4` يستعرض موكابس أوبة الفعلية والـ Liquid Glass وسماء أوبة وخط `ThmanyahSans`.
    3. **صور وسلايدات إعلانية عبر `Figma` و`Canva` في متصفح المستخدم الأساسي:** مقاسات `1:1`، `4:5`، `9:16`، `16:9` جاهزة للنشر.
    4. **الإعلان النصي المتكامل (عربي + إنجليزي، رسمي وودود):** متناسق مع الصور والفيديو وبصيغة **إصدار أولي** للدفعة المجمّعة القادمة.

---

## ✅ ٣. تاسكات خلصت بالكامل (Done — تم تنفيذها والتحقق منها)

### أعمال مكتملة ومنقولة من القائمة بعد المراجعة (`2026-12-03` – `2026-12-04`)
- [x] **P1 — إضافة القارئين «أحمد ديبان» و«حسام الأجاوي» ([`lib/services/audio.dart`](lib/services/audio.dart)):** `ahmad-deeban/r1` (١١٤ سورة حفص من `cdn.mp3quran.net`) و`hossam-agawy/r1` (١٨ سورة من `archive.org` مع خريطة `files` للأسماء غير المنتظمة) — كل الروابط ردّت `HTTP 206 audio/mpeg`، وتحديث العداد في `README.md` إلى `55` قارئاً + اختبار آلي في [`test/adhan_voices_test.dart`](test/adhan_voices_test.dart).
- [x] **P1 — المصحف شاشة كاملة + إخفاء المشغّل السفلي خلف أيقونة + `_FitPage` لاحتواء الصفحة بدون سحب ([`lib/screens/quran_reader.dart`](lib/screens/quran_reader.dart)):** المشغّل مخفي افتراضياً خلف أيقونة السماعة (يعود بالضغط لإخفائه/تشغيله)، الحشوة السفلية تظهر وقت فتح المشغّل فقط، `_FitPage` يعيد رصّ السطور بعرض كامل ثم يصغّر (`≥ 0.72`) حتى تسع الصفحة كاملة في أصغر خط بدون سحب. **✅ اتجرب فعلياً على المحاكي (صفحة ٧) وiOS Simulator (صفحة ١ و٢).**
- [x] **P1 — منع تسجيل «صلّيت؟» قبل دخول وقت الصلاة في كل الواجهات:** حظر مركزي في `PrayedWidget.onReceive` ([`SakinaWidget.kt`](android/app/src/main/kotlin/app/sakina/app/SakinaWidget.kt)) لأي ويدجت مع رسالة «لسه وقت الصلاة ما دخلش»، ونفس القيد في [`lib/screens/profile.dart`](lib/screens/profile.dart) مع SnackBar و[`lib/screens/today.dart`](lib/screens/today.dart) وساعة Wear OS (بينما إلغاء العلامة مسموح دائماً). **✅ اتجرب فعلياً على `emulator-5554`.**
- [x] **P1 — جولة المميزات التعريفية (`ShowcaseScreen`) وعرض «ما الجديد» المبسط بلغة أوبة ([`lib/screens/showcase.dart`](lib/screens/showcase.dart), [`lib/services/release_notes.dart`](lib/services/release_notes.dart)):** ٦ شرائح توضح «ليه أوبة» + بطاقات «الجديد» لكل إصدار (بما فيها بطاقة `1.2.5.1` المضافة في `dd53aa3` لتصل مع التحديث المجمّع القادم)، وقراءة أقسام `<!-- LANG:AR/EN -->` وحذف التفاصيل الهندسية في بطاقة التحديث وإشعاره + اختبار [`test/showcase_test.dart`](test/showcase_test.dart) ✅. *(تم تحديث موضع الجولة لتظهر بعد إكمال الإعداد `onboarding` في `1.2.4.0`)*.
- [x] **P2 — الرفع والنشر المبدئي وتوجيه تحديثات `<= 1.2.0` (`v1.2.1.1` و`v1.2.2.0`):** نشر `v1.2.1.1` (`legacy`, `app.sakina.app`) كـ `/releases/latest` وتأمين `--latest=false` لإصدارات `v1.2.2.0+` (`awbah`, `app.awbah.app`) في [`.github/workflows/build.yml`](.github/workflows/build.yml) مع الإبقاء على `v1.0.0` و`v1.1.0` و`v1.2.0`.


### مراجعة شاملة 2026-12-04 (طلب المستخدم: «راجع الملفات تاني وراجع الستاتيو والتاسكات والاختصارات وكل حاجة عشان فيه حاجات ناقصة»)
- [x] **`PROJECT_STATUS.md`:** رأس الملف بقى على `1.2.5.1` و`1.2.5+24` والتوقيع الجديد والويب؛ قسم «In Progress» بقى فيه المفتوح بس (تفعيل Drive، قرارات المستخدم، اتجاه تقليب المصحف)، والدفعات المنتهية (`1.2.4.0`، `1.2.5.0/1`، ما قبلها) اتنقلت لـ «Done»؛ بنود قديمة كانت مفتوحة وهي خلصانة اتقفلت (iOS، معاينات الويدجتس، commit دفعة 12-03 = `2c0200a`، الأرقام/الترتيب/الاهتزاز، خلفية سماء أوبة في المشاركة، `_FitPage`، مفتاح release، Qibla/Khatma)؛ وصف `wrangler.jsonc` اتصحح لـ Pages ورابط GitHub Pages القديم اتعلّم إنه اتقفل؛ بند الويب اتكتب فيه **الناقص الحقيقي** (الأذان/التنبيهات على الويب no-op، النسخ الاحتياطي ومشاركة الصورة على الويب متجربوش).
- [x] **`SHORTCUTS.md`:** سكربت قارن كل `Symbol (`Lnn`)` بالسطر الفعلي ← **١١٤ رقم سطر قديم اتصلحوا** (theme/home/today/quran_reader/audio/notify/updates/SakinaWidget/wear…)، `TodayWidget.render` يدوياً `L1129`، صف ويدجتس آية اليوم/الليل/القبلة بأرقام أسطر، عناوين الأقسام (٥٥ قارئ، ١٣ ويدجت، Today 4×3، الإصدار الحالي)، وقسم ١١ جديد: الأرقام/الاهتزاز/الترتيب، الجولة بعد التسجيل، بانر الأذان، كارت سماء أوبة، غلاف الويب والنشر، CI ويب + Google، توقيع التدوير.
- [x] **`README.md`:** ١٠ ← ١٣ ويدجت، 4×4 ← 4×3، السماء بتتبع الوقت الحقيقي (مش الثيم)، الويب مش «تلقائي» لحد أسرار Cloudflare، Drive «اختياري قريباً»، قسم English جديد «New since v1.2.2.0 (up to v1.2.5.1)».
- [x] **«الجديد» داخل التطبيق لـ `1.2.5.1`** ([`lib/screens/showcase.dart`](lib/screens/showcase.dart)) كان ناقص ← اتضاف (الويدجتس، إعداد الآيفون، الإنجليزي). **هيوصل للمستخدمين مع البيلد الجاي** لأن `v1.2.5.1` اتنشر قبل المراجعة.
- [x] **نظافة الريبو:** `test/failures/` (مخرجات golden قديمة) اتمسحت واتضافت لـ `.gitignore` مع مجلدات `swiftpm` بتاعة Xcode؛ `ios/Podfile` + `Podfile.lock` + سطور `Pods` في `ios/Flutter/*.xcconfig` اتضافوا (الطريقة القياسية لـ Flutter + CocoaPods).
- [x] **فحص المحدِّث بعد تغيير المفتاح:** `installApk` في [`MainActivity.kt`](android/app/src/main/kotlin/app/sakina/app/MainActivity.kt) مش بيثبّت شهادة معينة، وأندرويد نفسه بيتحقق من الـ lineage ← التحديث الداخلي شغال مع المفتاح الجديد (واتأكد عملياً بتثبيت APK الريليس فوق نسخة بالقديم).

### دفعة 2026-12-04 (٢) — الإصداران `1.2.5.0` و`1.2.5.1` (طلبات المستخدم: مفتاح التوقيع، الويب على كل المنصات، صفحة المصحف fit، الأصوات على الويب، رابط لكل صفحة، دومين awbah، معاينات الويدجتس، OAuth)
- [x] **P0 — مفتاح توقيع release حقيقي بتدوير المفتاح (APK Signature Scheme v3 rotation):** `~/AWBAH-signing/` (خارج الريبو، `chmod 600`): `awbah-release.jks` (RSA 4096، SHA-1 `821d39f9…cee9`)، `password.txt` (+ Keychain «AWBAH Android release key»)، `awbah.lineage` (قديم `9e1318fc…8dfe` ← جديد)، `old-sakina-debug.keystore`. أسرار GitHub: `AWBAH_RELEASE_KEY_BASE64`، `AWBAH_RELEASE_KEY_PASSWORD`، `AWBAH_SIGNING_LINEAGE_BASE64`. CI: خطوة «Rotate AWBAH APKs» تعيد توقيع `dist/*-awbah-*.apk` (موبايل + ساعة) بـ `apksigner sign … --next-signer … --lineage … --rotation-min-sdk-version 28`، والتحقق: legacy = القديم، awbah = الجديد + lineage + v2. **اتجرب فعلياً:** تحديث فوق نسخة متوقعة بالقديم على المحاكي نجح (`past signatures` فيها الاتنين).
- [x] **P0 — صفحة المصحف fit:** `_FitPage` (RenderObject) في [`lib/screens/quran_reader.dart`](lib/screens/quran_reader.dart) يعيد رصّ السطور بعرض أكبر ثم يصغّر (≥ 0.72) لحد ما الصفحة كلها تدخل الشاشة بعرض كامل وهامش ١٢–١٤؛ الأحجام المكبّرة (> 28) بتعمل scroll. اتجرب على المحاكي (صفحة ٧ كاملة).
- [x] **P0 — باج: إعلان الأحرف AM مع أرقام عربي في الويدجت** ← `fmtTimeAr()` لكل نصوص الويدجتس/الإشعارات في `notify.dart`.
- [x] **P0 — الويب: الأصوات** — `Listen`/`Recitation`/`_listenCatalog`/`AdhanNative.preview` بتعمل stream مباشر على `kIsWeb`؛ الأذانات المدمجة على `/sounds/*.mp3` (CI بينسخها). اتجرب: تلاوة الفاتحة اتقدمت لوحدها للآية ٣.
- [x] **P0 — الويب: رابط لكل صفحة** — [`lib/services/web_routes.dart`](lib/services/web_routes.dart) + `usePathUrlStrategy()`: `/` `/quran` `/adhkar` `/qibla` `/more` `/mushaf/<page>` `/quran/<surah>` `/adhkar/<n>` `/tasbih` `/customize`…، والفتح المباشر لأي رابط بيفتح نفس الصفحة. اتجرب: `/quran` و `/mushaf/1`.
- [x] **P0 — الويب على كل المنصات:** viewport-fit/safe areas، أيقونة iOS 180، `apple-mobile-web-app-capable`، شاشة تحميل، CanvasKit محلي، عمود ٥٢٠px في الشاشات العريضة، الإعداد على الويب = إشعارات بس. اتجرب desktop 1280 + mobile 375.
- [x] **P0 — الدومين `awbah.pages.dev`** (Cloudflare Pages، `wrangler.jsonc` بـ `pages_build_output_dir`)؛ CI بينشر هناك.
- [x] **P1 — معاينات الويدجتس الناقصة** (آية اليوم/أوقات الليل/القبلة) من الرسم الحقيقي (debug-only `--ez awbah.renderPreviews true`) + `previewLayout` + لوحة [`docs/widgets.jpg`](docs/widgets.jpg) بكل الـ ١٣.
- [x] **P0 — باج: «Can't load widget» على موبايل المستخدم (ويدجت عريضة بعد التحديث):** السبب: بعد التحديث (أو reboot/تغيير الوقت) التطبيق كان بيعيد جدولة الأذان بس من غير ما يعيد رسم الويدجتس، فاللانشر يفضل ماسك views قديمة بأرقام resources قديمة (اتغيرت لما اتضافت `widget_preview_*.xml`) ← «Can't load widget». الحل: `AdhanReceiver` ([`AdhanService.kt`](android/app/src/main/kotlin/app/sakina/app/AdhanService.kt)) على `BOOT_COMPLETED`/`MY_PACKAGE_REPLACED`/`TIME_SET`/`TIMEZONE_CHANGED` بينادي `SakinaWidgets.refreshAll(ctx)`، و`refreshAll` ([`SakinaWidget.kt`](android/app/src/main/kotlin/app/sakina/app/SakinaWidget.kt)) بقى يحمي كل نوع ويدجت بـ try/catch عشان ويدجت واحدة متوقفش الباقي. اتجرب: `adb install -r` فوق ويدجت «وقت الصلاة» ← `updateAppWidgetIds` اتنادت فوراً بعد التحديث. **لو الويدجت لسه ظاهر كده عند المستخدم قبل تحديث 1.2.5.0:** يشيلها ويحطها تاني مرة واحدة.
- [x] **P0 — ريليس v1.2.5.0 اتنشر على GitHub** (موبايل + ساعة + IPA + PWA zip). اتأكدت: شهادة APK الموبايل `821d39f9…` + lineage فيه `9e1318fc…` + v2؛ وتثبيته كتحديث فوق نسخة بالمفتاح القديم على المحاكي نجح (`past signatures` الاتنين) والويدجت اترسمت فوراً بعده.
- [x] **P0 — CI v1.2.5.0 فشل في «Verify signing»:** APK الساعة (minSdk 30) مالوش v2 لأن v3 + lineage كفاية ← فحص v2 بقى للموبايل بس (`.github/workflows/build.yml`).
- [x] **P1 — كود Google Drive الاختياري (Android + iOS + Web) جاهز:** [`lib/services/drive_backup.dart`](lib/services/drive_backup.dart) (`google_sign_in` 7.2، صلاحية `drive.appdata` بس، ملف `awbah-backup.json` في `appDataFolder`، رفع/استرجاع/فصل الحساب، رسائل خطأ واضحة بما فيها الإلغاء)، نفس JSON النسخة المحلية عبر `LocalBackup.buildBackup()`/`restoreBackup()`، كارت «نسخة على Google Drive (اختياري)» في البروفايل تحت النسخة المحلية. **مخفية تلقائياً** لحد ما الـ Client IDs تتبني. CI بيقرا `vars.AWBAH_GOOGLE_WEB_CLIENT_ID` و`vars.AWBAH_GOOGLE_IOS_CLIENT_ID` (متغيرات عامة مش أسرار) ويحطهم `--dart-define` للموبايل والويب وiOS، وعلى iOS بيحدّث `GIDClientID` + URL scheme المعكوس في `Info.plist`. اتجرب على المحاكي بـ ID تجريبي: الكارت ظاهر، «احفظ على Drive» فتحت شاشة اختيار حساب Google، والإلغاء رجّع رسالة نضيفة.
- [x] **P0 — iOS (اتعمل آخر حاجة زي ما المستخدم طلب):** CocoaPods اتثبت (`gem install --user-install cocoapods`، `export PATH="$HOME/.gem/ruby/2.6.0/bin:$PATH"`)، `flutter build ios --simulator --debug` نجح، واتجرب على iPhone 17 (iOS 27.2): السبلاش ← الإعداد ← اختيار القاهرة ← إذن الإشعارات ← الجولة بعد التسجيل ← «اليوم» ← المصحف (صفحة ١ و٢ fit). **باجين iOS اتصلحوا:** (١) الإعداد كان بيعرض أذونات أندرويد (منبهات دقيقة/ملء الشاشة/البطارية) ← `onboarding.dart` L317 بقت `OS.android || bell`؛ (٢) بانر «الأذان ممكن يتأخر» كان هيظهر دايماً على iOS/الويب ← `today.dart` `_checkReminders` أندرويد بس. **Safari على iPhone:** `awbah.pages.dev` اشتغل (السبلاش + الإعداد، safe areas سليمة).
- [x] **P0 — ريليس v1.2.5.1** (الويدجتس + إصلاحات iOS + الترجمة + أساس Drive): `pubspec` `1.2.5+24`، `appVersion` 1.2.5.1، [`docs/releases/v1.2.5.1.md`](docs/releases/v1.2.5.1.md)، README، CI.
- [x] **P2 — ترجمة بانر «الأذان ممكن يتأخر» للإنجليزي** (`today.dart` L320) — اتجرب على المحاكي.
- [x] **P2 — `SHORTCUTS.md`:** قسم «دفعة 1.2.5» بأرقام الأسطر للملفات الجديدة.
- [x] **P2 — البروفايل كله اتترجم للإنجليزي** (إعداداتك/أكثر/الإحصائيات/السطر الأخير) في `profile.dart`.
- [x] **P2 — iOS:** اتعمل آخر حاجة زي ما المستخدم طلب — راجع بند «iOS» فوق (السيميوليتر + Safari).

### دفعة 2026-12-04 (طلب المستخدم: «التوتوريال بعد التسجيل + حل كل المشاكل + الويب على Cloudflare + كل اللي متعملش») — الإصدار `1.2.4.0`
- [x] **P0 — الجولة التعريفية بعد التسجيل:** [`lib/screens/splash.dart`](lib/screens/splash.dart) لا يعرض `ShowcaseScreen` قبل `onboarded`؛ [`lib/screens/onboarding.dart`](lib/screens/onboarding.dart) `_finish()` ← `showcaseFor()` ← `ShowcaseScreen(next: HomeShell)`. تم التحقق على الويب: تسجيل ← جولة ← الرئيسية.
- [x] **P0 — باج: الإعداد يعلق على الويب:** `Notify.init/rescheduleAll/refreshWidgets/requestNotifications` بقت no-op مع `kIsWeb` ([`lib/services/notify.dart`](lib/services/notify.dart))، و`_finish` بقى بـ `timeout(6s)`؛ `dart:io Platform.is*` (بيرمي exception في المتصفح) اتبدل بـ [`lib/services/os.dart`](lib/services/os.dart) في `profile.dart` و`updates.dart`؛ صف الأذونات على الويب = الإشعارات بس.
- [x] **P0 — باج: الإصدار الافتراضي `1.2.1.1`** في [`lib/screens/about.dart`](lib/screens/about.dart) كان بيخفي الجولة في أي بيلد من غير `--dart-define` (زي iOS CI) ← بقى `1.2.4.0`.
- [x] **P0 — الويب على Cloudflare بدل GitHub Pages:** [`wrangler.jsonc`](wrangler.jsonc) (اتحوّل في `1.2.5.0` لـ **Cloudflare Pages** مشروع `awbah` بـ `pages_build_output_dir`؛ الـ SPA fallback تلقائي)، [`web/_headers`](web/_headers) (nosniff/DENY/HSTS/cache)، CI `deploy-web` ← `npx wrangler@4 pages deploy build/web --project-name=awbah` بأسرار `CLOUDFLARE_API_TOKEN` + `CLOUDFLARE_ACCOUNT_ID` (لو ناقصة: تحذير بس). **لايف:** https://awbah.pages.dev ✅. GitHub Pages اتقفلت (`gh api -X DELETE repos/Morfi28i/Awbah/pages`) بطلب المستخدم.
- [x] **P1 — شكل الأرقام (تلقائي/عربي/إنجليزي):** `Settings.digits` + `digitsStyled()` في [`lib/data/l10n.dart`](lib/data/l10n.dart)، مطبّق في `fmtTime` و`arabicDigits` و`arabicDigitsStr`؛ و`ص/م` ← `AM/PM` في الإنجليزي.
- [x] **P1 — زرار الاهتزاز العام:** `Settings.haptics` + [`lib/services/haptics.dart`](lib/services/haptics.dart) بدل `HapticFeedback` في ١٦ ملف.
- [x] **P1 — ترتيب بطاقات «اليوم»:** `Settings.todayOrder` (date/prayers/night/context/features/ayah) + سحب وترتيب في [`lib/screens/customize.dart`](lib/screens/customize.dart)؛ [`lib/screens/today.dart`](lib/screens/today.dart) بيرسم بالترتيب.
- [x] **P2 — كارت مشاركة الآية بخلفية «سماء أوبة»** ([`lib/widgets/quran_share.dart`](lib/widgets/quran_share.dart)).
- [x] الإصدار `1.2.4+22`، [`docs/releases/v1.2.4.0.md`](docs/releases/v1.2.4.0.md)، «الجديد» في [`lib/screens/showcase.dart`](lib/screens/showcase.dart)، `flutter test` ✅ 86.
- [x] **صور معاينة الويدجتس الناقصة + `docs/widgets.jpg`** ← اتعملت في `1.2.5.0` (آية اليوم/أوقات الليل/القبلة من الرسم الحقيقي + لوحة الـ ١٣).


- [x] **P0 — تشغيل أوبة على iOS (طلب المستخدم 2026-12-03: «ios اشتغل عندك»):** تثبيت CocoaPods `1.15.2` للمستخدم (`~/.gem/ruby/2.6.0/bin`، مع تثبيت نسخ متوافقة مع Ruby 2.6 وحذف `concurrent-ruby 1.3.8` المتعارضة)، `flutter build ios --simulator` ✅ وتشغيل على `iPhone 18 Pro Max`. **باج iOS اتصلح:** طلب إذن الإشعارات كان يحصل داخل `Notify.init()` قبل `runApp` فأول فتح يظهر شاشة فاضية لحد ما المستخدم يرد — الآن `DarwinInitializationSettings(request*Permission: false)` والطلب في خطوة الإعداد عبر `Notify.requestNotifications()` (يدعم iOS). **باج تاني:** سهم «رجوع/التالي» كان معكوس في الإنجليزي — `Ico` بيعكس `back`/`fwd` تلقائياً في LTR.
- [x] **P2 — Web App (PWA) (2026-12-03):** `flutter create --platforms=web` + هوية أوبة (`manifest.json` أسود/RTL/`AWBAH`، أيقونات من `assets/brand/icon.png` + maskable)، `flutter build web --release` ✅ ويفتح شاشة الترحيب في المتصفح؛ CI جديد `build-web` + `deploy-web` (GitHub Pages) ويُرفق `AWBAH-<tag>-web-pwa.zip` مع الإصدار. المتبقي: ميزات تعتمد على Android/iOS (الأذان الأصلي، الويدجتس، الملفات المحلية) غير متاحة على الويب وتحتاج بدائل ويب لاحقاً.
- [x] **P1 — ويدجت «القبلة والمؤذن» `QiblaWidget` (٢×٢، 2026-12-03):** اتجاه القبلة (دائرة عظمى نحو الكعبة 21.4225°N 39.8262°E) لمدينة المستخدم + مؤذن الصلاة القادمة (`lat`/`lng`/`muezzin` في حمولة الويدجت). ويدجت «الختمة» مغطاة بويدجت «وِردي» الموجودة (تقدم الختمة + آخر موضع + فتح المصحف).
- [x] **P0 — الإصدار `1.2.3.0`:** `pubspec.yaml` ← `1.2.3+21`، README، CI الافتراضي، [`docs/releases/v1.2.3.0.md`](docs/releases/v1.2.3.0.md) بوسوم `LANG:AR/EN`. الفحص النهائي: `flutter analyze` صفر error/warning، `flutter test` ✅ **86 ناجح**.

- [x] **P0 — تصغير ارتفاع الشريط السفلي العائم (طلب المستخدم 2026-12-03 بلقطة شاشة):** [`lib/screens/home.dart`](lib/screens/home.dart) ارتفاع الـ Dock `66 → 58`، العدسة `56 → 48`، الأيقونات `21 → 20`؛ تم التحقق بلقطة على `emulator-5554`.
- [x] **P0 — النشر الكامل (طلب المستخدم 2026-12-03/04: «متوقفش… لحد الريليس كامل والنشر»):** ✅ push لـ `main` (`2c0200a`, `fb07a11`, `adaefa7`) + CI على `main` نجح بالكامل (Android + Wear OS + iOS + Web) + الوسم `v1.2.3.0` ← [الإصدار منشور](https://github.com/Morfi28i/Awbah/releases/tag/v1.2.3.0) بأصوله: `AWBAH-v1.2.3.0-awbah-mobile-universal.apk`، `…-awbah-watch-wearos.apk`، `…-ios-unsigned.ipa`، `…-web-pwa.zip` (حُذف `artifact.tar` الدخيل واستُبعد `*.tar` في CI). **الويب كان منشور وقتها على** `morfi28i.github.io/Awbah` (اتقفل 2026-12-04 واتنقل لـ <https://awbah.pages.dev>) (`200`، تم فتحه وظهرت شاشة البداية). ملاحظة: بيئة `github-pages` تقبل `main` فقط (رفضت أداة الأمان تعديل قواعد الحماية لتقبل الوسوم)، فأصبح نشر الـ PWA من `main` عند كل push. **قرارات مازالت للمستخدم:** مفتاح توقيع Release بدل debug، إعادة التصميم بعيداً عن Sakina + مراجعة ترخيص GPL، التذكير العائم فوق التطبيقات، ربط حساب Google (يحتاج OAuth Client ID).
- [x] **P0 — فحص شاشة سوداء ظهرت مرة بعد إعادة تشغيل المحاكي (2026-12-03):** بعد إعادة الإقلاع تحت حِمل عالٍ على الماك (load ~225 بسبب عمليات `xcodebuild -find git` متكررة من برنامج آخر) توقف `System UI` و`Digital Wellbeing` عن الاستجابة وظهرت شاشة «اليوم» سوداء مرة واحدة؛ النسخة القديمة ظهرت عادي في نفس اللحظة فتم التحقيق: لا أخطاء Flutter في logcat، والتطبيق كان يقدّم إطارات، وبعد استقرار المحاكي **إقلاعان باردان متتاليان ظهرا سليمين** وكل التبويبات تُرسم — لم تتكرر. أثناء الفحص اكتُشف وأُصلح: (أ) استدعاء ذاتي لا نهائي في `_countHaptic` (`hisn.dart`)، (ب) ضياع اشتراكي التمرير `scroll`/`scrollOffset` في `LivingBackground.initState` منذ تعديل الأداء الأول (كان يعطّل تعتيم/بارالاكس السماء مع التمرير)، (ج) حساب الكسوف (~300ms في debug) كان داخل `build` — نُقل لكاش مشترك مؤجل خارج مسار البناء.

- [x] **P0 — الالتزام (`commit`) لدفعة 2026-12-03:** ✅ اتعمل في `2c0200a` (`v1.2.3.0`) — كل الملفات المذكورة تحت متتبعة في git.
  - `lib/widgets/living_bg.dart` · `lib/widgets/motion.dart` · `lib/theme.dart` · `lib/screens/home.dart` · `lib/services/local_backup.dart` · `lib/screens/profile.dart` · `lib/screens/onboarding.dart` · `pubspec.yaml` (dev deps للاختبار) · `test/backup_voices_test.dart` (جديد) · `android/app/src/main/kotlin/app/sakina/app/SakinaWidget.kt` · `android/app/src/main/AndroidManifest.xml` · `res/layout/widget_today_img.xml` (جديد) · `res/xml/widget_today_info.xml` · `res/layout/widget_preview_today.xml` · `res/drawable-nodpi/widget_preview_today.png` · `PROJECT_STATUS.md` · `SHORTCUTS.md`.
  - بعد الموافقة: `flutter test --update-goldens` لتحديث لقطات `test/shots/` (كل الفشل الحالي = فروق بكسل golden متوقعة من تغيير الألوان + فشل قديم موجود قبل الدفعة) ثم `git commit`.


---


### إنجازات دفعة 2026-12-03 (Claude)

- [x] **P0 — الأداء: السبب الجذري للّاج على مستوى النظام كله (Claude · `Mobile Performance & GPU Rendering Engineer` — 2026-12-03):**
  - **السبب ١ (الأكبر):** [`LivingBackground`](lib/widgets/living_bg.dart) كان يعمل بـ `AnimationController(...)..repeat()` على الـ vsync ← Flutter يرسل إطاراً كاملاً بمعدل الشاشة (60–120Hz) للأبد حتى والشاشة ساكنة، وكل إطار يعيد حساب كل ضبابية `BackdropFilter` فوق السماء ← تشبّع الـ GPU Compositor فيتباطأ SystemUI. **الإصلاح:** مؤقت `Timer.periodic` بسقف `_skyFps = 20` + `Stopwatch` لنفس دورة الـ `26s`، مع إيقاف المؤقت والـ accelerometer عند الخلفية (`WidgetsBindingObserver`) أو التغطية بمسار آخر (`TickerMode.valuesOf`) أو «تقليل الحركة».
  - **السبب ٢:** [`LiquidShimmer`](lib/widgets/motion.dart) على عدسة الـ Dock كان `..repeat()` دائماً ← صار لمعة واحدة (`42%` من المدة) ثم توقف كامل للـ ticker.
  - **السبب ٣:** كل كارت زجاجي ياخد لقطة شاشة كاملة مستقلة. **الإصلاح:** `BackdropGroup` داخل `Sheet`/`Glass`/`LilacGlass` + `BackdropFilter.grouped` في `Glass`/`LilacGlass`/`LiquidGlassPill` ([`lib/theme.dart`](lib/theme.dart)) لمشاركة لقطة الخلفية وتمريرة الضبابية بين الكروت المتجاورة (المتداخلة تبدأ مجموعة جديدة فلا يتغير الشكل).
  - **ملاحظة تصحيحية:** بند «مؤقت `TodayScreen` كل ثانية» كان قديماً — العداد معزول أصلاً في `_Countdown` + `RepaintBoundary`.
  - **القياس الحي (`emulator-5554`، APKات profile، شاشة ساكنة):**
    | الشاشة / المقياس | قبل | بعد |
    |---|---|---|
    | الترحيب: إطارات/٢ث | `76/75/74` (~37fps مستمرة) | `44/42/42` (~21fps) |
    | الترحيب: CPU/١٠ث | `863` tick (~86% نواة) | `406` (~41%) ← **−53%** |
    | اليوم: إطارات/٢ث | `39/37/35` (~18fps، المحاكي مخنوق GPU) | `46/44/45` (~22fps = السقف، وصل للحد بدل ما يختنق) |
    | اليوم: تكلفة الإطار | ~5.8 tick/إطار | ~4.4 tick/إطار ← **−24%** لكل إطار |
    | التطبيق في الخلفية | — | `25` tick/10s (~0.25%) |
    - على هاتف حقيقي 60–120Hz: النسخة القديمة كانت هتطلّع 60–120 إطار/ث بلا توقف، والجديدة ~20 ← تقريباً **3–6× أقل شغل GPU** وقت السكون. المظهر مطابق (لقطات قبل/بعد).
    - أداة القياس: سكربتا `measure.sh`/`today.sh` (force-stop → `am start -W -n app.awbah.app/app.sakina.app.MainActivity` → `dumpsys SurfaceFlinger --latency-clear` + `--latency 'SurfaceView[app.awbah.app/...](BLAST)#id'` على نوافذ ٢ث → `/proc/<pid>/stat` utime+stime على ١٠ث).
- [x] **P0 — استعادة أصوات الأذان بعد النسخة الاحتياطية + سد ثغرة حقن الإعدادات (Claude · `Senior Flutter Engineer` + `AppSec` — 2026-12-03):**
  - **السبب:** [`LocalBackup`](lib/services/local_backup.dart) كان يحفظ `customVoices` بمساراتها المطلقة فقط (مثلاً داخل sandbox `app.sakina.app`) بدون الملفات نفسها ← الاسم يظهر بعد الاستعادة لكن التشغيل يفشل بصمت.
  - **الإصلاح:** `_collectVoices` يضمّن التسجيلات المختارة من الهاتف (`my_*`) داخل ملف التصدير `base64` (حد `8MB` للملف و`40MB` للإجمالي)؛ `restoreVoices` يعيد توطين كل صوت في مجلد `audio/` الحالي: يكتب المضمّن، أو ينسخ من المسار القديم إن وُجد، أو يعيد تحميل أصوات الكتالوج (`remoteAdhanById` + `AudioCache.ensureCached`)، ويعيد كتابة المسارات، وما لا يمكن استرجاعه يُحذف و`forgetVoice` يرجّع الصلاة للأذان الافتراضي (عشان المنبّه ما يبقاش صامت) مع رسالة `voicesNote` في `profile.dart` و`onboarding.dart`، ثم `Notify.rescheduleAll()`.
  - **ثغرة أمنية مسدودة:** `_applyPrefs` كان يكتب **أي مفتاح** من ملف JSON في `SharedPreferences` ← ملف نسخة خبيث يقدر يزرع إعدادات عشوائية. الآن قائمة مسموحة فقط (`_keys` + `sakina.f.*`)، والمسار داخل الملف لا يُستخدم أبداً (يُشتق من الـ id المُنظَّف عبر `localFile`).
  - **التحقق:** اختبار جديد [`test/backup_voices_test.dart`](test/backup_voices_test.dart) (صوت مضمّن + صوت كتالوج + صوت مفقود + إدخال خبيث `../../evil`) ← `All tests passed!`.
- [x] **P0 — ويدجت اليوم `4×3` + ذكر كل ١٠ دقائق + أسود أعمق + أمان الـ Broadcasts (Claude · `Senior Android AppWidget Engineer` — 2026-12-03):**
  - `TodayWidget.render` أعيد بناؤه على كانفس `1200×900` بـ ٤ أشرطة متلاصقة بلا فراغات (رأس · بطل الصلاة القادمة + العداد · ٦ خلايا صلوات · شريط ذكر)، و`widget_today_info.xml` ← `targetCellHeight="3"` و`minHeight="180dp"` و`initialLayout=@layout/widget_today_img`، و`widget_preview_today.xml` ← `fitXY`، و`widget_preview_today.png` جديدة من الرندر الحي الفعلي.
  - شريط الذكر: سطر واحد يُصغَّر ليناسب العرض؛ الأذكار الطويلة (آية الكرسي) تُلف لأكبر حجم يناسب ارتفاع الشريط بدون قص.
  - الذكر يتغير كل ١٠ دقائق: `idx = (dhikr_idx + now / 600_000)` + منبّه `AlarmManager.RTC` غير موقظ عند الحد التالي (`scheduleDhikrTick` / `ACTION_DHIKR_TICK`) — صفر تكلفة بطارية، واللمس يغيّر فوراً.
  - `drawLivingCard`: تدرج `#000000 → #0B0D12 → #1A1C24 → #000000` بدل `#363946` الرمادي + خفض توهجات الـ Sage (ينطبق على كل الويدجتس المبنية عليه).
  - **ثغرة أمنية مسدودة:** مستقبلات الويدجتس `exported=true` فكان أي تطبيق يقدر يبعت `WIDGET_TASBIH`/`WIDGET_PRAYED_TOGGLE` ويعدّل العداد أو يعلّم صلوات. الآن كل `PendingIntent` داخلي يحمل توكن عشوائي لكل تثبيت (`SakinaWidgets.signed`/`trusted` بمقارنة ثابتة الزمن)، والأفعال المخصصة اتشالت من `intent-filter` في `AndroidManifest.xml`.
  - **التحقق الحي على `emulator-5554`:** الويدجت ظهرت في المنتقي `4 × 3` واتضافت للشاشة الرئيسية مالية خلاياها بالكامل؛ لمس «العصر» علّمها ✓ (ثم اتلغى)؛ لمس الذكر انتقل للتالي؛ broadcast مزوّر من `adb` (بدون توكن وبتوكن غلط) لـ `PrayedWidget` اترفض ولم تتعلم «المغرب».
- [x] **P0 — تباين `Liquid Glass` + مطابقة الـ Dock لنموذج `#navSeg` + إصلاح عدم تحديث الـ Dock عند تغيير الثيم (Claude — 2026-12-03):**
  - [`lib/theme.dart`](lib/theme.dart): الداكن ← أبيض أكثر في `glassBorder`/`subtleBorder`/`glassTint`/`sheetTop` وحافة `LiquidRimPainter` (`0.90/0.82`) والشفة الداخلية (`0.46`)؛ الفاتح ← أسود أعمق في `pearl` `#101218` و`text2` و`text3` `#55535F` والحدود والحافة (`#101218`/`#2A2C36`).
  - [`lib/screens/home.dart`](lib/screens/home.dart): تدرج `--dock` الحرفي، `_DockLens` بتدرج `--lens-dock-bg` + إطار أبيض `1.2px` (`.72` → `.96` بالسحب) + شفة علوية + توهج `#9ACCCC` (`.24` → `.42`)، منحنى `Cubic(0.22,1.28,0.36,1)` بـ `360ms`، ونصوص `w600` `#F2F5F5`/`#1E2430` للنشط و`w400` لغيره.
  - **باج قديم اتصلّح:** `HomeShell` ما كانش بيقرا الـ `Theme` فالـ Dock يفضل داكن في الوضع الفاتح لحد ما التطبيق يتقفل — الآن `Theme.of(context)` في `build`. اتأكدت بلقطتين على المحاكي (داكن وفاتح).
  - `flutter analyze`: صفر error/warning. `flutter test`: كل الفشل = فروق بكسل golden (منها `x_watch` `0.81%` و`x_watch_notify` `0.24%` الجديدين بسبب تغيير الألوان المقصود) + الفشل القديم.
- [x] **P2 — تثبيت إضافة `TokenEconomizer` من Microsoft لـ Claude Code (طلب المستخدم 2026-12-03):** استنساخ `https://github.com/microsoft/TokenEconomizer` إلى `~/TokenEconomizer` (خارج مستودع أوبة)، فحص الـ manifest والـ hooks (سكربت Python محلي فقط، بدون عناوين شبكة)، ثم `claude plugin marketplace add ~/TokenEconomizer` و`claude plugin install tokeneconomizer@tokeneconomizer` ← `✔ enabled (scope: user)`.

### إنجازات دفعة 2026-12-01 / 2026-12-02 المؤكدة

- [x] **P2 — تحديث الوثائق النهائية وملاحظات الإصدار (`README.md` + `docs/releases/v1.2.1.1.md` + `docs/releases/v1.2.2.0.md` — `@qa-release` 2026-12-02):**
  - تحديث `README.md` (العربية والإنجليزية) بشارة `1.2.2.0` وأوامر البناء الفعلية لكل track وميزات الزجاج السائل البلوري والزوم بإصبعين والـ ١٠ ويدجتس المتحركة و`Today 4×4` وبسملة المنشاوي.
  - تحديث `docs/releases/v1.2.1.1.md` و`docs/releases/v1.2.2.0.md` بالحقائق المؤكدة وأحجام/بصمات حزم Release النهائية مع توثيق البنود التي لا تزال تتطلب جهازاً فعلياً بشفافية كاملة.
- [x] **P1 — الاختبار الحي الشامل على محاكي Android 15 (`emulator-5554`) وإصلاح اقتصاص `StaticLayout` (`@qa-release` + `@widgets-4x4` — 2026-12-02):**
  - فحص جاهزية ARTEMIS: `uv run artemis doctor` اجتاز بحالة `Ready` ومفتاح Gemini نشط، بينما انتهت مهلة موافقة أمر `artemis run` التفاعلية في الطرفية؛ لذا نُفذ الفحص الحي كاملاً مباشرة على `emulator-5554` عبر `adb` + `uiautomator` + `screencap` + `flutter test`.
  - **ذكر المقدمة المتغير (`Splash`)**: رُصد عبر ٣ فتحات باردة متتالية ظهور أذكار صباح مختلفة بمصادرها وترجمتها دون تكرار (`splash_2.png`، `splash_dhikr_1.png`، `splash_dhikr_2.png`).
  - **وضوح iOS 26 Liquid Glass في الداكن والفاتح**: ثُبّت الإعداد باختيار مدينة الإسكندرية وفُحصت شاشات `Today` و`More` و`Quran` في الداكن والفاتح (`dark_today.png`، `dark_more.png`، `light_today.png`، `light_more_recheck.png`) مع وضوح الضبابية والانكسار والحافة البلورية وتباين النصوص.
  - **القارئ القرآني والمصحف**: تحقق من إطار المصحف الملكي وميداليات الآيات، سحب الـ Dock العمودي بالوضع الأفقي من اليمين لليسار (`mushaf_landscape_1.png` ← `mushaf_landscape_moved.png`)، تشغيل التلاوة وسحب شريط التقدم (`0:02 ← 0:05` في `baqarah_playing.png` / `baqarah_seeked.png`)، واجتياز اختبار الزوم بإصبعين `test/quran_pinch_test.dart` لكل من `MushafReader` (`mushaf.size2`) و`SurahReader` (`quran.size2`) مع بقاء السحب بين الصفحات سليماً (`14/14` اختبار ناجح).
  - **ويدجت `Today 4×4` على لانشر Android 15**: رصد الفحص الحي اقتصاص نص `ذكر وتسبيح اليوم` يساراً بسبب `Paint.Align.RIGHT` مع `StaticLayout`؛ أصلحه `@widgets-4x4` (`Paint.Align.LEFT` + `TextDirectionHeuristics.RTL` وتنسيق `السبحة: ٠`)، ثم أُعيد بناء نسختي `legacy` و`awbah` وإعادة التثبيت والتحقق الحي من `Today 4×4` (`today_4x4_verified.png` و`today_4x4_homescreen_phase2.png`) بملء 100% للخلايا دون أي فراغات وبظهور كامل لآية الكرسي وحركة `ViewFlipper`.
- [x] **P0 — التحقق البرمجي وبناء نسختي الـ Release النهائيتين (`legacy` + `awbah`) وساعة Wear OS وفحص التوقيع والموارد (`@qa-release` — 2026-12-02، أُعيد البناء بعد إصلاح الويدجت):**
  - `flutter analyze --no-pub --no-fatal-infos`: **0 أخطاء و0 تحذيرات** (بقيت 66 ملاحظة `info` أسلوبية سابقة).
  - `TZ=Africa/Cairo flutter test --no-pub test/quran_pinch_test.dart test/prayer_times_test.dart test/adhan_voices_test.dart test/location_picker_test.dart`: نجاح **14/14** اختباراً.
  - إعادة بناء `legacy` (`build/app/outputs/flutter-apk/app-legacy-release.apk`، `79.3MB`): `package='app.sakina.app'`, `versionCode='19'`, `versionName='1.2.1.1'`, SHA-1 `9e1318fcb095409de9915dec9eb7405785388dfe` (مطابق لشهادة الترقية).
  - إعادة بناء `awbah` (`build/app/outputs/flutter-apk/app-awbah-release.apk`، `79.3MB`): `package='app.awbah.app'`, `versionCode='20'`, `versionName='1.2.2.0'`, SHA-1 `9e1318fcb095409de9915dec9eb7405785388dfe`.
  - بناء Wear OS (`build/wear/outputs/apk/release/wear-release.apk`، `3.6M`): `package='app.sakina.app'`, `versionCode='120018'`, `versionName='1.2.1'`, SHA-1 `9e1318fcb095409de9915dec9eb7405785388dfe`.
  - تأكيد `aapt dump resources`: تضمين `raw/intro_basmala`, `raw/adhan_jazi`, `raw/fajr_jazi`, جميع معاينات `drawable/widget_preview_*` العشر، وخطوط `font/thmanyah_sans_regular` و`font/thmanyah_sans_medium` وخطوط المصحف داخل حزم الإصدار.

- [x] **P0 — توثيق قواعد المشروع الإلزامية في `AGENTS.md` وهيكلة سجل التسليم ودليل الاختصارات (`PROJECT_STATUS.md` + `SHORTCUTS.md` — 2026-12-02):**
  - توثيق ٤ قواعد دائمة بالعربية والإنجليزية في `AGENTS.md`: (١) مطابقة الخلايا 100% بدون فراغات في الويدجتس ودعم `onAppWidgetOptionsChanged`، (٢) استلهام كل ويدجت وموكاب وغلاف لألوانها وزجاجها السائل وسماء أوبة وزخارفها الهندسية وخط `ThmanyahSans` (`AWBAH`) مباشرة من التطبيق مع حركة أصلية هادئة، (٣) الالتزام النقطي الكامل في تسليم المهام (`شغالين عليها` / `هنشتغل عليها` / `خلصت` بترتيب `P0 → P1 → P2`)، (٤) الالتزام بجدول اختصارات الميزات [`SHORTCUTS.md`](SHORTCUTS.md) وتحديث أرقام أسطره فورياً (٧٥ اختصاراً عبر ١٠ أقسام + endpoint حي على `http://127.0.0.1:8094/shortcuts` تم التحقق منه بـ `HTTP 200`).
- [x] **P0 — حيوية فائقة وحركة أصلية (`ViewFlipper` + `Chronometer`) في جميع الويدجتس الـ ١٠ + ترقية `Today 4×4` (`@widgets-4x4` — 2026-12-02):**
  - ترقية `android/app/src/main/kotlin/app/sakina/app/SakinaWidget.kt` (١٧٨٨ سطراً) و`sakina_widget_img.xml` / `sakina_widget.xml` / `sakina_widget_prayed.xml` بإطارين حيين (`phase = 0f / 1f` عبر `ViewFlipper` بفاصل `3200ms` + `Chronometer` حي في `SakinaWidget`) ومطابقة خلايا 100% ديناميكية (`cellPixels` و`onAppWidgetOptionsChanged`).
  - توسيع `Notify.refreshWidgets()` في `lib/services/notify.dart` بحقول `city`, `nextAfterName`, `nextAfterTime`, `imsak`, `duha`, `lastThird`, `streak` وبناء لوحة `TodayWidget` (`4×4`) الخماسية المتلاصقة مع إصلاح ترتيب الأرقام العربية RTL (`١٠`, `٢٠٢٦`, `٢ × ٣`).
  - إعادة توليد الـ ١٠ معاينات `android/app/src/main/res/drawable-nodpi/widget_preview_*.png` ولوحة `docs/widgets.jpg` (`2400×3030` على `#000000`) وفحصهما بصرياً، واجتياز `:app:compileAwbahDebugKotlin` و`:app:compileLegacyDebugKotlin` و`flutter analyze --no-pub lib/services/notify.dart`. *(بانتظار اختبار الإضافة الحية على لانشر المحاكي في خطوة `@qa-release`)*.
- [x] **P0 — إعادة توليد لقطات الهاتف الذهبية (`Dark` & `Light`) وموكابس الهواتف والغلاف الرسمي بتأثير Liquid Glass (`@liquid-glass` — 2026-12-02):**
  - إعادة توليد لقطات الوضع الداكن `test/shots/*_L.png` ولقطات الوضع الفاتح `test/shots/light/*.png` (٩/٩ ناجحة) مع انكسار الزجاج السائل البلوري الواضح خلف الكروت والـ Sheet والـ Dock.
  - تصدير جميع صور الشاشات الثماني `docs/phone/{today,quran,mushaf,adhkar,qibla,khatma,adhan,notifications}.jpg` بأبعاد موحدة `824×1830` لضبط محاذاة جدول `README.md`.
  - إعادة بناء جميع موكابس الأندرويد الثمانية `docs/phone-mockups/*.jpg` (`320×674`) وغلاف المستودع `docs/cover-v2.jpg` (`1600×820`) بخلفية `#000000` من سماء أوبة الحية وإطارات `ANDROID` (`h_voices_L`) و`iPHONE` (`m_mushaf_L`) وساعة `WEAR OS` (`docs/watch/home.png`) وكتابة `AWBAH` uppercase والنصوص العربية بخط `ThmanyahSans` الأصلي مع فحص بصري كامل عبر `read_file`.
- [x] **P0 — إبراز تأثير iOS 26 Liquid Glass بوضوح عالٍ في كل التطبيق (`lib/theme.dart` و`lib/screens/home.dart` — 2026-12-01):** تفعيل ضبابية `BackdropFilter` الحقيقية افتراضياً (`Glass.blur = 22`، `LilacGlass.blur = 20`، `LiquidGlassOptionGroup.blur = 22`، `Sheet` ضبابية 26، `HomeShell` Dock ضبابية 28)، وخفض عتامة الأسطح المعتمة إلى زجاج بلوري شفاف حقيقي (`0.22–0.36` في الداكن و`0.56–0.74` في الفاتح) في `Glass` و`LilacGlass` و`Sheet` و`LiquidGlassPill` و`LiquidGlassSegment` والـ Dock العائم ومشغل القرآن، مع ترقية `LiquidRimPainter` بحافة منشورية `1.6px` وشريحة بلورية داخلية علوية `1.1px` ولمعة قطرية منحنية أعلى كل كارت.
- [x] **P0 — تكبير وتصغير خط القرآن والمصحف بإصبعين (`Pinch-to-Zoom` في `lib/screens/quran_reader.dart` — 2026-12-01):** إضافة `_TwoFingerPinchZoom` عبر `Listener` يتتبع معرّفات الأصابع النشطة بدون أي تعارض مع التمرير العمودي بإصبع واحد أو تقليب صفحات المصحف الـ ٦٠٤، مع اهتزاز لمسي هادئ ومؤشر حجم زجاجي عائم (`_ZoomHudPill`) وحفظ فوري لـ`mushaf.size2` (`20..38` مع ثبات حدود الـ ٦٠٤ صفحة) و`quran.size2` (`22..44`).
- [x] **P1 — إعادة جدولة التنبيهات وتحديث الويدجتس فوراً عند تغيير المدينة (`lib/services/location.dart` — 2026-12-01):** استدعاء `Notify.rescheduleAll()` و`Notify.refreshWidgets()` فور حفظ الموقع في كل من `Loc.detect()` و`Loc.setCity()`؛ اجتاز `flutter analyze --no-pub` بلا أي أخطاء واجتازت اختبارات `prayer_times_test.dart` و`adhan_voices_test.dart` و`location_picker_test.dart` بالكامل (١٣/١٣ ناجحة).
- [x] **P0 — إعداد وتشخيص Google ARTEMIS MCP (`https://github.com/google/artemis` — 2026-12-01):** تهيئة وتشخيص ARTEMIS وربطه بمحاكي `emulator-5554` ليكون جاهزاً لجولة الفحص الحي.
- [x] **P1 — تضمين بسملة الافتتاح المدمجة وتحديث خادم البث المباشر (`http://127.0.0.1:8094` — 2026-12-01 / 2026-12-02):** توفير ملف `android/app/src/main/res/raw/intro_basmala.mp3` بصوت الشيخ المنشاوي (`79,540` بايت، MP3 صالح ومثبت في `@raw/keep.xml`) وتشغيل خادم المعاينة الحية `preview_server.py` (مُحدّث ومُفعّل بـ `HTTP 200` على `/` و`/shortcuts` و`/api/shortcuts` و`/api/live-status`).
- [x] **P0 — التطبيق بلا تسجيل سحابي + نسخ محلي JSON واستعادة (توجيه 2026-12-01):** إزالة تسجيل Google/OAuth/Firebase من التطبيق واعتمادياته بناءً على توجيه المستخدم النهائي، وإضافة تصدير واستعادة JSON محلي عبر Android Save As / File Picker (يشمل سجل القراءة والإعدادات والختمة وصورة الملف)، مع توصية حفظ قابلة للتخطي عند الانتقال من `app.sakina.app` إلى `app.awbah.app`.
- [x] **P0 — ترقية ويدجت Today من 4×3 إلى 4×4 مربع وإزالة الحشوات الخارجية (2026-12-01):** تعديل المزود إلى حجز `4×4` (`minWidth/minHeight 250dp`) وسطح `1200×1200` بخلايا متلاصقة وخط Thmanyah Sans، وإزالة حشوات `8dp`/`24dp` الخارجية من معاينات المنتقي وبطاقة الصلاة القادمة `3×2`.
- [x] **P0 — تشغيل واجهة التقدم المحلية لـ SWARM (2026-12-01):** تشغيل لوحة SWARM على `http://127.0.0.1:4788` واجتياز `/healthz`.
- [x] **P0 — ذكر المقدمة المتغير في شاشة البداية (2026-12-01):** عرض ذكر قصير موثق من أذكار الصباح مع مصدره وترجمته حسب لغة التطبيق، مع اختيار ذكر مختلف في كل تشغيل بارد.
- [x] **P0 — إعداد مساري الـ Flavors (`legacy` / `awbah`) والمُحدّث الآمن وCI (ملكية Codex 2026-12-01):** فصل مساري التحديث بالكامل عبر HTTPS فقط واستبعاد أي prerelease أو أصول غير مطابقة، والتحقق من بناء الـ debug لكلا المسارين بـ`aapt`.
- [x] **إظهار المؤذنين المطلوبين والقرّاء الـ ١٥ الجدد في مكتبة أوبة (2026-12-01):** إضافة قسم مستقل «أصوات المكتبة المحفوظة» حتى لا يختفي أحمد النفيس (`pl_068`) أو ناصر القطامي (`pl_197–199`) بعد التنزيل، وتأكيد وجود طوبار ومشاري ١–٤ ودبي والسريحي والدوسري والقطامي ١–٣ ووديع اليمني والنفيس والزهراني ومحمد جازي عبدالله، مع إضافة ١٥ قارئاً جديداً تم التحقق من روابطهم (`HTTP 206`، إجمالي ٥٣ قارئاً).
- [x] **زخرفة رقم الآية ومشغل التلاوة وخط الشمرلي الأولي وتأكيد خط ثمانية للويدجتس (2026-12-01):** ميدالية مستديرة بوردة هندسية ثمانية الرؤوس مع لمسة واحدة لحفظ الموضع، وشريط تقدم تلاوة قابل للسحب، وخيار مصحف الشمرلي (يجلب ملفات الصفحات الـ ٢٣٨ المتاحة ويحفظها محلياً دون تغيير ترتيب الـ ٦٠٤ صفحة)، وتأكيد خط `@font/thmanyah_sans_regular` و`SakinaWidgets.tp`.

### أعمال 1.2.0 والإصدارات السابقة المحفوظة

- [x] الإبقاء على `v1.0.0` و`v1.1.0` كإصدارات سابقة محفوظة في GitHub Releases وعدم استبدالهما.
- [x] حفظ تقدم المصحف بلمسة واحدة على رقم الآية، تدوير صفحات القراءة مع إعداد الجهاز، ترتيب المصحف، وتحسين التلاوة والاحتفاظ بموضع القراءة، وإضافة Dock عمودي قابل للنقل يميناً أو يساراً عند القراءة بالعرض.
- [x] إضافة أحمد نعينع للقائمة ووديع اليمني للأذان، وتدرج تهنئة إنجاز الختمة، واستبدال ثمانية وسواش داخل المصحف بخيارات Noto Naskh ونسخ زخرفي مع بقاء ثمانية لواجهة التطبيق والموكابس.
- [x] جعل خلفية السماء تعرض القمر في الداكن والشمس في الفاتح، وحفظ صورة الملف المختارة محلياً داخل مساحة التطبيق الخاصة، وتغيير تواصل Morfi داخل التطبيق إلى رابط البورتفوليو مع إبقاء بطاقة المطور الثاني.
- [x] إصلاح نافذة اختيار المدينة وحساب المواقيت من الإحداثيات والمنطقة الزمنية للمدينة المختارة مع إضافة `test/location_picker_test.dart` وإعادة جدولة التذكيرات عند الفتح والرجوع.
- [x] توحيد الويدجتس العشرة كصور معاينة مستقلة كاملة بدون قصّ وتحديث `docs/widgets.jpg` وموكابس الهوية والغلاف لـ`AWBAH` بخط ثمانية.

---

## قاعدة العمل الإلزامية

اقرأ هذا الملف و`SHORTCUTS.md` و`AGENTS.md` بالكامل قبل أي مهمة. ادخل مباشرة على الميزة المطلوبة عبر `SHORTCUTS.md`، وحدّث أرقام أسطره فور أي تعديل. أضف كل طلب أو تصحيح جديد فوراً عند وصوله وقبل تنفيذه في القسم المناسب حسب الأولوية (`P0 → P1 → P2`) بكل تفاصيله ومسارات ملفاته وأوامر التحقق منه بحيث يستطيع أي مطور أو وكيل لاحق استكمال العمل فوراً من نفس النقطة دون ضياع أي سياق. **وعند تنفيذ دفعة تضم أكثر من تاسك أو ميزة، اجمعها واختبرها وانشرها في تحديث واحد مجمّع — ممنوع إصدار تحديث منفصل لكل ميزة.** حدّث حالة كل بند أولاً بأول (`هنشتغل عليها` ← `شغالين عليها` ← `خلصت` بعد التحقق الفعلي فقط)، وسجّل أي عائق وقت اكتشافه دون حذف السجل التاريخي. كل تغيير منتج يستدعي مراجعة `README.md` بالعربية والإنجليزية، رقم الإصدار، ملاحظات الإصدار، والموكابس ذات الصلة. اكتب `AWBAH` بالإنجليزية الكبيرة داخل الموكابس وبخط `ThmanyahSans`، واجعل خلفياتها سوداء ومستوحاة من سماء أوبة وزجاجها السائل. اعرض اسم التطبيق على الجهاز حسب لغة الجهاز.

## ⛔ عوائق التحقق الخارجية والملاحظات الأمنية

- **Play Protect وشهادة التوقيع:** الإصدارات المنشورة السابقة (`v1.0.0` و`v1.1.0` و`v1.2.0`) موقعة ببصمة واحدة (`SHA-1: 9e1318fcb095409de9915dec9eb7405785388dfe`)، ونُبقي الشهادة نفسها في `v1.2.1.1` لضمان الترقية المباشرة دون فقد البيانات؛ لا يُسجل حل تحذير Play Protect إلا بعد فحص APK الإصدار على هاتف فعلي أو صدور نتيجة استئناف Google الرسمي. **تحديث 2026-12-04:** `app.awbah.app` بقى موقّع بمفتاح release خاص (`821d39f9…`) مع lineage من القديم؛ `legacy` (`app.sakina.app`) فضل على القديم عن قصد.
- **معاينة منتقي الويدجتس على بعض لانشرات الشركات المصنّعة:** المعاينات العشر المستقلة مثبّتة ومرصودة في منتقي AOSP على المحاكي، ويظل التحقق على هاتف المستخدم الفعلي مطلوباً بعد التحديث.
- **توقيع iOS:** لا يوجد اعتماد حالي لرفع IPA موقّع إلى App Store؛ ملف CI المتوقع unsigned IPA. iOS اتجرب على السيميوليتر (iPhone 17 / iOS 27.2) في 2026-12-04؛ للبناء محلياً: `export PATH="$HOME/.gem/ruby/2.6.0/bin:$PATH"` (CocoaPods 1.17 للمستخدم).
- **سجل التسليم والـ Git:** آخر ريليس منشور `v1.2.5.1` على `main`؛ الملفات الغير متتبعة عن قصد: `ios/Podfile*` واتضافوا للريبو في مراجعة 2026-12-04، و`docs/AWBAH_Architecture_Repo_and_Stack.{html,pdf}` مستنية قرار المستخدم. راجع `git status` قبل أي commit.

## ملفات العمل الحالية

- دليل الاختصارات: [`SHORTCUTS.md`](SHORTCUTS.md) (١٠٤ اختصارات عبر ١١ قسماً؛ أداة التدقيق اللي اتستخدمت: سكربت بيقارن كل `Symbol (`Lnn`)` بالسطر الفعلي ويصلحه).
- الويدجتس: `android/app/src/main/kotlin/app/sakina/app/SakinaWidget.kt`, `android/app/src/main/res/layout/`, `android/app/src/main/res/xml/`, و`android/app/src/main/res/drawable-nodpi/widget_preview_*.png`.
- الزجاج السائل والواجهة والقرآن: `lib/theme.dart`, `lib/screens/home.dart`, `lib/screens/quran_reader.dart`, `lib/screens/quran_screens.dart`, `lib/services/audio.dart`, `lib/widgets/living_bg.dart`.
- التذكيرات والموقع والبيانات: `lib/services/notify.dart`, `lib/services/location.dart`, `lib/data/settings.dart`, `lib/screens/profile.dart`.
- الويب والنشر والتوقيع والنسخ على Drive: `lib/services/web_routes.dart`, `lib/services/os.dart`, `lib/services/drive_backup.dart`, `lib/services/haptics.dart`, `web/index.html`, `web/flutter_bootstrap.js`, `web/_headers`, `wrangler.jsonc`, `~/AWBAH-signing/` (خارج الريبو).
- الإصدار والوثائق والموكابس: `AGENTS.md`, `PROJECT_STATUS.md`, `SHORTCUTS.md`, `pubspec.yaml`, `android/wear/build.gradle.kts`, `.github/workflows/build.yml`, `README.md`, `docs/releases/v1.2.1.1.md` … `docs/releases/v1.2.5.1.md`, `docs/phone/*`, `docs/phone-mockups/*`, `docs/cover-v2.jpg`, `docs/widgets.jpg`.
