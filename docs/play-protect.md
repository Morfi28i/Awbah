# رسالة Google Play Protect «App scan recommended» — السبب والحلول

## السبب
Play Protect بيفحص أي APK متثبّت من برّه Google Play. لو جوجل «مشافش التطبيق قبل كده» وفيه صلاحيات حساسة، بيطلب فحص قبل التثبيت ([إرشادات جوجل للمطورين](https://developers.google.com/android/play-protect/warning-dev-guidance)).
دي مش علامة إن فيه مشكلة في أوبة، وهتظهر مع كل إصدار جديد ليه بصمة (SHA-256) جديدة لحد ما جوجل يعرفها.

صلاحيات أوبة اللي جوجل بيعتبرها حساسة، وكل واحدة ليها سبب:
| الصلاحية | ليه موجودة |
| :--- | :--- |
| `REQUEST_INSTALL_PACKAGES` | التحديث من جوه التطبيق |
| `SYSTEM_ALERT_WINDOW` | «نسمة ذكر» فوق التطبيقات (اختيارية) |
| `USE_EXACT_ALARM` / `SCHEDULE_EXACT_ALARM` | الأذان في وقته بالظبط |
| `USE_FULL_SCREEN_INTENT` | شاشة الأذان |
| `ACCESS_FINE_LOCATION` | تحديد المدينة بالـ GPS مرة واحدة |
| `REQUEST_IGNORE_BATTERY_OPTIMIZATIONS` | إن الأذان ميتأخرش بسبب توفير البطارية |

## الحلول (من الأسرع للأقوى)
1. **للمستخدم دلوقتي:** يدوس **Scan app**. الفحص بيعدّي، والتثبيت بيكمل. كل فحص بيعرّف جوجل بالنسخة.
2. **طلب مراجعة من جوجل (Appeal):** [نموذج Play Protect Appeals](https://support.google.com/googleplay/android-developer/contact/protectappeals)، ويتملى بحساب Google بتاع المطوّر:
   - اسم الحزمة: `app.awbah.app`
   - SHA-256 للـ APK (أحدث إصدار `v1.2.9.0` · `AWBAH-v1.2.9.0-awbah-mobile-universal.apk`): `b3556b4c5d786c278222fa27ff8fef40ff4f693e364da4c528faaa116115f07a`
   - SHA-256 للـ APK (`v1.2.8.0`): `c3f1a5bb97101913e97ea4e234dcb6000fe3c77e203dae6e04f70b5d84bc4508`
   - SHA-256 للـ APK (`v1.2.7.2`): `48efcb5bdb5b60e7229d8c332ebffaf39c80912f3f4fff7e3e7be5ddde5b7ef9`
   - SHA-256 للـ APK (`v1.2.7.1`): `fa3b8fac1f9e78a7f8a30b4a87906869d4f7a3322059f096404fd8bc346e79d5`
   - SHA-256 للـ APK (`v1.2.7.0`): `6e01c50e6760f0c2a233d11066ba61dcafcee1fb2231cf99c9ffe30989ff9747`
   - SHA-256 للـ APK (`v1.2.6.6`): `fae5e9bc93d57697f36a216ad0245300d88a052d6d5f436bf52a3fcf645adca3`
   - SHA-256 للـ APK (`v1.2.6.5`): `98e6e5dd49f3ce12e486f0f934813bdcf5534a2463e0f40c196d8361feddb15d`
   - (`v1.2.6.3`: `39fccd3dbf656a2c081c7a950919eecb3286e728d6acdbefb9a78149bd620c32`)
   - كل إصدار جديد: شغّل `bash tool/verify_release.sh vX.Y.Z.W` وحط البصمة اللي بيطبعها هنا (`AGENTS.md §10`).
   - (القديم `v1.2.6.1`: `f4509d9af3a2587fd8df77c884d33718ed970aaec769856d7521b9f7b79f25e5`)
   - شهادة التوقيع SHA-256: `c0d300826480649fcbd68ecaadbb0cbf2a8e00a6061af74b58d72dc9ffdf345d` (`CN=AWBAH, O=Morfi, C=EG`)
   - رابط التحميل: https://github.com/Morfi28i/Awbah/releases/latest
   - ملحوظة: جوجل بيقول إن القرار نهائي ومش بيرد، والطلب بيغطي نسخة واحدة (بصمة واحدة).
3. **تسجيل المطوّر (Android Developer Verification):** جوجل بيطلب من 2026–2027 إن كل تطبيق برّه المتجر يكون من مطوّر متحقق منه (اسم، عنوان، تليفون، وإثبات ملكية الحزمة ومفتاح التوقيع). ده محتاج بيانات المطوّر الشخصية فلازم صاحب الحساب يعمله بنفسه. ([Android Authority](https://www.androidauthority.com/android-developer-verification-requirements-3590911/))
4. **النشر على Google Play (حتى Internal testing):** الحل الوحيد اللي بيشيل الرسالة نهائياً. محتاج حساب Play Console (رسوم مرة واحدة)، وهيتطلب مراجعة لصلاحيات `REQUEST_INSTALL_PACKAGES` (ممنوعة تقريباً في نسخة المتجر، فنسخة Play هتتحدّث من المتجر نفسه) و`USE_EXACT_ALARM`.

## لو التحديث بيقول «App not installed» / «التطبيق لم يتم تثبيته»

ده معناه إن النسخة اللي على الموبايل متوقّعة بمفتاح تاني (مثلاً نسخة تجربة متوقّعة بمفتاح Debug). أندرويد مبيسمحش بتحديث فوق توقيع مختلف. الحل مرة واحدة: من «البروفايل» اعمل **نسخة احتياطية محلية**، امسح أوبة، نزّل `AWBAH-Android.apk` من الرابط الدائم، واسترجع النسخة الاحتياطية. بعد كده كل التحديثات بتتثبت فوق بعض عادي.
