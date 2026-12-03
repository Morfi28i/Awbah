# أَوْبَة · Awbah — سجل المهام والتسليم الحي (Handoff & Live Tracker)

> **قاعدة إلزامية لكل مطوّر أو Agent:** أضِف كل مهمة وطلب أولاً بأول فور وروده، وراجع هذا الملف قبل البدء وقبل أي تسليم للتأكد من أن **كل المهام مكتوبة ومفصّلة نقطة بنقطة وبروابط الملفات والأسطر** ([`AGENTS.md §٣`](AGENTS.md)).
> **منهجية التنفيذ الموصى بها:** حدّد في كل مهمة **المسمى الوظيفي الدقيق (`Job Title`)** وطبق معاييره المهنية، واستنفد كل السبل المشروعة لإتمام كل مهمة 100% دون الإخلال بأي شرط ([`AGENTS.md §٦`](AGENTS.md))، وفعّل العمل المتوازي عبر **`@[plugin:swarm]` (`/swarm`)**، واستخدم **العصف الذهني (`Brainstorming`)** في الحوارات والقرارات التصميمية/المعمارية التي تحتاجه، وابحث واستخدم أفضل **البلاجنز والإكستنشنز و`MCP Servers` (سواء من المتجر أو المشاريع مفتوحة المصدر على GitHub والمجتمع)** بجانب **المكتبات والمشاريع مفتوحة المصدر** المناسبة لكل مهمة ([`AGENTS.md §٥`](AGENTS.md)).
> آخر تحديث: 2026-12-03
> قنوات Android الجاهزة للبناء:
> - المسار الانتقالي الأخير للهوية القديمة (`legacy`): `app.sakina.app` · الإصدار الظاهر `1.2.1.1` (`versionCode = 19`) — آخر تحديث يصل لمستخدمي `1.2.0` وما قبله بنفس شهادة التوقيع لحفظ البيانات ثم تتوقف إشعارات التحديث اللاحقة لهذه الهوية.
> - المسار الأساسي الدائم (`awbah`): `app.awbah.app` · الإصدار الظاهر `1.2.2.0` (`versionCode = 20` محلياً، و`20 + GITHUB_RUN_NUMBER` متزايد في CI) — التطبيق الأساسي النهائي عبر Universal APK وتحديثات مستمرة لاحقة.
> - صيغة `pubspec.yaml` هي `1.2.2+20` (لأن pubspec لا يقبل ٣ مقاطع فقط)، بينما تضبط `android/app/build.gradle.kts` (`productFlavors`: `legacy` و`awbah`) `applicationId` و`versionName` و`versionCode` بدقة.
> المستودع الرسمي: <https://github.com/Morfi28i/Awbah> · المسار النشط محلياً: `/Users/morphine/Desktop/أَوْبَة · Awbah` (رابط رمزي ASCII للبناء: `/tmp/awbah_build`).

---

## ⚡ اختصارات سريعة للتعديل المباشر (`SHORTCUTS.md` Quick-Jump)

> **قاعدة دائمة:** قبل البحث اليدوي، افتح [**دليل الاختصارات الشامل `SHORTCUTS.md`**](SHORTCUTS.md) (٧٥ اختصاراً عبر ١٠ أقسام بأرقام الأسطر الدقيقة) أو استخدم الجدول المختصر التالي، وحدّث أرقام الأسطر فور تعديل أي ميزة:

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

---

## 🔄 ١. تاسكات شغالين عليها حالياً (In Progress — مهام قيد التنفيذ الفعلي الآن)

- _انتهت جميع مهام البناء والتحقق الحي على Android 15 (`emulator-5554`) وتحديث `README.md` و`docs/releases/v1.2.1.1.md` و`docs/releases/v1.2.2.0.md` — جاهز لمراجعة المنسق النهائية وقرار الدفع إلى GitHub._

---

## ⏭️ ٢. تاسكات هنشتغل عليها بعد كده (Up Next / Queued — مرتبة صارمًا `P0 → P1 → P2` وجاهزة للتسليم المباشر)

- [ ] **P0 — الأداء الشامل ومعالجة اللاج داخل التطبيق والنظام المحيط (الأهم — Profiling أولاً ثم الإصلاح مع الحفاظ الكامل على الهوية OLED + Liquid Glass):**
  - **وصف المشكلة:** عند فتح التطبيق فقط يصبح الهاتف كله بطيئاً ولاج (حتى سحب شريط الإشعارات ولقطة الشاشة + شاشة القص تتحرك ببطء على هاتف متوسط).
  - **نقاط الفحص والقياس الإلزامية (`Profiling First` قبل أي تعديل):**
    1. تشغيل `flutter run --profile` على جهاز/محاكي حقيقي وفتح DevTools (`Performance` / `Raster` / `CPU` / `Memory` / `dart:developer Timeline`) و`adb shell dumpsys gfxinfo app.awbah.app framestats` لقياس زمن UI/Raster (هدف: `< 16ms` لـ 60Hz وعدم تشبيع GPU Compositor بحيث تظل حركات SystemUI مثل شريط الإشعارات وسكرين شوت النظام سلسة فوراً).
    2. **مراجعة الاختناقات المرصودة مبدئياً في الكود:**
       - تعدد طبقات [`BackdropFilter`](lib/theme.dart#L417) (`sigmaX/sigmaY 20–28`) المتراكبة في نفس الإطار الواحد داخل [`Glass`](lib/theme.dart#L345-L458) و[`LilacGlass`](lib/theme.dart#L459-L531) و[`Sheet`](lib/theme.dart#L532-L623) و[`LiquidGlassPill`](lib/theme.dart#L732) وDock الشاشة الرئيسية ([`HomeShell`](lib/screens/home.dart#L18-L243)) والقارئ ([`quran_reader.dart#L1328`](lib/screens/quran_reader.dart#L1328)): استخدام `BackdropFilter` متعدد الطبقات عبر الشاشة يستهلك GPU Overdraw هائلاً على الأجهزة المتوسطة في أندرويد ويخنق SystemUI؛ الحل المطلوب تقليل طبقات Blur الحية المتزامنة مع عزلها بـ `RepaintBoundary` وتمرير خلفيات زجاجية مرسومة/مخبأة بذكاء تحافظ على نفس المظهر البلوري والملمس العام تماماً بدون إجهاد الـ Compositor.
       - مؤقت [`TodayScreen`](lib/screens/today.dart#L758) (`Timer.periodic(Duration(seconds: 1), (_) => setState(() {}))`): يعيد بناء شاشة اليوم بالكامل كل ثانية واحدة! يجب عزله في ويدجت عداد تنازلي صغير (`RepaintBoundary` + `ValueListenableBuilder` أو `StreamBuilder` للعداد فقط) مع تقليل إعادة رسم [`LivingBackground`](lib/widgets/living_bg.dart#L16-L100) (`SingleTickerProviderStateMixin`) واستخدام `RepaintBoundary` ووقف أي Ticker مخفي أو خامل (`TickerMode` / `Offstage` / `didChangeAppLifecycleState`) وحفظ الصور المفكوكة بمقاس الشاشة (`ResizeImage` / `cacheWidth` للصور الخلفية الثقيلة في `assets/bg/`).
       - فحص أي مؤقتات متبقية (`motion.dart` `LiquidShimmer`/`AudioWaveBars`, `splash.dart`, `audio.dart` `_sleepT`, `notify` channels) والتأكد من إيقاف كل Tickers عندما يكون التطبيق في الخلفية أو التبويب غير مرئي.
    3. **معيار القبول:** الحفاظ 100% على `#000000` OLED والزجاج السائل والخطوط دون حذف أي ميزة + إعادة القياس عبر `--profile` و`gfxinfo` + تأكيد سلاسة سحب شريط الإشعارات وشاشة قص السكرين شوت أثناء وجود التطبيق مفتوحاً على هاتف متوسط.

- [ ] **P0 — إصلاح عدم تشغيل أصوات الأذان المختارة والمحفوظة على الجهاز بعد استعادة النسخة الاحتياطية (JSON Backup & Restore):**
  - **وصف المشكلة والسبب المرصود في الكود:** في [`LocalBackup._collectPayload`](lib/services/local_backup.dart#L88-L113) يتم حفظ تفضيلات `sakina.settings.v1` (التي تحتوي على معرّفات ومسارات أصوات الأذان المختارة في [`Settings`](lib/data/settings.dart#L114-L171)) فتظهر الأسماء المختارة والمحفوظة في الشاشة بعد الاستعادة، **لكن [`_collectPayload`](lib/services/local_backup.dart#L90-L112) لا يضمّن ملفات الصوت المحفوظة داخل [`_dir('audio')`](lib/services/audio.dart#L1250-L1258)** ولا يعيد كتابتها في [`_applyPrefs`](lib/services/local_backup.dart#L234-L255)، كما قد تبقى مسارات/URIs تشير إلى Sandbox قديم (`app.sakina.app` مثلاً) فتفشل محاولة التشغيل صامتاً.
  - **نقاط التنفيذ المطلوبة:**
    1. عند التصدير في `LocalBackup`: تضمين الأصوات المخصّصة والمحمّلة على الجهاز (`customAdhans` + الملفات الموجودة في `_dir('audio')` التي يستخدمها `adhanVoice` و`fajrVoice` وأصوات الصلوات الفردية `Voice` في حدود حجم آمن مع `base64` أو بيان إعادة تنزيل تلقائي لأصوات الكتالوج الأونلاين).
    2. عند الاستعادة في `LocalBackup._applyPrefs` / [`AdhanVoicesScreen`](lib/screens/adhan_voices.dart#L873): فك وكتابة ملفات الصوت المستعادة داخل مجلد `audio/` للتطبيق الحالي وتحديث مساراتها لتشير إلى مسار التطبيق الفعلي الحالي، وإذا كان الصوت من كتالوج أونلاين غير موجود محلياً يتم تنزيله تلقائياً أو تفعيله عبر [`download`](lib/services/audio.dart#L1261) / [`NativeFiles.soundUri`](lib/services/audio.dart#L1304) مع إعادة [`Notify.rescheduleAll()`](lib/services/notify.dart#L293).
    3. اختبار نهاية لنهاية: اختيار صوت أذان محفوظ/مخصص ← تصدير JSON ← حذف/تثبيت نظيف ← استعادة JSON ← تشغيل ومعاينة الصوت فوراً والتأكد من عمله في المعاينة والمنبّه + تحديث اختبارات `adhan_voices_test.dart` / اختبار النسخ الاحتياطي.

- [ ] **P0 — فحص وتجربة `amirmhmdart/Sakina` + دمج خطوطه + استلهام التخصيص + إضافة الـ `Glow` + إعادة التصميم للبريميوم البسيط وتناسق الثيمات:**
  1. **تجربة وفحص [`https://github.com/amirmhmdart/Sakina`](https://github.com/amirmhmdart/Sakina) فعلياً:** استنساخ المستودع وبناؤه وتشغيله على المحاكي/الجهاز، وأخذ لقطات وجرد كل شاشة ومكوّن فيه مقارنةً بتطبيقنا أَوْبَة شاشة بشاشة (`Splash`, `Today`, `Quran`, `Mushaf`, `Adhkar`, `Tasbih`, `Qibla`, `Khatma`, `Profile`, `More`, `Widgets`).
  2. **إضافة خطوط `amirmhmdart/Sakina` مع الخطوط الموجودة دون حذف أي خط:** فحص مجلد الخطوط في `amirmhmdart/Sakina` واستيراد الخطوط الناقصة/المميزة منه إلى [`assets/fonts/`](assets/fonts/) وتسجيلها في [`pubspec.yaml#L77-L123`](pubspec.yaml#L77-L123) و[`SK.quranFonts` / اختيارات خطوط الواجهة](lib/theme.dart#L84-L112) مع الحفاظ الكامل على كل الخطوط الحالية (`ThmanyahSans`, `Hafs`, `AmiriQuran`, `Kitab`, `Qalam`, `UthmanTN`, `Naskh`, `Shamarly`, `Plex`).
  3. **إعادة تصميم جذرية + استلهام واجهة التخصيص:** تغيير أي تصميم، توزيع بطاقات، تنقل، شريط سفلي، أو شكل واجهة يتشابه مع `amirmhmdart/Sakina` وتحويله إلى تجربة أصلية خاصة بـ **أَوْبَة (`AWBAH`)** تجمع بين **الفخامة الاحترافية (`Premium & Professional`)** و**البساطة الشاملة (`Simplicity-First`)** بدون تعقيد أو ازدحام بصري، مع استلهام أفضل أفكار **واجهة التخصيص** منه ضمن شاشة تخصيص أوبة.
  4. **إضافة `Glow` (توهّج ناعم وموزون) في الأماكن المناسبة + تناسق كامل للثيمات:** إضافة هالات توهّج بصرية مدروسة (`Prayer/Next Orb`, `Active Dock Pill`, `Tasbih/Khatma Progress`, `Celestial Sun/Moon`, زر التشغيل النشط، وأزرار التركيز) بطريقة موفّرة للأداء (`P0 GPU Budget`) دون أي لاج، وتوحيد لوحة الألوان والأقطار والتباين والخطوط عبر كل أجزاء التطبيق والويدجتس.

- [ ] **P0 — مطابقة الويدجتس الحية على الجهاز + تعميق الأسود + ويدجت اليوم `4×3` مبسّط بسطر ذكر يتغير كل ١٠ دقائق + تفاعلية وأنيميشن لكل الويدجتس + تعزيز الأبيض بالداكن والأسود بالفاتح في `Liquid Glass` (طلب المستخدم 2026-12-02 — يُنفّذ أولاً عند بدء العمل القادم):**
  1. **التحقق الحي ومطابقة الويدجتس الـ ١٠ الفعلية على الجهاز مقابل التصاميم المولّدة (`docs/widgets.jpg` و`widget_preview_*.png`):**
     - فحص كل ويدجت فعلياً على الشاشة الرئيسية والـ Widget Picker باستخدام `adb shell dumpsys appwidget` + `uiautomator` + لقطات `screencap` مقارنة بـ [`docs/widgets.jpg`](docs/widgets.jpg) و`android/app/src/main/res/drawable-nodpi/widget_preview_*.png` للتأكد من تطابق الألوان والتخطيط والخط حرفياً.
     - التحقق من تحميل وتطبيق خط **ثمانية (`ThmanyahSans`: `loadWidgetFonts` / `tp`)** في [`android/app/src/main/kotlin/app/sakina/app/SakinaWidget.kt`](android/app/src/main/kotlin/app/sakina/app/SakinaWidget.kt#L136-L216) على الجهاز الفعلي لكل الويدجتس بدون سقوط لخط النظام الافتراضي، ومعالجة أي ملف `widget_preview_*.xml` يستخدم `fitCenter` (مثل [`widget_preview_today.xml`](android/app/src/main/res/layout/widget_preview_today.xml#L1-L4)) ليطابق `fitXY` ونسبة خلايا اللانشر 100%.
  2. **تزويد حدية الأسود (`OLED #000000` Sharpness) في جميع الويدجتس الـ ١٠:**
     - في `drawLivingCard` ([`SakinaWidget.kt#L506-L583`](android/app/src/main/kotlin/app/sakina/app/SakinaWidget.kt#L506-L583)) وخلفية الكروت الداخلية في الـ ١٠ ويدجتس: تقوية درجة الأسود `#000000` / `#040508` بدلاً من هيمنة الرمادي الفاتح (`#363946` عند `0.76f`) مع الحفاظ على سطوع `Sage-Teal` وحواف الـ `LiquidRimPainter` الزجاجية بحيث تبدو الويدجتس حادة التباين وواضحة على الشاشة الرئيسية.
  3. **إعادة ضبط ويدجت اليوم إلى `4 عرضي × 3 طولي` (`4×3`) بتصميم مبسّط واحترافي أكثر + سطر ذكر أفقي متجدد كل ١٠ دقائق:**
     - تعديل [`android/app/src/main/res/xml/widget_today_info.xml`](android/app/src/main/res/xml/widget_today_info.xml#L1-L2) ليصبح `android:targetCellWidth="4"` و`android:targetCellHeight="3"` (ومطابقة `minHeight` لارتفاع ٣ صفوف ~`190–210dp` و`TodayWidget.render` في [`SakinaWidget.kt#L913-L1392`](android/app/src/main/kotlin/app/sakina/app/SakinaWidget.kt#L913-L1392) لنسبة `4×3` بنسبة `100% Fit` بدون أي قص أو فراغات).
     - تبسيط الشبكة الداخلية لـ `TodayWidget` (`4×3`) لتوزيع هرمي أنظف وأهدأ (الرأس: المدينة + التاريخ الهجري والميلادي؛ الوسط: الصلاة القادمة بالعد التنازلي والتالية + شبكة الصلوات المتلاصقة النظيفة مع تقليل الازدحام البصري).
     - **سطر الذكر الأفقي المخصص كل ١٠ دقائق:** تخصيص سطر أفقي مستقل (`1-row strip`) أسفل/داخل تصميم `4×3` يعرض الذكر بخط ثمانية بسطر واضح غير مقصوص، ويتغير تلقائياً كل **١٠ دقائق (`600_000ms`)** عبر مجدول نظامي آمن للبطارية (`AlarmManager` لتحديث `TodayWidget` و`DhikrWidget` + إزاحة حتمية `(now / 600_000L)` مع الإبقاء على الضغط اليدوي للتغيير الفوري عبر `ACTION_DHIKR_NEXT` في [`SakinaWidget.kt#L52`](android/app/src/main/kotlin/app/sakina/app/SakinaWidget.kt#L52)).
  4. **جعل جميع الويدجتس الـ ١٠ تفاعلية بالكامل ومليئة بالـ Visuals والأنيميشن الحية:**
     - ترقية الويدجتس غير التفاعلية حالياً (مثل `FivePrayersWidget`, `SunPathWidget`, `HijriWidget`, `TransparentLineWidget`, `WirdWidget`, `SakinaWidget`، بالإضافة لـ `TodayWidget`, `DhikrWidget`, `TasbihWidget`, `PrayedWidget`) بأزرار ولمسات تفاعلية مباشرة من الشاشة الرئيسية (تبديل الذكر، التسبيح المباشر، تعليم الصلاة الحالية/المقبلة، تبديل العرض/الصفحة أو فتح المسار المرتبط مباشرة).
     - تعميق الفيجوالز وحركة `ViewFlipper` ثنائية الإطارات (`phase 0f ↔ 1f`) + `Chronometer` الحيّ في كل الويدجتس بحيث يكون لكل ويدجت نبض سماء أوبة ولمعة زجاج سائل متحركة بلا تأثير زائد على البطارية، مع إعادة توليد `widget_preview_*.png` و`docs/widgets.jpg` ومطابقتهما.
  5. **تعديل تباين الـ `Liquid Glass` في الثيمين + مطابقة البار والأشرطة العائمة تماماً لنموذج `#navSeg` في البث المباشر ([`lib/theme.dart`](lib/theme.dart#L210-L929) و[`lib/screens/home.dart#L100-L239`](lib/screens/home.dart#L100-L239)):**
     - **تطبيق مظهر وحركة وخط `#navSeg` ([`preview_server.py#L504-L644`](file:///Users/morphine/.gemini/antigravity/brain/f8cfd68e-c384-46b5-a6e2-f0ef9d89e1ad/scratch/preview_server.py#L504-L644)) حرفياً داخل [`HomeShell`](lib/screens/home.dart#L100-L239) و[`LiquidGlassSegment`](lib/theme.dart#L746-L929):**
       - **الألوان والتدرجات:** تدرج البار العائم `--dock` + `--sheen` القطرية (`#F2F5F5 0.20 → Slate #485262 0.44 → #0E1018 0.58` في الداكن، و`#FFFFFF 0.72 → #E8F2F2 0.56` في الفاتح)، وحافة الكبسولة البلورية `1.3px` (`--crystal-rim`)؛ وللعدسة المتحركة النشطة (`lg-lens`): إطار أبيض واضح `1.2px` (`rgba(255,255,255,.72)` بالراحة و`.96` بالسحب) + شفة علوية مضيئة + تدرج `--lens-dock-bg` (`أبيض → Sage #92B8B8 → لافندر/سليت خفيف #A494DC` شفافاً بالداكن و`أبيض .82 → #94BABA .38` بالفاتح) مع توهّج ناعم (`#9ACCCC .24 → .42`) — مع احترام ميزانية الأداء `P0` (`RepaintBoundary`).
       - **الحركة والفيزياء (`Spring Animation`):** مطابقة منحنى انزلاق العدسة `Cubic(0.22, 1.28, 0.36, 1)` بزمن `~360ms` مع تتبع حي للّمس والسحب (`drag-hover` + `Scale 1.06` بالـ lens أثناء السحب) وتبديل فوري ناعم لوزن ولون العنصر النشط.
       - **الخط والألوان النصية:** تطبيق خط **`ThmanyahSans`** (`w600` `#F2F5F5` بالداكن / `#1E2430` بالفاتح للنشط، و`w400/w500` رمادي مريح لغير النشط) على كل عناصر البار والشرائط المنقسمة.
     - **في الثيم الداكن (`Dark Mode`, `_dark == true`):** زيادة حضور اللون **الأبيض النقي (`#FFFFFF` / `#F2F5F5`)** في لمعان الزجاج `SK.glassTint`، حدود `SK.glassBorder` / `SK.subtleBorder`، `SK.sheetTop`، `SK.dockBg`، وفي `LiquidRimPainter` ([`lib/theme.dart#L210-L344`](lib/theme.dart#L210-L344)) لرفع إشراقة الزجاج السائل ووضوح الحدود فوق الخلفية السوداء `#000000`.
     - **في الثيم الفاتح (`Light Mode`, `_dark == false`):** زيادة حضور ووضوح اللون **الأسود (`#000000` / `#101218`)** في نصوص وعتامة حدود وإطارات الزجاج السائل (`SK.pearl`, `SK.text2`, `SK.text3`, `SK.glassBorder`, `SK.subtleBorder` في [`lib/theme.dart#L11-L70`](lib/theme.dart#L11-L70) وفروع `!dark` داخل `LiquidRimPainter` و`Glass` و`LilacGlass` و`Sheet` و`LiquidGlassPill` و`LiquidGlassSegment`) لإعطاء عمق وتباين حاد ومقروئية عالية في النهار، ثم إعادة التحقق البصري للوضعين الداكن والفاتح وإعادة توليد لقطات `test/shots/` و`docs/` واختبارات `flutter analyze` و`flutter test`.

- [ ] **P1 — تخصيص شامل وكامل لواجهة المستخدم (`Full UI Customization Hub`) + زر مباشر بالرئيسية والإعدادات:**
  - بناء شاشة **«تخصيص الواجهة والمظهر»** متاحة من **زر مباشر في رأس الواجهة الرئيسية** ([`TodayTab header` في `lib/screens/today.dart#L108-L160`](lib/screens/today.dart#L108-L160)) **ومن داخل الإعدادات** ([`MoreTab`](lib/screens/more.dart#L21-L240) و[`settings_screen.dart`](lib/screens/settings_screen.dart)) مع معاينة حية تتحدث لحظياً، زر استعادة الافتراضي، التزام الصارم بالبساطة وتناسق الثيمات في كل التطبيق، وحفظ التفضيلات داخل [`Settings`](lib/data/settings.dart#L148-L440) لتُنسخ تلقائياً في [`LocalBackup`](lib/services/local_backup.dart#L19-L27) والمزامنة الاختيارية:
    1. **ألوان وهوية التطبيق (`accentPreset` & Theme Mode):** الإبقاء على `OLED Obsidian` و`Sage-Teal (#819595)` افتراضياً مع إتاحة ثيمات إضافية متناسقة (`Emerald Gold`، `Deep Sky`، `Desert Sand`، `Pure Monochrome`) في [`lib/theme.dart`](lib/theme.dart#L11-L150).
    2. **تخصيص الخلفية السماوية (`skyStyle`) والزجاج السائل (`glassLevel`):** اختيار خلفية السماء الحية [`LivingBackground`](lib/widgets/living_bg.dart#L16-L100) أو أسود `OLED` صافي أو تدرج هادئ، والتحكم بدرجة ضبابية وشفافية وحدّة الـ `Liquid Glass` (`زجاج كامل / متوازن / تباين عالٍ موفر للطاقة`) بما يتوافق مع تحسينات الأداء `P0`.
    3. **تخصيص الخطوط والمقاسات والأرقام (`uiScale`, `digitsStyle`, `quranFont`, `dhikrSize`):** ضبط حجم خط الواجهة العام، التبديل بين الأرقام العربية (`١٢٣`) والإنجليزية (`123`) في كل التطبيق، واختيار خطوط الواجهة والأذكار والقرآن.
    4. **تخصيص تخطيط شاشات التطبيق والتنقل (`HomeShell` + `TodayTab`):**
       - إعادة ترتيب وإظهار/إخفاء بطاقات شاشة **اليوم** ([`TodayTab`](lib/screens/today.dart#L26-L679)) (الصلاة القادمة، المواقيت الخمسة، أوقات الليل والضحى، الختمة، ذكر الوقت، الوصول السريع).
       - تخصيص شريط التنقل السفلي العائم [`HomeShell`](lib/screens/home.dart#L18-L243) (نمط الكبسولة، إظهار النصوص أو الأيقونات فقط، وشاشة البداية الافتراضية عند فتح التطبيق).
       - خيارات تقليل الحركة والاهتزازات (`reduceMotion` / `hapticsEnabled`) من مكان واحد.
    5. **التحقق:** تحديث [`SK.sync`](lib/theme.dart#L16) / المراقبين في [`lib/main.dart`](lib/main.dart) دون إعادة بناء ثقيلة، وإضافة اختبارات لحفظ واستعادة إعدادات التخصيص مع اجتياز `flutter analyze` و`flutter test`.

- [ ] **P1 — تغيّر شكل الشمس والقمر حسب وقت اليوم وأطوار الشهر القمري + مواعيد الكسوف والخسوف والتنبيه قبلها بيوم ([`lib/widgets/living_bg.dart`](lib/widgets/living_bg.dart#L105-L672) + [`lib/services/planner.dart`](lib/services/planner.dart#L8-L95)):**
  - **المشكلة المرصودة في الكود:** السطر [`living_bg.dart#L113-L117`](lib/widgets/living_bg.dart#L113-L117) يجبر السماء على `isNight: dark` و`stars: dark ? timed.stars : 0`، فيظهر القمر طوال اليوم بالثيم الداكن والشمس طوال الليل بالثيم الفاتح!
  - **نقاط التنفيذ الكاملة المطلوبة:**
    1. **مراحل الشمس والقمر على مدار اليوم (بغض النظر عن Dark/Light Theme):** ربط الجرم السماوي وموضعه وحجمه ولونه وهالته وسماء أوبة بمواقيت الصلاة الحقيقية لليوم ([`PrayerEngine.forDate`](lib/data/prayer.dart#L17)):
       - **الفجر:** شفق السحر وبقايا قمر الليل خافتاً قبل انبلاج الصبح.
       - **الشروق والضحى (الصبح):** قرص شمس دافئ قريب من الأفق يرتفع تدريجياً بضوء صباحي نقي.
       - **الظهيرة:** شمس عالية ساطعة في أعلى المسار السماوي بهالة متوهجة كاملة.
       - **العصر:** شمس تميل تدريجياً نحو النضج/الدفء الخفيف مع انحدار المسار.
       - **المغرب والغروب:** قرص غارب عند الأفق بلون شفق هادئ وبداية ظهور القمر.
       - **العشاء وليل أوبة:** قوس القمر المتحرك وسط النجوم حتى الفجر، مع الحفاظ الكامل على وضوح النصوص والكروت في الوضعين الداكن والفاتح.
    2. **تغيّر شكل القمر هندسياً حسب اليوم والشهر الهجري (`Moon Phase`):** استبدال القمر الهلالي الثابت في `_drawCrescent` ([`living_bg.dart#L655-L671`](lib/widgets/living_bg.dart#L655-L671)) برسام أطوار قمرية ديناميكي مرتبط بـ [`HijriCalendar` / `hijriLabel`](lib/data/prayer.dart#L276-L279) والطور الفلكي (محاق ← هلال متزايد ← تربيع أول ← أحدب متزايد ← بدر مكتمل أيام البيض ١٣–١٥ ← أحدب متناقص ← تربيع ثانٍ ← هلال متناقص)، وعكس نفس الشكل والمراحل داخل ويدجتس مسار الشمس والقمر والتقويم الهجري في [`SakinaWidget.kt`](android/app/src/main/kotlin/app/sakina/app/SakinaWidget.kt#L816-L910).
    3. **ربط الكسوف والخسوف في أوقاتهما المحددة + التنبيه قبلها بيوم:**
       - إضافة جدول/محرك فلكي محلي (`offline` بدون سيرفر مدفوع) لمواعيد **الكسوف الشمسي** و**الخسوف القمري** الدقيقة (تاريخ + وقت البدء/الذروة/الانتهاء محوّلاً للتوقيت المحلي للمدينة، ونوعه: كلي/جزئي/حلقي).
       - **المظهر البصري وقت الظاهرة:** تحوّل الجرم السماوي في [`LivingBackground`](lib/widgets/living_bg.dart#L558-L581) تلقائياً وقت حدوث الظاهرة إلى شكل **كسوف الشمس** (قرص معتم بإكليل مضيء) أو **خسوف القمر** (توهج نحاسي/خافت هادئ) مع شارة تذكير بـ **صلاة الكسوف أو الخسوف**.
       - **تنبيه قبلها بيوم كامل:** إضافة نوع تذكير جديد (مثل `PingKind.eclipse` في [`lib/services/planner.dart#L8-L78`](lib/services/planner.dart#L8-L78) و[`Notify.rescheduleAll`](lib/services/notify.dart#L293) + مفتاح تحكم في [`Settings`](lib/data/settings.dart) وشاشة التنبيهات) يرسل إشعاراً **قبل موعد الكسوف أو الخسوف بـ ٢٤ ساعة** (مع إمكانية تذكير إضافي عند وقت حدوثه)، وتغطيته باختبارات في `test/prayer_times_test.dart` أو اختبار فلكي مخصص.

- [ ] **P1 — ربط حقيقي واختياري لحساب Google لمزامنة وحفظ الداتا (`Optional Google Sign-In & Drive Backup`):**
  - إضافة مزامنة سحابية حقيقية عبر **حساب Google** (تسجيل دخول Google حقيقي + حفظ واستعادة البيانات المشفرة/الخاصة عبر Google Drive `appDataFolder` أو Firebase/Drive API) **كخيار طوعي بالكامل (اختياري 100% وليس إجبارياً)**:
    1. يبقى التطبيق يعمل بالكامل أوفلاين وبدون حساب عبر [`LocalBackup`](lib/services/local_backup.dart#L15-L256)، ويُضاف زر اختياري «ربط حساب Google للمزامنة» في [شاشة الملف الشخصي](lib/screens/profile.dart#L173) وخطوة ترحيب قابلة للتخطي في [`onboarding.dart`](lib/screens/onboarding.dart#L598).
    2. مزامنة نفس بيانات التفضيلات والتلاوة والختمة وأصوات الأذان المحفوظة وربط OAuth SHA-1 الرسمي لحزمة [`app.awbah.app`](android/app/build.gradle.kts#L42-L59) (مع اختبار فعلي لتسجيل الدخول والرفع والاستعادة وفصل الحساب).

- [ ] **P1 — إضافة القارئين «أحمد ديبان» و«حسام الأجاوي» في مكتبة القرّاء ([`lib/services/audio.dart#L481`](lib/services/audio.dart#L481)):**
  - إضافة القارئ **أحمد ديبان** والقارئ **حسام الأجاوي** إلى مصفوفة `reciters` بنفس بنية `Reciter(...)`، والتحقق عملياً عبر الشبكة من صحة روابط MP3 (`HTTP 200/206`) وحصر السور المتاحة لكل منهما إذا لم يكن المصحف كاملاً، وتحديث العداد التوثيقي (`53 ← 55` قارئاً) واختبارات القراء.

- [ ] **P1 — إضافة ويدجتس جديدة + دعم تعدد الثيمات لكل ويدجت (`Multi-Widget Expansion & Per-Widget Themes`):**
  1. **إضافة ويدجتس جديدة فوق الـ ١٠ ويدجتس الحالية (مع الالتزام بـ `100% Fit` وخط ثمانية والتفاعلية والأنيميشن):**
     - مقترح التوسعة المستمدة مباشرة من شاشات أوبة:
       - **`AyahWidget` (`4×2`)**: آية يومية متجددة بخط المصحف + السورة ورقم الآية + زر تفاعلي لتبديل الآية أو فتح المصحف عليها.
       - **`KhatmaWidget` (`2×2` / `4×2`)**: نسبة إنجاز الختمة، آخر موضع توقف، وزر متابعة القراءة مباشرة.
       - **`NightTimesWidget` (`4×2`)**: الإمساك، الشروق، الضحى، منتصف الليل، والثلث الأخير من الليل بتصميم سماء ليلية متحركة.
       - **`QiblaAdhanWidget` (`2×2`)**: اتجاه القبلة للمدينة المختارة + اسم المؤذن المعيّن للصلاة القادمة.
     - تسجيل المزودين في [`AndroidManifest.xml`](android/app/src/main/AndroidManifest.xml#L80-L145) و[`strings.xml`](android/app/src/main/res/values/strings.xml#L4-L25) وإنشاء `res/xml/widget_*_info.xml` و`res/layout/widget_preview_*.xml` (`fitXY`) ومعاينات `drawable-nodpi/widget_preview_*.png`.
  2. **نظام تعدد الثيمات لكل ويدجت على حدة (`Per-Widget Theme Engine` في [`SakinaWidget.kt`](android/app/src/main/kotlin/app/sakina/app/SakinaWidget.kt#L48-L585)):**
     - بناء مصفوفة `WidgetTheme` متعددة داخل `drawLivingCard` ورسام كل ويدجت (على الأقل ٤ ثيمات مستوحاة من أوبة):
       1. **OLED Obsidian (`#000000` الأسود الحاد — الافتراضي)** بحواف `Liquid Glass` البيضاء و`Sage-Teal`.
       2. **Crystal Light (`#F3F5F5` الزجاجي النهاري)** بنصوص وحدود داكنة `#000000/#181A20`.
       3. **Transparent Glass (شفاف كلياً على خلفية الهاتف)** بإطار بلوري ولمعة قطرية حادة.
       4. **Deep Sky / Misty Sage (تدرج سماء أوبة الليلية)** بالنجوم والهلال المتوهج.
     - حفظ الثيم لكل معرّف ويدجت مستقل `theme_$appWidgetId` داخل `SharedPreferences(PREFS)` (`sakina_widget`) كي يتمكن المستخدم من وضع أكثر من ويدجت على الشاشة الرئيسية بثيمات مختلفة أو تبديل الثيم بضغطة تفاعلية / إعادة تهيئة.
  3. **واجهة اختيار الثيم من النظام ومن داخل التطبيق:**
     - إضافة `AppWidgetConfigureActivity` (مع `android:configure` و`android:widgetFeatures="reconfigurable"` في ملفات `widget_*_info.xml`) لتخصيص الثيم فور إضافة الويدجت أو عند تعديلها لاحقاً من اللانشر.
     - إضافة شاشة/بطاقة **«الـ Widgets والثيمات»** داخل التطبيق ([`lib/screens/more.dart`](lib/screens/more.dart) أو [`lib/screens/settings_screen.dart`](lib/screens/settings_screen.dart)) تزامن الإعدادات مع [`Notify.refreshWidgets`](lib/services/notify.dart#L420-L536) وتحديث جميع الإطارات في [`SakinaWidgets`](android/app/src/main/kotlin/app/sakina/app/SakinaWidget.kt#L50).
     - تحديث [`docs/widgets.jpg`](docs/widgets.jpg) ومعاينات المنتقي والتحقق البصري الحي عبر `adb` + `screencap` لكل ويدجت بكل ثيم.

- [ ] **P1 — الأذكار: إحساس وهزّة خفيفة عند الانتقال + هابتيك متدرّج تنازلي + تذكير أذكار الشاشة المستلهم من `amirmhmdart/Sakina` ([`lib/screens/hisn.dart#L148-L286`](lib/screens/hisn.dart#L148-L286)):**
  1. **هزّة خفيفة مع اهتزاز عند الانتقال بين الأذكار:** في `AdhkarReader` / `_AdhkarReaderState.tap()` ([`hisn.dart#L160-L185`](lib/screens/hisn.dart#L160-L185)) وعند الانتقال للذكر التالي (`i++`), إضافة حركة هزّة لطيفة للبطاقة (`AnimationController` أفقي/توافقي خفيف) مع اهتزاز قصير لتنبيه المستخدم بانقضاء الذكر والانتقال للتالي.
  2. **هابتيك متدرّج تنازلي (قوي في البداية ويقل تدريجياً نحو النهاية):**
     - **داخل الذكر ذي العداد (`d.count > 1`):** بدلاً من `HapticFeedback.selectionClick()` الثابت (`L183`), جعل شدة الـ Haptic **قوية جداً في أول العداد** وتقل تدريجياً مع كل ضغطة حتى يوشك العداد على الانتهاء (`heavyImpact` / نبضتين في الثلث الأول ← `mediumImpact` في الأوسط ← `lightImpact` ثم `selectionClick` مع اقتراب النهاية).
     - **على مستوى فصل الأذكار متعدد العناصر (مثل أذكار الصباح والمساء):** حساب نسبة التقدّم الكلية في الفصل (`remaining / total`) بحيث يكون إحساس الـ Haptic **أقوى في بداية السلسلة** ويهدأ ويتدرج بالنزول كلما نقصت الأذكار المتبقية واقترب الفصل من الاكتمال.
  3. **تذكير أذكار الشاشة العائم (`On-Screen Floating Dhikr Reminder` المستلهم من `amirmhmdart/Sakina`):**
     - دراسة آلية تذكير الأذكار على الشاشة في [`https://github.com/amirmhmdart/Sakina`](https://github.com/amirmhmdart/Sakina) عند تجربته، وبناء تذكير اختياري وأنيق وموفّر للبطارية يظهر كبسولة زجاجية بسيطة (`Liquid Glass` + خط ثمانية) على الشاشة كل فترة يحددها المستخدم (مثلاً كل ١٥/٣٠/٦٠ دقيقة مع احترام ساعات الهدوء والموضع والمدة وإمكانية الإغلاق الفوري بضغطة أو سحبة).
     - ربط إذن التذكير فوق التطبيقات (`SYSTEM_ALERT_WINDOW` الاختياري في [`AndroidManifest.xml`](android/app/src/main/AndroidManifest.xml) عند تفعيله فقط) وإعداداته في [`Settings`](lib/data/settings.dart) و[`AlertsSettings`](lib/screens/settings_screen.dart#L72) وخدمة Android أصلية خفيفة بدون التسبب بأي لاج للنظام.

- [ ] **P1 — المصحف: وضع شاشة كاملة + إخفاء شريط المشغّل السفلي خلف أيقونة صغيرة + احتواء الصفحة كاملة بدون سحب في أصغر خط ([`lib/screens/quran_reader.dart`](lib/screens/quran_reader.dart#L2804-L3205)):**
  1. **شاشة كاملة لقراءة المصحف:** إزالة الحشوة السفلية المخصّصة للمشغّل ([`quran_reader.dart#L2996-L3003`](lib/screens/quran_reader.dart#L2996-L3003) `bottom: 210`) وإزالة شريط المشغّل السفلي الدائم [`ReaderPlayerBar`](lib/screens/quran_reader.dart#L3187) افتراضياً لتتفرغ كامل مساحة الشاشة لعرض المصحف.
  2. **أيقونة صغيرة لتشغيل/إظهار المشغّل وتأكيد تأثير أزرار التشغيل:** وضع أيقونة صغيرة أنيقة (في الشريط العلوي أو زاوية القراءة) يظل المشغّل مخفياً بدونها؛ وعند الضغط عليها ينفتح المشغّل الكامل (اختيار القارئ، التشغيل/الإيقاف، شريط التقديم، مؤقت النوم)، مع التأكد من وجود استجابة بصرية ولمسية واضحة وموثوقة على أزرار التشغيل/الإيقاف عند التفعيل (`Recitation.I.playing` / تحميل التلاوة).
  3. **احتواء الصفحة كاملة بدون سحب عند أصغر حجم خط (`mushaf.size2 == min`):** ضبط حساب التخطيط والأسطر وتباعد الحواف والبرواز [`RoyalMushafPageFrame`](lib/screens/quran_reader.dart#L913) في `_page()` ([`quran_reader.dart#L2917-L3017`](lib/screens/quran_reader.dart#L2917-L3017)) عند استخدام **أصغر حجم خط** بحيث تتسع أي صفحة من صفحات المصحف الـ٦٠٤ داخل ارتفاع الشاشة الواحدة دون الحاجة للسحب لأعلى أو لأسفل (مع بقاء التمرير متاحاً طبيعياً عند تكبير الخط).

- [ ] **P1 — مطابقة هوية وإصدار ساعة Wear OS (`app.awbah.app`) مع الأبلكيشن الأساسي (`vX.Y.Z.W`):**
  - **السبب الدقيق في الكود:** حالياً [`android/wear/build.gradle.kts#L13-L20`](android/wear/build.gradle.kts#L13-L20) يثبت `applicationId = "app.sakina.app"` و`versionName = "1.2.1"`؛ وبما أن **Wearable Data Layer** في أندرويد يشترط تطابق نفس الـ `applicationId` وشهادة التوقيع بين الهاتف والساعة ([`android/wear/build.gradle.kts#L14`](android/wear/build.gradle.kts#L14))، فالساعة الحالية مقترنة بـ `legacy` فقط ولا تزامن تلقائياً مع تطبيق الموبايل الأساسي [`app.awbah.app`](android/app/build.gradle.kts#L42-L47).
  - **نقاط التنفيذ المطلوبة:**
    1. **إضافة نكهتي البناء في [`android/wear/build.gradle.kts`](android/wear/build.gradle.kts#L13-L49):** تعريف `flavorDimensions += "releaseTrack"` بنكهتي `legacy` (`app.sakina.app`, `1.2.1.1`) و`awbah` (`applicationId = "app.awbah.app"` مع تمرير `versionName` و`versionCode` ديناميكياً ليطابق **نفس إصدار الأبلكيشن الأساسي** في كل تحديث قادم، ومع إبقاء نفس توقيع تطبيق الموبايل الأساسي).
    2. **فحص ومزامنة مسارات الساعة والهاتف ([`WearSync.kt`](android/app/src/main/kotlin/app/sakina/app/WearSync.kt#L12) ↔ [`PhoneLink.kt`](android/wear/src/main/kotlin/app/sakina/app/PhoneLink.kt#L25)):** التأكد من عمل مزامنة المواقيت، المدينة، وعلامات «صلّيت» بين الموبايل `app.awbah.app` وساعة `app.awbah.app` (بما فيها ترحيل أي manifest actions/authorities تعتمد على `${applicationId}` مثل `AndroidManifest.xml` للساعة إذا لزم).
    3. **تحديث مسار CI والنشر في [`.github/workflows/build.yml#L86-L109`](.github/workflows/build.yml#L86-L109) و[`L175-L192`](.github/workflows/build.yml#L175-L192):** بناء `:wear:assembleAwbahRelease` بالنسخة المطابقة `$VERSION` وتصديره كـ `AWBAH-${TAG}-awbah-watch-wearos.apk` مع التحقق من بصمة الشهادة (`apksigner`) وإرفاقه تلقائياً مع أصول كل إصدار رسمي `awbah` على GitHub Releases (وإضافة دعم تحديث أو عرض رابط ساعة Wear OS في [`updates.dart`](lib/services/updates.dart#L315-L322) للمسار الأساسي إذا لزم).

- [ ] **P1 — تسجيل الصلاة («صلّيت؟»): منع التسجيل قبل دخول وقت الصلاة في كل الواجهات:**
  - تأكيد الحظر الكامل قبل دخول وقت كل صلاة (`DateTime.now().isAfter(prayerTime)`):
    1. الإبقاء على التحقق الصارم في [`TodayScreen`](lib/screens/today.dart#L591) (`can = today && passed`).
    2. إضافة نفس شرط وقت الصلاة في بطاقة الملف الشخصي [`ProfileScreen`](lib/screens/profile.dart#L622-L668) (تعطيل النقر قبل دخول الوقت وتوضيح «لسه وقتها مجاش» بدلاً من التبديل الحر حالياً في `L630`).
    3. إضافة فحص `pEntry.millis <= System.currentTimeMillis()` داخل [`PrayedWidget`](android/app/src/main/kotlin/app/sakina/app/SakinaWidget.kt#L1720-L1788) (سطر `L1739`) وفي تطبيق الساعة [`Wear OS MainActivity.kt`](android/wear/src/main/kotlin/app/sakina/app/MainActivity.kt#L195-L260) حتى لا تُسجَّل أي صلاة من اللانشر أو الساعة قبل أذانها.

- [ ] **P1 — مشاركة الآيات كصورة أو نص: تخصيص شامل ومتقدم لكل تفاصيل البطاقة ([`lib/widgets/quran_share.dart`](lib/widgets/quran_share.dart#L16-L239)):**
  - توسيع `_QuranShareSheet` بإعدادات تخصيص متكاملة مع معاينة حية وتصدير `3x PNG` عالي الدقة:
    - اختيار الخط القرآني (`6` خطوط المصحف / خط ثمانية)، حجم النص وتباعد الأسطر، ومحاذاة النص.
    - اختيار أنماط خلفية متعددة (ألوان التطبيق الداكن/الفاتح/OLED، سماء أوبة الحية، تدرجات Sage-Teal، وإظهار/إخفاء الزخارف الهندسية والإطار المزدوج).
    - نسب أبعاد مختلفة للمشاركة (`1:1`، `4:5`، `9:16` ستوري، أو احتواء تلقائي للآيات).
    - خيارات إظهار/إخفاء: اسم السورة ورقم الآية، رقم الصفحة/الجزء، علامة التطبيق «أوبة · AWBAH»، وترجمة/تفسير مختصر مع إمكانية المشاركة كنص منسق أيضاً.

- [ ] **P1 — جولة تعريفية بالمميزات في البداية (`Feature Showcase / Tutorial Pages`) + عرض مبسط لما الجديد أثناء التحديث بلغة أوبة:**
  1. **صفحات التوتوريال والجولة التعريفية ([`lib/screens/splash.dart#L92-L120`](lib/screens/splash.dart#L92-L120) + [`lib/screens/onboarding.dart#L21-L595`](lib/screens/onboarding.dart#L21-L595)):**
     - بناء شاشة صفحات تفاعلية بسيطة (`PageView` بأسلوب أوبة `OLED / Liquid Glass` وبأقل تعقيد بصري) تعرف بالمميزات مع إبراز **«ليه تختار أَوْبَة عن غيرها»** بوضوح في كل شريحة (بلا إعلانات أو تتبّع أو تسجيل إجباري، سماء وفلك حقيقي، مصحف ثابت الصفحات الـ٦٠٤ وزوم بإصبعين، ويدجتس متعددة الثيمات، وسلاسة تامة) مع مؤشر صفحات وزر تخطي/التالي:
       - **سلوك خاص بالإصدار القادم الجديد مباشرةً فقط (`Full Showcase for All Users on 1.2.3.0`):** عند أول فتح لهذا الإصدار تحديداً، تظهر **الجولة الكاملة لكل مميزات التطبيق** سواء كان المستخدم **جديداً لأول مرة أو قديماً محدّثاً** من أي نسخة سابقة (يُحفظ في `SharedPreferences`: `showcase.fullSeenVersion == '1.2.3.0'` حتى لا تتكرر بعد قراءتها).
       - **سلوك التحديثات اللاحقة بعد ذلك (`> 1.2.3.0`):**
         - **مستخدم جديد (`!Settings.I.onboarded`):** يشاهد صفحات **المميزات الكاملة** للتطبيق.
         - **مستخدم قديم محدّث (`lastSeenAppVersion != appVersion`):** يشاهد صفحات/بطاقات **ما الجديد في التحديث الحالي فقط** (بلغة تطبيق أوبة) قبل الدخول مباشرة لـ [`HomeShell`](lib/screens/home.dart#L18).
  2. **عرض «ما الجديد» كنص مبسط أثناء تنزيل وتثبيت التحديث بلغة أوبة ([`lib/services/updates.dart#L296-L628`](lib/services/updates.dart#L296-L628) + [`lib/services/notify.dart#L718-L736`](lib/services/notify.dart#L718-L736)):**
     - **تحويل النص لصيغة مستخدم مبسطة:** استخراج «ما الجديد» للمستخدم كنص عادي مقروء وبسيط يركّز على ما تغيّر للمستخدم (مع إبقاء التفاصيل الهندسية خارج بطاقة التحديث الظاهرة)، وعرضه **بوضوح داخل بطاقة التحديث طوال فترة التحميل وفتح المثبت** (`downloading == true` / `downloadedApk != null` في [`showUpdateSheet#L545-L620`](lib/services/updates.dart#L545-L620)) حتى يقرأه المستخدم بسهولة وهو يثبّت التحديث.
     - **تبديل اللغة تلقائياً حسب لغة أوبة (`عربي / English`):** قراءة قسم اللغة المطابق من `body` (وسمي `<!-- LANG:AR -->` و`<!-- LANG:EN -->`) حسب `L10n.isAr` مع Fallback آمن للإصدارات القديمة، وتعريب سطر اكتمال التنزيل ([`updates.dart#L473`](lib/services/updates.dart#L473)) وإشعار النظام `Notify.notifyUpdate` ([`notify.dart#L718-L736`](lib/services/notify.dart#L718-L736)).
     - **التحقق والاختبارات:** تغطية حالات (جديد vs قديم في `1.2.3.0` ثم التحديثات التالية، واستخراج نص العربي/الإنجليزي والـ fallback) باختبارات وحدة في `test/` مع `flutter analyze` و`flutter test`.

- [ ] **P1 — إغلاق المعالجات المتقدمة لحزمة الإصدار والتوافق العملي عبر الأجهزة واللانشرات (`Release Hardening & Device Harness`):**
  - **تجهيز بوابة Play Protect تقنياً من الجذر:** دراسة أثر `androiddebugkey` و`isMinifyEnabled = false` و`REQUEST_INSTALL_PACKAGES`، وتقييم/تجهيز مفتاح Release رسمي للمسار الجديد `app.awbah.app` (دون كسر مسار `legacy`) أو إعداد ملف وخطوات **Play Protect Appeal** بالـ SHA-256 فور التوليد، ثم الفحص الفعلي عبر جهاز/Google Play.
  - **الاختبار العملي التفاعلي لحفظ JSON (`SAF DocumentsUI`) ومعاينات لانشرات أندرويد المتعددة:** تنفيذ تجربة Save As وRestore كاملة فعلياً على Android `Files/DocumentsUI` عبر `adb` + `ARTEMIS`، واختبار عرض الويدجتس عبر عدة لانشرات (Pixel / AOSP / لانشرات طرف ثالث) للتحقق من عدم وجود أي قص أو فراغ قبل الإغلاق.
  - **لوحة SWARM المحلية (`http://127.0.0.1:4788`):** ربط/تحديث حالة المراحل الموثقة الفعلية أثناء تشغيل `/swarm` دون أي نسب إنجاز وهمية.

- [ ] **P2 — تحويل تطبيق أَوْبَة بالكامل إلى Web App (`PWA / Flutter Web`) شاملاً كل الميزات المضافة والقادمة:**
  - تفعيل وبناء هدف `web/` بعد الانتهاء من المهام السابقة (`P0` و`P1`) مع الحفاظ على التصميم الأسود OLED، Liquid Glass، خط ثمانية، والخطوط القرآنية:
    1. عزل واعتماد بدائل Web لكل خدمات `dart:io` والقنوات الأصلية: تخزين النسخ الاحتياطي عبر تنزيل/رفع المتصفح و`SharedPreferences`/IndexedDB في [`local_backup.dart`](lib/services/local_backup.dart)، تصدير ومشاركة صور الآيات بالمتصفح في [`quran_share.dart`](lib/widgets/quran_share.dart)، تشغيل تلاوات القرآن والأذان عبر Web Audio في [`audio.dart`](lib/services/audio.dart)، وتنبيهات المتصفح / مواقيت الويب بدل `AlarmManager`، مع صفحة ويدجتس تفاعلية داخل الويب واستبعاد وحدات Android/Wear في [`updates.dart`](lib/services/updates.dart).
    2. بناء `flutter build web --release`، تجربة PWA الكاملة على متصفحات الموبايل والديسكتوب، وتوثيق خطوات الاستضافة والملفات المعدّلة + خطوات بناء APK/IPA/Release النهائي بعد انتهاء الحزمة كاملة.

- [ ] **P0 (بوابة ختام إلزامية بعد كل تحديث/مشروع) — اختبار السلاسة والأداء الكامل في كل الميزات وعلى كل المنصات وحل أي مشاكل مرصودة (`End-to-End Cross-Platform Smoothness Gate`):**
  - يُنفّذ هذا الفحص إجبارياً في نهاية أي مشروع أو تحديث قبل اعتماد النشر النهائي ([`AGENTS.md §٤`](AGENTS.md)):
    1. **Android Mobile (`app.awbah.app`):** قياس `flutter run --profile` + `gfxinfo` للتحقق من سلاسة 60fps، سحب شريط الإشعارات وسكرين شوت النظام، التمرير في القرآن والأذكار، التوتوريال، التخصيص (بما فيه الـ Glow والخطوط المستوردة)، الباك أب بالصوت وGoogle الاختياري، واختبار الشاشات داكن/فاتح.
    2. **Home-Screen Widgets (كل الويدجتس + الثيمات المتعددة + `Today 4×3`):** فحص حي عبر `adb` + `screencap` للتأكد من `100% Fit` وسلاسة `ViewFlipper` وتجديد الذكر كل ١٠ دقائق وقفل التسجيل قبل الوقت.
    3. **Wear OS Watch (`app.awbah.app`):** اختبار السلاسة والمزامنة مع الهاتف، المواقيت، «صلّيت؟» المقيّدة بالوقت، السبحة، والـ Tile/Complication.
    4. **iOS (`IPA / macOS CI`):** فحص بناء iOS والتنقل والحركات والتلاوة والتخصيص.
    5. **Web App (`Flutter Web / PWA`):** اختبار السلاسة عبر المتصفحات (الكمبيوتر والموبايل)، التلاوة بالويب، التخزين/الاستيراد، والتثبيت كـ PWA.
    6. **الإصلاح والاختتام:** حل كل مشكلة لاج أو خطأ يظهر أثناء هذا الاختبار الشامل ثم إعادة التحقق وتسليم التقرير النهائي.

- [ ] **P0 (بوابة أمان وتكامل إلزامية مع كل تحديث) — فحص عدم التعارض/الانتكاس (`Zero-Regression`) + اختبار الاختراق الدفاعي الكامل (`Red-Team / Pentest Self-Audit`):**
  1. **التحقق الشامل من عدم التعارض أو اختلال أي ميزة عند إضافة المزايا (`Cross-Feature Regression Matrix`):**
     - المصحف (شاشة كاملة + أصغر خط + إخفاء المشغل) ↔ الزوم بإصبعين (`_TwoFingerPinchZoom`) ووضع السحب الأفقي للـ Dock وحدود الـ ٦٠٤ صفحة.
     - سماء أوبة المتغيرة بالوقت والأطوار والكسوف (`LivingBackground`) + الـ `Glow` + مركز التخصيص ↔ هدف الأداء `60fps` ومنع اللاج وتناسق الثيمات في الداكن والفاتح والويدجتس.
     - النسخ الاحتياطي المحلي JSON (مع الصوت) ↔ المزامنة الاختيارية بـ Google؛ وأوقات الصلاة/«صلّيت؟» ↔ التطبيق والويدجت والساعة `Wear OS` (`app.awbah.app`).
  2. **فحص أمني دفاعي شامل بعقلية Red-Team / Pentester غير مصرح به (محاكاة كل طرق الاختراق الممكنة على تطبيقنا وسدها):**
     - **أسطح أندرويد المصدّرة (`Exported IPC / Receivers / Services`):** تدقيق [`AndroidManifest.xml`](android/app/src/main/AndroidManifest.xml#L27-L145) (قفل `android:allowBackup="false"` أو قواعد نسخ مشفرة، التحقق من صلاحيات `WearListener` وسرعة `exported="true"` لمستقبلات الويدجتس العشرة بحيث لا يقبل Intent خبيث أو أمر `prayed_set`/حقن من تطبيق طرف ثالث).
     - **حماية طبقة القنوات والملفات ([`MainActivity.kt#L88-L176`](android/app/src/main/kotlin/app/sakina/app/MainActivity.kt#L88-L176)):** فرض فحص `canonicalPath` داخل مسار التطبيق فقط في `soundUri` و`rawFile` لمنع **Path Traversal (`../`)**، والتحقق البرمجي من **توقيع الشهادة (`signingInfo`) ومعرّف الحزمة (`app.awbah.app` / `app.sakina.app`)** على أي ملف APK قبل استدعاء المثبّت في `installApk`.
     - **حماية المستوردات وJSON Backup ([`local_backup.dart#L163-L255`](lib/services/local_backup.dart#L163-L255)):** فحص الثغرة المرصودة في `_applyPrefs` (`L234-L248`) التي تقبل حالياً أي مفتاح JSON بدون فلترة ← تطبيق Whitelist صارم للمفاتيح المسموحة فقط والتحقق من الأنواع وحدود الأحجام ومسارات الصوت الآمنة.
     - **أمن المُحدّث والشبكة ([`updates.dart#L126-L384`](lib/services/updates.dart#L126-L384) و[`audio.dart`](lib/services/audio.dart#L1261)):** منع إعادة التوجيه HTTP غير المشفرة (`MITM`)، التحقق من امتداد وحجم وتوقيع الملف المحمّل، منع `SSRF` أو حقن URLs من بيانات غير موثوقة، ومنع وجود أي أسرار/مفاتيح API مكشوفة في الكود أو الـ APK عبر فحص ثنائي بـ `jadx` / `apktool` / `strings`.
     - **حماية `SYSTEM_ALERT_WINDOW` (تذكير أذكار الشاشة) وOAuth Google وWeb PWA:** منع استغلال النوافذ العائمة (**Tapjacking / Overlay Abuse**)، حفظ رموز الجلسة الاختيارية في تخزين مشفّر (`EncryptedSharedPreferences` / Keystore)، وضبط ترويسات الأمان للويب (**CSP**, `X-Frame-Options`, `COOP/COEP` ومنع **XSS/DOM Injection**).
     - **مخرجات الفحص:** تقرير مفصل بكل محاولة هجوم تم اختبارها وإثبات سدّها بالكود والاختبارات الآلية في `test/`.

- [ ] **P2 (بوابة نشر لكل تحديث — بصيغة «إصدار أولي للتطبيق» في التحديث القادم فقط، ثم بصيغة «تحديث» لما بعده) — التغذية البصرية + إعلان نصي + فيديو موشن جرافيك `After Effects` + صور `Figma & Canva`:**
  1. **التغذية البصرية الكاملة أولاً من متصفح الجهاز الأساسي:** تصفّح **Pinterest** و**Instagram** (مع Behance / Dribbble عند الحاجة) من متصفح الجهاز الأساسي لدراسة أحدث أساليب موشن جرافيك التطبيقات، عرض الموكابس الفاخرة، والـ Minimal Luxury UI مع الإبداع بأسلوب مستقل يستلهم هوية أوبة ([`docs/cover-v2.jpg`](docs/cover-v2.jpg) و[`docs/phone-mockups/`](docs/phone-mockups/) و[`AGENTS.md §٢`](AGENTS.md)).
  2. **فيديو موشن جرافيك موكاب احترافي وبريميوم على `Adobe After Effects`:** استخدام **`/Applications/Adobe After Effects 2027`** و**`Adobe Media Encoder 2027`** لتصميم وتحريك فيديو عرض احترافي بريميوم يستعرض موكابس أوبة الفعلية والـ Liquid Glass وسماء أوبة وخط `ThmanyahSans` (وتسجيله كـ **إصدار أولي للتطبيق بالكامل** في هذا التحديث القادم تحديداً، ثم كفيديو مميزات التحديث في التحديثات التالية)، وحفظ ملف المشروع `.aep` والفيديو المصدّر (`MP4`) في مجلد التسويق/الإصدار.
  3. **تصميم الصور الإعلانية والسلايدات من `Figma` و`Canva` عبر متصفح المستخدم الأساسي:** فتح **Figma** و**Canva** في متصفح المستخدم وإنتاج باقة صور وبوسترات احترافية (`1:1`, `4:5`, `9:16`, `16:9`) متناغمة مع ألوان أوبة وخط ثمانية وبصيغة **إصدار أولي** في التحديث القادم ثم **تحديث جديد** لما يليه، وتصديرها جاهزة للنشر.
  4. **الإعلان النصي المتكامل:** إعداد إعلان نصي احترافي (رسمي + ودود، بالعربية والإنجليزية) متناسق مع الصور والفيديو وبصيغة **إصدار أولي** للتحديث القادم ثم بصيغة تحديث للمستقبل.
  5. **إبراز ميزة التفرد («ليه يختارنا عن غيرنا») في كل عنصر:** تأكيد إبراز نقاط تفوق **أَوْبَة** بوضوح وجاذبية داخل كل من الإعلان النصي، مشاهد فيديو `After Effects`، وصور `Figma / Canva` (بدون إعلانات أو تعقيد، بساطة OLED وLiquid Glass، خصوصية تامة + نسخ احتياطي/Google اختياري، تفاعل ذكي بالأذكار والأطوار السماوية والكسوف، مصحف متكامل، ويدجتس متعدد الثيمات + ساعة + ويب PWA).

- [x] **P2 — الرفع والنشر الكامل على GitHub (`Morfi28i/Awbah`) وضبط توجيه التحديث لـ `<= 1.2.0` (`@coordinator` 2026-12-02):**
  - تم الدفع إلى `origin/main` (commit `aff88a8` ثم `61a4de6` لتصحيح مسار `app-*-legacy-release.apk` واجتياز CI على `main` بحالة `✓`) وتأمين `--latest=false` في [`.github/workflows/build.yml`](.github/workflows/build.yml#L193-L212) للإصدارات `v1.2.2.0+` حتى لا تتغير إشارة `/releases/latest` مستقبلاً.
  - تم ضبط **`Latest` (`/releases/latest`) على [`v1.2.1.1`](https://github.com/Morfi28i/Awbah/releases/tag/v1.2.1.1)** (`app.sakina.app`، مرفق به `AWBAH-v1.2.1.1-legacy-mobile-universal.apk` `79.3 MB` و`AWBAH-v1.2.1.1-legacy-watch-wearos.apk` `3.8 MB`)؛ وبذلك كل الهواتف المثبّت عليها فعلياً `v1.2.0` أو `v1.1.0` أو `v1.0.0` (والتي تستعلم حصرياً عن `/releases/latest`) تستقبل **`v1.2.1.1` فقط** وتتوقف عنده ولا تستقبل `v1.2.2.0`.
  - الإصدار الأساسي الدائم [**`v1.2.2.0`**](https://github.com/Morfi28i/Awbah/releases/tag/v1.2.2.0) (`app.awbah.app`، `prerelease: false` وبدون شارة `Latest`) مرفق به `AWBAH-v1.2.2.0-awbah-mobile-universal.apk` (`79.3 MB`) و`AWBAH-v1.2.2.0-ios-unsigned.ipa` (`13.6 MB`)، ويستعلم عن `/releases?per_page=100` ليصل إليه مساره المستقل فقط (`>= 1.2.2.0`)، مع الحفاظ الكامل على `v1.2.0` و`v1.1.0` و`v1.0.0`.

---

## ✅ ٣. تاسكات خلصت بالكامل (Done — تم تنفيذها والتحقق منها)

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

اقرأ هذا الملف و`SHORTCUTS.md` و`AGENTS.md` بالكامل قبل أي مهمة. ادخل مباشرة على الميزة المطلوبة عبر `SHORTCUTS.md`، وحدّث أرقام أسطره فور أي تعديل. أضف كل طلب أو تصحيح جديد فوراً عند وصوله وقبل تنفيذه في القسم المناسب حسب الأولوية (`P0 → P1 → P2`) بكل تفاصيله ومسارات ملفاته وأوامر التحقق منه بحيث يستطيع أي مطور أو وكيل لاحق استكمال العمل فوراً من نفس النقطة دون ضياع أي سياق. حدّث حالة كل بند أولاً بأول (`هنشتغل عليها` ← `شغالين عليها` ← `خلصت` بعد التحقق الفعلي فقط)، وسجّل أي عائق وقت اكتشافه دون حذف السجل التاريخي. كل تغيير منتج يستدعي مراجعة `README.md` بالعربية والإنجليزية، رقم الإصدار، ملاحظات الإصدار، والموكابس ذات الصلة. اكتب `AWBAH` بالإنجليزية الكبيرة داخل الموكابس وبخط `ThmanyahSans`، واجعل خلفياتها سوداء ومستوحاة من سماء أوبة وزجاجها السائل. اعرض اسم التطبيق على الجهاز حسب لغة الجهاز.

## ⛔ عوائق التحقق الخارجية والملاحظات الأمنية

- **Play Protect وشهادة التوقيع:** الإصدارات المنشورة السابقة (`v1.0.0` و`v1.1.0` و`v1.2.0`) موقعة ببصمة واحدة (`SHA-1: 9e1318fcb095409de9915dec9eb7405785388dfe`)، ونُبقي الشهادة نفسها في `v1.2.1.1` لضمان الترقية المباشرة دون فقد البيانات؛ لا يُسجل حل تحذير Play Protect إلا بعد فحص APK الإصدار على هاتف فعلي أو صدور نتيجة استئناف Google الرسمي.
- **معاينة منتقي الويدجتس على بعض لانشرات الشركات المصنّعة:** المعاينات العشر المستقلة مثبّتة ومرصودة في منتقي AOSP على المحاكي، ويظل التحقق على هاتف المستخدم الفعلي مطلوباً بعد التحديث.
- **توقيع iOS:** لا يوجد اعتماد حالي لرفع IPA موقّع إلى App Store؛ ملف CI المتوقع unsigned IPA.
- **سجل التسليم والـ Git:** آخر commit منشور قبل تغييرات العمل المحلية هو `e4ef730` على `main`؛ لا تفتح إصدار `1.1.1`، وراجع حالة GitHub قبل أي دفع أو إنشاء commit.

## ملفات العمل الحالية

- دليل الاختصارات: [`SHORTCUTS.md`](SHORTCUTS.md) (٧٥ اختصاراً عبر ١٠ أقسام).
- الويدجتس: `android/app/src/main/kotlin/app/sakina/app/SakinaWidget.kt`, `android/app/src/main/res/layout/`, `android/app/src/main/res/xml/`, و`android/app/src/main/res/drawable-nodpi/widget_preview_*.png`.
- الزجاج السائل والواجهة والقرآن: `lib/theme.dart`, `lib/screens/home.dart`, `lib/screens/quran_reader.dart`, `lib/screens/quran_screens.dart`, `lib/services/audio.dart`, `lib/widgets/living_bg.dart`.
- التذكيرات والموقع والبيانات: `lib/services/notify.dart`, `lib/services/location.dart`, `lib/data/settings.dart`, `lib/screens/profile.dart`.
- الإصدار والوثائق والموكابس: `AGENTS.md`, `PROJECT_STATUS.md`, `SHORTCUTS.md`, `pubspec.yaml`, `android/wear/build.gradle.kts`, `.github/workflows/build.yml`, `README.md`, `docs/releases/v1.2.1.1.md`, `docs/releases/v1.2.2.0.md`, `docs/phone/*`, `docs/phone-mockups/*`, `docs/cover-v2.jpg`, `docs/widgets.jpg`.
