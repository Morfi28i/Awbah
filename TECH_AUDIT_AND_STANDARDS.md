# أَوْبَة · Awbah — سجل الفحص التقني ومرجعية اختيار أفضل التقنيات واللغات (`TECH_AUDIT_AND_STANDARDS.md`)

> **الحالة الحالية (`2026-12-14`): ⏳ مسودة جرد أولي (`Baseline Inventory`) — بانتظار تنفيذ [`T-54`](PROJECT_STATUS.md) بواسطة الـ Agent المنفّذ ليقوم بنفسه بالبحث والفرز التنافسي وتحديد وتنفيذ أفضل لغة وتقنية لكل منصة ثم تثبيت قراراته النهائية هنا لمرة واحدة.**
> **قاعدة دائمة ([`AGENTS.md §١٢`](AGENTS.md)):** بمجرد إغلاق `T-54` وتثبيت النتائج النهائية هنا، **يُمنع** على أي Agent أو موديل لاحق إعادة فحص كامل البروجكت من ناحية اللغات والتقنيات في كل جلسة — يكتفي بقراءة هذا الملف مباشرة، **إلا إذا طلب المستخدم صراحةً: «شيكلي على افضل التقنيات»**.

---

## ١. منهجية الاختيار والفرز التنافسي (`Tournament Elimination`)

لا يُختار أي إطار عمل أو لغة برمجة أو مكتبة أو بنية بيانات بناءً على خيار واحد:
1. حصر أكبر عدد ممكن من المرشحين الحقيقيين للمجال (`Candidate Pool ≥ 4`).
2. الفرز والمقارنة بالتدريج مع استبعاد الأضعف خطوة بخطوة بناءً على:
   - **السرعة الفعلية (`Latency / FPS / Startup`)**
   - **أقل تعقيد وصيانة (`Simplicity & Maintainability`)**
   - **التوافق الكامل بلا تعارض عبر كل المنصات والمزايا (`Android + iOS + Web + Wear OS + Widgets`)**
   - **الموثوقية دون اتصال (`Offline-first`) والخصوصية**
3. اعتماد الفائز الوحيد (أو الثنائي الهجين الأفضل) وتنفيذه فوراً متى ثبت تفوقه تقنياً دون تعارض مع أي ميزة قائمة.

---

## ٢. جرد الوضع الحالي وملاحظات التعقيد والتوافق المرصودة (مدخلات فقط لـ `T-54` — ليست قراراً ملزماً)

> هذه ملاحظات رصد أولي للمشروع الحالي لتوفير وقت الـ Agent المنفّذ؛ على المنفّذ داخل **`T-54`** إجراء الفرز والمقارنة الكاملة بنفسه واعتماد/تعديل ما يثبت أنه الأسرع والأفضل والأقل تعقيداً لكل منصة:

### أ) طبقة الواجهات والمنطق المشترك (`UI & Core App`)
- **الوضع الحالي:** `Flutter / Dart` (`sdk ^3.14.0`, `pubspec.yaml` `1.2.6+204`) يعمل عبر **Android + iOS + Web PWA**.
- **المرشحون الذين تمت مقارنتهم واستبعادهم:**
  1. ❌ **تطبيقات أصلية منفصلة (`SwiftUI` + `Jetpack Compose` + `Next.js/React`)**: يضاعف الكود ٣ مرات ويرفع التعقيد واحتمال تعارض المزايا وتأخير الإصدارات.
  2. ❌ **`React Native` (`Fabric / RN Web`)**: أضعف في رسم الواجهات المخصصة (`CustomPainter`, `BackdropFilter`, خط المصحف والتشكيل العثماني، `RTL/LTR` الدقيق) وأثقل في توافق الويب PWA.
  3. ❌ **`Kotlin Multiplatform (KMP + Compose Multiplatform)`**: دعم الويب (`Canvas/Wasm`) وتكامل iOS وحزم الصوت/القراءة/القبلة لا يزال أكثر تعقيداً وأقل نضجاً من Flutter في تطبيق واحد يخدم 3 منصات.
  4. ✅ **الفائز الحالي المعتمد:** **`Flutter + Dart (Impeller / Skia)`** — أسرع واجهة موحدة مع رسم مخصص (`CustomPainter` + `SkyFrostSource` بدون لقطات شاشة مكلفة كما أُثبت على Mali GPU بنزول raster من `44.7ms` إلى `23.6ms`).

### ب) طبقة النظام الأصلي والأدوات الملاصقة (`Native Android · Widgets · SideDhikr · Wear OS · iOS`)
- **الوضع الحالي:**
  - **Android Mobile:** `Kotlin` (`JVM 17`, `minSdk 26`, `compileSdk 37`) لـ `MainActivity`, `AdhanService`, `AlarmManager`, `SideDhikr.kt`, `UpdateWatch`, `SakinaWidget.kt` (`1788+` سطر `RemoteViews`), `play-services-wearable`.
  - **Wear OS:** `Kotlin + Jetpack Compose for Wear OS` (`minSdk 30`, R8 minify + shrinkResources).
  - **iOS:** `Swift` (`AppDelegate.swift` + `Info.plist`).
- **الفرز التنافسي:**
  - ❌ كتابة خدمات الخلفية والمنبهات والـ Window Overlay بـ C/Java أو Flutter Background Isolate وحده (أبطأ وأعقد مع Android Doze و`RemoteViews`).
  - ✅ **الفائز:** **`Kotlin` + `Wear Jetpack Compose` + `Swift`** في الطبقة الأصلية للنظام.
- **نقاط التحسين التقنية المكتشفة هنا (تُنفّذ بدون تعارض مع المنظومة):**
  1. [`SideDhikr.kt`](android/app/src/main/kotlin/app/sakina/app/SideDhikr.kt#L148-L189) يفرض `LAYOUT_DIRECTION_RTL` و`TEXT_DIRECTION_RTL` — يجب فك الارتباط ليقبل `RTL/LTR` حسب لغة التطبيق (`T-50`).
  2. **فجوة iOS:** [`AppDelegate.swift`](ios/Runner/AppDelegate.swift) بلا امتداد `WidgetKit` حتى الآن مقارنة بـ ١٣ ويدجت على Android، وبحاجة لتحديث `CFBundleLocalizations` لكل اللغات (`T-50`) ومفاتيح الميكروفون/التعرف الصوتي (`T-51`).

### ج) طبقة التعرّف الصوتي والتسميع (`T-51` — نقطة التحول الأهم)
- **الوضع الحالي:** لا توجد أي حزمة STT/ASR أو صوت C++ في [`pubspec.yaml`](pubspec.yaml) أو [`AndroidManifest.xml`](android/app/src/main/AndroidManifest.xml) أو [`Info.plist`](ios/Runner/Info.plist).
- **الفرز التنافسي (الأسرع والأدق):**
  1. ❌ **Dart صرف فقط (`Audio Stream` + FFT بدون نموذج صوتي):** لا يميز الحروف المتقاربة والآيات بدقة عالية.
  2. ❌ **STT السحابي فقط (`HTTP REST`):** زمن تأخير `400–1200ms+`، يعتمد على الشبكة، وينكسر في المساجد بدون إنترنت.
  3. ❌ **`SpeechRecognizer / SFSpeechRecognizer` فقط:** غير مخصص للقرآن؛ أخطاؤه عالية في الرسم العثماني والمدود والحروف المقطعة.
  4. ❌ **Whisper Encoder-Decoder عادي بنوافذ طويلة على CPU بغير تكميم:** تأخير `1.5–4s` واستهلاك بطارية.
  5. ✅ **الفائز الأفضل عالمياً بالسرعة والدقة:** **معمارية هجينة ثنائية اللغة (`C++/Rust FFI + Dart Isolate`):**
     - **النواة الصوتية (`C++` via `Dart FFI`):** `sherpa_onnx` (`Streaming Zipformer / CTC` + `Quantized INT8 Quran Whisper` مثل `tarteel-ai/whisper-base-ar-quran`) مُسرّع عتادياً بـ **`NNAPI / XNNPACK` (Android)، `CoreML / Metal` (iOS)، و`WASM SIMD` (Web)** — زمن استجابة للكلمة `100–250ms` وأوفلاين بالكامل (حزمة تنزيل اختيارية لمرة واحدة).
     - **محرك المحاذاة القسرية (`Dart Isolate` منفصل عن UI Thread):** تحويل `O(1)` بين الرسم العثماني والإملاء + قاموس الحروف المقطعة + `Cursor + Lookahead` بمسافة تعديل صوتية، مع إبقاء OS STT كمسار فوري أولي قبل تحميل الحزمة أو عند تخطيها.

### د) طبقة البيانات والأذكار والترجمات والتعريب (`T-50` + `T-52`)
- **الوضع الحالي & مشكلة التعقيد والأداء المكتشفة:**
  - توجد نصوص ضخمة مدمجة مباشرة في كود Dart (`lib/data/hisn_more.dart` `1559` سطر، `lib/data/short_adhkar.dart` `535` سطر، `lib/data/l10n.dart` خريطة ثنائية + `40` مدينة).
  - تجميع ٢٠+ لغة مع أذكار موسعة وأدلة وتفسيرات داخل مصفوفات Dart `const` سيضخم ملف `main.dart.js` (الويب) ويبطئ بدء التطبيق واستهلاك الذاكرة.
- **الفرز التنافسي:**
  1. ❌ الإبقاء على مصفوفات Dart `L10n.tr(ar, en)` لجميع اللغات داخل الكود.
  2. ✅ **الفائز الأقل تعقيداً والأسرع إقلاعاً:** **ملفات أصول خفيفة محمّلة عند الطلب حسب اللغة المختارة (`Lazy Per-Locale JSON / Compressed Assets / SQLite`):** تحميل حزمة لغة المستخدم الحالية فقط في الذاكرة (مع بقاء [`assets/quran/quran.json`](assets/quran/quran.json) العثماني العربي ثابتاً ولا يُترجم أبداً)، واستخدام `flutter_localizations` + `intl` للواجهات.

### هـ) طبقة الويب والتخزين والصحة الهيكلية (`Web PWA` + `Code Complexity`)
- **ملاحظات مكتشفة في الفحص الشامل (`2026-12-14`):**
  1. [`web/index.html`](web/index.html#L2) و[`web/manifest.json`](web/manifest.json#L43-L44) يثبّتان `lang="ar" dir="rtl"` ← يجب تحديثهما ديناميكياً من التطبيق عند تبديل اللغة، مع فحص إمكانية الترقية لبناء **`Flutter Web Wasm / Skwasm`** مع fallback `JS` لزيادة السلاسة.
  2. **تضخّم بعض الملفات الأحادية (`Complexity Reduction`):**
     - [`lib/screens/quran_reader.dart`](lib/screens/quran_reader.dart) بلغ **`4,671` سطر** (يجمع قارئ السورة، قارئ المصحف، الملاحظات، القوائم، والمشغل) ← تقسيمه عند تنفيذ `T-51` لوحدات مركّزة (`surah_reader.dart`, `mushaf_reader.dart`, `tasmee_controller.dart`, `ayah_menu.dart`) يقلّل التعقيد والصيانة والـ merge conflicts جذرياً.
     - [`lib/screens/hisn.dart`](lib/screens/hisn.dart) (`1,993` سطر) و[`lib/services/notify.dart`](lib/services/notify.dart) (`1,718` سطر) و[`SakinaWidget.kt`](android/app/src/main/kotlin/app/sakina/app/SakinaWidget.kt) (`1,788+` سطر) ← الحفاظ على الواجهات سليمة مع عدم إضافة تعقيد عشوائي وتفكيك الميزات الجديدة إلى خدمات صغيرة نظيفة.
  3. **انجراف أرقام التوثيق:** [`lib/screens/about.dart`](lib/screens/about.dart#L19) القيمة الافتراضية المحلية `'1.2.6.3'` بينما [`pubspec.yaml`](pubspec.yaml#L19) هو `1.2.6+204` (`v1.2.6.6`)؛ وسطر `PROJECT_STATUS.md:7` ما زال يذكر `beta.10`.

---

## ٣. سياسة «أفضل تقنية مستقلة لكل منصة» (`Per-Platform Best Tech Policy`)

**مسموح بل ومطلوب (بحسب توجيه المستخدم ٢٠٢٦-١٢-١٤):** عدم حصر كل المنصات في تقنية واحدة إذا وُجدت تقنية أو لغة أصلية لبلاتفورم معيّن تمنح **سرعة أعلى أو جودة أكبر أو تعقيداً أقل** لتلك المنصة:

| المنصة | أفضل تقنية أصلية متخصّصة (`Native Peak`) | أين تُستخدم داخل أوبة بدون مضاعفة التعقيد |
| :--- | :--- | :--- |
| **Android Mobile** | **Kotlin** + **Jetpack Glance / Compose** + **C++ NDK (`NNAPI / sherpa-onnx`)** + **`AudioRecord` / `VibratorManager`** | الويدجتس التفاعلية ([`SakinaWidget.kt`](android/app/src/main/kotlin/app/sakina/app/SakinaWidget.kt))، النسمة العائمة ([`SideDhikr.kt`](android/app/src/main/kotlin/app/sakina/app/SideDhikr.kt))، الأذان والمنبّهات، ومحرّك التسميع المسرّع بالعتاد (`NNAPI`). |
| **Wear OS Watch** | **Kotlin + Jetpack Compose for Wear OS** | مطبّق بالفعل في `android/wear/` بأصغر حجم وأسرع استجابة للشاشات الدائرية. |
| **iOS (iPhone / iPad)** | **Swift** + **SwiftUI (`WidgetKit`)** + **CoreML / Metal (`ANE`)** + **`SFSpeechRecognizer` / `AVAudioEngine` / `UIImpactFeedbackGenerator`** | إضافة امتداد **WidgetKit** الأصلي (سد الفجوة أمام Android)، وتسريع محرّك التسميع بـ `CoreML / Metal`، والاهتزاز والصوت الأصليين. |
| **Web PWA** | **`Flutter Wasm (Skwasm)` أو `TypeScript / SvelteKit` + `WebGPU / WASM SIMD` + `AudioWorklet` + Native Service Worker** | تشغيل محرّك التسميع على Web عبر **`AudioWorklet + WebGPU/WASM`** بدون تجميد الواجهة، مع تحديث الـ DOM (`lang`/`dir`) وService Worker للإشعارات، وترقية التطبيق إلى `Wasm/Skwasm` عند توافق كل الـ Interop. |
| **النواة الحسابية المشتركة (عند التوحيد الأصلي)** | **Rust (`UniFFI` + `wasm-bindgen`)** أو **Dart + FFI** | إن تقرّر لاحقاً بناء واجهات أصلية منفصلة بالكامل (`Compose` + `SwiftUI` + `Web`), تُحصر حسابات المواقيت، الفلك، الهجري، التطبيع القرآني، والمحاذاة القسرية في **نواة `Rust` واحدة** فائقة السرعة لتجنّب تكرار الكود والـ bugs ٣ مرات. |

---

## ٤. جدول القرار النهائي — ✅ اتحسم في `T-54` (٢٠٢٦-١٢-١٥، Claude Code / Opus 5.5 — Principal Cross-Platform Systems Architect)

> **مقفول.** الـ Agents اللي بعد كده يقروا الجدول ده بس، ومفيش إعادة فحص للتقنيات إلا لو المستخدم قال «شيكلي على افضل التقنيات» (AGENTS §١٢).
> المصادر لكل طبقة ≥ ٢: `pub.dev API` (الإصدار + تاريخ النشر + المنصات) · `huggingface.co/api/models` (الرخصة + التحميلات) · توثيق Flutter (`flutter.dev/to/wasm`) · قياس فعلي على المشروع نفسه (بناء Wasm + تشغيله في المتصفح).

| الطبقة / المنصة | المرشحين (≥٤) وسبب الإقصاء | ✅ القرار | اتنفّذ؟ |
| :--- | :--- | :--- | :--- |
| **واجهة الموبايل والمنطق المشترك** | Flutter (الحالي) · Kotlin Multiplatform + Compose MP · React Native · واجهات Native منفصلة (Compose + SwiftUI). اتشال KMP/Compose MP: إعادة كتابة ٥١ ألف سطر Dart ومفيش مكسب سرعة مقاس على شاشات أوبة. اتشال RN: جسر JS + أداء Canvas أضعف للسماء الحية. اتشالت الـ Native المنفصلة: ٣ أكواد لنفس الميزة = ضد قاعدة التكافؤ §٧. | **Flutter 3.50.1 / Dart 3.14** يفضل هو الأساس للموبايل والويب. | ✅ (مفيش تغيير مطلوب) |
| **الويب PWA** | dart2js + CanvasKit (الحالي) · **dart2wasm + Skwasm** · HTML renderer (اتشال من Flutter) · WebGPU (لسه تجريبي ومش مدعوم في Flutter stable). | **`flutter build web --wasm`**: المتصفحات اللي فيها WasmGC تاخد Skwasm، والباقي (Safari القديم) ياخد JS تلقائياً من نفس البناء. قياس: `main.dart.wasm` ٤٫٦ م.ب مقابل `main.dart.js` ٦٫٤ م.ب؛ التشغيل في المتصفح (أونبوردنج ← الرئيسية ← المصحف ← التلاوة آية بآية) من غير ولا خطأ console؛ الـ CSP فيه `'wasm-unsafe-eval'` من قبل. | ✅ `build.yml` + تيست `test/tech_audit_test.dart` |
| **اتجاه ولغة صفحة الويب** | `index.html` ثابت `ar/rtl` (الحالي) · صفحتين index منفصلين · تعديل من السيرفر · **تحديث `<html lang dir>` من Dart وقت تغيير اللغة**. | الأخير: `WebNotify.setDocumentLocale` بيتنادى من `main.dart` بعد `L10n.sync` (قارئات الشاشة وترجمة المتصفح وتحديد النص). | ✅ |
| **Android Native (الويدجتس، نسمة ذكر، الأذان، التحديث في الخلفية)** | Kotlin + RemoteViews (الحالي) · Jetpack Glance · Flutter `home_widget` + صور مرسومة · Java. Glance مبني فوق RemoteViews ومش بيدعم `ViewFlipper`/`Chronometer` الحيّين المطلوبين في §٢. `home_widget` بالصور = بطارية أكتر وبدون حركة. | **Kotlin + RemoteViews** يفضل. فك قفل RTL في `SideDhikr.kt` (L148–189) هيتعمل جوّه `T-50` لأنه جزء من اللغات. | ✅ قرار · ⏭️ فك RTL مع `T-50` |
| **Wear OS** | Wear Compose (الحالي) · Tiles فقط · Flutter على الساعة · Views XML. Flutter على الساعة تقيل على البطارية ومفيش Tiles. | **Kotlin + Wear Compose + Data Layer** يفضل. | ✅ |
| **iOS Native** | Swift + WidgetKit (+ App Group) · `home_widget` bridge · Live Activities بس · مفيش ويدجتس (الحالي = فجوة تكافؤ). | **Swift WidgetKit Extension + App Group** وبيانات بتتكتب من Flutter (`home_widget` كجسر بيانات بس، والرسم SwiftUI). محتاج Target جديد في Xcode + توقيع Apple ← اتسجّل تاسك مستقل **`T-55`**. | ⏭️ `T-55` |
| **التسميع `T-51`** | `sherpa_onnx 2.0.4` (٢٠٢٦-١٢-٠٩، Android/iOS/Web/Desktop) · `whisper_ggml 2.14.1` (موبايل بس، مفيش ويب) · `speech_to_text 7.5.0` (محرك النظام — محتاج نت غالباً ومش متدرّب على التلاوة) · `vosk_flutter` (آخر نشر ٢٠٢٣ — ميت) · `whisper_flutter_new` (٢٠٢٤ — ميت). | **هجين:** `sherpa_onnx` + موديل **`tarteel-ai/whisper-tiny-ar-quran`** (Apache-2.0، متدرّب على التلاوة؛ `base` كخيار دقة أعلى) محوّل ONNX كحزمة offline تتنزّل بموافقة المستخدم، والمطابقة مع نص المصحف بعد إزالة التشكيل (مسافة كلمات Levenshtein). `speech_to_text` احتياطي لحد ما الحزمة تتنزّل. | ⏭️ `T-51` (تنزيل الموديل محتاج إذن) |
| **اللغات `T-50`** | `gen-l10n` ARB الرسمي · `slang 4.19.4` (type-safe + تحميل كسول) · `easy_localization 3.0.8` (آخر نشر ٢٠٢٥-٠٧) · **توسيع `L10n.tr(ar, en)` بجداول JSON كسولة لكل لغة مفتاحها النص الإنجليزي**. ARB و slang محتاجين تعديل ١٬٣٨٩ موضع `L10n.tr` = مخاطرة تعارض عالية مع جلسات شغالة بالتوازي. | الأخير: `tr(ar, en)` يفضل بنفس الشكل؛ لأي لغة تالتة بيدوّر في `assets/l10n/<lang>.json[en]` (بيتحمّل مرة لما اللغة تتختار) ولو مش لاقي يرجع للإنجليزي. نص القرآن ثابت عربي دايماً. تيست بيتأكد إن كل مفاتيح كل لغة موجودة. | ⏭️ `T-50` |
| **الأذكار والبيانات `T-52`** | قوائم Dart (الحالي) · JSON assets كسولة · SQLite (`sqflite`/`drift`) · Isar. SQLite/Isar = تبعية native تقيلة على الويب لبيانات للقراءة بس. | ملفات **JSON assets** للأذكار الكبيرة (بتتحمّل عند فتح القسم)، والقوائم الصغيرة تفضل Dart. | ⏭️ `T-52` |
| **تنظيم الكود** | تقسيم `quran_reader.dart` دلوقتي بـ `part` · تقسيم لملفات/ويدجتس مستقلة · تركه · **تقسيم عند اللمس**. | **تقسيم عند اللمس:** أي تاسك بيعدّل جزء كبير من `quran_reader.dart` / `hisn.dart` / `notify.dart` يطلّعه لملف مستقل في نفس التغيير. تقسيم شامل دلوقتي = ‎diff ضخم يتعارض مع الجلسات التانية (§١١ عدم التعارض). | ✅ سياسة |
| **انحراف الإصدار** | `about.dart` كان `1.2.6.3` وآخر إصدار `1.2.6.6`. | اتصلّح لـ `1.2.6.6`، وتيست بيفشل لو اتضاف `docs/releases/vX.md` أحدث من غير ما الافتراضي يتحدّث. | ✅ |

---

## ٥. إعادة الفحص بطلب المستخدم «شيكلي على افضل التقنيات» — ٢٠٢٦-١٢-١٦ (Claude Code / Opus 5.5 — Principal Cross-Platform Systems Architect + On-Device Speech/ML Engineer)

> الطلب الصريح فتح إعادة الفحص (AGENTS §١٢). المصادر (≥٢ لكل طبقة): `pub.dev/api` (الإصدار + التاريخ + المنصات) · `huggingface.co/api/models` (الرخصة + الملفات + SHA-256) · كروت الموديلات (المقاييس) · `storage.googleapis.com/flutter_infra_release` (آخر Flutter stable) · قياس على المشروع.
> النتيجة: **الطبقة الوحيدة اللي القرار فيها اتغيّر فعلاً هي التسميع (T-51)**؛ الباقي اتأكد بأرقام جديدة.

| الطبقة | المرشحين (≥٤) وسبب الإقصاء | ✅ القرار الجديد | ملاحظة |
| :--- | :--- | :--- | :--- |
| **التسميع — التعرّف على الكلمات (أوفلاين)** | `speech_to_text 7.5.0` (محرك النظام، غالباً أونلاين، مش متدرّب على التلاوة) · `tarteel whisper-tiny ONNX` (٦٠ م.ب، decoder تتابعي = أبطأ وبيهلوس) · `zipformer_p-arabic-v3` (الأول في Quran-Lab بس محجوب/شروط استخدام) · `fastconformer-quran` (١١٥M، تقيل) · **`Abdou/quran-asr-tiny`** (MIT، Conformer-CTC ١٦M، int8 **١٩ م.ب**، WER ٧٪ — أحسن من Whisper large-v3 وNVIDIA FastConformer وتطبيق Tarteel نفسه على نفس البنشمارك). | **`quran-asr-tiny` (int8)** أساسي أوفلاين، و`speech_to_text` يفضل احتياطي فوري لحد ما الحزمة تتنزّل. | **بيدّل قرار T-54** (كان whisper-tiny). |
| **التسميع — التجويد/التشكيل/المد** | `obadx/muaalem-model-v3_2` (٦٠٠M — مستحيل على موبايل) · `Muno459/zipformer_p-quran` (غير تجاري) · `recite_quran 1.0.5` (رخصة الموديل مش متأكد منها، قواعد ثابتة) · `Tilawa` (حفظ بس، مفيش تجويد) · **`HisnLabs/tajweed-v2`** (Apache-2.0، Whisper-base encoder + CTC صوتيات، int8 **٢٣ م.ب**، ٢٨ms لـ٤ ثواني، المد ±١ حركة ٩٥٫٩٪، غنّة/إخفاء/إقلاب/إدغام/قلقلة/لحن جلي، حفص وورش). | **`tajweed-v2` (int8)** + محرك القواعد `imam.py` متنقول لـ Dart، والنص الصوتي المتوقع لكل آية محسوب مسبقاً من `quran-transcript` (MIT) كـ asset. | جديد بالكامل. |
| **محرّك التشغيل ONNX** | `sherpa_onnx 2.0.4` (كل المنصات، بس بيشغّل صيغه هو بس — مينفعش لموديل التجويد) · `onnxruntime_v2 1.23.2` (مفيش ويب) · `whisper_ggml 2.14.1` (Whisper بس، مفيش ويب) · **`flutter_onnxruntime 1.10.0`** (٢٠٢٦-١١-٢٩: Android/iOS/Web/macOS/Windows/Linux، أي ONNX). استخدام sherpa + onnxruntime مع بعض = نسختين `libonnxruntime.so` في نفس الـ APK (تعارض باكيجنج + حجم). | **`flutter_onnxruntime` لوحده للموديلين** + الـ features في Dart (Whisper log-mel للتجويد، Kaldi fbank للتعرّف — الاتنين متوثقين bit-for-bit في كروت الموديلات). | على الويب: ملفات `onnxruntime-web` تتحط جوه البناء (مش CDN) عشان الخصوصية والـ CSP. |
| **التقاط الصوت** | `speech_to_text` (مبيدّيش الصوت الخام) · `flutter_sound` · `mic_stream` (ميت) · **`record 7.2.0`** (٢٠٢٦-١١-١١، PCM16 stream، كل المنصات). | **`record`**: stream واحد للميكروفون بيغذّي الموديلين مع بعض (مفيش تعارض ميكروفون). | — |
| **تنزيل الحزمة** | GitHub Releases (محتاج موافقة نشر) · Cloudflare · bundling في الـ APK (+٤٢ م.ب للكل) · **HuggingFace مباشرة بـ revision مثبّت + SHA-256**. | تنزيل من HuggingFace بـ revision ثابت (`tajweed-v2@b3b0503d`) وفحص SHA-256 قبل الاستخدام؛ الحزمة اختيارية بموافقة المستخدم. | مفيش استضافة جديدة. |
| **Flutter** | 3.50.1 (الحالي) · 3.50.3 stable (٢٠٢٦-١٢-١٠، Dart 3.14.3) · beta · master. | **ترقية patch لـ 3.50.3** مع الإصدار المجمّع الجاي (إصلاحات بس، مفيش API جديد). | ⏭️ مع الإصدار |
| **الباقي** (Android Kotlin/RemoteViews · Wear Compose · iOS WidgetKit `T-55` (`home_widget 0.11.0` ٢٠٢٦-١٢-١٤ جسر بيانات) · Web Wasm · L10n JSON (`slang 4.19.4` لسه ميستاهلش ترحيل ١٬٤٠٠ موضع) · JSON assets للأذكار · Rust/`flutter_rust_bridge 2.13` (مش محتاجين نواة Rust: Dart بيكفي للحسابات دي)) | نفس المرشحين بأرقام محدّثة — مفيش مرشح جديد أحسن. | **من غير تغيير.** | — |
