import 'package:material_ui/material_ui.dart';

import '../data/l10n.dart';
import '../data/settings.dart';
import '../services/qaf.dart';
import '../services/updates.dart';
import '../theme.dart';
import '../widgets/ico.dart';
import '../widgets/living_bg.dart';
import '../widgets/mihrab_frame.dart';
import 'about.dart' show appVersion;
import '../services/haptics.dart';

/// The release from which every user — new or updating — sees the full tour once.
const showcaseRelease = '1.2.3.0';

/// One slide: an icon, a title, and the concrete reason AWBAH is different.
typedef Slide = (String icon, String ar, String en, String arWhy, String enWhy);

/// The full feature tour — each slide says plainly why AWBAH over other prayer apps.
const fullTour = <Slide>[
  (
    'mihrab',
    'أوبة · هدوء بلا ضوضاء',
    'AWBAH · calm, without the noise',
    'من غير إعلانات ولا تتبّع ولا حساب إجباري. بياناتك على جهازك بس، وتقدر تاخد نسخة منها في أي وقت.',
    'No ads, no tracking, no forced account. Your data stays on your phone, and you can back it up any time.',
  ),
  (
    'moon',
    'سماء حقيقية فوقك',
    'A real sky above you',
    'الشمس والقمر بيتحركوا مع مواقيت مدينتك، والقمر بشكله الحقيقي كل ليلة، وتنبيه قبل الكسوف والخسوف بيوم لو ظاهرين عندك.',
    'The sun and moon follow your city’s prayer times, the moon shows its true phase every night, and you get a heads-up a day before a visible eclipse.',
  ),
  (
    'book',
    'المصحف كما تعرفه',
    'The Mushaf as you know it',
    '٦٠٤ صفحة ثابتة زي المصحف الورقي، تكبير بإصبعين، شاشة كاملة للقراءة، و٥٣ قارئ معظمهم آية بآية.',
    '604 fixed pages like the printed Mushaf, two-finger zoom, a full-screen reader, and 53 reciters, most of them ayah by ayah.',
  ),
  (
    'sound',
    'أذانك بصوتك المفضّل',
    'Your adhan, your voice',
    'لكل صلاة مؤذنها، من أكتر من ٢٣٠ تسجيل، أو صوت من موبايلك — وبيرجع معاك سليم لو نقلت لجهاز جديد.',
    'A muezzin per prayer from 230+ recordings, or your own file — and it comes back intact when you move to a new phone.',
  ),
  (
    'grid',
    'على الشاشة الرئيسية وفي إيدك',
    'On your home screen and wrist',
    'ويدجتس تفاعلية: علّم صلاتك، سبّح، وغيّر الذكر من غير ما تفتح التطبيق — وساعة Wear OS متزامنة.',
    'Interactive widgets: tick a prayer, count tasbih and change the dhikr without opening the app — plus a synced Wear OS watch.',
  ),
  (
    'grid',
    'كل حاجة في مكانها',
    'Everything in its place',
    'القرآن والأذكار والنهارده في الشريط تحت، و«اسأل أوبة» للأسئلة، و«المزيد» فيه الصلاة وسجلّك والأدوات والإعدادات.',
    'Qur’an, Adhkar and Today sit in the bar below, «Ask AWBAH» takes your questions, and «More» holds prayer, your record, tools and settings.',
  ),
  (
    'star',
    'شكلها على ذوقك',
    'Made to your taste',
    'غيّر الألوان والسماء ودرجة الزجاج السائل وحجم الخط من مكان واحد، بسلاسة ومن غير تقل على الموبايل.',
    'Change colors, sky, Liquid Glass and text size in one place — smooth, and light on your phone.',
  ),
];

/// «What's new» cards per release, in AWBAH's own words.
const whatsNew = <String, List<Slide>>{
  '1.2.9.0': [
    (
      'heart',
      'محاسبة النفس في خطوتين',
      'Self-reflection, in two steps',
      'ضغطة لكل صلاة: تكبيرة الإحرام، الجماعة، المسجد لوحدك، أو في البيت. وبعدها علّم على اللي عملته في يومك.',
      'One tap for each prayer: the first takbir, the jama’ah, the mosque on your own, or at home. Then tick what you did today.',
    ),
    (
      'book',
      'صفحة للحفظ',
      'A page for memorizing',
      'كمّل الآية، وفرّق بين المتشابهات، واخفي المقطع كلمة كلمة لحد ما تحفظه. هتلاقيها في صفحة القرآن: «الحفظ».',
      'Complete the ayah, tell similar ayat apart, and hide a passage word by word until you know it. Find it on the Qur’an page: «Memorization».',
    ),
    (
      'grid',
      'حاسبة المواريث اتصحّحت',
      'The inheritance calculator is corrected',
      'كانت بتغلط في حالات. لو حسبت بيها قبل كده، احسب تاني، وارجع لأهل العلم قبل ما تقسم.',
      'It was wrong in some cases. If you used it before, please calculate again, and ask a scholar before dividing an estate.',
    ),
    (
      'download',
      'سجلّك في ملف كل أسبوع',
      'Your record in a file, every week',
      'شغّلها من الملف الشخصي واختار الفولدر. أوبة بتحتفظ بآخر ٤ نسخ، وبتفضل معاك.',
      'Turn it on in your profile and choose the folder. AWBAH keeps the last 4 copies, and they stay with you.',
    ),
  ],
  '1.2.8.0': [
    (
      'heart',
      'محاسبة النفس كل ليلة',
      'Self-reflection every night',
      'من بعد العشاء أوبة بتسألك عن كل صلاة وعن بقية يومك، وتفضل تفكّرك لحد ما تخلّص. إجاباتك على جهازك بس.',
      'After Isha, AWBAH asks about each prayer and the rest of your day, and reminds you until you finish. Your answers stay on your device.',
    ),
    (
      'sun',
      'ويدجتس بتمشي مع الوقت',
      'Widgets that move with time',
      'النجمة بتقرب من الصلاة الجاية شوية شوية، بدل ما تنط من صلاة لصلاة.',
      'The star draws nearer to the next prayer little by little, instead of jumping from one prayer to the next.',
    ),
    (
      'mic',
      'غلطاتك بترجعلك في وقتها',
      'Your mistakes come back on time',
      'الآية اللي تغلط فيها في التسميع بترجع بعد يوم، وبعدين ٣ أيام، وأسبوع، لحد ما تثبت. هتلاقيها في صفحة القرآن: «مراجعة الغلطات».',
      'An ayah you slip in returns after a day, then 3 days, then a week, until it holds. Find it on the Qur’an page: «Review your mistakes».',
    ),
    (
      'loop',
      'كرّر مقطع للحفظ',
      'Repeat a passage to memorize',
      'اختار من آية لآية وعدد المرات، ومعاهم سكتة بعد كل آية تردّدها فيها. من زرار «كرّر» في المشغّل.',
      'Choose from which ayah to which, how many times, and a pause to say each ayah back. It is under «Repeat» in the player.',
    ),
    (
      'moon',
      'تنبيه قيام الليل',
      'A night prayer reminder',
      'أول ما يبدأ الثلث الأخير من الليل، حسب مواقيت مدينتك. مقفول لحد ما تفعّله من التنبيهات أو «تخصيص الواجهة».',
      'As the last third of the night begins, by your city’s times. It stays off until you turn it on in Alerts or Customize.',
    ),
    (
      'grid',
      'اختصارات على أيقونة أوبة',
      'Shortcuts on AWBAH’s icon',
      'دوس مطوّل على الأيقونة: المصحف، التسميع، الأذكار، القبلة. والويدجتس بقت تكمّل لوحدها بعد العشاء ولليوم الجديد.',
      'Press and hold the icon: Mushaf, Tasmee, Adhkar, Qibla. The widgets now carry on by themselves after Isha and into the new day.',
    ),
  ],
  '1.2.7.1': [
    (
      'mic',
      'التسميع جوه أوبة',
      'Recitation check, inside AWBAH',
      'من غير أي إعداد في الموبايل: تنزيل مرة واحدة ٢٣ ميجا، وبعدها بيسمعك من غير نت وصوتك مابيخرجش من جهازك.',
      'Nothing to set up on the phone: one 23 MB download, then it listens offline and your voice never leaves your device.',
    ),
    (
      'download',
      'تحديثات أسهل',
      'Easier updates',
      'على أندرويد، التنزيل بيكمّل لو النت قطع، والملف بينزل في التنزيلات ويتمسح لوحده بعد التثبيت.',
      'On Android, the download carries on after a lost connection, lands in Downloads and is removed once installed.',
    ),
    (
      'user',
      'حسابك في مكان واحد',
      'Your account in one place',
      'سجّل دخول أو خروج، وغيّر اسمك وصورتك من البروفايل.',
      'Sign in or out, and change your name and photo from your profile.',
    ),
  ],
  '1.2.7.0': [
    (
      'grid',
      'كل حاجة في مكانها',
      'Everything in its place',
      'الختمة وآياتك جنب المصحف، والأدعية والرقية في الأذكار، وطاعاتك وإنجازاتك ومحاسبتك في «سجلّي».',
      'Khatma and your ayat beside the Mushaf, du’as and ruqyah in Adhkar, and your deeds, achievements and reflection in «My record».',
    ),
    (
      'search',
      'الإعدادات في شاشة واحدة',
      'Settings in one screen',
      'دوّر على أي إعداد باسمه، وهيفتحلك مكانه على طول.',
      'Search any setting by name and it opens right where it is.',
    ),
    (
      'radio',
      'راديو القرآن مباشر',
      'Live Qur’an radio',
      'إذاعات القرآن من ١٢ دولة، الأقرب ليك الأول، بمؤقت نوم وبتسكت لوحدها مع الأذان.',
      'Qur’an stations from 12 countries, nearest first, with a sleep timer; they go quiet for the adhan.',
    ),
    (
      'book',
      'أوبة بـ ١٣ لغة',
      'AWBAH in 13 languages',
      'الواجهة والإشعارات بلغتك، ونص القرآن زي ما هو بالحرف.',
      'The interface and notifications follow your language; the Qur’an text stays exactly as it is.',
    ),
    (
      'mic',
      'سمّع من جوه المصحف',
      'Recite inside the Mushaf',
      'الآيات بتستخبى وتظهر كلمة كلمة وانت بتسمّع، وفي الآخر تشوف ملخصك وتعيد غلطاتك.',
      'Ayahs hide and appear word by word as you recite, then you see your summary and repeat your mistakes.',
    ),
    (
      'heart',
      'أذكار أكتر وأوضح',
      'More adhkar, and clearer',
      'أذكار جديدة بمصدرها وشرحها، وشكل مختلف للآية والحديث والدعاء.',
      'New adhkar with their source and an Arabic explanation, and a distinct look for ayah, hadith and dua.',
    ),
    (
      'search',
      'ابحث بأي كلمة',
      'Search by any word',
      'اكتب كلمة من الذكر من غير تشكيل، وافتحه على طول.',
      'Type a word from the dhikr, without diacritics, and open it right away.',
    ),
    (
      'bell',
      'أذان أهدى على أندرويد',
      'A calmer adhan on Android',
      'شاشة خفيفة بتتقفل لوحدها، وسكّته بزرار الصوت أو بقلب الموبايل على وشّه.',
      'A light screen that closes itself; silence it with a volume button or by turning the phone face down.',
    ),
    (
      'moon',
      'خشوع للموبايل كله',
      'Khushoo for the whole phone',
      'على أندرويد، وانت بتقرا أو بتذكر الموبايل يبقى صامت أو هزّاز ويشغّل عدم الإزعاج، والأذان بيفضل شغال.',
      'On Android, while you read or remember Allah the phone goes silent or vibrate with Do Not Disturb; the adhan still plays.',
    ),
    (
      'book',
      'اسأل قاف',
      'Ask Qaf',
      'اكتب سؤالك وافتح قاف، مساعد ذكي مستقل بيجاوب من كتب التراث ويوريك المصدر.',
      'Write your question and open Qaf, an independent AI assistant that answers from classical books and shows the source.',
    ),
  ],
  '1.2.6.6': [
    (
      'heart',
      'الصلاة على النبي ﷺ في ميعادها',
      'Salawat, always on time',
      'بتوصل كل المدة اللي اخترتها حتى لو أوبة مقفولة — ودلوقتي من دقيقة واحدة.',
      'It arrives at your interval even when AWBAH is closed — now from one minute.',
    ),
    (
      'alarm',
      'مدة على مزاجك',
      'Any length you like',
      '«مخصص…» في كل حاجة ليها مدة: التذكيرات، والإقامة، والصامت، ومؤقت النوم.',
      '«Custom…» wherever there is a length: reminders, iqama, silence, sleep timer.',
    ),
    (
      'star',
      'سجلّك في الرئيسية',
      'Your log on Today',
      'مستواك وأيامك ورا بعض وآخر إنجازاتك قدامك أول ما تفتح.',
      'Your level, streak and latest achievements, right when you open.',
    ),
    (
      'headphones',
      'قارئين جداد',
      'Two new reciters',
      'عبدالعزيز التركي آية بآية، وسلمان المطيري — المصحف كامل.',
      'Abdulaziz Al-Turki ayah by ayah, and Salman Al-Mutairi — the full Mushaf.',
    ),
  ],
  '1.2.6.5': [
    (
      'heart',
      'صلِّ على النبي ﷺ من التخصيص',
      'Salawat right in Customize',
      'من أيقونة التخصيص في الشاشة الرئيسية: كل قد إيه، ومن إمتى لإمتى، والصوت، وجرّب على طول.',
      'From the Customize icon on the home screen: how often, from when to when, the sound, and try it now.',
    ),
  ],
  '1.2.6.4': [
    (
      'heart',
      'صلِّ على النبي ﷺ',
      'Pray upon the Prophet ﷺ',
      'تذكير منفصل بصوته الخاص، كل قد إيه ومن إمتى لإمتى على مزاجك، والجمعة الضعف.',
      'A separate reminder with its own voice, as often and whenever you like, doubled on Friday.',
    ),
    (
      'quran',
      'قرّاء آية بآية',
      'Reciters ayah by ayah',
      'قرّاء أكتر بيبدأوا من الآية اللي تختارها والتظليل ماشي معاهم، وإسلام صبحي بقى المصحف كامل.',
      'More reciters start at the ayah you pick and highlight as they recite, and Islam Sobhi now covers the whole Qur\'an.',
    ),
    (
      'cloud',
      'حسابك أذكى وأأمن',
      'A smarter, safer account',
      'بنسألك قبل ما نرجّع نسختك، وبتتحفظ لوحدها، ومكانك مبيطلعش من الموبايل، وتقدر تمسحها من البروفايل.',
      'We ask before restoring your copy, it saves itself, your location never leaves the phone, and you can delete it from your profile.',
    ),
  ],
  '1.2.6.3': [
    (
      'bell',
      'التحديث بيوصلك لوحده',
      'Updates find you',
      'على أندرويد، أوبة بتشيّك على التحديثات كل ٦ ساعات في الخلفية وتبعتلك إشعار، حتى لو مفتحتهاش.',
      'On Android, AWBAH checks for updates every 6 hours in the background and notifies you, even if you haven\'t opened it.',
    ),
    (
      'share',
      'شارك أوبة بصورة',
      'Share AWBAH with a card',
      '«شارك أوبة» بتبعت صورة فيها أهم المميزات ولينكات تنزيل مباشر لأحدث إصدار.',
      '«Share AWBAH» sends a card with the key features and direct download links to the latest release.',
    ),
  ],
  '1.2.6.1': [
    (
      'download',
      'كل اللي فاتك مع بعض',
      'All you missed, together',
      'لو اتنقلت من إصدار قديم، هتشوف كل الجديد في الإصدارات اللي فاتتك، كل إصدار باسمه.',
      'Coming from an older version? You now see what changed in every release you skipped, each under its own version.',
    ),
    (
      'bell',
      'إشعارات الويب على تليفونك',
      'Web alerts on your phone',
      'أوبة على الويب بقت تبعت الإشعارات ونسمة الذكر لإشعارات التليفون نفسه، والبسملة بتسمعها مع أول لمسة.',
      'AWBAH on the web now sends alerts and the dhikr capsule to your phone\'s own notifications, and the basmala plays on your first tap.',
    ),
  ],
  '1.2.6.0': [
    (
      'moon',
      'شمس وقمر حقيقيين',
      'A real sun and moon',
      'الشمس بتلمع ذهبي وبيتغيّر لونها من الشروق للمغرب، والقمر عاجي بتفاصيله وطوره الحقيقي.',
      'The sun glows gold and warms from sunrise to Maghrib; the moon is ivory, with its real phase and surface.',
    ),
    (
      'grid',
      'ويدجتس بتتلمس',
      'Widgets you can touch',
      'المس الويدجت عشان تعلّم صلاتك أو تغيّر اللي معروض، من غير ما تفتح التطبيق.',
      'Tap a widget to tick a prayer or change what it shows, without opening the app.',
    ),
    (
      'beads',
      'ذكر يفكّرك واهتزاز تحسّه',
      'Dhikr reminders you can feel',
      'تذكير ذكر كل فترة تختارها (إشعار أو كبسولة عائمة)، واهتزاز حقيقي في إيدك مع كل تسبيحة.',
      'A dhikr reminder at the interval you pick (notification or floating pill), and a real vibration with every count.',
    ),
    (
      'today',
      'اليوم على مزاجك',
      'Today, your way',
      'خبّي أي كارت مش محتاجه من «تخصيص الواجهة»، والمصحف بيقلّب زي المصحف الورقي.',
      'Hide any Today card you don’t need from Customize, and the Mushaf turns like a printed one.',
    ),
    (
      'translate',
      'الإنجليزي كامل',
      'Fully in English',
      'الإشعارات والأذان والمصحف والأذكار والختمة بقوا بالإنجليزي لو اخترته، وأسماء السور والمدن كمان.',
      'Notifications, the adhan, the Mushaf, adhkar and Khatma now follow English, surah and city names too.',
    ),
    (
      'bell',
      'تنبيهات على الويب',
      'Alerts on the web',
      'نسخة الويب بقت تنبّهك بالأذان من المتصفح، وتاخد نسخة احتياطية وتسترجعها.',
      'The web app now alerts you at adhan time from the browser, and can back up and restore.',
    ),
  ],
  '1.2.5.1': [
    (
      'grid',
      'الويدجتس دايماً جاهزة',
      'Widgets always ready',
      'الويدجتس بتترسم من جديد لوحدها بعد أي تحديث أو إعادة تشغيل، فمش هتشوف «Can’t load widget» تاني.',
      'Widgets redraw themselves after every update or restart, so “Can’t load widget” is gone.',
    ),
    (
      'bell',
      'إعداد أبسط على الآيفون',
      'Simpler setup on iPhone',
      'على الآيفون بنطلب إذن الإشعارات بس، ومن غير تنبيهات مالهاش لازمة.',
      'On iPhone we only ask for notifications, with no needless warnings.',
    ),
    (
      'translate',
      'الإنجليزي أكمل',
      'More complete English',
      'صفحة البروفايل وتنبيه الأذان بقوا مترجمين بالكامل.',
      'The profile page and the adhan warning are now fully translated.',
    ),
  ],
  '1.2.5.0': [
    (
      'book',
      'صفحة المصحف على قد الشاشة',
      'The Mushaf page fits your screen',
      'الصفحة كلها قدامك بعرض الشاشة ومن غير تمرير، والحروف بحجم مريح.',
      'The whole page in view at full width, no scrolling, at a comfortable size.',
    ),
    (
      'grid',
      'معاينة لكل الويدجتس',
      'A preview for every widget',
      'ويدجت آية اليوم وأوقات الليل والقبلة بقى ليها معاينة حقيقية قبل ما تضيفها.',
      'Ayah of the Day, Night Times and Qibla now show a real preview before you add them.',
    ),
    (
      'sound',
      'الأصوات على الويب',
      'Sound on the web',
      'الأذان والتلاوة بيشتغلوا في نسخة الويب، وكل صفحة ليها رابطها.',
      'Adhan and recitation play on the web, and every page has its own link.',
    ),
  ],
  '1.2.4.0': [
    (
      'today',
      'رتّب يومك على مزاجك',
      'Arrange Today your way',
      'اسحب بطاقات الرئيسية ورتّبها زي ما تحب من «تخصيص الواجهة».',
      'Drag the Today cards into the order you like, from Customize.',
    ),
    (
      'type',
      'أرقام عربي أو إنجليزي',
      'Arabic or Latin digits',
      'اختار شكل الأرقام في المواقيت والعدّادات، واقفل الاهتزاز لو حابب.',
      'Pick how numbers look in times and counters, and turn haptics off if you like.',
    ),
    (
      'moon',
      'مشاركة الآية بسماء أوبة',
      'Share a verse on AWBAH’s sky',
      'خلفية جديدة لكارت مشاركة الآيات من سماء أوبة الليلية.',
      'A new share-card background from AWBAH’s night sky.',
    ),
    (
      'download',
      'أوبة على الويب',
      'AWBAH on the web',
      'افتح أوبة من أي متصفح وثبّتها كتطبيق على الكمبيوتر أو الموبايل.',
      'Open AWBAH in any browser and install it as an app on desktop or phone.',
    ),
  ],
  '1.2.3.0': [
    (
      'flame',
      'أخف وأسلس بكتير',
      'Much lighter and smoother',
      'السماء والزجاج بقوا يشتغلوا بشغل أقل بكتير على كارت الشاشة، فالموبايل كله يفضل سلس وأوبة مفتوحة.',
      'The sky and glass now ask far less of your phone’s graphics, so everything stays smooth while AWBAH is open.',
    ),
    (
      'moon',
      'القمر الحقيقي والكسوف',
      'The real moon and eclipses',
      'القمر بيظهر بطوره الحقيقي، وتنبيه قبل الكسوف والخسوف بيوم مع صلاتهم.',
      'The moon shows its true phase, with a reminder a day before an eclipse and its prayer.',
    ),
    (
      'grid',
      'ويدجت اليوم الجديدة',
      'The new Today widget',
      'مقاس ٤×٣ أبسط، علّم صلاتك منها مباشرة، وذكر جديد كل ١٠ دقايق.',
      'A simpler 4×3 size, tick prayers right from it, and a fresh dhikr every 10 minutes.',
    ),
    (
      'star',
      'تخصيص الواجهة',
      'Customize',
      'زرار جديد في الرئيسية تغيّر بيه الألوان والسماء والزجاج وحجم الخط.',
      'A new button on Today to change colors, sky, glass and text size.',
    ),
  ],
};

bool _atLeast(String v, String min) =>
    v == min || UpdateChecker.isNewer(v, min);

/// What to show on this launch (null = nothing): the full tour once from
/// [showcaseRelease] for everyone, else «what's new» once per updated version.
List<Slide>? showcaseFor(Settings s, {String version = appVersion}) {
  if (_atLeast(version, showcaseRelease) && s.showcaseSeen.isEmpty) {
    return fullTour;
  }
  if (!s.onboarded) {
    return null; // brand-new users before 1.2.3.0 keep the old flow
  }
  if (s.lastSeenVersion.isNotEmpty && s.lastSeenVersion != version) {
    return whatsNewSince(s.lastSeenVersion, version);
  }
  return null;
}

/// Every «what's new» card from the releases a user skipped: newer than
/// [from] (the last version they opened) up to [to], newest first — so
/// jumping from an old build shows everything that changed in between.
List<Slide>? whatsNewSince(String from, String to) {
  final keys =
      whatsNew.keys
          .where((k) => UpdateChecker.isNewer(k, from) && _atLeast(to, k))
          .toList()
        ..sort((a, b) => UpdateChecker.compareVersions(b, a));
  final out = [
    for (final k in keys)
      ...whatsNew[k]!.where((s) => !Qaf.onHold || !s.$3.contains('Qaf')),
  ];
  return out.isEmpty ? null : out;
}

/// Records that this launch's tour / what's-new has been seen.
Future<void> markShowcaseSeen(Settings s, {String version = appVersion}) async {
  if (_atLeast(version, showcaseRelease)) s.showcaseSeen = version;
  s.lastSeenVersion = version;
  await s.save();
}

class ShowcaseScreen extends StatefulWidget {
  const ShowcaseScreen({
    super.key,
    required this.slides,
    required this.next,
    this.whatsNew = false,
  });
  final List<Slide> slides;
  final Widget next;
  final bool whatsNew;
  @override
  State<ShowcaseScreen> createState() => _ShowcaseScreenState();
}

class _ShowcaseScreenState extends State<ShowcaseScreen> {
  final _pc = PageController();
  int page = 0;

  @override
  void dispose() {
    _pc.dispose();
    super.dispose();
  }

  Future<void> _done() async {
    Haptics.mediumImpact();
    await markShowcaseSeen(Settings.I);
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 420),
        pageBuilder: (_, _, _) => widget.next,
        transitionsBuilder: (_, a, _, c) =>
            FadeTransition(opacity: a, child: c),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    final bottom = MediaQuery.paddingOf(context).bottom;
    final last = page == widget.slides.length - 1;
    // the words stand on the sky, which is dark at night in Light mode too
    final night = SK.isDark || LivingBackground.isSkyDarkNow();
    final body = night ? Tone.dew : SK.text2;
    return Scaffold(
      backgroundColor: SK.bg,
      body: Stack(
        children: [
          Positioned.fill(
            child: LivingBackground(
              image: 'assets/bg/isha.jpg',
              orbAt: top + 120,
            ),
          ),
          Positioned(
            top: top + 14,
            left: 20,
            right: 20,
            child: Row(
              children: [
                Text(
                  widget.whatsNew
                      ? L10n.tr('الجديد في أوبة', 'What’s new')
                      : 'AWBAH',
                  style: SK.t(
                    15,
                    w: FontWeight.w600,
                    c: night ? Tone.mist : SK.lilacSoft,
                    ls: widget.whatsNew ? 0 : 3,
                  ),
                ),
                const Spacer(),
                if (!last)
                  TextButton(
                    onPressed: _done,
                    child: Text(
                      L10n.tr('هشوفها بعدين', 'Later'),
                      style: SK.t(14, c: night ? Tone.ash : SK.text3),
                    ),
                  ),
              ],
            ),
          ),
          Positioned.fill(
            top: top + 150,
            bottom: 130 + bottom,
            child: PageView.builder(
              controller: _pc,
              itemCount: widget.slides.length,
              onPageChanged: (i) {
                Haptics.selectionClick();
                setState(() => page = i);
              },
              itemBuilder: (_, i) {
                final (icon, ar, en, arWhy, enWhy) = widget.slides[i];
                // T-37: each feature stands in AWBAH's mihrab, its reason
                // set beneath as an inscription (no glass card / round icon)
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 26),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      SizedBox(
                        width: 190,
                        height: 190,
                        child: CustomPaint(
                          painter: const MihrabPainter(rise: 52),
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(14, 44, 14, 20),
                            child: Column(
                              children: [
                                Ico(icon, size: 30, color: SK.candle),
                                const Spacer(),
                                Text(
                                  L10n.tr(ar, en),
                                  textAlign: TextAlign.center,
                                  maxLines: 2,
                                  style: SK.t(19, w: FontWeight.w500, h: 1.3),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: Container(
                              height: 0.7,
                              color: SK.lilac.withValues(alpha: 0.25),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            child: Transform.rotate(
                              angle: 0.785398,
                              child: Container(
                                width: 6,
                                height: 6,
                                color: SK.candle,
                              ),
                            ),
                          ),
                          Expanded(
                            child: Container(
                              height: 0.7,
                              color: SK.lilac.withValues(alpha: 0.25),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        L10n.tr(arWhy, enWhy),
                        textAlign: TextAlign.center,
                        style: SK.t(15, c: body, h: 1.75),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
          Positioned(
            left: 20,
            right: 20,
            bottom: 30 + bottom,
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (var i = 0; i < widget.slides.length; i++)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 3),
                        child: TweenAnimationBuilder<double>(
                          duration: const Duration(milliseconds: 320),
                          tween: Tween(
                            end: i < page
                                ? 1
                                : i == page
                                ? 0.6
                                : 0.0,
                          ),
                          builder: (_, v, _) => SizedBox(
                            width: 12,
                            height: 16,
                            child: CustomPaint(painter: NicheMark(v)),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 18),
                PearlButton(
                  last
                      ? L10n.tr('ادخل أوبة', 'Enter AWBAH')
                      : L10n.tr('اللي بعدها', 'Onward'),
                  onTap: last
                      ? _done
                      : () => _pc.nextPage(
                          duration: const Duration(milliseconds: 380),
                          curve: Curves.easeOutCubic,
                        ),
                  height: 52,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
