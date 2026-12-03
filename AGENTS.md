# Project instructions (قواعد المشروع الإلزامية لكل مطوّر أو Agent)

## 1. Mandatory Widget Cell-Fit Rule (قاعدة إلزامية لتصميم الويدجتس ومطابقة الخلايا بدون أي فراغات)

- **Zero Empty Space / 100% Cell Fit**: Apply this rule strictly to every existing and future widget: the widget's visual surface MUST fill 100% of its allocated launcher cells (`targetCellWidth × targetCellHeight` and live `AppWidgetManager.getAppWidgetOptions` bounds) edge-to-edge (`0..width`, `0..height`) with **zero unintended outer margins, zero letterboxing/pillarboxing gaps, and zero empty gutters**.
- **ممنوع وجود أي فراغات داخل أو حول الويدجت**: أي شخص أو Agent يعدّل ويدجت حالية أو يبني ويدجت جديدة لازم يضمن إن الديزاين راكب `100% Fit` على مقاس الخلايا المخصصة له بالكامل من غير أي هوامش سوداء أو فراغات فاضية بين الخلايا أو حوالين الكارت.
- **Contiguous Internal Grid Cells**: Internal grid tiles and Bento sections inside a widget must meet flush with **zero blank gutters**. Separate sections using crisp hairline dividers (`1–1.5px`), borders, or subtle surface tint shifts — retain only clean internal padding needed for text legibility.
- **Dynamic Launcher Size Adaptation (`onAppWidgetOptionsChanged`)**: Widget providers must listen to `onAppWidgetOptionsChanged` and read `OPTION_APPWIDGET_MIN_WIDTH / MAX_HEIGHT` so the rendered Canvas matches the launcher's actual allocated cell aspect ratio cleanly without stretching text or leaving blank strips.
- **Visual Verification Before Completion**: Before marking any widget task done, inspect both the standalone picker preview (`widget_preview_*.png`), the composite board (`docs/widgets.jpg`), and the live home-screen rendering on the Android emulator/device to confirm zero blank gaps.

## 2. Mandatory App-Derived Visual Identity & Native Widget Animation Rule (قاعدة استلهام الهوية البصرية والحركة الحية من داخل التطبيق)

- **100% App-Derived Design System**: Every widget, preview, phone mockup, and cover graphic MUST derive its exact color palette (`#000000` OLED living sky, `#363946` frosted Charcoal Slate, `#819595` / `#AEC0C0` Misty Sage-Teal, `#696773` Smoky Slate hairlines, `#F2F5F5` crisp Pearl), iOS 26 Liquid Glass refraction & diagonal specular rims, living sky atmosphere, 8-point geometric ornaments, and `ThmanyahSans` typography (`AWBAH` uppercase in English, Arabic in `ThmanyahSans`) directly from the AWBAH app itself with advanced visual depth.
- **إلزامية استلهام كل ويدجت وموكاب من روح وألوان أوبة**: يجب أن تكون كل ويدجت وكل موكاب امتداداً بصرياً متقدماً للتطبيق نفسه (ألوان السماء الحية والزجاج السائل `Liquid Glass` والزخارف الهندسية الثمانية وخط `ThmanyahSans` واسم `AWBAH` بالحروف الكبيرة على خلفية سوداء مستوحاة من سماء أوبة)، مع منع أي ألوان دخيلة أو أسطح باهتة منفصلة عن هوية التطبيق.
- **Native Home-Screen Widget Motion & Vibrancy**: All Android home-screen widgets must feature vibrant, app-authentic depth and battery-safe native launcher animations (such as `ViewFlipper` two-phase breathing halos/specular shimmer and `Chronometer` live countdowns) without high-frequency background timers.

## 3. Strict Priority Discipline & Live 3-Section Task Tracking (`PROJECT_STATUS.md`)

- **Strict Priority Execution (`P0 → P1 → P2`)**: Always sort tasks strictly by priority (`P0` critical user requests & blockers first, `P1` core feature/verification completions second, `P2` docs/release polish third). Finish and verify each `P0` item completely before moving to `P1` or `P2`.
- **ترتيب الأولويات إلزامي**: رتّب المهام دائماً حسب الأهمية (`P0` ثم `P1` ثم `P2`)، وخلّص كل أولوية قصوى وتأكد منها فعلياً قبل الانتقال للأقل.
- **Mandatory 3-Section Live Tracking**: Keep `PROJECT_STATUS.md` organized in real time into three live sections sorted `P0 → P1 → P2`:
  1. `## 🔄 ١. تاسكات شغالين عليها حالياً (In Progress)`
  2. `## ⏭️ ٢. تاسكات هنشتغل عليها بعد كده (Up Next / Queued)`
  3. `## ✅ ٣. تاسكات خلصت بالكامل (Done)`
- **Point-by-Point Handoff Rule (الالتزام بالتفصيل النقطي الكامل)**: Every active and queued task in `PROJECT_STATUS.md` MUST list all sub-points, exact file paths, exact CLI commands, what is already saved on disk, and what remains — never vague one-liners, so any subsequent developer or agent can resume immediately from the exact checkpoint.
- **Mandatory Quick-Jump Shortcuts Maintenance (`SHORTCUTS.md`)**: Always jump directly to target code using [`SHORTCUTS.md`](SHORTCUTS.md) and the Quick-Jump index in `PROJECT_STATUS.md` instead of blind searching, and immediately update exact line numbers/entries in `SHORTCUTS.md` whenever adding, moving, or refactoring any feature.
- Read `PROJECT_STATUS.md`, `SHORTCUTS.md`, and `AGENTS.md` before making any code change.
- **Mandatory Real-Time Task Logging & Completeness Audit (إلزامي: إضافة التاسكات أولاً بأول والتحقق الدائم من تفاصيلها):**
  - Any developer or Agent receiving **any** request, bug report, polish note, or follow-up MUST **immediately** record it in `PROJECT_STATUS.md` (before writing code or ending a turn), including every sub-point, priority (`P0`/`P1`/`P2`), exact file paths/line numbers, root cause, and acceptance checks.
  - Before starting work, during work, and before sending any final reply, **audit `PROJECT_STATUS.md` against the full conversation/request** to confirm **zero missing tasks, zero collapsed bullets, and full point-by-point resume details** so any successor can pick up immediately from the exact checkpoint.
  - يجب على أي شخص أو Agent يعمل على المشروع إضافة أي طلب أو مهمة أو ملاحظة جديدة إلى `PROJECT_STATUS.md` **أولاً بأول فوراً**، والمراجعة الدائمة قبل البدء وأثناء العمل وقبل التسليم للتأكد أن **كل المهام مكتوبة ومفصّلة نقطة بنقطة وبأرقام الأسطر ولا توجد أي مهمة منسية أو مختصرة**.
- Add every new user request to `PROJECT_STATUS.md` immediately upon arrival (before implementation) with its priority (`P0`/`P1`/`P2`) and full sub-points, move it through `Up Next → In Progress → Done` live as work progresses, and preserve all historical facts without deleting past entries.

## 4. Mandatory Final Cross-Platform Smoothness & Issue-Resolution Gate (قاعدة اختبار السلاسة الشامل وحل المشاكل في نهاية كل مشروع أو تحديث)

- **Mandatory Release-Closing Smoothness Gate**: Before closing any project batch, shipping any release, or calling any update finished, run a complete smoothness, responsiveness, and functional test across **every feature and every supported platform** (**Android Mobile + Home-Screen Widgets + Wear OS Watch + iOS + Web App PWA**) — including scroll FPS, touch responsiveness, animations/glow performance, system overlay/gesture smoothness (notification shade & screenshots), audio/backup flows, and CI builds — and resolve every detected bug or jank before marking the release ready.
- **إلزامية فحص السلاسة وحل كل المشاكل في نهاية أي مشروع أو تحديث**: لا يُعتمد إغلاق أي تحديث أو مرحلة إلا بعد إجراء اختبار سلاسة وأداء وتجربة حية لكل ميزة على كل منصة (أندرويد، الويدجتس، ساعة Wear OS، الأيفون iOS، والويب PWA) والتأكد من خلوّها التام من اللاج أو الأخطاء وإصلاح أي مشكلة تُكتشف فوراً.
- **Launch Media Kit per Release (حزمة النشر الإعلامية لكل تحديث)**: After the Smoothness Gate passes on any release, deliver a complete launch kit (using the user's primary browser for visual research on Pinterest/Instagram and designing static visuals in Figma/Canva, **Adobe After Effects 2027** for a premium motion mockup video, plus bilingual text announcements) framed as a **First App Launch** for the upcoming release and as **What's New** for subsequent updates.
