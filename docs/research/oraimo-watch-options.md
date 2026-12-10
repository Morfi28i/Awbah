# ساعات أورايمو وأوبة — كل الحاجات اللي لقيناها (بحث ٢٠٢٦-١٢-١٠)

الهدف: مواقيت الصلاة تبقى **حيّة** على ساعات أورايمو من غير ما المستخدم يغيّر صورة الواجهة بنفسه.

**أهم ٣ معلومات طلعت من البحث:**
1. تطبيق oraimo Health (`com.transsion.oraimohealth`) بيكلّم الساعات **بطريقتين حسب الموديل**: Topstep/FitCloud (زي Watch 5R Pro) و MoYoung/Da Fit (زي Watch 6R، وكود التطبيق نفسه فيه `MoyConnectBindManagement`). يعني أول خطوة لازم نعرف ساعة المستخدم من أنهي نوع.
2. Topstep (صاحبة الـ SDK) نشرت أدوات رسمية فيها **٥ منبّهات على الساعة باسم لكل واحد** + مواعيد + إنشاء ورفع واجهات + تغيير عناصر الواجهة بأمر.
3. في MoYoung فيه حيلة متجرّبة على ساعة حقيقية: **حقن رقم حي في خانة درجة الحرارة على الواجهة** (مشروع `jphein/moyoung-watch`) — يعني ممكن الساعة تعرض «دقايق لحد الصلاة الجاية» بشكل حي.

**عقبة متكررة:** الساعة غالباً بترتبط بتطبيق واحد؛ لو أوبة كلّم الساعة مباشرة ممكن يفك ربطها بـ oraimo Health. لازم يتجرّب على ساعة المستخدم.

---

## أ. مشاريع خاصة بأورايمو (5)
| # | المشروع | هو إيه | يفيد أوبة في إيه |
|---|---|---|---|
| 1 | [LionelMv/oraimo-watch-faces](https://github.com/LionelMv/oraimo-watch-faces) | فك صيغة واجهات Watch 5R Pro (`TOPSTEP/TBUI .bin`) وبروتوكول إرسالها بالبلوتوث، وركّب واجهات متصممة من الصفر | الأساس لواجهة أوبة الحقيقية اللي تتبعت لوحدها |
| 2 | [eyadmkv/oraimo-watch6r](https://github.com/eyadmkv/oraimo-watch6r) | مكتبة Python + تطبيق أندرويد لـ Watch 6R (بروتوكول `MOYOUNG-V2`) | قراءة الساعة + أمر إرسال نص للساعة (`0x41`) |
| 3 | [benzophury/oraimo-health-morphe-patches](https://github.com/benzophury/oraimo-health-morphe-patches) | تعديلات على تطبيق oraimo Health نفسه (يشتغل أوفلاين) | بيأكد إن التطبيق فيه MoYoung + منبّهات + رفع واجهات DIY محلياً |
| 4 | [kiraio-moe/oraimoHealthEX](https://github.com/kiraio-moe/oraimoHealthEX) | مشروع على oraimo Health (من غير شرح) | يتبص عليه لو احتجنا |
| 5 | [mooosmad/oraimo-island-mac](https://github.com/mooosmad/oraimo-island-mac) | تطبيق ماك لأجهزة أورايمو، اتضاف له التعرّف على Watch 6 Nano (OSW-807N) | أسماء وأرقام موديلات |

## ب. الأدوات الرسمية من Topstep (13)
| # | المشروع | هو إيه | يفيد أوبة في إيه |
|---|---|---|---|
| 6 | [htangsmart/FitCloudPro-SDK-Android](https://github.com/htangsmart/FitCloudPro-SDK-Android) | SDK أندرويد رسمي (v3.0.3.1، ٢٠٢٦-١١-٣٠) + Wiki | **٥ منبّهات باسم** (`setAlarms`)، مواعيد (`setNewSchedules`)، واجهات مخصّصة (`DialWriter`)، Dial Components، طقس، إشعارات |
| 7 | [htangsmart/FitCloudPro-SDK-iOS](https://github.com/htangsmart/FitCloudPro-SDK-iOS) | نفس الـ SDK لـ iOS | نفس المزايا على الآيفون |
| 8 | [htangsmart/FitCloud-SDK-Android](https://github.com/htangsmart/FitCloud-SDK-Android) | الـ SDK الأقدم | للساعات القديمة |
| 9 | [htangsmart/FitCloud-SDK-iOS](https://github.com/htangsmart/FitCloud-SDK-iOS) | الأقدم لـ iOS | للساعات القديمة |
| 10 | [htangsmart/WearKit-SDK-Android](https://github.com/htangsmart/WearKit-SDK-Android) | SDK أحدث (تحديث ٢٠٢٦-١١) | ممكن يكون الجيل الجديد |
| 11 | [htangsmart/TopStepComKit](https://github.com/htangsmart/TopStepComKit) | مكتبة موحّدة «لأنواع ساعات كتير» (iOS) | تغطية موديلات أكتر |
| 12 | [htangsmart/TSDialWidget-iOS](https://github.com/htangsmart/TSDialWidget-iOS) | مكتبة «معلومات عناصر الواجهة» | عناصر حيّة على الواجهة |
| 13 | [htangsmart/UNIWatchMate-SDK-Android](https://github.com/htangsmart/UNIWatchMate-SDK-Android) | SDK لعائلة تانية | موديلات تانية |
| 14 | [htangsmart/UNIWatchMate-SDK-iOS](https://github.com/htangsmart/UNIWatchMate-SDK-iOS) | نفس اللي فوق لـ iOS | — |
| 15 | [htangsmart/TopStepKitPro-IOS](https://github.com/htangsmart/TopStepKitPro-IOS) | مكتبة iOS | — |
| 16 | [htangsmart/TopStepSDK-iOS](https://github.com/htangsmart/TopStepSDK-iOS) | مكتبة iOS | — |
| 17 | [shenjudev/UNIWatchMate-Android-Sample](https://github.com/shenjudev/UNIWatchMate-Android-Sample) | مثال شغّال للـ SDK | طريقة الاستخدام عملياً |
| 18 | [shenjudev/UNIWatchMate-ios-Sample](https://github.com/shenjudev/UNIWatchMate-ios-Sample) | مثال iOS | — |

⚠️ الـ SDK بيتنزل من مستودع على `http://120.78.153.20:8081` من غير HTTPS — لو استخدمناه: ننزّله مرة، نتأكد منه، ونثبّته جوه المشروع.

## ج. مشاريع مجتمع لساعات Topstep/FitCloud (8)
| # | المشروع | هو إيه | يفيد أوبة في إيه |
|---|---|---|---|
| 19 | [Steadfast11/orvell-app](https://github.com/Steadfast11/orvell-app) | تطبيق أندرويد Kotlin بديل لـ FitCloudPro، بروتوكول موثّق بالتفصيل و١٠٠ تست | بيقول صراحةً: تطبيق واحد بس يقدر يربط الساعة |
| 20 | [hackatnight/HT37-Studio](https://github.com/hackatnight/HT37-Studio) | أداة متصفح: ربط، إشعارات، طقس، بناء/تعديل واجهات TBUI، `PROTOCOL.md` | كتالوج أوامر كامل، وطقس معاه اسم مدينة (نص على الساعة) |
| 21 | [Moecax/NexWatch](https://github.com/Moecax/NexWatch) | تطبيق أندرويد للـ GTR 3 Pro بالـ SDK الرسمي | مثال حقيقي لاستخدام الـ SDK الرسمي |
| 22 | [acedigits1981-droid/ChronosForge](https://github.com/acedigits1981-droid/ChronosForge) | مصمم واجهات + رفع لـ FitCloudPro وVeryFit | أفكار تصميم/رفع |
| 23 | [alanbimbati/AstroBridge](https://github.com/alanbimbati/AstroBridge) | نسخة من Gadgetbridge لساعات FitCloud **بواجهات فلكية** (`astro_land.bin`) | أقرب فكرة لأوبة: بيانات سماوية حيّة على ساعة Topstep |
| 24 | [jarecot/watchfacesrename](https://github.com/jarecot/watchfacesrename) | حيلة: تبدّل الملف المؤقت اللي FitCloudPro بيبنيه بواجهتك قبل الإرسال | نفس الحيلة ممكن تنفع مع oraimo Health (يدوي) |
| 25 | [NullDonut/openboat](https://github.com/NullDonut/openboat) | تطبيق مفتوح لساعات boAt (منها عائلة FitCloud Pro) + رفع واجهات صور | كود رفع واجهات على Topstep |
| 26 | [fleetimee/fitcloudpro-to-strava-gpx-converter](https://github.com/fleetimee/fitcloudpro-to-strava-gpx-converter) | تحويل بيانات FitCloudPro | صيغ بيانات |

## د. ساعات MoYoung / Da Fit (زي Watch 6R) (9)
| # | المشروع | هو إيه | يفيد أوبة في إيه |
|---|---|---|---|
| 27 | [Gadgetbridge — Moyoung](https://gadgetbridge.org/gadgets/wearables/moyoung/) | دعم رسمي في Gadgetbridge (إشعارات + طقس) | كود مفتوح مجرّب |
| 28 | [Moyoung protocol docs](https://gadgetbridge.org/internals/specifics/moyoung-protocol/) | توثيق البروتوكول | الأوامر بالتفصيل، ومفيش تشفير ولا تسجيل دخول |
| 29 | [jphein/moyoung-watch](https://github.com/jphein/moyoung-watch) | تحكّم كامل في الساعة من غير تطبيق + **حقن قيمة حيّة في خانة الحرارة** + واجهات مخصصة | **أحسن حيلة**: عدّاد الصلاة الجاية حي على الواجهة |
| 30 | [VicGuy/DaFup](https://github.com/VicGuy/DaFup) | رفع واجهات وخلفيات MoYoung | رفع واجهة أوبة |
| 31 | [david47k/extrathundertool](https://github.com/david47k/extrathundertool) | فك/بناء ملفات واجهات MoYoung الجديدة | بناء واجهة أوبة |
| 32 | [krzys-h/Gadgetbridge-MT863](https://github.com/krzys-h/Gadgetbridge-MT863) | النسخة الأصلية لدعم Da Fit في Gadgetbridge | تاريخ الدعم |
| 33 | [Gadgetbridge PR #4070](https://codeberg.org/Freeyourgadget/Gadgetbridge/pulls/4070) | إضافة MOYOUNG-V2 | تفاصيل V2 |
| 34 | [XRockzen/SimHub-DafitWatch](https://github.com/XRockzen/SimHub-DafitWatch) | قراءة نبض حي من Da Fit | مثال اتصال بسيط |
| 35 | [WalterSolorzano/air5-smartwatch-reverse-engineering](https://github.com/WalterSolorzano/air5-smartwatch-reverse-engineering) | بروتوكول Air5/GloryFit/Moyoung | بروتوكول موثّق |

## هـ. ساعات GloryFit / UTE (9)
| # | المشروع | هو إيه | يفيد أوبة في إيه |
|---|---|---|---|
| 36 | [TaleAi/flutter_band_fit](https://github.com/TaleAi/flutter_band_fit) | **Plugin Flutter** لساعات UTE/GloryFit (أندرويد + iOS) | شكل جاهز لـ Plugin Flutter زي اللي أوبة محتاجه |
| 37 | [viivekworks/flutter_band_fit](https://github.com/viivekworks/flutter_band_fit) | نسخة تانية من نفس الـ Plugin | — |
| 38 | [coolsteel712/GloryDial-Studio](https://github.com/coolsteel712/GloryDial-Studio) | محرر واجهات GloryFit | أفكار محرر |
| 39 | [mohamed-mouss/Watchface-Studio](https://github.com/mohamed-mouss/Watchface-Studio) | محرر واجهات GloryFit | — |
| 40 | [smouj/my-dev-watch](https://github.com/smouj/my-dev-watch) | تطبيق بديل + استوديو واجهات + معمل بلوتوث | نموذج «تطبيق بديل كامل» |
| 41 | [LydianLover/WatchLink](https://github.com/LydianLover/WatchLink) | تطبيق أندرويد مستقل لساعات GloryFit Pro | — |
| 42 | [pauldavid1974/gloryfit-replacement-android](https://github.com/pauldavid1974/gloryfit-replacement-android) | محاولة استبدال برنامج الساعة والتطبيق (استكشاف بس) | تحذير: لسه ما اتجرّبش |
| 43 | [coolsteel712/GloryFitPro-K72-Research](https://github.com/coolsteel712/GloryFitPro-K72-Research) | بحث وسكريبتات | — |
| 44 | [mackovikm/GloryFitBle](https://github.com/mackovikm/GloryFitBle) | مكتبة C# من تحليل التطبيق | — |

## و. ساعات IDO / VeryFit / SiFli (3)
| # | المشروع | هو إيه |
|---|---|---|
| 45 | [KairoEmbedded/IDO-Watch-Face](https://github.com/KairoEmbedded/IDO-Watch-Face) | ملفات واجهات VeryFit + سكريبتات Python |
| 46 | [coolsteel712/SiFli-Dial-VeryFit](https://github.com/coolsteel712/SiFli-Dial-VeryFit) | فك صيغة واجهات SiFli `.watch` |
| 47 | [CQHO/SifliWatchfaceSdk](https://github.com/CQHO/SifliWatchfaceSdk) | SDK واجهات SiFli |

## ز. ساعات JieLi / HryFine وغيرها (9)
| # | المشروع | هو إيه |
|---|---|---|
| 48 | [develmts/Jieli-watch-research](https://github.com/develmts/Jieli-watch-research) | بحث وأدوات بلوتوث لساعات HryFine/LaxasFit |
| 49 | [InsertX2k/hryfine_ultra3_com_protocol](https://github.com/InsertX2k/hryfine_ultra3_com_protocol) | بروتوكول Ultra 3 |
| 50 | [jsphu/polosmart-pbs163-ble](https://github.com/jsphu/polosmart-pbs163-ble) | بروتوكول Polosmart PBS163 |
| 51 | [kereemsunay/bandbridge](https://github.com/kereemsunay/bandbridge) | نفس الباند: CLI + iOS + React Native |
| 52 | [sir3ns/hryfine_D115_hack](https://github.com/sir3ns/hryfine_D115_hack) | تحكم في باند رخيص (وقت، اهتزاز) |
| 53 | [Schrodinger097c/aurafit-explorer-v102-research](https://github.com/Schrodinger097c/aurafit-explorer-v102-research) | بحث JL701N |
| 54 | [milcorix/wearfit-pro-ble](https://github.com/milcorix/wearfit-pro-ble) | بروتوكول Wearfit Pro + Python شغّال |
| 55 | [Mr-Abo-Jod/custom-watchface-uploader-for-wearfit-watchs](https://github.com/Mr-Abo-Jod/custom-watchface-uploader-for-wearfit-watchs) | رفع واجهات Wearfit من الآيفون |
| 56 | [fsoftt/openwatch-LY736D](https://github.com/fsoftt/openwatch-LY736D) | تطبيق بديل لساعات LY736D (FitPro) |

## ح. أدوات عامة وأفكار (10)
| # | المشروع | هو إيه | يفيد أوبة في إيه |
|---|---|---|---|
| 57 | [Gadgetbridge](https://codeberg.org/Freeyourgadget/Gadgetbridge) | التطبيق المفتوح الأشهر لإدارة الساعات من غير تطبيق الشركة | أكبر مرجع كود |
| 58 | [Eagle10021/CMF-Bridge](https://github.com/Eagle10021/CMF-Bridge) | Gadgetbridge معدّل + محرر واجهات لساعة CMF | نموذج «بريدج + استوديو واجهات» |
| 59 | [WZY032013/huawei-band-watchface](https://github.com/WZY032013/huawei-band-watchface) | مولّد واجهات بعناصر حيّة لباند هواوي | فكرة توليد واجهة بعناصر |
| 60 | [evargre/NX9-Smartwatch-Open-Firmware](https://github.com/evargre/NX9-Smartwatch-Open-Firmware) | برنامج ساعة مفتوح بالكامل لـ Realtek RTL8762D | أقصى حل (برنامج ساعة خاص) — خطر |
| 61 | [fbiego/dt78](https://github.com/fbiego/dt78) | فك بروتوكول DT78 | مرجع كلاسيكي |
| 62 | [THAI-passport/reWatch](https://github.com/THAI-passport/reWatch) | طريقة منظمة لفك تطبيقات الساعات | منهجية الشغل |
| 63 | [Vincenzoferrara/Gadgetbridge-Watch](https://github.com/Vincenzoferrara/Gadgetbridge-Watch) | تطبيق مرافق لساعات M99/H20 | — |
| 64 | [I reverse-engineered my cheap smartwatch](https://thecookingsenpai.substack.com/p/i-reverse-engineered-my-cheap-smartwatch) | مقال: الاستغناء عن تطبيق الساعة | تجربة كاملة |
| 65 | [Ryze Wave Smart Watch hacking](https://dev.to/david_buzz/ryze-wave-smart-watch-hacking-45h5) | مقال فك ساعة | — |
| 66 | [XDA — VeryFit watch faces](https://xdaforums.com/t/devices-discussion-tools-updated-need-help-customizing-this-veryfit-watch-face-file-into-any-style-local-watch-face-app.4750958/page-3) | نقاش وأدوات + **تحذير إن صيغة غلط ممكن تبوّظ الساعة** | مخاطرة لازم نحسبها |

## ط. تطبيقات صلاة على الساعات (للإلهام) (2)
| # | المشروع | هو إيه |
|---|---|---|
| 67 | [SultanAlmarri/Noor-Islamic-Smartwatch](https://github.com/SultanAlmarri/Noor-Islamic-Smartwatch) | «منهاد»: تطبيق صلاة لأندرويد وWear OS بواجهة ساعة فيها الصلاة الجاية وعدّاد، وتنبيه قبل الصلاة |
| 68 | [turakahmet/islamic-smartwatch](https://github.com/turakahmet/islamic-smartwatch) | تطبيقات إسلامية لـ Wear OS |

---

## الحلول الممكنة لأوبة (مرتبة من الأأمن للأقوى)
1. **إشعارات أوبة → الساعة** عن طريق oraimo Health (شغال لكل الموديلات، من غير مخاطرة).
2. **الصلوات الخمس كمنبّهات على الساعة** وأوبة يحدّثها كل يوم (Topstep: `setAlarms` ٥ منبّهات باسم؛ MoYoung: أوامر المنبّه في Gadgetbridge).
3. **عدّاد حي على الواجهة** عن طريق خانة الحرارة (MoYoung، #29).
4. **واجهة أوبة تتبني وتتبعت لوحدها كل يوم** بالمواقيت (Topstep #1/#6، MoYoung #30/#31).
5. **أوبة يبقى التطبيق المرافق للساعة بدل oraimo Health** (زي Gadgetbridge) — أقوى حل بس بيلغي مزايا oraimo Health.

كل الحلول من ٢ لـ ٥ محتاجة نعرف **موديل ساعة المستخدم ونوعها** الأول، ونتأكد إن أوبة وoraimo Health ممكن يشتغلوا مع بعض.
