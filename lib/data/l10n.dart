import 'dart:convert';
import 'dart:ui';

import 'package:flutter/services.dart' show rootBundle;

import 'settings.dart';

/// App languages (T-50). Arabic is written inline, English is the base text of
/// every `tr(ar, en)` call, and every other language is a lazy JSON table
/// (`assets/l10n/<code>.json`) keyed by that English text. The Qur'an text never
/// goes through here: it stays Uthmani Arabic in every language.
class L10n {
  L10n._();

  /// (code, native name) — the order of the language picker.
  static const languages = [
    ('ar', 'العربية'),
    ('en', 'English'),
    ('fr', 'Français'),
    ('es', 'Español'),
    ('de', 'Deutsch'),
    ('tr', 'Türkçe'),
    ('ru', 'Русский'),
    ('id', 'Bahasa Indonesia'),
    ('ms', 'Bahasa Melayu'),
    ('ur', 'اردو'),
    ('fa', 'فارسی'),
    ('bn', 'বাংলা'),
    ('sw', 'Kiswahili'),
  ];
  static const _rtl = {'ar', 'ur', 'fa'};

  static bool supports(String code) => languages.any((l) => l.$1 == code);

  /// Current language code.
  static String lang = 'ar';

  /// True for every language but Arabic: English is the base text the others
  /// translate from, so existing `isEn ? english : arabic` branches stay valid.
  static bool isEn = false;

  static bool get isRtl => _rtl.contains(lang);

  static void sync(Locale l) {
    final c = l.languageCode.toLowerCase();
    lang = supports(c) ? c : 'ar';
    isEn = lang != 'ar';
  }

  static TextDirection get direction =>
      isRtl ? TextDirection.rtl : TextDirection.ltr;

  static String _loaded = 'en';
  static Map<String, String> _tab = const {};
  static List<(RegExp, String, List<int>, int)>? _tpl;
  static final _hits = <String, String>{};

  /// True when [lang]'s table is in memory (Arabic and English need none).
  static bool get ready => lang == 'ar' || lang == 'en' || _loaded == lang;

  /// Loads [lang]'s table once; a missing or broken file falls back to English.
  static Future<void> load([String? code]) async {
    final c = code ?? lang;
    if (c == _loaded || c == 'ar' || c == 'en') {
      if (c == 'ar' || c == 'en') _use('en', const {});
      return;
    }
    try {
      final raw = await rootBundle.loadString('assets/l10n/$c.json');
      _use(c, (jsonDecode(raw) as Map).cast<String, String>());
    } catch (_) {
      _use(c, const {});
    }
  }

  /// Test hook: install a table directly.
  static void useTable(String code, Map<String, String> table) =>
      _use(code, table);

  static void _use(String code, Map<String, String> table) {
    _loaded = code;
    _tab = table;
    _tpl = null;
    _hits.clear();
  }

  static String tr(String ar, String en) => lang == 'ar' ? ar : t(en);

  /// Separator between items in one line. Arabic uses «،»: a middle dot «·»
  /// beside Arabic-Indic digits reads like the zero «٠» (blueprint §04.2).
  static String get sep => lang == 'ar' ? '، ' : ' · ';

  /// English base text → the current language (English itself when untranslated).
  static String t(String en) {
    if (lang == 'ar' || lang == 'en' || _loaded != lang || _tab.isEmpty) {
      return en;
    }
    final hit = _tab[en];
    if (hit != null) return hit;
    return _hits[en] ??= _template(en) ?? en;
  }

  static final _ph = RegExp(r'\{(\d+)\}');

  /// Strings built with interpolation (`'Adhan in $m min'`) are stored as
  /// templates (`Adhan in {0} min`); match the finished text back to one.
  static String? _template(String en) {
    // the most specific template wins: «{0} of {1} words» before «{0} of {1}»
    final tpl = _tpl ??= [
      for (final e in _tab.entries)
        if (_ph.hasMatch(e.key) &&
            RegExp('[A-Za-z]{2}').hasMatch(e.key.replaceAll(_ph, '')))
          (
            _pattern(e.key),
            e.value,
            [for (final m in _ph.allMatches(e.key)) int.parse(m[1]!)],
            e.key.replaceAll(_ph, '').length,
          ),
    ]..sort((x, y) => y.$4.compareTo(x.$4));
    for (final (re, out, order, glue) in tpl) {
      final m = re.firstMatch(en);
      if (m == null) continue;
      // «{0} in {1}» joins short names; a whole sentence that merely holds
      // «in» is not one, and must not come out half translated.
      if (glue <= 6 &&
          [for (var g = 1; g <= m.groupCount; g++) m[g]!].any(_long)) {
        continue;
      }
      return out
          .replaceAllMapped(_ph, (p) {
            // placeholder {n} is whichever group held {n} in the English key
            final g = order.indexOf(int.parse(p[1]!));
            return g >= 0 && g < m.groupCount ? m[g + 1]! : p[0]!;
          })
          .replaceAll('{{', '{')
          .replaceAll('}}', '}');
    }
    return null;
  }

  static bool _long(String s) => ' '.allMatches(s).length > 3;

  static RegExp _pattern(String key) {
    final b = StringBuffer('^');
    var last = 0;
    for (final m in _ph.allMatches(key)) {
      b.write(RegExp.escape(_unbrace(key.substring(last, m.start))));
      b.write('(.*?)');
      last = m.end;
    }
    b.write(RegExp.escape(_unbrace(key.substring(last))));
    b.write(r'$');
    return RegExp(b.toString(), dotAll: true);
  }

  static String _unbrace(String s) =>
      s.replaceAll('{{', '{').replaceAll('}}', '}');

  static const Map<Prayer, String> _enPrayerNames = {
    Prayer.fajr: 'Fajr',
    Prayer.sunrise: 'Sunrise',
    Prayer.dhuhr: 'Dhuhr',
    Prayer.asr: 'Asr',
    Prayer.maghrib: 'Maghrib',
    Prayer.isha: 'Isha',
  };

  static String prayer(Prayer p) =>
      isEn ? t(_enPrayerNames[p]!) : prayerNames[p]!;

  /// The stored city name is the Arabic key from `cities`; English UI shows
  /// its English name (GPS / manual names without a match pass through).
  static String city(String name) => isEn ? t(_enCities[name] ?? name) : name;

  static const _enCities = {
    'القاهرة': 'Cairo',
    'الجيزة': 'Giza',
    'البدرشين': 'Badrashin',
    'الإسكندرية': 'Alexandria',
    'المنصورة': 'Mansoura',
    'طنطا': 'Tanta',
    'الزقازيق': 'Zagazig',
    'بورسعيد': 'Port Said',
    'السويس': 'Suez',
    'الإسماعيلية': 'Ismailia',
    'الفيوم': 'Faiyum',
    'بني سويف': 'Beni Suef',
    'المنيا': 'Minya',
    'أسيوط': 'Asyut',
    'سوهاج': 'Sohag',
    'قنا': 'Qena',
    'الأقصر': 'Luxor',
    'أسوان': 'Aswan',
    'الغردقة': 'Hurghada',
    'شرم الشيخ': 'Sharm El Sheikh',
    'مكة المكرمة': 'Makkah',
    'المدينة المنورة': 'Madinah',
    'الرياض': 'Riyadh',
    'جدة': 'Jeddah',
    'دبي': 'Dubai',
    'أبوظبي': 'Abu Dhabi',
    'الكويت': 'Kuwait City',
    'الدوحة': 'Doha',
    'عمّان': 'Amman',
    'القدس': 'Jerusalem',
    'بيروت': 'Beirut',
    'بغداد': 'Baghdad',
    'الخرطوم': 'Khartoum',
    'طرابلس': 'Tripoli',
    'تونس': 'Tunis',
    'الجزائر': 'Algiers',
    'إسطنبول': 'Istanbul',
    'لندن': 'London',
    'باريس': 'Paris',
    'نيويورك': 'New York',
    'دمياط': 'Damietta',
    'كفر الشيخ': 'Kafr El Sheikh',
    'دمنهور': 'Damanhur',
    'بنها': 'Banha',
    'شبين الكوم': 'Shibin El Kom',
    'العريش': 'Arish',
    'مرسى مطروح': 'Marsa Matruh',
    'الخارجة': 'Kharga',
    'الدمام': 'Dammam',
    'الطائف': 'Taif',
    'أبها': 'Abha',
    'تبوك': 'Tabuk',
    'الشارقة': 'Sharjah',
    'المنامة': 'Manama',
    'مسقط': 'Muscat',
    'صنعاء': 'Sanaa',
    'عدن': 'Aden',
    'غزة': 'Gaza',
    'دمشق': 'Damascus',
    'حلب': 'Aleppo',
    'البصرة': 'Basra',
    'أربيل': 'Erbil',
    'بنغازي': 'Benghazi',
    'الرباط': 'Rabat',
    'مقديشو': 'Mogadishu',
    'أنقرة': 'Ankara',
    'جاكرتا': 'Jakarta',
    'كوالالمبور': 'Kuala Lumpur',
    'سنغافورة': 'Singapore',
    'إسلام آباد': 'Islamabad',
    'كراتشي': 'Karachi',
    'دكا': 'Dhaka',
    'برلين': 'Berlin',
    'مدريد': 'Madrid',
    'شيكاغو': 'Chicago',
    'تورونتو': 'Toronto',
    'سيدني': 'Sydney',
    'الدار البيضاء': 'Casablanca',
    'نواكشوط': 'Nouakchott',
  };

  /// The app language: the user's own pick, else the first of the device's
  /// languages (in its preference order) that AWBAH speaks; English when the
  /// device has none of them.
  static Locale resolve(
    String pref,
    Locale platform, {
    List<Locale> preferred = const [],
  }) {
    if (supports(pref)) return Locale(pref);
    for (final l in [platform, ...preferred]) {
      final c = l.languageCode.toLowerCase();
      if (supports(c)) return Locale(c);
    }
    return const Locale('en');
  }
}

const _east = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];

/// Applies the user's digit style (Settings.digits) to any text with numbers:
/// `arabic` → ٠١٢, `latin` → 012, `auto` → as written.
String digitsStyled(String s) {
  switch (Settings.I.digits) {
    case 'arabic':
      return s.replaceAllMapped(
        RegExp('[0-9]'),
        (m) => _east[m[0]!.codeUnitAt(0) - 48],
      );
    case 'latin':
      return s.replaceAllMapped(
        RegExp('[٠-٩]'),
        (m) => '${_east.indexOf(m[0]!)}',
      );
    default:
      return s;
  }
}
