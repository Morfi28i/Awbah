# أَوْبَة · AWBAH — نسخة البيتا الحية للتجربة (`beta/`)

هذا المجلد مخصّص ومُتتبّع دائماً في المستودع المحلي وعلى **GitHub (`main`)** ([`AGENTS.md §٣`](../AGENTS.md#L24-L27)) حتى يتمكّن المستخدم من تجربة كل التطويرات الجارية على هاتفه الفعلي أولاً بأول دون انتظار الإصدار الرسمي الواحد المجمّع.

> **تنويه (`T-43`):** تُنشر نسخ البيتا الآن أيضاً داخل **GitHub Releases (`prerelease`)** بحيث يستطيع المستخدم اختيار قناة التحديث (**مستقرة / بيتا**) مباشرةً من داخل التطبيق (`عن أوبة` أو `التنبيهات والتحديثات`).

---

## آخر نسخة بيتا منشورة هنا

| البند | القيمة |
| :--- | :--- |
| **الملف** | [`awbah-beta.apk`](awbah-beta.apk) (`77,331,583` بايت · `73.7 MiB`، R8 Minified Release) |
| **الحزمة (`applicationId`)** | `app.awbah.app` (`AWBAH_LEGACY_TRACK=false`) |
| **الإصدار الظاهر / `versionCode`** | `1.2.5.96-beta.7` · **`versionCode = 135`** *(يركّب مباشرة فوق `v1.2.5.1` [`versionCode=84`] و`beta.1–beta.6` بدون مسح بيانات)* |
| **تاريخ البناء** | `2026-12-08` |
| **حالة الشيفرة وقت البناء** | `flutter analyze` (**No issues found!**) · `flutter test` (**123/123 ناجح**) · `Web Release` + `iOS Simulator` (`BUILD SUCCEEDED`) · Wear OS (`BUILD SUCCESSFUL`) |
| **التوقيع والشهادة (`v2 + v3 rotation`)** | `CN=AWBAH, O=Morfi, C=EG` (`SHA-1: 821d39f937539ee595d6fe5e114df74e6c66cee9`) مع `lineage` من `9e1318fc…8dfe` |
| **SHA-256 (`awbah-beta.apk`)** | `70e1acdafab0041ded44080139218fd2a1b362bdeb8973bef105f5067d3e79e2` |

---

## الجديد في `1.2.5.96-beta.7` (`build 135`)
1. **واجهة تسجيل Google الحقيقية + معالجة جذرية لتدفق الدخول (`ProfileScreen` + `DriveBackup`):**
   - تحويل كارت Drive في [`profile.dart`](../lib/screens/profile.dart) إلى كارت متكامل لـ **حساب Google والمزامنة** بشارة Google الحقيقية (`GoogleBadge` مشتركاً مع `WelcomeLocal`)، زر تسجيل دخول فعلي، عرض الاسم والبريد وشارة `متصل ✓`، ورسائل دقيقة لأخطاء OAuth.
   - إصلاح `DriveBackup.backup()` و`restore()` في [`drive_backup.dart`](../lib/services/drive_backup.dart) لضمان مصادقة وحفظ بيانات الحساب عند البدء من البروفايل.
   - تشخيص السبب الجذري لرفض الدخول على Google (`access_denied` على مشروع `awbah-516703` بسبب بقاء OAuth Consent Screen في وضع Testing) وفتح صفحات التحقق والاعتماد في متصفح Zen لاتخاذ إجراء **Publish App** النهائي.
2. **فضائل الشهور الهجرية (الرئيسية + الإشعارات + «نسمة ذكر» الجانبية) وتوسيع الأذكار الجانبية:**
   - إضافة قاعدة موثّقة لفضائل الأشهر الهجرية الفاضلة في [`hijri_virtues.dart`](../lib/data/hijri_virtues.dart)، وعرضها في بطاقة التاريخ بواجهة **اليوم** [`today.dart`](../lib/screens/today.dart) (للشهر الفاضل الحالي أو العدّ التنازلي لأقرب شهر فاضل قادم).
   - جدولة تنبيهات ليلة الغرّة وأول يوم للشهر الفاضل في [`planner.dart`](../lib/services/planner.dart) طوال العام الهجري.
   - إثراء [`short_adhkar.dart`](../lib/data/short_adhkar.dart) ليضم أكثر من 40 ذكراً وآية متنوعة متداخلة مع فضل الشهر الهجري الحالي/القادم في **نسمة ذكر**.
3. **تعميق حدة اللون الأسود (OLED Obsidian Contrast) في كامل التطبيق والويدجتس:**
   - استبدال درجات الرمادي الفاتح السابقة في [`theme.dart`](../lib/theme.dart) و[`living_bg.dart`](../lib/widgets/living_bg.dart) و[`mihrab_dock.dart`](../lib/widgets/mihrab_dock.dart) و`SideDhikr.kt` و`SakinaWidget.kt` و`wear/Ui.kt` بأسود عميق حاد والتباين الزجاجي المحدّد.
4. **توحيد كامل للمميزات بين Android وiOS وWeb:**
   - إنشاء [`SideDhikrHost`](../lib/widgets/side_dhikr_overlay.dart) لعرض وتشغيل **«نسمة ذكر» على جنب الشاشة** (مع التخصيص الكامل والتجربة الفورية) على **iOS وWeb** بنفس آلية أندرويد، وإتاحة **معرض الويدجتس الـ 13** في «المزيد» لجميع المنصات دون استثناء.
5. **مضمّنات `beta.6` و`beta.5`:** اسم السورة/الآية وفضل الذكر في «نسمة ذكر»، اكتمال بسملة البداية، البلور الكامل للنوافذ المنبثقة (`Sheet`)، ومزامنة فترات `1m–2h`.
