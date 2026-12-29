// T-50 (phase 2): the words AWBAH's Android side draws by itself (the adhan pop-up and its
// notification channel, the update notice, the widget theme picker), in the app's language.
// Dart translates them and publishes one small table; Kotlin reads it through `NativeText`
// (android/.../NativeText.kt) and falls back to its own Arabic when a key is missing.
import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'l10n.dart';
import 'prayer.dart';
import '../services/os.dart';
import 'settings.dart';

class NativeText {
  NativeText._();

  /// Stored in FlutterSharedPreferences, read natively as `flutter.<key>`.
  static const prefKey = 'awbah.native.text';

  static const _fard = [
    Prayer.fajr,
    Prayer.dhuhr,
    Prayer.asr,
    Prayer.maghrib,
    Prayer.isha,
  ];

  static Map<String, String> table() {
    final t = <String, String>{
      'adhan': L10n.tr('الأذان', 'Adhan'),
      'adhanDesc': L10n.tr(
        'إشعار الأذان العائم: اضغط للشاشة، اسحبه للإيقاف',
        'The floating adhan: tap for the adhan screen, swipe to stop',
      ),
      'adhanBackup': L10n.tr('الأذان (احتياطي)', 'Adhan (backup)'),
      'silence': L10n.tr('سكّت النداء', 'Silence'),
      'prayed': L10n.tr('صلّيتها ✓', 'Prayed it ✓'),
      'updCh': L10n.tr('تحديثات أوبة', 'AWBAH updates'),
      'updDesc': L10n.tr(
        'تنبيهات عند نزول إصدار جديد من تطبيق أوبة',
        'Alerts when a new AWBAH version is out',
      ),
      'updTitle': L10n.tr('نزل تحديث جديد لأوبة', 'A new AWBAH update'),
      'updBody': L10n.tr(
        'اضغط لتحميل أحدث إصدار من أوبة ومشاهدة المميزات الجديدة',
        'Tap to get the latest AWBAH and see what’s new',
      ),
      'themeTitle': L10n.tr('ثيم الويدجت', 'Widget theme'),
      'themeHint': L10n.tr(
        'اختار شكل الويدجت دي، وتقدر تغيّره بعدين من اللانشر أو من تخصيص الواجهة.',
        'Pick this widget’s look; you can change it later from the launcher or Customize.',
      ),
      'themeAll': L10n.tr(
        'طبّقه على كل ويدجتس أوبة',
        'Apply to all AWBAH widgets',
      ),
      'themeObsidian': L10n.tr('أسود OLED', 'OLED black'),
      'themeCrystal': L10n.tr('زجاج نهاري فاتح', 'Crystal light'),
      'themeClear': L10n.tr('شفاف على الخلفية', 'Clear'),
      'themeSky': L10n.tr('سماء أوبة الليلية', 'Night sky'),
    };
    for (final p in _fard) {
      final n = L10n.prayer(p);
      t['now_${p.name}'] = L10n.tr('حان الآن موعد أذان $n', 'It’s time for $n');
    }
    return t;
  }

  /// The 13 home-screen widgets' words (`SakinaWidget.kt`, `AwbahWidgets.w` / `wt`).
  /// Templates keep `{0}`, `{1}`… for the numbers and names the widget fills in.
  static Map<String, String> widgets() {
    // the widget fills these in; written as interpolations so the l10n tables keep `{0}` templates
    const a = '{0}', b = '{1}', c = '{2}';
    final w = <String, String>{
      'adhan': L10n.tr('الأذان', 'Adhan'),
      'adhanAt': L10n.tr('الأذان $a', 'Adhan $a'),
      'adhanNow': L10n.tr('حان الأذان الآن', 'Adhan time now'),
      'am': L10n.tr('ص', 'AM'),
      'anotherAyah': L10n.tr('آية أخرى', 'Another ayah'),
      'awbah': L10n.tr('أوبة', 'AWBAH'),
      'ayahOfDay': L10n.tr('آية اليوم', 'Ayah of the day'),
      'cairo': L10n.tr('القاهرة', 'Cairo'),
      'cityTimes': L10n.tr('أوبة · مواقيت مدينتك', 'AWBAH · your city’s times'),
      'continueFrom': L10n.tr('تابع من حيث وصلت', 'Continue where you stopped'),
      'dailyWird': L10n.tr('وِردك اليومي', 'Your daily wird'),
      'dayDone': L10n.tr(
        'اتسجّلت العشاء، ودي مواقيت بكرة',
        'Isha is marked. These are tomorrow’s times',
      ),
      'daysToRamadan': L10n.tr('$a يوماً على رمضان', '$a days to Ramadan'),
      'daysToRamadanShort': L10n.tr('يوماً على رمضان', 'days to Ramadan'),
      'dhikrNofM': L10n.tr('الذكر $a من $b', 'Dhikr $a of $b'),
      'dhikrOfTime': L10n.tr('ذكر الوقت', 'Dhikr of the hour'),
      'doneMark': L10n.tr('✓ تمّت', '✓ Done'),
      'duha': L10n.tr('الضحى', 'Duha'),
      'firstStep': L10n.tr(
        'أول خطوة في الختمة',
        'Your first step in the khatma',
      ),
      'gregCal': L10n.tr('بالتقويم الميلادي', 'Gregorian calendar'),
      'hYear': L10n.tr('$a هـ', '$a AH'),
      'hijriCal': L10n.tr('التقويم الهجري', 'Hijri calendar'),
      'imsak': L10n.tr('الإمساك', 'Imsak'),
      'inH': L10n.tr('بعد $a س', 'in $a h'),
      'inHM': L10n.tr('بعد $a س و$b د', 'in $a h $b min'),
      'inLastThird': L10n.tr(
        'أنت في الثلث الأخير · قيام الليل',
        'The last third · night prayer',
      ),
      'inM': L10n.tr('بعد $a د', 'in $a min'),
      'inX': L10n.tr('بعد $a', 'in $a'),
      'jumuah': L10n.tr('الجمعة', 'Jumu\'ah'),
      'juzNofM': L10n.tr('الجزء $a من $b', 'Juz $a of $b'),
      'khatmaProgress': L10n.tr('تقدم الختمة', 'Khatma progress'),
      'lastThird': L10n.tr('الثلث الأخير', 'Last third'),
      'lastThirdCountdown': L10n.tr(
        'العد التنازلي للثلث الأخير',
        'Countdown to the last third',
      ),
      'leftToFajr': L10n.tr('باقي للفجر $a', '$a to Fajr'),
      'midnight': L10n.tr('منتصف الليل', 'Midnight'),
      'minShort': L10n.tr('$a د', '$a min'),
      'moonFirstQ': L10n.tr('تربيع أول', 'First quarter'),
      'moonFull': L10n.tr('بدر', 'Full moon'),
      'moonLastQ': L10n.tr('تربيع ثانٍ', 'Last quarter'),
      'moonNew': L10n.tr('محاق', 'New moon'),
      'moonTonight': L10n.tr('القمر الليلة', 'The moon tonight'),
      'moonWanCres': L10n.tr('هلال متناقص', 'Waning crescent'),
      'moonWanGib': L10n.tr('أحدب متناقص', 'Waning gibbous'),
      'moonWaxCres': L10n.tr('هلال متزايد', 'Waxing crescent'),
      'moonWaxGib': L10n.tr('أحدب متزايد', 'Waxing gibbous'),
      'nameIn': L10n.tr('$a بعد $b', '$a in $b'),
      'nextIs': L10n.tr('الصلاة التالية: $a  ·  $b', 'Next: $a  ·  $b'),
      'nextPrayer': L10n.tr('الصلاة القادمة', 'Next prayer'),
      'nightDuha': L10n.tr('أوقات الليل والضحى', 'Night & Duha times'),
      'notYet': L10n.tr(
        'لسه وقت الصلاة ما دخلش',
        'The prayer time hasn’t come yet',
      ),
      'nowToFajr': L10n.tr('الآن · للفجر $a', 'Now · $a to Fajr'),
      'openAwbah': L10n.tr('افتح أوبة', 'Open AWBAH'),
      'openToSet': L10n.tr(
        'افتح التطبيق لضبط المواقيت',
        'Open the app to set prayer times',
      ),
      'pageNofM': L10n.tr('صفحة $a من $b · باقي $c', 'Page $a of $b · $c left'),
      'passedAgo': L10n.tr('مرّ منذ $a', '$a ago'),
      'pct': L10n.tr('$a٪', '$a%'),
      'pm': L10n.tr('م', 'PM'),
      'prayedAsk': L10n.tr(
        'صلّيت $a؟ المس للتأكيد ✓',
        'Prayed $a? Tap to confirm ✓',
      ),
      'prayedQ': L10n.tr('صلّيت؟', 'Prayed?'),
      'qiblaFromNorth': L10n.tr('القبلة من الشمال', 'Qibla from north'),
      'qiyam': L10n.tr('قيام الليل', 'Night prayer'),
      'qiyamMoon': L10n.tr('قيام الليل والقمر', 'Night prayer & the moon'),
      'ramadan': L10n.tr('رمضان', 'Ramadan'),
      'ramadanMubarak': L10n.tr('رمضان مبارك', 'Ramadan Mubarak'),
      'remaining': L10n.tr('متبقي $a', '$a left'),
      'roundNofM': L10n.tr('الدورة $a من $b', 'Round $a of $b'),
      'skyJourney': L10n.tr('رحلة السماء', 'The sky’s journey'),
      'sunrise': L10n.tr('الشروق', 'Sunrise'),
      'surahAyah': L10n.tr('سورة $a · الآية $b', 'Surah $a · Ayah $b'),
      'tapKhatma': L10n.tr('المس لعرض تقدم الختمة', 'Tap for khatma progress'),
      'tapMushaf': L10n.tr('المس لفتح المصحف', 'Tap to open the Mushaf'),
      'tapNextDhikr': L10n.tr('المس للذكر التالي', 'Tap for the next dhikr'),
      'tapResume': L10n.tr(
        'المس للعودة لموضع التوقف',
        'Tap to return to where you stopped',
      ),
      'then': L10n.tr('ثم $a $b', 'Then $a $b'),
      'timeLeft': L10n.tr('الوقت المتبقي', 'Time left'),
      'today': L10n.tr('اليوم', 'Today'),
    };
    for (final p in _fard) {
      w[p.name] = L10n.prayer(p);
    }
    return w;
  }

  /// AWBAH on the watch (android/wear `Tx`): its words travel with the phone's state (`Wear.state`).
  static Map<String, Object> wear() {
    const a = '{0}', b = '{1}', c = '{2}';
    final w = <String, Object>{
      'adhan': L10n.tr('الأذان', 'Adhan'),
      'adhanOf': L10n.tr('أذان $a', 'Adhan · $a'),
      'comeToPrayer': L10n.tr('حيّ على الصلاة', 'Come to prayer'),
      'prayedIt': L10n.tr('صلّيتها ✓', 'Prayed it ✓'),
      'prayedShort': L10n.tr('صلّيتها', 'Prayed it'),
      'silence': L10n.tr('سكّت النداء', 'Silence'),
      'awbah': L10n.tr('أَوْبَة', 'AWBAH'),
      'prayedNofM': L10n.tr('صلّيت $a من $b', 'Prayed $a of $b'),
      'openPhone': L10n.tr(
        'افتح أوبة على الموبايل مرة',
        'Open AWBAH on your phone once',
      ),
      'todayPrayers': L10n.tr('صلوات النهارده', 'Today’s prayers'),
      'tapAfter': L10n.tr(
        'اضغط على الصلاة بعد ما تصلّيها',
        'Tap a prayer once you’ve prayed it',
      ),
      'ofTotal': L10n.tr('من $a · المجموع $b', 'of $a · total $b'),
      'startOver': L10n.tr('من الأول', 'Start over'),
      'adhkar': L10n.tr('الأذكار', 'Adhkar'),
      'dueNow': L10n.tr('وقتها', 'Due now'),
      'chapterNofM': L10n.tr('$a · $b من $c', '$a · $b of $c'),
      'countTap': L10n.tr('$a من $b · اضغط', '$a of $b · tap'),
      'tapNext': L10n.tr('اضغط للي بعده', 'Tap for the next'),
      'noCompass': L10n.tr('البوصلة مش متاحة', 'Compass not available'),
      'facing': L10n.tr('في اتجاه القبلة', 'Facing the Qibla'),
      'turnRight': L10n.tr('لِف يمين', 'Turn right'),
      'turnLeft': L10n.tr('لِف شمال', 'Turn left'),
      'degKm': L10n.tr('$a° · $b كم', '$a° · $b km'),
      'call': L10n.tr('نداء', 'The call'),
      'nextPrayer': L10n.tr('الصلاة القادمة', 'Next prayer'),
      'now': L10n.tr('دلوقتي', 'Now'),
      'inM': L10n.tr('بعد $a دقيقة', 'in $a min'),
      'inH': L10n.tr('بعد $a ساعة', 'in $a h'),
      'inHM': L10n.tr('بعد $a س و$b د', 'in $a h $b min'),
      'minShort': L10n.tr('$a د', '$a min'),
      'am': L10n.tr('ص', 'AM'),
      'pm': L10n.tr('م', 'PM'),
      'jumuah': L10n.tr('الجمعة', "Jumu'ah"),
      'date': '$a $b $c',
      'days': uiWeekdayNames(),
      'months': uiMonthNames(),
    };
    for (final p in _fard) {
      w[p.name] = L10n.prayer(p);
    }
    return w;
  }

  /// Hands the table to the Android side (called at start and whenever the language changes).
  static Future<void> publish() async {
    if (!OS.android) return;
    try {
      final sp = await SharedPreferences.getInstance();
      await sp.setString(
        prefKey,
        jsonEncode({
          'lang': L10n.lang,
          'rtl': L10n.isRtl,
          's': table(),
          'w': widgets(),
        }),
      );
    } catch (_) {}
  }
}
