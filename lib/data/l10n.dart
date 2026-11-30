import 'dart:ui';

import 'settings.dart';

/// Lightweight bilingual localization (Arabic / English) with automatic device
/// locale detection and manual override via [Settings.appLocale].
class L10n {
  L10n._();

  static bool isEn = false;

  static void sync(Locale l) => isEn = l.languageCode.toLowerCase() != 'ar';

  static TextDirection get direction => isEn ? TextDirection.ltr : TextDirection.rtl;

  static String tr(String ar, String en) => isEn ? en : ar;

  static const Map<Prayer, String> _enPrayerNames = {
    Prayer.fajr: 'Fajr',
    Prayer.sunrise: 'Sunrise',
    Prayer.dhuhr: 'Dhuhr',
    Prayer.asr: 'Asr',
    Prayer.maghrib: 'Maghrib',
    Prayer.isha: 'Isha',
  };

  static String prayer(Prayer p) => isEn ? _enPrayerNames[p]! : prayerNames[p]!;

  static Locale resolve(String pref, Locale platform) => switch (pref) {
        'ar' => const Locale('ar'),
        'en' => const Locale('en'),
        _ => platform.languageCode.toLowerCase() == 'en' ? const Locale('en') : const Locale('ar'),
      };
}
