# أَوْبَة · AWBAH — نسخة البيتا الحية للتجربة (`beta/`)

هذا المجلد مخصّص ومُتتبّع دائماً في المستودع المحلي وعلى **GitHub (`main`)** ([`AGENTS.md §٣`](../AGENTS.md#L24-L27)) حتى يتمكّن المستخدم من تجربة كل التطويرات الجارية على هاتفه الفعلي أولاً بأول دون انتظار الإصدار الرسمي الواحد المجمّع.

> **تنويه (`T-43`):** تُنشر نسخ البيتا الآن أيضاً داخل **GitHub Releases (`prerelease`)** بحيث يستطيع المستخدم اختيار قناة التحديث (**مستقرة / بيتا**) مباشرةً من داخل التطبيق (`عن أوبة` أو `التنبيهات والتحديثات`).

---

## آخر نسخة بيتا منشورة هنا

| البند | القيمة |
| :--- | :--- |
| **الملف** | [`awbah-beta.apk`](awbah-beta.apk) (`77,331,583` بايت · `73.7 MiB`، R8 Minified Release) |
| **الحزمة (`applicationId`)** | `app.awbah.app` (`AWBAH_LEGACY_TRACK=false`) |
| **الإصدار الظاهر / `versionCode`** | `1.2.5.97-beta.8` · **`versionCode = 190`** *(يركّب مباشرة فوق `v1.2.5.1` [`versionCode=84`] وكل إصدارات البيتا السابقة بدون مسح بيانات)* |
| **تاريخ البناء** | `2026-12-08` |
| **حالة الشيفرة وقت البناء** | `flutter analyze` (**No issues found!**) · `flutter test` (**123/123 ناجح**) · `Web Release` + `iOS Release (--no-codesign)` + Wear OS (`BUILD SUCCESSFUL`) |
| **التوقيع والشهادة (`v2 + v3 rotation`)** | `CN=AWBAH, O=Morfi, C=EG` (`SHA-1: 821d39f937539ee595d6fe5e114df74e6c66cee9`) مع `lineage` من `9e1318fc…8dfe` |
| **SHA-256 (`awbah-beta.apk`)** | `98153cc4209b0d3c6551acc8e7f8b7beb718a0041fbac2f88f853ee531c24233` |

---

## الجديد في `1.2.5.97-beta.8` (`build 190`)
1. **نجاح تسجيل الدخول الفعلي بحساب Google (`DriveBackup` + `ProfileScreen`):**
   - فصل مصادقة حساب Google الأساسية (`email` / `displayName`) عن صلاحية `drive.appdata` في [`drive_backup.dart`](../lib/services/drive_backup.dart)، بحيث يكتمل تسجيل الدخول فوراً وتظهر شارة **«متصل ✓»** على المحاكي والهاتف (تم التحقق حياً على `emulator-5554` بحساب `morfi.private@gmail.com`)، وتستمر مزامنة Drive جاهزة فور ضغط **Publish App** على [شاشة موافقة OAuth](https://console.cloud.google.com/auth/audience?project=awbah-516703).
2. **التحديث الفوري لقناة البيتا + توحيد البناء والويب OAuth:**
   - تشغيل فحص التحديث فور تفعيل قناة Beta من [`settings_screen.dart`](../lib/screens/settings_screen.dart)، إضافة `google-signin-client_id` في [`web/index.html`](../web/index.html)، ومزامنة `BUILD_NUMBER` في [`.github/workflows/build.yml`](../.github/workflows/build.yml) مع `pubspec.yaml` (`190`).
3. **كامل ميزات `beta.7`:** واجهة تسجيل Google الحقيقية، فضائل الشهور الهجرية في اليوم والإشعارات ونسمة ذكر، توسيع الأذكار الجانبية (+40 ذكراً وآية)، تعميق حدة اللون الأسود في التطبيق والويدجتس، وتوحيد كافة المميزات بين Android وiOS وWeb.
