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

### 🚧 الدفعة المجمّعة الجارية (بدأت 2026-12-04 — تخرج كلها في تحديث واحد بعد بوابتي `T-08` و`T-09`)
- **قرارات المستخدم المحسومة (2026-12-04):**
  1. `T-22` اتجاه المصحف ← **زي المصحف الورقي** (السحب من الشمال لليمين = الصفحة التالية).
  2. `T-22` ملفا `docs/AWBAH_Architecture_Repo_and_Stack.{html,pdf}` ← **يُضافان للمستودع**.
  3. `T-11` تذكير الذكر ← **الاثنان**: إشعار دوري افتراضياً + كبسولة عائمة اختيارية (`SYSTEM_ALERT_WINDOW`) تتفعّل من الإعدادات.
  4. `T-01` الترخيص ← **إصدار أوبة تحت `GPL-3.0`** (ملف `LICENSE` + نسب الفضل لـ `amirmhmdart/Sakina`).
- **ما زال بانتظار المستخدم:** اتجاه إعادة التصميم بعد لقطات المقارنة مع Sakina (`T-01`)، Client IDs لـ Google (`T-12`)، مصدر تفسير/ترجمة مرخّص (`T-16`)، أسرار Cloudflare (`T-21`)، توصيل هاتف/ساعة حقيقيين (`adb devices` فاضي 2026-12-04) لـ `T-04/05/06/13/14/15/17`.
- **التقدم الفعلي في الدفعة (2026-12-04 — كله على الديسك، لسه بدون commit، ويخرج في التحديث المجمّع):**
  - ✅ `T-07` الأمان: `ownedFile()` (canonicalPath داخل `filesDir`/`cacheDir`) لـ `soundUri` و`installApk`، `RAW_NAME` (`[a-z0-9_]`) لـ `rawFile`، `sameAppAndSigner()` (نفس الحزمة + شهادة مشتركة عبر `signingCertificateHistory` يعني بيقبل التدوير) قبل المثبّت، `allowBackup="false"` + `fullBackupContent="false"`، و`isMinifyEnabled = true` + [`android/app/proguard-rules.pro`](android/app/proguard-rules.pro) (الموارد بتفضل لأن الأصوات بتتجاب بالاسم). **اتحقق:** بيلد Release بـ R8 نجح + التطبيق اشتغل على `emulator-5554` من غير أي crash (setup → اليوم → القبلة). **لسه:** محاولة هجوم فعلية على القنوات تبقى ضمن `T-09`.
  - ✅ `T-22` المصحف بيقلّب زي الورقي في كل اللغات (`reverse` لما الواجهة LTR في [`quran_reader.dart`](lib/screens/quran_reader.dart) عند `PageView.builder`) — في العربي كان صح أصلاً، المشكلة كانت في الإنجليزي. ملفا المعمارية هيتضافوا مع الـ commit.
  - ✅ `T-01` (الجزء القانوني): [`LICENSE`](LICENSE) = نص GPL-3.0 الأصلي (٦٧٥ سطر) + [`NOTICE.md`](NOTICE.md) بنسب الفضل لـ Sakina. اسم حزمة Dart `sakina` فضل داخلي عن قصد (١٢ ملف `package:sakina/`). **لسه:** تشغيل Sakina ومقارنة الشاشات + قرار إعادة التصميم.
  - ✅ `T-10`: `Settings.todayHidden` (محفوظ ومتصدَّر في الباك أب مع باقي الإعدادات) + مفتاح لكل كارت في [`customize.dart`](lib/screens/customize.dart) + فلترة في [`today.dart`](lib/screens/today.dart) + `onReorderItem` بدل `onReorder` (infos نزلت من ٨٧ لـ ٨٤).
  - ✅ `T-11` (الاتنين): إشعار ذكر دوري `Planner.dhikrPings` في [`planner.dart`](lib/services/planner.dart) (كل ٣٠د/ساعة/ساعتين/٣س، من بعد الفجر بنص ساعة لحد ساعات الهدوء، بعيد عن الأذان ١٠ دقايق، حد أقصى ٤٠ على أندرويد و١٢ على iOS) + كبسولة عائمة اختيارية على أندرويد [`SideDhikr.kt`](android/app/src/main/kotlin/app/sakina/app/SideDhikr.kt) (Liquid Glass، مقتبسة بفكرتها من Sakina تحت GPL، receiver مش exported، مش بتظهر والشاشة مقفولة أو مطفية، `FLAG_NOT_FOCUSABLE|FLAG_NOT_TOUCH_MODAL`، نص ≤ ١٦٠ حرف) + الإعدادات في [`settings_screen.dart`](lib/screens/settings_screen.dart) قسم «ذكر على مدار اليوم». **اتحقق:** [`test/dhikr_reminder_test.dart`](test/dhikr_reminder_test.dart) (٣ اختبارات) — **اتحقق فعلياً على `emulator-5554` (2026-12-04 13:58):** فعّلت «٣٠ د» + «كبسولة عائمة» من الإعدادات، المنبّه اتسجّل (`dumpsys alarm` → `app.awbah.SIDE_DHIKR`)، والكبسولة «أستغفر الله وأتوب إليه» ظهرت فوق الشاشة الرئيسية من فوق في النص واختفت لوحدها بعد ~٤ ث (متسجّلة بـ `screenrecord`). نصوص القسم في الإعدادات اتترجمت (`L10n.tr`). **لسه:** هاتف حقيقي.
  - ✅ `T-02` (معظمه): آلية عامة `ACTION_CYCLE` + `face()`/`cyclePi()`/`handleCycle()`/`drawFaceDots()` في [`SakinaWidget.kt`](android/app/src/main/kotlin/app/sakina/app/SakinaWidget.kt). **الصلاة الجاية:** بتسأل «صلّيت X؟ المس للتأكيد ✓» للصلاة اللي فاتت ومتعلّمتش ولمسة بتعلّمها. **الهجري:** ٣ أوجه (هجري/ميلادي/عدّاد رمضان) بنقط. **السطر الشفاف:** ٣ أوجه (الصلاة الجاية/التاريخ الميلادي/ذكر). **القبلة:** بتفتح تبويب القبلة مباشرة (`tab:3` → `HomeShell.tabRequest`). **رحلة الشمس:** بتفتح «اليوم». الخمس صلوات كانت تفاعلية أصلاً. **اتحقق فعلياً على `emulator-5554` (Pixel API 35):** اللمس قلب الأوجه الـ٣ في الهجري والسطر، «صلّيت الجمعة؟» اتعلّمت وظهرت ✓ في التطبيق، `tab:3` فتح القبلة (التطبيق مفتوح ومقفول)، والويدجتس رسمت نفسها بعد تحديث APK فوق نفسه. اتصلّح كمان سطر التاريخ (`drawRtl` تحت). **لسه:** أوقات الليل وآية اليوم والورد بيفتحوا شاشاتهم بس (كفاية؟)، والتجربة على هاتف حقيقي (`T-05`).
  - ✅ `T-03` المعاينات: الـ١٣ صورة في `drawable-nodpi/widget_preview_*.png` اتولّدت من كود الرسم الحقيقي (`renderPreviews()` في [`MainActivity.kt`](android/app/src/main/kotlin/app/sakina/app/MainActivity.kt) بقى بيرسم الـ١٣ + `remoteShot()` للويدجتس المبنية على RemoteViews: «الصلاة الجاية» و«صلّيت؟») بخلفية OLED سودا وواجهة عربي، وكل `layout/widget_preview_*.xml` بقت `scaleType="fitXY"` (١٢ كانت `fitCenter` وبتسيب فراغات — مخالفة قاعدة 100% Fit). [`docs/widgets.jpg`](docs/widgets.jpg) اتبنت من جديد (٢٤٠٠ عرض، عنوان `AWBAH · WIDGETS` بخط ThmanyahSans، عمودين متوازنين + صف تحت). **اتحقق:** بصرياً على كل صورة + اللوحة.
  - ✅ 🐞 **crash حقيقي اتصلّح:** ويدجت «صلّيت؟» كانت بتنادي `setTextColor` على `wp_fajr…` وهي `LinearLayout` ← `ActionException` والـlauncher بيعرض «Can't load widget». اتشال السطر، ومسح على كل الـ setters اتأكد إن مفيش غيره.
  - ✅ 🐞 **سطر التاريخ:** `drawText` كان بيرصّ العربي والأرقام LTR («ديسمبر٢٠٢٦» لازقة وترتيب غلط). اتعمل `SakinaWidgets.drawRtl()` (StaticLayout باتجاه RTL) + `gregAr()` (مسافة مزدوجة قبل السنة) بدل `rtlGaps`، واتطبّق في الهجري/السطر/اليوم. **اتحقق بصرياً على المحاكي.**
  - ✅ 🐞 القبلة اتترجمت (`L10n.tr` لكل الجمل + حروف الاتجاهات `N/E/S/W` في الإنجليزي) في [`qibla.dart`](lib/screens/qibla.dart)، و`dhikrList` في `notify.dart` بقت: صباح ٤–١٢، ذكر عام من `Planner.dhikrPool` ١٢–١٥، مساء ١٥–٢١، نوم ٢١–٤ (مفيش «باسمك اللهم أموت» الضهر تاني).
  - ✅ **i18n (الجزء الأول، 2026-12-04):** شاشة «Adhan & Alerts» كلها ([`settings_screen.dart`](lib/screens/settings_screen.dart) ← ١٧٦ `L10n.tr`، و`NotifyPreviewScreen.groups` بقت getter) + ورقة «سكون» وكروت «اليوم» وأوضاع صوت الأذان والمناسبات ([`today.dart`](lib/screens/today.dart) ٣٢) + كروت «المزيد» والمحفوظات والقضاء والجدول الشهري ([`more.dart`](lib/screens/more.dart) ٣١). **اتحقق بلقطات إنجليزي على المحاكي** + ٩١/٩١ اختبار. **لسه (عدّ آلي للنصوص العربي غير الملفوفة — جزء منها محتوى شرعي لازم يفضل عربي):** `features.dart` ١١٥، `quran_reader.dart` ٩٠، `showcase.dart` ٤٠، `hisn.dart` ٣٨، `quran_share.dart` ٣٥، `about.dart` ٢٤، `splash.dart` ١٥، `profile.dart`/`adhan_screen.dart` ١٠، `adhan_voices.dart` ٨ — والسكربت: `scratchpad/untr.py`. ونص مشاركة المواقيت في `today.dart` (سطر ~90) لسه عربي.
  - ✅ (اتقفل — شوف فوق) ~~ 🐞 **P1 — جمل عربي في الواجهة الإنجليزي (اتلقت على المحاكي 2026-12-04)**~~ : (١) شاشة «Adhan & Alerts» كلها عربي في [`settings_screen.dart`](lib/screens/settings_screen.dart) (`_label`/`_switch` بنصوص عربي ثابتة: «الهدوء»، «ساعات الهدوء»، «ورد الختمة»، «المناسبات»، «الكسوف والخسوف»…) — المطلوب لفّ كل نص بـ `L10n.tr(ar, en)`؛ (٢) ورقة «سكون» من زرار الجرس في «اليوم» (العنوان والأزرار الأربعة)؛ (٣) كروت «More»: «ابدأ ختمة»، «محفوظاتي»، «القضاء» ونصوصها الفرعية. **قبول:** لقطة بالإنجليزي لكل شاشة مفيهاش حرف عربي غير أسماء القرّاء والآيات والأذكار.
  - ⏳ 🐞 مفتوح للقرار: ليبلات ويدجت «الصلاة الجاية» (`Next Prayer / Time remaining`) بتتبع لغة الجهاز من `strings.xml` مش لغة التطبيق.
  - ✅ `T-04` (جزء الكود): مفيش `AnimationController.repeat`/Ticker/`Timer.periodic` خامل في `quran_reader.dart` ولا `onboarding.dart`. **السبب الحقيقي للتقطيع أثناء التلاوة:** `Recitation` كان بيعمل `notifyListeners()` مع كل `onPositionChanged` (~٥ مرات/ث) فبيعيد بناء بار المشغّل كله بالـ`BackdropFilter` (sigma 26) وكل اللي سامع. **الحل:** `Recitation.tick` (`ValueNotifier<Duration>`) و`position` بقى getter/setter عليه من غير `notifyListeners` في [`audio.dart`](lib/services/audio.dart)، وفي `_ReaderPlayerBarState` بس خط التقدّم والسلايدر والوقت جوه `onTick()` (`RepaintBoundary` + `ValueListenableBuilder`). **اتحقق:** analyze صفر errors/warnings، ٨٩/٨٩ اختبار، وعلى `emulator-5554` التلاوة اشتغلت والسلايدر والوقت بيتحركوا والآية بتتنقل (١ → ٢). **لسه:** قياس FPS على هاتف متوسط حقيقي (مفيش جهاز موصّل).
- **ترتيب التنفيذ الذاتي:** ✅`T-07` ← ✅`T-02` ← ✅`T-03` ← ✅`T-04` (جزء الكود) ← `T-22` ← `T-01` (LICENSE) ← `T-10` ← `T-11` ← `T-20` ← `T-08/T-09` ← إصدار واحد.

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

## ⏭️ ٢. التاسكات المحددة المطلوب تنفيذها (Concrete Backlog `T-01` → `T-25` — مرتبة صارمًا `P0 → P1 → P2`)

> **قاعدة التنفيذ والنشر الإلزامية ([`AGENTS.md §٣`](AGENTS.md)):**
> 1. التزام صارم بترتيب الأولويات (`P0` ثم `P1` ثم `P2`)، وتحديد **`Job Title`** المناسب لكل تاسك قبل البدء ([`AGENTS.md §٥`](AGENTS.md)).
> 2. **التحديث الواحد المجمّع:** كل التاسكات التالية (أو الدفعة المعتمدة منها) تُنفّذ وتُختبر معاً ثم تخرج في **تحديث واحد مجمّع** — ممنوع إصدار تحديث منفصل لكل ميزة.
> 3. **الوضع الآن (`2026-12-04`):** قائمة تاسكات موثقة وجاهزة للتنفيذ بدون تعديل كود حالياً.

---

### 🔴 أولاً: `P0` — المهام الحرجة وبوابات التحقق والأمان (`T-01` → `T-09` + `T-25`)

- [ ] **`T-01` (`P0`) — تجربة `amirmhmdart/Sakina` حيّاً + إعادة التصميم البريميوم البسيط لـ أَوْبَة + حسم ترخيص `GPL-3.0`**
  - **المسمى الوظيفي (`Job Title`):** `Senior Product & UI/UX Designer + Release Compliance Lead`
  - **تم حتى الآن:** استنساخ المرجع إلى `~/src-refs/Sakina` + مطابقة الخطوط بايت ببايت + إضافة `Glass(glow:)` و`GlowRing` في [`lib/theme.dart`](lib/theme.dart).
  - **2026-12-04 — اتنفّذ (محاكي `emulator-5554` فقط):**
    - ✅ Sakina (`c9fd84b`) اتبنى واتشغّل فعلياً (`flutter build apk --debug --flavor github`). محتاج محلياً: `google-services.json` وهمي + نقل `res/raw/NOT_INCLUDED.md` + خطّي `UthmanTN1*` — كله جوه `~/src-refs/Sakina` بس، مش في أوبة. ⚠️ Sakina بيستخدم نفس `app.sakina.app` بتاع نكهة `legacy` ← اتثبّت على المحاكي بس.
    - ✅ لوحة مقارنة [`docs/redesign/sakina_vs_awbah_tabs.jpg`](docs/redesign/sakina_vs_awbah_tabs.jpg) (اليوم/القرآن/الأذكار/القبلة/المزيد): **أوبة نسخة من هيكل Sakina** — نفس الترتيب والكروت والأيقونات والبوصلة والنصوص حرفياً («الصلاة والقرآن والأذكار، بهدوء.»، «ابدأ ختمة…»، «لف ناحية اليمين»)، والفرق الأساسي هو الباليت. ← `GPL-3.0` **إلزامي قانونياً** (اتعمل: `LICENSE` + `NOTICE.md`)، وإعادة التصميم لازم تغيّر **الهيكل** مش الألوان.
    - ✅ ٣ اتجاهات أصلية لشاشة «اليوم» في [`docs/redesign/directions.html`](docs/redesign/directions.html) (A قوس الأفق · B المحراب · C العمود الهادي) بخط ThmanyahSans وألوان أوبة.
    - ⏳ **بانتظار المستخدم:** اختيار اتجاه (A/B/C أو خليط) قبل تنفيذ إعادة التصميم.
    - ℹ️ `name: sakina` في `pubspec.yaml` فضل (اسم داخلي، تغييره بيلمس ١٢ ملف import ومش شرط لـ GPL؛ موضّح في `NOTICE.md`).
  - **المطلوب تنفيذه تحديداً:**
    1. بناء وتشغيل `~/src-refs/Sakina` فعلياً على المحاكي/الهاتف وأخذ لقطات شاشة بشاشة مقارنة بتطبيق أوبة (`Splash`, `Today`, `Quran`, `Mushaf`, `Adhkar`, `Tasbih`, `Qibla`, `Khatma`, `Profile`, `More`, `Widgets`).
    2. إجراء **عصف ذهني (`Brainstorming`)** مع المستخدم واعتماد خطة إعادة التصميم الجذرية لأي واجهة تتشابه مع Sakina وتحويلها لتجربة بريميوم أصلية لـ **أَوْبَة** تعتمد على **البساطة التامة** وتناسق الثيمات مع استلهام أفضل أفكار شاشة التخصيص.
    3. حسم الجانب القانوني للترخيص: إضافة ملف `LICENSE` متوافق مع `GPL-3.0` ومراجعة تغيير `name: sakina` في [`pubspec.yaml`](pubspec.yaml).

- [ ] **`T-02` (`P0`) — جعل بقية الويدجتس غير التفاعلية تفاعلية بالكامل باللمس والفيجوالز والأنيميشن (`SakinaWidget.kt`)**
  - **المسمى الوظيفي (`Job Title`):** `Senior Android AppWidget Engineer`
  - **تم حتى الآن:** `TodayWidget` (`4×3` + ذكر كل ١٠ دقائق + لمس الصلاة والذكر) و`DhikrWidget` و`TasbihWidget` و`PrayedWidget` تفاعلية فقط.
  - **المطلوب تنفيذه تحديداً:** ترقية الويدجتس غير التفاعلية حالياً ([`FivePrayersWidget`](android/app/src/main/kotlin/app/sakina/app/SakinaWidget.kt#L877), `SunPathWidget`, `HijriWidget`, `TransparentLineWidget`, `WirdWidget`, `SakinaWidget`، ومراجعة لمسات `AyahWidget` و`NightTimesWidget` و`QiblaWidget`) عبر طبقة `FrameLayout` شفافة فوق الكانفس بأوزان مطابقة لكل عنصر + `SakinaWidgets.signed()` (`PendingIntent` موقّع) + تعزيز الفيجوالز وحركة `ViewFlipper` (`phase 0f ↔ 1f`) و`Chronometer` الحي.

- [ ] **`T-03` (`P0`) — إعادة توليد المعاينات الـ ٩ القديمة (`widget_preview_*.png`) ولوحة `docs/widgets.jpg` بالأسود الحاد `#000000`**
  - **المسمى الوظيفي (`Job Title`):** `Android Widget Visual QA Engineer`
  - **تم حتى الآن:** تحديث `drawLivingCard` للأسود `#000000` وإعادة توليد معاينات `Today 4×3` و`Ayah` و`NightTimes` و`Qibla` فقط؛ بينما الـ ٩ معاينات القديمة ما زالت بالرمادي الأفتح السابق.
  - **المطلوب تنفيذه تحديداً:** تشغيل مولّد المعاينات الحقيقي (`--ez awbah.renderPreviews true`) لكل الـ ١٣ ويدجت، التأكد من استخدام `fitXY` في جميع ملفات `android/app/src/main/res/layout/widget_preview_*.xml` دون قص أو فراغ، وإعادة بناء لوحة [`docs/widgets.jpg`](docs/widgets.jpg) كاملة بالأسود `#000000`.

- [ ] **`T-04` (`P0`) — التحقق الفعلي على هاتف Android متوسط حقيقي من السلاسة وسحب الإشعارات وسكرين شوت + إيقاف أي `Tickers` متبقية**
  - **المسمى الوظيفي (`Job Title`):** `Mobile Performance & GPU Rendering Engineer`
  - **تم حتى الآن:** قياس `--profile` على محاكي `emulator-5554` وإصلاح `LivingBackground` (`_skyFps = 20`) و`LiquidShimmer` و`BackdropGroup` (`-53% CPU`).
  - **المطلوب تنفيذه تحديداً:**
    1. تجربة التطبيق على **هاتف Android متوسط حقيقي** وقياس `flutter run --profile` + `adb shell dumpsys gfxinfo app.awbah.app framestats` والتحقق يدوياً من سلاسة سحب شريط الإشعارات وسلاسة أخذ لقطة الشاشة + شاشة القص أثناء فتح التطبيق.
    2. فحص ووقف أي `Tickers` أو `BackdropFilter` غير معزولة في [`lib/screens/quran_reader.dart#L1147`](lib/screens/quran_reader.dart#L1147) (`L1147` و`L1328`) و[`lib/screens/onboarding.dart#L473`](lib/screens/onboarding.dart#L473).

- [ ] **`T-05` (`P0`) — مطابقة التصميم والخط والتباين (`#navSeg` و`Liquid Glass` و١٣ ويدجت) على هاتف حقيقي**
  - **المسمى الوظيفي (`Job Title`):** `Mobile UI Visual Verification Engineer`
  - **تم حتى الآن:** فحص اللقطات على محاكي `emulator-5554` فقط.
  - **المطلوب تنفيذه تحديداً:** فحص حي على **هاتف حقيقي** لتطابق ألوان `#navSeg` وحافة العدسة البيضاء والانيميشن وخط `ThmanyahSans` في [`lib/screens/home.dart`](lib/screens/home.dart) و[`lib/theme.dart`](lib/theme.dart) (بالداكن والفاتح)، ومطابقة الـ ١٣ ويدجت الفعلية على الشاشة الرئيسية مع المعاينات المولّدة.

- [ ] **`T-06` (`P0`) — اختبار نهاية لنهاية على هاتف حقيقي لاستعادة أصوات الأذان من النسخة الاحتياطية (`JSON Backup`)**
  - **المسمى الوظيفي (`Job Title`):** `QA Automation & Android Storage Engineer`
  - **تم حتى الآن:** اختبار آلي للوحدة فقط ([`test/backup_voices_test.dart`](test/backup_voices_test.dart)).
  - **المطلوب تنفيذه تحديداً:** دورة حية كاملة على هاتف فعلي: اختيار صوت أذان مخصص من الهاتف + صوت من الكتالوج ← تصدير JSON ← حذف التطبيق وتثبيته نظيفاً ← استعادة JSON ← تشغيل الصوت في المعاينة والتحقق من رنين منبّه الأذان الفعلي بالصوت المستعاد.

- [ ] **`T-07` (`P0`) — سد الثغرات الأمنية المفتوحة في `MainActivity.kt` و`AndroidManifest.xml` و`build.gradle.kts`**
  - **المسمى الوظيفي (`Job Title`):** `Mobile Application Security Engineer (AppSec)`
  - **تم فحصه وتأكيده في الكود اليوم (`2026-12-04`):** تم سابقاً سد `_applyPrefs` وتوقيع broadcast الويدجتس وتدوير المفتاح، لكن الثغرات الأربع التالية ما زالت مفتوحة في الكود:
    1. إضافة تحقق `canonicalPath` داخل مسار التطبيق فقط في `soundUri` و`rawFile` ([`MainActivity.kt#L133-L152`](android/app/src/main/kotlin/app/sakina/app/MainActivity.kt#L133-L152)) لمنع **Path Traversal (`../`)**.
    2. إضافة تحقق برمجي من شهادة التوقيع (`signingInfo`) ومعرّف الحزمة (`app.awbah.app` / `app.sakina.app`) قبل تشغيل المثبّت في `installApk` ([`MainActivity.kt#L105-L131`](android/app/src/main/kotlin/app/sakina/app/MainActivity.kt#L105-L131)).
    3. ضبط `android:allowBackup="false"` صراحةً داخل `<application>` في [`AndroidManifest.xml#L20-L26`](android/app/src/main/AndroidManifest.xml#L20-L26).
    4. تفعيل `isMinifyEnabled = true` وإعداد قواعد ProGuard/R8 المناسبة في [`android/app/build.gradle.kts#L66`](android/app/build.gradle.kts#L66).

- [ ] **`T-25` (`P0`) — ألوان وشكل شمس وقمر حقيقية في السماء + تناسق ألوان شامل عبر التطبيق ([`lib/widgets/living_bg.dart`](lib/widgets/living_bg.dart#L346-L734) + [`lib/theme.dart`](lib/theme.dart)):**
  - **المسمى الوظيفي (`Job Title`):** `Senior Mobile UI/UX & Shader/Canvas Graphics Designer`
  - **السبب المرصود في لقطة المستخدم (`2026-12-04`) والكود (`living_bg.dart#L347-L454` و`L714-L732`):**
    1. كل أطوار `_SkyPhase` تعتمد حالياً ألوان رمادية/سليت باهتة للجرم (`#4F6666` في `_nightLight` `L449`، و`#E8EEEE`/`#FFFFFF` مع هالة `#819595`/`#696773`)، وفي النهار يُرسم القرص كدائرة مسطحة (`canvas.drawCircle(24)` في `L714-L732`) فتظهر الشمس/القمر في الوضع الفاتح ككرة رمادية داكنة وسط سماء رمادية باهتة بدلاً من شمس مضيئة أو قمر حقيقي.
  - **المطلوب تنفيذه تحديداً:**
    1. **شمس حقيقية متوهجة (`Daytime Sun`):** رسم قرص شمس متعدد الطبقات بتدرج إشعاعي (`RadialGradient`: نواة بيضاء-ذهبية دافئة ← حافة ذهبية/عسلية ناعمة ← هالة إكليل/أشعة شمسية لطيفة) تتدرج ألوانها واقعياً بين الشروق الذهبي والظهيرة الساطعة والعصر الدافئ والمغرب الشفقي الموزون بدون بهتان أو لون رمادي.
    2. **قمر حقيقي بألوان وتفاصيل سطحية (`Nighttime Moon`):** تحسين `_drawMoonPhase` و`_drawCrescent` بسطح قمري مضيء بألوان قمرية حقيقية (فضي/عاجي دافئ في الليل الحالك وأطوار الهلال والبدر مع تظليل فوهات/بحار قمرية ناعم جداً وتوهج قاتل للحواف الحادة)، وتجنب تحوّله لدائرة رمادية داكنة (`#4F6666`) على خلفية الفاتح.
    3. **تناسق الألوان الكامل (`Color Harmony`):** موازنة تدرج السماء العلوية وتل الأفق وألوان البطاقات والـ `Liquid Glass` والخطوط والعناصر النشطة في كل من **Dark (`OLED #000000`)** و**Light** لتنسجم ألوان السماء الواقعية للشمس والقمر مع هوية أوبة بسلاسة وفخامة بدون تعارض لوني أو تقليل لمقروئية النصوص.
    4. إعادة فحص وتوليد اللقطات الذهبية والموكابس والتأكد من الأداء (`_skyFps = 20` بدون زيادة استهلاك GPU).

- [ ] **`T-08` (`P0` — بوابة ختام إلزامية قبل التحديث المجمّع الواحد — [`AGENTS.md §٤`](AGENTS.md)) — اختبار السلاسة الشامل عبر المنصات الخمس (`End-to-End Smoothness Gate`)**
  - **المسمى الوظيفي (`Job Title`):** `Cross-Platform QA Lead`
  - **المطلوب تنفيذه تحديداً:** تنفيذ اختبار شامل وحل أي مشاكل أداء أو واجهة عبر: **Android Phone (`app.awbah.app`)**، **الـ 13 ويدجت**، **Wear OS Watch (`app.awbah.app`)**، **iOS**، و**Web PWA (`awbah.pages.dev`)** قبل إصدار التحديث الواحد المجمّع.

- [ ] **`T-09` (`P0` — بوابة أمان وتكامل إلزامية قبل التحديث المجمّع الواحد) — فحص `Zero-Regression` + اختبار الاختراق الدفاعي (`Red-Team / Pentest Self-Audit`)**
  - **المسمى الوظيفي (`Job Title`):** `Red-Team Penetration Tester & AppSec Lead`
  - **المطلوب تنفيذه تحديداً:**
    1. التحقق من مصفوفة عدم التعارض (`Zero-Regression`): المصحف (`_FitPage` + الشاشة الكاملة) ↔ الزوم بإصبعين، السماء المتغيرة ↔ الأداء والويدجتس، النسخ المحلي ↔ Drive، «صلّيت؟» ↔ التطبيق والويدجتس والساعة.
    2. اختبار اختراق عملي ضد APK النهائي ونسخة الويب: فحص الثنائي بـ `apktool` / `strings` لغياب أي أسرار، اختبار حقن Intent/Deep Links/JSON، تدقيق ترويسات `CSP` و**XSS/DOM Injection** على الويب، وتأمين `SYSTEM_ALERT_WINDOW` / OAuth إذا فُعّلا، مع توثيق كل محاولة هجوم وسدها باختبار آلي.

---

### 🟠 ثانياً: `P1` — استكمال المزايا والتجربة الحية على الأجهزة (`T-10` → `T-19`)

- [ ] **`T-10` (`P1`) — استكمال [`lib/screens/customize.dart`](file:///Users/morphine/Desktop/أَوْبَة%20·%20Awbah/lib/screens/customize.dart): إخفاء/إظهار بطاقات «اليوم» فردياً + تحديث `onReorderItem`**
  - **المسمى الوظيفي (`Job Title`):** `Senior Flutter UI Engineer`
  - **المطلوب تنفيذه تحديداً:** إضافة مفاتيح إظهار وإخفاء كل كارت من بطاقات شاشة «اليوم» فردياً في `Settings` + `customize.dart` + `today.dart` + `local_backup.dart` (الترتيب موجود فقط حالياً)، واستبدال `onReorder` المهمل بـ `onReorderItem` في [`lib/screens/customize.dart#L110`](lib/screens/customize.dart#L110) لإزالة التنبيه من `flutter analyze`.

- [ ] **`T-11` (`P1`) — حسم وتنفيذ تذكير الأذكار العائم فوق التطبيقات (`Floating Dhikr Reminder`) أو البديل الدوري**
  - **المسمى الوظيفي (`Job Title`):** `Android System UI / Overlay Engineer`
  - **تم حتى الآن:** هزة الكارت والهابتيك التنازلي المتدرج في [`lib/screens/hisn.dart`](lib/screens/hisn.dart) تم تنفيذهما واختبارهما.
  - **المطلوب تنفيذه تحديداً:** دراسة آلية تذكير الشاشة في `~/src-refs/Sakina`، ثم تنفيذ التذكير الاختياري بكبسولة `Liquid Glass` + خط ثمانية كل مدة محددة مع احترام ساعات الهدوء والموضع والمدة (`SYSTEM_ALERT_WINDOW` محمي من Overlay Abuse) أو تنفيذ إشعار «ذكر» دوري مخصص في [`settings_screen.dart#L72`](lib/screens/settings_screen.dart#L72) بناءً على قرار المستخدم.

- [ ] **`T-24` (`P1`) — هابتيك وهزاز مادي فعلي لمحرك الجهاز نفسه (وليس مجرد أنيميشن أو `HapticFeedback` ضعيف) في [`lib/services/haptics.dart`](lib/services/haptics.dart) و[`hisn.dart`](lib/screens/hisn.dart):**
  - **المسمى الوظيفي (`Job Title`):** `Senior Android/iOS Native Hardware Haptics Engineer`
  - **السبب الدقيق المرصود في الكود الآن (`2026-12-04`):** [`lib/services/haptics.dart#L9-L13`](lib/services/haptics.dart#L9-L13) يستدعي فقط `HapticFeedback.selectionClick/lightImpact/mediumImpact/heavyImpact/vibrate` عبر Flutter (والتي يهمشها أندرويد في كثير من الأجهزة أو عند غلق لمس النظام فلا يشعر المستخدم باهتزاز حقيقي)، بينما في [`lib/screens/hisn.dart#L162-L210`](lib/screens/hisn.dart#L162-L210) تهتز البطاقة بصرياً عبر `_shake` بدون نبضة هزاز جهاز قوية وملموسة في اليد؛ رغم أن إذن `<uses-permission android:name="android.permission.VIBRATE" />` مضاف مسبقاً في [`AndroidManifest.xml#L11`](android/app/src/main/AndroidManifest.xml#L11).
  - **المطلوب تنفيذه تحديداً:**
    1. ربط قناة أصلية في [`MainActivity.kt`](android/app/src/main/kotlin/app/sakina/app/MainActivity.kt) تستدعي محرك الهزاز المادي الحقيقي (`VibratorManager` / `Vibrator` مع `VibrationEffect.createOneShot(ms, amplitude)` و`createWaveform` للنبضات المتدرجة أو fallback متوافق للنسخ الأقدم) مع استخدام قوة اهتزاز وسعة حقيقية قابلة للضبط (مثلاً من `amplitude 255` بمدة واضحة `35–55ms` إلى `amplitude 65` بمدة `15ms`).
    2. تطبيق الاهتزاز الفعلي المتدرّج في [`Haptics`](lib/services/haptics.dart) و[`hisn.dart#L167-L209`](lib/screens/hisn.dart#L167-L209) (قوي وواضح في بداية الذكر والسلسلة ثم يهدأ تدريجياً، ونبضة هزاز فعلية مزدوجة ومميزة في اليد عند إتمام الذكر والانتقال للتالي وليس `_shake` بصرياً فقط)، وفي السبحة والزوم والإتمام، مع التحقق من iOS عبر `UIImpactFeedbackGenerator` / `AudioServicesPlaySystemSound` عند توفرها واحترام مفتاح `Settings.I.haptics` بالكامل.
    3. **التحقق الفعلي:** اختبار ملموس على هاتف Android حقيقي للتأكد من قوة الاهتزاز وتدرجه الفعلي في اليد، وتأكيد استمرار تجاوز الويب بأمان (`kIsWeb`).
  - **2026-12-04 — اتنفّذ:** ✅ [`Buzz.kt`](android/app/src/main/kotlin/app/sakina/app/Buzz.kt) (`VibratorManager`/`Vibrator` + `createWaveform` بسعة حقيقية، `USAGE_MEDIA` عشان يتحس حتى لو «لمس النظام» مقفول، حدود أمان: ٨ مقاطع و٤٠٠ms إجمالي، كل قيمة متقصوصة) + قناة `buzz` على `sakina/adhan` في `MainActivity.kt` + [`haptics.dart`](lib/services/haptics.dart) (أندرويد ← المحرك مباشرة، iOS ← `HapticFeedback` = `UIImpactFeedbackGenerator`، الويب ← لا شيء، مفتاح `Settings.I.haptics` هو المتحكم الأساسي) + `Haptics.done()` نبضة مزدوجة في [`hisn.dart`](lib/screens/hisn.dart) عند إتمام الذكر. **اتحقق على `emulator-5554` بـ `dumpsys vibrator_manager`:** قبل = `Prebaked TEXTURE_TICK` (usage TOUCH)، بعد = `usage: MEDIA` `[40ms@0.75, 70ms off, 55ms@1.00]` عند الإتمام و`48ms@1.00` أول الذكر التالي. [`test/haptics_test.dart`](test/haptics_test.dart) (حدود القيم + المفتاح مقفول = صفر اهتزاز). **لسه:** الإحساس الفعلي في اليد على هاتف حقيقي.

- [ ] **`T-12` (`P1`) — تفعيل Google Drive الاختياري (`appDataFolder`) + زر الاسترجاع في `onboarding.dart`**
  - **المسمى الوظيفي (`Job Title`):** `Flutter Cloud Auth & Storage Engineer`
  - **تم حتى الآن:** [`lib/services/drive_backup.dart`](lib/services/drive_backup.dart) جاهز ومخفي ومجرّب بـ Client ID تجريبي على المحاكي فقط.
  - **2026-12-04 — استلمنا Web Client ID** (`103200137243-03tl…apps.googleusercontent.com`، مشروع `awbah-516703`). الـ `client_secret` اللي في ملف التحميل **مش مستخدم ومش في المستودع** (`grep GOCSPX` فاضي) — تطبيقات العميل مش محتاجاه.
    - ✅ زر «استرجاع من Google Drive» + جملة «الحساب اختياري» في [`onboarding.dart`](lib/screens/onboarding.dart) (`WelcomeLocal._restoreDrive`، بيظهروا بس لو `DriveBackup.available`).
    - ✅ اتجرّب على `http://localhost:5180` (بيلد ويب بالـ Client ID): الزرار ظاهر، GIS اتحمّل، والطلب بيطلب `drive.appdata` بس.
    - ⛔ **عائق في Google Cloud Console (بيعمله المستخدم):** صفحة Google بترجع `Error 401: invalid_client — no registered origin` لـ `localhost` و`https://awbah.pages.dev` الاتنين ← الـ Web client **مفيهوش Authorized JavaScript origins خالص** (فيه redirect URI بس). المطلوب: إضافة `https://awbah.pages.dev` و`http://localhost:5180` تحت «Authorized JavaScript origins».
    - ⛔ **Android:** محتاج OAuth client نوع Android في نفس المشروع لـ `app.awbah.app` بالبصمتين: الجديدة `82:1D:39:F9:37:53:9E:E5:95:D6:FE:5E:11:4D:F7:4E:6C:66:CE:E9` والقديمة (التدوير/البيلد المحلي) `9E:13:18:FC:B0:95:40:9D:E9:91:5D:EC:9E:B7:40:57:85:38:8D:FE`. الكود بيستخدم الـ Web ID كـ `serverClientId` (مظبوط).
    - ⛔ iOS: محتاج iOS client لـ `app.sakina.sakina` → `AWBAH_GOOGLE_IOS_CLIENT_ID`.
    - ⏭️ بعد ما الـ origins تتضاف: تجربة رفع/استرجاع/فصل فعلية على الويب ثم أندرويد، وبعدها ضبط متغير GitHub `AWBAH_GOOGLE_WEB_CLIENT_ID` (مش سر) — CI متوصّل أصلاً في `.github/workflows/build.yml` سطر 17.
  - **المطلوب تنفيذه تحديداً:**
    1. استلام `Client IDs` (Web + Android للشهادتين الجديدة `82:1D:39:F9...` والقديمة + iOS `app.sakina.sakina`) وتعيين متغيرات GitHub (`AWBAH_GOOGLE_WEB_CLIENT_ID`, `AWBAH_GOOGLE_IOS_CLIENT_ID`).
    2. إضافة زر «استرجاع من Drive» جنب «استرجاع نسخة» في [`lib/screens/onboarding.dart`](lib/screens/onboarding.dart) وتحديث عبارة الترحيب «بلا حساب» إلى «الحساب اختياري».
    3. تجربة الرفع والاسترجاع وفصل الحساب فعلياً على Android وiOS والويب.

- [ ] **`T-13` (`P1`) — ساعة Wear OS (`app.awbah.app`): اختبار الاقتران والمزامنة الحية بالبلوتوث ساعة↔هاتف**
  - **المسمى الوظيفي (`Job Title`):** `Wear OS Connectivity Engineer`
  - **تم حتى الآن:** نكهتا `legacy` و`awbah` وتطابق الشهادة والإصدار تم التحقق منهما بـ `CI` و`aapt` فقط.
  - **المطلوب تنفيذه تحديداً:** اختبار اقتران فعلي بالبلوتوث بين ساعة Wear OS حقيقية وهاتف عليه `app.awbah.app` للتحقق من مزامنة المواقيت والمدينة وعلامات «صلّيت؟» ([`WearSync.kt`](android/app/src/main/kotlin/app/sakina/app/WearSync.kt) ↔ `PhoneLink.kt`).

- [ ] **`T-14` (`P1`) — اختبار متعدد اللانشرات لنظام ثيمات الويدجتس (`13 ويدجت × 4 ثيمات`) + `WidgetThemeActivity`**
  - **المسمى الوظيفي (`Job Title`):** `Android Launcher Compatibility Engineer`
  - **تم حتى الآن:** محرك الثيمات الأربعة و`WidgetThemeActivity` وويدجتس `Ayah`/`NightTimes`/`Qibla`/`Wird` جاهزة بالكود وبالمعاينات.
  - **المطلوب تنفيذه تحديداً:** اختبار وضع الـ ١٣ ويدجت بكل الثيمات الأربعة وإعادة التهيئة (`reconfigurable`) على هاتف حقيقي عبر عدة لانشرات (Pixel / OneUI / MIUI / AOSP).

- [ ] **`T-15` (`P1`) — التحقق النهاري الفعلي للشمس والمسار السماوي (`astro.dart` + `living_bg.dart`)**
  - **المسمى الوظيفي (`Job Title`):** `Mobile Graphics QA Engineer`
  - **تم حتى الآن:** محرك Meeus + NASA والكسوف والتنبيه قبلها بـ ٢٤ ساعة مختبرون في [`test/astro_test.dart`](test/astro_test.dart) فقط.
  - **المطلوب تنفيذه تحديداً:** أخذ وفحص لقطة نهارية حية (الشروق/الضحى/الظهر/العصر/الغروب) في التطبيق والويدجت على جهاز فعلي بالوضعين الداكن والفاتح.

- [ ] **`T-16` (`P1`) — مشاركة الآيات (`lib/widgets/quran_share.dart`): إضافة التفسير/الترجمة المختصرة + تجربة المشاركة الحية**
  - **المسمى الوظيفي (`Job Title`):** `Flutter Media & Sharing Engineer`
  - **تم حتى الآن:** الخطوط، الحجم ٧٠–١٦٠٪، المحاذاة، المقاسات، الزخارف، وخلفية «سماء أوبة».
  - **المطلوب تنفيذه تحديداً:** إضافة خيار عرض/إخفاء تفسير أو ترجمة مختصرة فور تحديد مصدر موثوق ومرخّص من المستخدم، وتجربة تصدير ومشاركة صورة `3x PNG` فعلياً على Android وiOS.

- [ ] **`T-17` (`P1`) — بوابة `Play Protect` + تجربة `SAF DocumentsUI` الحية + فحص iOS على جهاز فعلي**
  - **المسمى الوظيفي (`Job Title`):** `Mobile Release & Device QA Engineer`
  - **المطلوب تنفيذه تحديداً:** فحص حزمة Release على هاتف فعلي أمام Play Protect وإعداد خطوات الاستئناف بـ SHA-256 بعد التدوير وتفعيل `isMinifyEnabled`، تنفيذ تجربة تفاعلية كاملة لـ `Save As / Restore` عبر Android `DocumentsUI`، واختبار نسخة iOS على iPhone حقيقي (حالياً مُختبرة على Simulator فقط).

- [ ] **`T-18` (`P1`) — تشغيل وتحديث لوحة `SWARM` المحلية (`http://127.0.0.1:4788`) مع تنفيذ الدفعة**
  - **المسمى الوظيفي (`Job Title`):** `Swarm Coordinator`
  - **المطلوب تنفيذه تحديداً:** ربط تحديثات التقدم الحية على `http://127.0.0.1:4788` دون أي نسب وهمية أثناء تنفيذ مهام الدفعة عبر `/swarm`.

- [ ] **`T-19` (`P1`) — شحن بطاقة «ما الجديد لـ `1.2.5.1`» مع التحديث المجمّع القادم (`lib/screens/showcase.dart`)**
  - **المسمى الوظيفي (`Job Title`):** `Release Packaging Engineer`
  - **المطلوب تنفيذه تحديداً:** التعديل مضاف في [`showcase.dart`](lib/screens/showcase.dart) منذ `dd53aa3` ولم يُبنَ له إصدار منفرد التزاماً بقاعدة التحديث المجمّع؛ التأكد من ظهوره للمحدّثين ضمن البيلد المجمّع الواحد القادم.

---

### 🔵 ثالثاً: `P2` — الويب المتكامل وحزمة الإطلاق التسويقية الموحدة (`T-20` → `T-23`)

- [ ] **`T-20` (`P2`) — استكمال نواقص تطبيق الويب المتكامل (`PWA / https://awbah.pages.dev`)**
  - **المسمى الوظيفي (`Job Title`):** `Senior Flutter Web & PWA Engineer`
  - **تم حتى الآن:** النشر، المسارات المباشرة (`web_routes.dart`)، وبث الأصوات والمصحف على Chrome وSafari.
  - **المطلوب تنفيذه تحديداً (الأربع نواقص المكشوفة فعلياً):**
    1. **تنبيهات وأذان الويب:** استبدال no-op الحالي في [`lib/services/notify.dart`](lib/services/notify.dart) بدعم `Web Notifications API` وتنبيه الأذان والمواقيت داخل المتصفح.
    2. **النسخ الاحتياطي JSON على الويب:** فك اعتماد `_collectPayload`/`_collectVoices` على `dart:io File` إلى تنزيل ورفع ملف JSON عبر المتصفح (`web_backup`).
    3. **مشاركة صورة الآية على الويب:** فك اعتماد [`quran_share.dart`](lib/widgets/quran_share.dart) على `path_provider` + `dart:io File` إلى تصدير/تحميل `PNG Blob` وWeb Share API.
    4. **صفحة/عرض تفاعلي للويدجتس داخل الويب** واختبار الدائرة الكاملة على Chrome Desktop/Mobile وSafari iPhone.

- [ ] **`T-21` (`P2`) — أتمتة نشر Cloudflare Pages من CI ([`.github/workflows/build.yml`](.github/workflows/build.yml))**
  - **المسمى الوظيفي (`Job Title`):** `CI/CD DevOps Engineer`
  - **المطلوب تنفيذه تحديداً:** فور توفير المستخدم لأسرار `CLOUDFLARE_API_TOKEN` و`CLOUDFLARE_ACCOUNT_ID` في GitHub، التحقق الفعلي من تشغيل ونجاح job `deploy-web` التلقائي دون نشر يدوي.

- [ ] **`T-22` (`P2`) — قرار اتجاه تقليب صفحات المصحف + مصير `docs/AWBAH_Architecture_Repo_and_Stack.{html,pdf}`**
  - **المسمى الوظيفي (`Job Title`):** `Product Owner & Repo Maintainer`
  - **المطلوب تنفيذه تحديداً:** أخذ تأكيد المستخدم على إبقاء اتجاه تقليب المصحف الحالي (يمين ← يسار) أم عكسه ليشابه المصحف الورقي، وحسم ضم أو حذف الملفين غير المتتبعين من المستودع.

- [ ] **`T-23` (`P2` — بوابة الإطلاق الموحدة للدفعة الواحدة) — التغذية البصرية + فيديو موشن جرافيك `After Effects 2027` + صور `Figma & Canva` + إعلان نصي (`بصيغة إصدار أولي`)**
  - **المسمى الوظيفي (`Job Title`):** `Senior Motion Designer & Creative Brand Lead`
  - **المطلوب تنفيذه تحديداً (تُنتج مرة واحدة لكل تحديث مجمّع مع إبراز «ليه يختار أَوْبَة عن غيرها»):**
    1. **التغذية البصرية أولاً عبر متصفح الجهاز الأساسي:** تصفح **Pinterest** و**Instagram** (وBehance/Dribbble عند الحاجة) لدراسة أحدث أساليب الموشن جرافيك والموكابس الفاخرة البسيطة.
    2. **فيديو موشن جرافيك موكاب على `/Applications/Adobe After Effects 2027` + `Adobe Media Encoder 2027`:** إنتاج الفيديو بهوية أوبة (OLED + Liquid Glass + سماء أوبة + `ThmanyahSans`) وحفظ ملف `.aep` وتصدير `MP4` بصيغة **إصدار أولي للتطبيق** لهذه الدفعة المجمّعة.
    3. **صور وبوسترات إعلانية عبر `Figma` و`Canva` من متصفح المستخدم الأساسي:** تصدير باقة `1:1` و`4:5` و`9:16` و`16:9` جاهزة للنشر.
    4. **الإعلان النصي المتكامل:** الصيغتان الرسمية والودودة المختصرة بالعربية والإنجليزية، بصيغة **إصدار أولي للتطبيق** في هذه الدفعة المجمّعة ثم تحديثات فيما بعدها.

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
