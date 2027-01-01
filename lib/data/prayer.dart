import 'dart:math' as math;

import 'package:adhan/adhan.dart' as ad;
import 'package:hijri/hijri_calendar.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import 'days.dart';
import 'l10n.dart';
import 'settings.dart';

/// Prayer times computed on the device (no network), from the user's settings.
class DayTimes {
  DayTimes(this.date, this.times);
  final DateTime date;
  final Map<Prayer, DateTime> times;
}

class PrayerEngine {
  static final _cache = <String, DayTimes>{};
  static String _sig = '';
  static bool _timeZonesReady = false;

  /// T-111: the time zone of the chosen place; it names the country too.
  static String get zone => _location(Settings.I).name;

  static tz.Location _location(Settings s) {
    if (!_timeZonesReady) {
      // initializeTimeZones() resets tz.local to UTC, so only load the database
      // if nobody (Notify.init) has yet — otherwise the device zone set there is lost
      // and every time shows in UTC (seen in the web build, T-20).
      if (tz.timeZoneDatabase.locations.isEmpty) tzdata.initializeTimeZones();
      _timeZonesReady = true;
    }
    final id = s.timeZoneId;
    if (id != null) {
      try {
        return tz.getLocation(id);
      } catch (_) {
        // Older settings or an unknown city keep following the device zone.
      }
    }
    return tz.local;
  }

  /// The current instant expressed in the selected city's local time.
  static tz.TZDateTime now([Settings? settings]) =>
      tz.TZDateTime.from(DateTime.now(), _location(settings ?? Settings.I));

  /// Midnight at the selected city's current local date.
  static tz.TZDateTime todayDate([Settings? settings]) {
    final s = settings ?? Settings.I;
    final localNow = now(s);
    return tz.TZDateTime(
      _location(s),
      localNow.year,
      localNow.month,
      localNow.day,
    );
  }

  static Duration utcOffset([DateTime? at, Settings? settings]) {
    final s = settings ?? Settings.I;
    return tz.TZDateTime.from(
      at ?? DateTime.now(),
      _location(s),
    ).timeZoneOffset;
  }

  static ad.CalculationParameters _params(Settings s, DateTime day) {
    final m = ad.CalculationMethod.values.firstWhere(
      (e) => e.name == s.method,
      orElse: () => ad.CalculationMethod.egyptian,
    );
    final p = m.getParameters();
    if (m == ad.CalculationMethod.egyptian) {
      // Matched to AlMosaly (the most trusted Egyptian app) to the minute, checked against it on
      // 28 Nov 2026 in Badrashin: Fajr at 20° (not the textbook 19.5°), Isha 17.5°, and no extra
      // minute on Dhuhr (the adhan package adds +1). Times are rounded to the nearest minute.
      p.fajrAngle = 20;
      p.ishaAngle = 17.5;
      p.methodAdjustments = ad.PrayerAdjustments();
    }
    p.madhab = s.hanafiAsr ? ad.Madhab.hanafi : ad.Madhab.shafi;
    if (s.fajrAngle != null) p.fajrAngle = s.fajrAngle!;
    if (s.ishaAngle != null) {
      p.ishaAngle = s.ishaAngle;
      p.ishaInterval = 0;
    }
    if (s.ishaInterval > 0) p.ishaInterval = s.ishaInterval;
    // Umm al-Qura: isha is 120 minutes after maghrib during Ramadan
    if (s.method == 'umm_al_qura' &&
        s.ramadanIsha &&
        HijriCalendar.fromDate(day).hMonth == 9 &&
        p.ishaInterval > 0) {
      p.ishaInterval = 120;
    }
    final lat = s.lat.abs();
    p.highLatitudeRule = switch (s.highLat) {
      'seventh' => ad.HighLatitudeRule.seventh_of_the_night,
      'twilight' => ad.HighLatitudeRule.twilight_angle,
      'middle' => ad.HighLatitudeRule.middle_of_the_night,
      _ =>
        lat > 48
            ? ad.HighLatitudeRule.seventh_of_the_night
            : ad.HighLatitudeRule.middle_of_the_night,
    };
    if (p.highLatitudeRule == ad.HighLatitudeRule.twilight_angle) {
      p.ishaAngle ??= 17;
    }
    return p;
  }

  static ad.PrayerTimes _raw(DateTime day, Settings s) => ad.PrayerTimes.utc(
    ad.Coordinates(s.lat, s.lng),
    ad.DateComponents.from(DateTime.utc(day.year, day.month, day.day)),
    _params(s, day),
  );

  static DayTimes forDate(DateTime day, [Settings? settings]) {
    final s = settings ?? Settings.I;
    final location = _location(s);
    final cityNowOrDate = day is tz.TZDateTime
        ? day
        : (day.hour == 0 && day.minute == 0 && day.second == 0)
        ? tz.TZDateTime(location, day.year, day.month, day.day)
        : tz.TZDateTime.from(day, location);
    final localDay = tz.TZDateTime(
      location,
      cityNowOrDate.year,
      cityNowOrDate.month,
      cityNowOrDate.day,
    );
    final sig =
        '${s.lat},${s.lng},${s.timeZoneId},${s.method},${s.hanafiAsr},${s.offsets},${s.highLat},${s.fajrAngle},${s.ishaAngle},${s.ishaInterval},${s.ramadanIsha},${s.dstShift}';
    if (sig != _sig) {
      _cache.clear();
      _sig = sig;
    }
    final key = '${localDay.year}-${localDay.month}-${localDay.day}';
    final hit = _cache[key];
    if (hit != null) return hit;
    final pt = _raw(localDay, s);
    DateTime adj(DateTime t, Prayer p) => tz.TZDateTime.from(
      t,
      location,
    ).add(Duration(minutes: (s.offsets[p.name] ?? 0) + s.dstShift * 60));
    final r = DayTimes(localDay, {
      Prayer.fajr: adj(pt.fajr, Prayer.fajr),
      Prayer.sunrise: adj(pt.sunrise, Prayer.sunrise),
      Prayer.dhuhr: adj(pt.dhuhr, Prayer.dhuhr),
      Prayer.asr: adj(pt.asr, Prayer.asr),
      Prayer.maghrib: adj(pt.maghrib, Prayer.maghrib),
      Prayer.isha: adj(pt.isha, Prayer.isha),
    });
    if (_cache.length > 90) _cache.clear();
    _cache[key] = r;
    return r;
  }

  /// Middle of the night and the start of its last third (from maghrib to the next fajr).
  static (DateTime, DateTime) night(DateTime day) {
    final t = forDate(day).times;
    final nextFajr = forDate(day.plusDays(1)).times[Prayer.fajr]!;
    final len = nextFajr.difference(t[Prayer.maghrib]!);
    return (
      t[Prayer.maghrib]!.add(len ~/ 2),
      t[Prayer.maghrib]!.add(len * 2 ~/ 3),
    );
  }

  static DayTimes today() => forDate(todayDate());

  /// The next obligatory prayer (sunrise excluded) and its time; rolls over to tomorrow's Fajr.
  static (Prayer, DateTime) next([DateTime? now]) {
    final n = now == null
        ? PrayerEngine.now()
        : tz.TZDateTime.from(now, _location(Settings.I));
    final t = forDate(n).times;
    for (final p in [
      Prayer.fajr,
      Prayer.dhuhr,
      Prayer.asr,
      Prayer.maghrib,
      Prayer.isha,
    ]) {
      if (t[p]!.isAfter(n)) return (p, t[p]!);
    }
    final tm = forDate(n.plusDays(1)).times;
    return (Prayer.fajr, tm[Prayer.fajr]!);
  }

  /// The prayer whose time has most recently started (null before Fajr).
  static Prayer? current([DateTime? now]) {
    final n = now == null
        ? PrayerEngine.now()
        : tz.TZDateTime.from(now, _location(Settings.I));
    final t = forDate(n).times;
    Prayer? cur;
    for (final p in [
      Prayer.fajr,
      Prayer.dhuhr,
      Prayer.asr,
      Prayer.maghrib,
      Prayer.isha,
    ]) {
      if (!t[p]!.isAfter(n)) cur = p;
    }
    return cur;
  }

  static double qibla([Settings? settings]) {
    final s = settings ?? Settings.I;
    return ad.Qibla(ad.Coordinates(s.lat, s.lng)).direction;
  }

  /// Great-circle distance to the Kaaba in km.
  static double distanceToMakkah([Settings? settings]) {
    final s = settings ?? Settings.I;
    const lat2 = 21.4225, lng2 = 39.8262;
    const r = 6371.0;
    double rad(double d) => d * math.pi / 180;
    final dLat = rad(lat2 - s.lat), dLng = rad(lng2 - s.lng);
    final a =
        math.pow(math.sin(dLat / 2), 2) +
        math.cos(rad(s.lat)) *
            math.cos(rad(lat2)) *
            math.pow(math.sin(dLng / 2), 2);
    return 2 * r * math.asin(math.sqrt(a));
  }
}

String fmtTime(DateTime t) {
  final h = t.hour % 12 == 0 ? 12 : t.hour % 12;
  final m = t.minute.toString().padLeft(2, '0');
  return digitsStyled(
    '$h:$m ${t.hour < 12 ? L10n.tr('ص', 'AM') : L10n.tr('م', 'PM')}',
  );
}

/// Arabic ص/م with plain digits — for widgets, the watch and the Arabic
/// notification texts, which format digits on their own side.
String fmtTimeAr(DateTime t) {
  final h = t.hour % 12 == 0 ? 12 : t.hour % 12;
  return '$h:${t.minute.toString().padLeft(2, '0')} ${t.hour < 12 ? 'ص' : 'م'}';
}

String two(int n) => n.toString().padLeft(2, '0');

const _gMonths = [
  'يناير',
  'فبراير',
  'مارس',
  'أبريل',
  'مايو',
  'يونيو',
  'يوليو',
  'أغسطس',
  'سبتمبر',
  'أكتوبر',
  'نوفمبر',
  'ديسمبر',
];
const _wd = [
  'الاثنين',
  'الثلاثاء',
  'الأربعاء',
  'الخميس',
  'الجمعة',
  'السبت',
  'الأحد',
];
const _hMonths = [
  'محرم',
  'صفر',
  'ربيع الأول',
  'ربيع الآخر',
  'جمادى الأولى',
  'جمادى الآخرة',
  'رجب',
  'شعبان',
  'رمضان',
  'شوال',
  'ذو القعدة',
  'ذو الحجة',
];

String gregorianLabel(DateTime d) =>
    '${_wd[d.weekday - 1]} ${d.day} ${_gMonths[d.month - 1]}';
String gregorianFull(DateTime d) =>
    '${d.day} ${_gMonths[d.month - 1]} ${d.year}';
String weekday(DateTime d) => _wd[d.weekday - 1];

String hijriLabel(DateTime d, {int adjust = 0}) {
  final h = HijriCalendar.fromDate(d.plusDays(adjust));
  return '${h.hDay} ${_hMonths[h.hMonth - 1]} ${h.hYear}';
}

bool isFriday(DateTime d) => d.weekday == DateTime.friday;

String prayerLabel(Prayer p, DateTime day) =>
    p == Prayer.dhuhr && isFriday(day) ? 'الجمعة' : prayerNames[p]!;

// ── Interface variants: follow the app language. The Arabic-only helpers above
// stay as they are for the native widgets / Wear data, which render Arabic faces.
const _enGMonths = [
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];
const _enWd = [
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
  'Sunday',
];
const _enHMonths = [
  'Muharram',
  'Safar',
  'Rabi al-Awwal',
  'Rabi al-Akhir',
  'Jumada al-Ula',
  'Jumada al-Akhirah',
  'Rajab',
  'Shaban',
  'Ramadan',
  'Shawwal',
  'Dhu al-Qadah',
  'Dhu al-Hijjah',
];

String uiWeekday(DateTime d) =>
    L10n.isEn ? L10n.t(_enWd[d.weekday - 1]) : weekday(d);
String uiGregorianFull(DateTime d) => L10n.isEn
    ? '${L10n.t(_enGMonths[d.month - 1])} ${d.day}, ${d.year}'
    : gregorianFull(d);
String uiGregorianLabel(DateTime d) => L10n.isEn
    ? L10n.t(
        '${L10n.t(_enWd[d.weekday - 1])}, ${L10n.t(_enGMonths[d.month - 1])} ${d.day}',
      )
    : gregorianLabel(d);
String uiHijriLabel(DateTime d, {int adjust = 0}) {
  if (!L10n.isEn) return hijriLabel(d, adjust: adjust);
  final h = HijriCalendar.fromDate(d.plusDays(adjust));
  return L10n.t('${h.hDay} ${L10n.t(_enHMonths[h.hMonth - 1])} ${h.hYear} AH');
}

/// Weekday names Monday…Sunday and Gregorian month names, in the app language (the watch's date line).
List<String> uiWeekdayNames() => [
  for (var i = 0; i < 7; i++) L10n.isEn ? L10n.t(_enWd[i]) : _wd[i],
];
List<String> uiMonthNames() => [
  for (var i = 0; i < 12; i++) L10n.isEn ? L10n.t(_enGMonths[i]) : _gMonths[i],
];

/// The Hijri month's name in the app language (Arabic stays as it was).
String uiHijriMonth(int month) {
  final i = (month - 1).clamp(0, 11);
  return L10n.isEn ? L10n.t(_enHMonths[i]) : _hMonths[i];
}

/// A time for the home-screen widgets: «5:12 ص» in Arabic, «5:12 AM» (translated) otherwise.
/// Digits stay ASCII: the widgets put them in the language's own digits.
String fmtTimeUi(DateTime t) {
  if (!L10n.isEn) return fmtTimeAr(t);
  final h = t.hour % 12 == 0 ? 12 : t.hour % 12;
  return '$h:${t.minute.toString().padLeft(2, '0')} ${L10n.t(t.hour < 12 ? 'AM' : 'PM')}';
}

String uiPrayerLabel(Prayer p, DateTime day) => !L10n.isEn
    ? prayerLabel(p, day)
    : (p == Prayer.dhuhr && isFriday(day) ? L10n.t("Jumu'ah") : L10n.prayer(p));
