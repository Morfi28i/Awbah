import 'package:hijri/hijri_calendar.dart';

import 'l10n.dart';
import 'quran.dart' show sepAr, uiDigits;

/// Established, authentic virtue metadata for blessed Hijri months (Qur'an & Sahih Sunnah only).
class HijriMonthVirtue {
  const HijriMonthVirtue({
    required this.month,
    required this.nameAr,
    required this.nameEn,
    required this.badgeAr,
    required this.badgeEn,
    required this.virtueAr,
    required this.virtueEn,
    required this.sourceAr,
    required this.sourceEn,
  });

  final int month;
  final String nameAr;
  final String nameEn;
  final String badgeAr;
  final String badgeEn;
  final String virtueAr;
  final String virtueEn;
  final String sourceAr;
  final String sourceEn;

  String get name => L10n.tr(nameAr, nameEn);
  String get badge => L10n.tr(badgeAr, badgeEn);
  String get virtue => L10n.tr(virtueAr, virtueEn);
  String get source => L10n.tr(sourceAr, sourceEn);
}

/// Resolved Hijri highlight for a given date: either the current month itself
/// has an established virtue, or the nearest upcoming blessed month is previewed.
class HijriMonthHighlight {
  const HijriMonthHighlight({
    required this.info,
    required this.isCurrent,
    this.daysUntil = 0,
    this.nextBlessed,
  });

  final HijriMonthVirtue info;
  final bool isCurrent;
  final int daysUntil;
  final HijriMonthVirtue? nextBlessed;
}

const blessedHijriMonths = <int, HijriMonthVirtue>{
  1: HijriMonthVirtue(
    month: 1,
    nameAr: 'المحرّم',
    nameEn: 'Muharram',
    badgeAr: 'من الأشهر الحُرُم',
    badgeEn: 'Sacred Month',
    virtueAr: 'أفضل الصيام بعد رمضان شهر الله المحرم، وفيه يوم عاشوراء.',
    virtueEn:
        'The best fast after Ramadan is in Allah’s month al-Muharram, which includes Ashura.',
    sourceAr: 'صحيح مسلم · التوبة: ٣٦',
    sourceEn: 'Sahih Muslim · At-Tawbah 36',
  ),
  7: HijriMonthVirtue(
    month: 7,
    nameAr: 'رجب',
    nameEn: 'Rajab',
    badgeAr: 'من الأشهر الحُرُم',
    badgeEn: 'Sacred Month',
    virtueAr: 'من الأشهر الحُرُم الأربعة التي عظّمها الله ونهى فيها عن الظلم.',
    virtueEn:
        'One of the four Sacred Months honored by Allah where wrongdoing is especially grave.',
    sourceAr: 'سورة التوبة · آية ٣٦',
    sourceEn: 'Surah At-Tawbah · 36',
  ),
  8: HijriMonthVirtue(
    month: 8,
    nameAr: 'شعبان',
    nameEn: 'Sha’ban',
    badgeAr: 'تُرفع فيه الأعمال',
    badgeEn: 'Deeds Raised',
    virtueAr:
        'شهر يغفل الناس عنه، تُرفع فيه الأعمال إلى رب العالمين، ويُستحب فيه الصيام.',
    virtueEn:
        'A month deeds are raised to the Lord of the worlds, when the Prophet ﷺ fasted often.',
    sourceAr: 'رواه النسائي وحسّنه الألباني',
    sourceEn: 'An-Nasa’i (Hasan)',
  ),
  9: HijriMonthVirtue(
    month: 9,
    nameAr: 'رمضان',
    nameEn: 'Ramadan',
    badgeAr: 'شهر القرآن',
    badgeEn: 'Month of the Qur’an',
    virtueAr:
        'شهر أُنزل فيه القرآن، تُفتح فيه أبواب الجنة وفيه ليلة خير من ألف شهر.',
    virtueEn:
        'The month of the Qur’an, opened gates of Paradise, and a night better than a thousand months.',
    sourceAr: 'البقرة: ١٨٥ · متفق عليه',
    sourceEn: 'Al-Baqarah 185 · Bukhari & Muslim',
  ),
  10: HijriMonthVirtue(
    month: 10,
    nameAr: 'شوّال',
    nameEn: 'Shawwal',
    badgeAr: 'ستّ من شوّال',
    badgeEn: 'Six of Shawwal',
    virtueAr:
        'أول أشهر الحج، ومن صام رمضان ثم أتبعه ستّاً من شوّال كان كصيام الدهر.',
    virtueEn:
        'Whoever fasts Ramadan and follows it with six days of Shawwal is as if fasting a lifetime.',
    sourceAr: 'صحيح مسلم · البقرة: ١٩٧',
    sourceEn: 'Sahih Muslim · Al-Baqarah 197',
  ),
  11: HijriMonthVirtue(
    month: 11,
    nameAr: 'ذو القعدة',
    nameEn: 'Dhul-Qi’dah',
    badgeAr: 'من الأشهر الحُرُم',
    badgeEn: 'Sacred Month',
    virtueAr: 'أحد الأشهر الحُرُم الأربعة، ومن أشهر الحج المعلومات.',
    virtueEn: 'One of the four Sacred Months and among the appointed months of Hajj.',
    sourceAr: 'التوبة: ٣٦ · البقرة: ١٩٧',
    sourceEn: 'At-Tawbah 36 · Al-Baqarah 197',
  ),
  12: HijriMonthVirtue(
    month: 12,
    nameAr: 'ذو الحجة',
    nameEn: 'Dhul-Hijjah',
    badgeAr: 'عشر ذي الحجة',
    badgeEn: 'Sacred Month',
    virtueAr:
        'العشر الأوائل أعظم أيام الدنيا للعمل الصالح، وفيه يوم عرفة والنحر.',
    virtueEn:
        'Its first ten days are the greatest days for righteous deeds, holding Arafah and Sacrifice.',
    sourceAr: 'صحيح البخاري · صحيح مسلم',
    sourceEn: 'Bukhari & Muslim',
  ),
};

HijriCalendar _hijriFor(DateTime date, int adjust) =>
    HijriCalendar.fromDate(date.add(Duration(days: adjust)));

/// Returns the current blessed Hijri month if active, otherwise the nearest
/// upcoming blessed Hijri month with the number of days remaining until day 1.
HijriMonthHighlight? hijriMonthHighlight(DateTime date, {int adjust = 0}) {
  final today = _hijriFor(date, adjust);
  final cur = blessedHijriMonths[today.hMonth];
  if (cur != null) {
    HijriMonthVirtue? next;
    if (today.hDay >= 25) {
      next = blessedHijriMonths[(today.hMonth % 12) + 1];
    }
    return HijriMonthHighlight(info: cur, isCurrent: true, nextBlessed: next);
  }
  for (var offset = 1; offset <= 190; offset++) {
    final probe = _hijriFor(date.add(Duration(days: offset)), adjust);
    final hit = blessedHijriMonths[probe.hMonth];
    if (hit != null && probe.hDay == 1) {
      return HijriMonthHighlight(
        info: hit,
        isCurrent: false,
        daysUntil: offset,
      );
    }
  }
  return null;
}

/// Formats remaining days until the next blessed Hijri month in Arabic or English.
String hijriDaysUntilLabel(int days) {
  if (days <= 0) return L10n.tr('اليوم', 'Today');
  if (days == 1) return L10n.tr('غداً', 'Tomorrow');
  if (L10n.isEn) return 'in $days days';
  return sepAr('بعد ${uiDigits(days)} ${days <= 10 ? 'أيام' : 'يوماً'}');
}
