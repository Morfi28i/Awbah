# أَوْبَة · Awbah — سجل السكيلز والبلاجنز والـ MCP والمصادر المفتوحة (`TOOLS_AND_SKILLS.md`)

> **الهدف من هذا الملف (قاعدة دائمة في [`AGENTS.md §١١`](AGENTS.md)):**
> تم فحص جميع **السكيلز (`Skills`) والبلاجنز (`Plugins`) وحسابات المصادقة وخوادم `MCP`** المفعّلة في البيئة دفعة واحدة وتوثيقها هنا؛ حتى **لا يُضيّع أي موديل أو Agent وقته في إعادة التشييك في كل جلسة** — يكفي قراءة هذا الملف مباشرة، وفحص ما ينقص فقط عند الانتقال إلى موديل أو جهاز جديد.

---

## ١. ما هو متاح ومفعّل فعلياً الآن (آخر فحص: 2026-12-14)

### أ) خوادم MCP المفعّلة (`MCP Servers`)
1. **`artemis`** (اختبار وأتمتة الموبايل الحية — [`instructions.md`](file:///Users/morphine/.gemini/antigravity/mcp/artemis/instructions.md)):
   - **الأدوات:** `mobile_run_task` · `mobile_manage_task` · `mobile_get_device_state` · `mobile_inspect_trace` · `mobile_diagnose`
   - **الاستخدام في أوبة:** تجربة الشاشات والأذكار الجانبية والتسميع والويدجتس والإشعارات حيّاً على المحاكي/الهاتف قبل إغلاق أي تاسك (`T-01`..`T-52`)، واستدعاء `mobile_diagnose` عند أي عطل جهاز أو ADB.
2. **`codeagentswarm-tasks`**:
   - **الأداة المرجعية:** `check_active`
   - **الاستخدام:** يُستدعى `check_active` أولاً؛ إذا أعاد `active: false` يتم تجاهل كل أدوات `codeagentswarm-*` تماماً والعمل كـ Agent مستقل.

### ب) البلاجنز المتصلة حالياً (`Installed Plugin Accounts`)
1. **`gdrive`** — متصل بحساب Google (`morphino.gene@gmail.com`) بـ CLI `gdrive` وصلاحية `https://www.googleapis.com/auth/drive`:
   - **المسار:** [`gdrive SKILL.md`](file:///Users/morphine/.gemini/config/plugins/gdrive/skills/gdrive/SKILL.md)
   - **الاستخدام في أوبة:** رفع/سحب ملفات الـ APK التجريبية أو الموكابس أو حزم البيانات أو فحص ملفات على Drive عند طلب المستخدم فقط.

### ج) السكيلز المثبّتة (`Built-in & Plugin Skills`) — متى تقرأ كل واحدة
| السكيل | المسار | متى تُستخدم في أوبة (بدون إعادة بحث) |
| :--- | :--- | :--- |
| **`run-workflow`** | [`SKILL.md`](file:///Users/morphine/.gemini/antigravity/builtin/skills/run-workflow/SKILL.md) | عند تنفيذ دفعات متوازية أو خطوط فحص آلية بالبايثون (مثل ترجمة عشرات ملفات اللغات في `T-50` أو تدقيق مئات الأذكار والمصادر في `T-52` ومراجعتها بـ `parallel` / `pipeline`). |
| **`swarm_pane` / `swarm_monitor`** | [`swarm_pane`](file:///Users/morphine/.gemini/antigravity/builtin/skills/swarm_pane/SKILL.md) · [`swarm_monitor`](file:///Users/morphine/.gemini/antigravity/builtin/skills/swarm_monitor/SKILL.md) | **فقط** داخل جلسة `/swarm` نشطة للوحة المتابعة والمراقبة (لا تُفتح خارج `/swarm`). |
| **`generative_ui`** | [`SKILL.md`](file:///Users/morphine/.gemini/antigravity/builtin/skills/generative_ui/SKILL.md) | لرسومات معمارية تفاعلية أو شاشات مقارنة بصرية للمستخدم عند الحاجة. |
| **`plugin` / `agy-customizations`** | [`plugin`](file:///Users/morphine/.gemini/antigravity/builtin/skills/plugin/SKILL.md) · [`agy-customizations`](file:///Users/morphine/.gemini/antigravity/builtin/skills/agy-customizations/SKILL.md) | لإدارة/تثبيت أو إنشاء Plugins / Rules / MCP جديدة للمشروع. |
| **`automation` / `conversations`** | [`automation`](file:///Users/morphine/.gemini/antigravity/builtin/skills/automation/SKILL.md) · [`conversations`](file:///Users/morphine/.gemini/antigravity/builtin/skills/conversations/SKILL.md) | للمهام المجدولة أو إدارة المحادثات برمجياً عبر API محلي. |
| **`ui-plugin-navigation` / `mcp-app-development`** | [`ui-plugin-navigation`](file:///Users/morphine/.gemini/antigravity/builtin/skills/ui-plugin-navigation/SKILL.md) · [`mcp-app-development`](file:///Users/morphine/.gemini/antigravity/builtin/skills/mcp-app-development/SKILL.md) | عند فتح لوحات UI Plugin جانبية أو تطوير أداة MCP بواجهة. |
| **`gdrive`** | [`SKILL.md`](file:///Users/morphine/.gemini/config/plugins/gdrive/skills/gdrive/SKILL.md) | التعامل مع روابط وملفات Google Drive. |

### د) الوكلاء الفرعيون المدمجون (`Built-in Subagents`)
- **`research`** (قراءة وبحث الكود والوثائق بصلاحية قراءة فقط)، **`browser`** (`Model: "flash"`، لتفقد `localhost`، `awbah.pages.dev`، أو صفحات المصادر)، **`image-generator`**، **`self`**.

### هـ) بيئة Claude Code (Opus 5.5 — تطبيق Claude على الماك) — فحص لمرة واحدة `2026-12-15`
> الجدول فوق خاص ببيئة Antigravity/Gemini. لو الشغل ماشي من Claude Code اقرأ القسم ده بس.

| الأداة | النوع | متى تُستخدم في أوبة |
| :--- | :--- | :--- |
| `flutter 3.50.1` · `Dart 3.14.0` · `Xcode 27.3` · `gradlew` · `adb` (emulator-5554) · `gh` · `npx` · `rtk` | CLI | البناء والتيست كلّه من الـ Bash مباشرة (البوابات: `flutter analyze` / `flutter test` / `flutter build web` / `flutter build ios --simulator` / gradle). `wrangler` مش متسطّب عالمياً ← `npx wrangler pages deploy` (AGENTS §١٠). |
| **ARTEMIS** (`mcp__artemis__*`) | MCP | أتمتة الإيموليتر/الموبايل. لو علّق (Gemini 503) ← `adb shell input` + `screencap` يدوي. انتبه: خدمة `com.artemis.helper` على الإيموليتر بتحقن أحداث وتسبّب ANR وهمي — اقفلها بـ `am force-stop com.artemis.helper` قبل قياس الأداء. |
| **Built-in Browser** (`mcp__Claude_Browser__*`) | MCP | معاينة `localhost` للويب و`awbah.pages.dev` وقراءة صفحات المصادر. |
| **iOS Simulator** (`mcp__Claude_Code_iOS_Simulator__*`) | MCP | تشغيل وتجربة نسخة iOS على السيميوليتر. |
| **Claude in Chrome** / **computer-use** | MCP | كروم المستخدم الحقيقي (بإذنه) وتطبيقات الماك (After Effects مثلاً). |
| **AfterEffectsMCP** / **after-effects** | MCP | حزمة الإطلاق `T-23`. |
| **Google Drive** · **Gmail** | Connectors | ملفات Drive عند الطلب بس؛ ممنوع إرسال إيميل من غير إذن. |
| **codeagentswarm-tasks** | MCP | `check_active` الأول؛ لو `false` تجاهله. |
| Skills: `morfi-engineering-blueprint` (رابط في `~/.claude/skills`) · `functionality-planning` · `frontend-design` · `code-review` · `security-review` · `simplify` · `run` · `dataviz` · `morfi-motion` / `motion-design` / `launch-video` (الإطلاق) | Skills | البلوبرينت إلزامي لكل تاسك كبير؛ `security-review` لبوابة `T-09`؛ سكيلز الموشن لـ `T-23`. |
| `tool/blueprint_sweep.dart` (بتاعنا، T-105) | أداة فحص | `OUT=/tmp/sweep.txt flutter test tool/blueprint_sweep.dart` (حوالي دقيقتين): كل الشاشات × ٤ مقاسات × عربي/إنجليزي؛ فيض، وزراير من غير اسم أو مابتتضغطش بقارئ الشاشة. نسخة قصيرة منها في `test/screens_gate_test.dart`. أخطاء إضافات الويب مابتبانش فيها، فلازم فتح الشاشات في متصفح. |

**مكتبة السكيلز (T-76، ٢٠٢٦-١٢-٢٦):** ٧ ريبوهات في `~/.claude/skill-library/` (`anatomy` · `ECC` · `impeccable` · `mattpocock/skills` · `ponytail` · `security-audit-skill` · `agency-agents`)، والفهرس `INDEX.md` (ابحث فيه بـ `grep`)، + بلاجين **EGM** (`egm@egm`، أوامره `/egm:…`). **أنهي سكيل يتفتح إمتى:** `references/06-skill-library-by-phase.md` في البلوبرنت. الأقرب لأوبة: `flutter-dart-code-review` · `dart-flutter-patterns` · `kotlin-patterns` · `liquid-glass-design` · `ponytail-audit` · `security-audit`. ممنوع تشغيل hooks أو install scripts أو فحص متعدد الـ agents من غير موافقة المستخدم.

**مقترح من المتجر (متعرض على المستخدم كارت تثبيت، غير متسطّب):** **Dart and Flutter** (رسمي من Flutter — `flutter-setup-localization` مفيد لـ `T-50` + `dart-setup-ffi-assets` لـ `T-51` + Dart MCP). بدائل اتفحصت ومش ضرورية: Very Good AI Flutter Plugin، Flutter Skills (Riverpod — مش مستخدم في أوبة)، Android Emulator QA (ARTEMIS + adb بيغطّوه)، Oh My Android (محتاج تطبيق brew).

---

## ٢. بلاجنز مهمة في المتجر (`Marketplace`) يُنصح بتثبيتها قبل البدء أو عند النقل لموديل جديد

> هذه البلاجنز **غير مثبّتة حالياً** في البيئة وقد ظهرت أثناء الفحص الشامل للمتجر؛ تثبيتها قبل التنفيذ يسرّع العمل ويرفع جودته:

| اسم البلاجن | `catalog-id` | متى يفيد أوبة بالتحديد |
| :--- | :--- | :--- |
| **Dart and Flutter** | `antigravity-plugins-official/plugin/flutter` | أساسي في `T-50 / T-51 / T-52` — يوفر قواعد Flutter/Dart وخادم **Dart MCP** والتحليل وإدارة الحزم. |
| **Android CLI** | `antigravity-plugins-official/plugin/android-cli-plugin` | أساسي لبناء وتشخيص Android APK / `Wear OS` / `SideDhikr.kt` / `SakinaWidget.kt`. |
| **Gemini API** | `antigravity-plugins-official/plugin/gemini-api` | مفيد كخيار هجين إضافي للصوت/Live API والترجمة والتحقق الذكي في `T-50 / T-51`. |
| **Google Developer Knowledge** | `antigravity-plugins-official/plugin/google-developer-knowledge` | مراجعة رسمية فورية لوثائق Android AudioRecord/NNAPI وFlutter وFirebase وWeb. |
| **Chrome DevTools** | `antigravity-plugins-official/plugin/chrome-devtools-plugin` | فحص أداء Web PWA وخدمة الـ Web Audio/Speech والـ Service Worker على Chrome. |
| **Firebase** | `antigravity-plugins-official/plugin/firebase` | لنشر وفحص `awbah-516703.web.app` واستقرار Web OAuth. |
| **Figma** | `antigravity-plugins-partners/plugin/figma` | تصميم وتوحيد الـ UI ومواد الإطلاق (`T-01`, `T-23`). |

---

## ٣. بروتوكول الانتقال إلى موديل أو جهاز جديد (`Model-Switch Install-First Protocol`)

عند استلام العمل من قِبل موديل جديد أو في بيئة/حساب جديد، **قبل كتابة أي سطر كود**:
1. اقرأ `TOOLS_AND_SKILLS.md` + `AGENTS.md` + `PROJECT_STATUS.md` + `SHORTCUTS.md` مرة واحدة فقط.
2. قارن ما تحتاجه المهمة من الجدولين (١) و(٢) بما هو مثبّت فعلياً في الجلسة الجديدة.
3. **إذا كان هناك Skill أو Plugin أو MCP ناقص ومطلوب للمهمة:** اعرضه للمستخدم أو وجّه بتثبيته وتوصيله **أولاً** قبل بدء التنفيذ (ولا تفترض وجوده من جلسة موديل سابق).
4. بعد تثبيت أي أداة جديدة، حدّث القسم (١) في هذا الملف فوراً لتستفيد منه الموديلات التالية بلا إعادة فحص.

---

## ٤. مصادر ومشاريع مفتوحة المصدر متعددة للبحث والتجميع (`Multi-Source Catalog`)

> **قاعدة التنفيذ:** في كل مهمة، ابحث بعمق في المشاريع مفتوحة المصدر ولا تكتفِ بمصدر واحد؛ اجمع وأقارن بين **مصدرين أو أكثر** لأخذ أفضل ما في كل مصدر (مع تجاهل قيود الرخص حسب توجيه المستخدم، مع الالتزام الكامل بأمان الكود واستقراره).

- **للترجمة والتفسير (`T-50` — عدا نص القرآن نفسه):**
  1. `QuranEnc` API (`quranenc.com/api/v1/translations/list`) — تفاسير وتراجم معتمدة بعشرات اللغات.
  2. `fawazahmed0/quran-api` + `Tanzil.net` + `spa5k/tafsir_api` — للنسخ الاحتياطية وتفاسير وتراجم أوفلاين متعددة المصادر.
  3. مدوّنات ومشاريع `Hisn al-Muslim` مفتوحة المصدر متعددة اللغات + `Sunnah.com` + `Dorar.net` — لترجمة الأذكار والأدلة والتفسيرات.
  4. حزم Flutter القياسية (`flutter_localizations` + `intl` + ARB/slang) — لضبط `RTL/LTR` وصيغ الجمع والأرقام.
- **للتسميع فائق السرعة والدقة (`T-51`):**
  1. `tarteel-ai/whisper-base-ar-quran` (نموذج قرآني متخصّص) + `k2-fsa/sherpa-onnx` (`Streaming Zipformer / CTC / Whisper ONNX INT8` + `NNAPI/CoreML`).
  2. `ggerganov/whisper.cpp` (نموذج مكمّم خفيف) + `SpeechRecognizer` / `SFSpeechRecognizer` / `Web Speech API` كمسار فوري أوفلاين-الأول قبل اكتمال تنزيل الحزمة.
  3. مشاريع التطبيع والمحاذاة القرآنية المفتوحة المصدر (`Quran-Align`, `pyquran`, `qurantools`) لخوارزميات الرسم العثماني والحروف المقطعة ومسافة التعديل الصوتي.
  4. **محدّث ٢٠٢٦-١٢-١٦ (إعادة فحص §٥ في `TECH_AUDIT_AND_STANDARDS.md`):** التعرّف أوفلاين `Abdou/quran-asr-tiny` (MIT، ١٩ م.ب) + التجويد `HisnLabs/tajweed-v2` (Apache-2.0، ٢٣ م.ب، revision `b3b0503d`) + الصوتيات المتوقعة `obadx/quran-transcript` (MIT) + محرك القواعد `imam.py`؛ التشغيل `flutter_onnxruntime` + الصوت `record`. أداة توليد المرجع: `tool/tajweed/build_tajweed_ref.py` (venv بـ `uv` في الـ scratchpad: `onnxruntime numpy levenshtein quran-transcript` + `faster-whisper --no-deps`).
- **قياس الويب (T-56):** Lighthouse 12 عن طريق `npx -y lighthouse@12` بـ Chromium بتاع Playwright (`~/Library/Caches/ms-playwright/chromium-1248`)، `CHROME_PATH=…/Google Chrome for Testing`.
- **لتوسيع الأذكار والأذكار الجانبية (`T-52`):**
  1. كتاب **حصن المسلم** (القحطاني) + أذكار النووي + صحيح الأذكار (الألباني).
  2. **موسوعة الدرر السنية** (`dorar.net/hadith`) + `Sunnah.com` (البخاري ومسلم وأصحاب السنن) — للتحقق من أرقام الأحاديث ودرجاتها ومضاعفة الدلائل.
  3. شروح الأذكار وتفاسيرها المختصرة من كتب الشروح المعتمدة ومستودعات الأذكار الإسلامية المفتوحة المصدر.
- **صوت الموقع (T-81):** سكيل `sound-selection` (بتاع المستخدم، في `~/Desktop/channel-scripts/.claude/skills/sound-selection/`)؛ القص `~/motion-stack/venv/bin/python tools/sfx.py` (في ريبو الموقع `awbah-site`) من `~/Desktop/Video/Sound Library/` لـ `web/sfx/` (خارج git عشان الرخص)؛ الاختيار بالودن من `listen.html` في نسخة المراجعة.
