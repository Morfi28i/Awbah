import 'dart:math' as math;

import '../data/days.dart';
import '../data/astro.dart';

import 'package:hijri/hijri_calendar.dart';

import '../data/adhkar.dart';
import '../data/hijri_virtues.dart';
import '../data/neighbour_feasts.dart';
import '../data/l10n.dart';
import '../data/notify_pool.dart';
import '../data/prayer.dart';
import '../data/salawat.dart';
import '../data/settings.dart';
import 'muhasabah.dart';

/// What kind of reminder. The order is the priority when a day has more than the cap.
enum PingKind {
  eclipse,
  occasion,
  morning,
  evening,
  kahf,
  wird,
  fridayHour,
  whiteDays,
  dhikr,
  salawat,
  night,
  reflection,
}

/// One calm, non-adhan reminder the planner decided to send.
class Ping {
  Ping(
    this.kind,
    this.when,
    this.title,
    this.body, {
    this.big,
    required this.payload,
    this.actions = const [],
  });
  final PingKind kind;
  DateTime when;
  final String title;
  final String body;

  /// The full text for the expanded notification (and the watch, which shows it whole).
  final String? big;
  final String payload;

  /// (id, label) buttons, handled in the background.
  final List<(String, String)> actions;
}

/// The khatma's state for the day, so the wird reminder is skipped once it's read.
class WirdState {
  const WirdState({
    required this.active,
    required this.leftToday,
    required this.target,
  });
  final bool active;
  final int leftToday;
  final int target;
}

/// The one place that decides which reminders go out and when. Rules:
/// - nothing but the adhan between [Settings.quietFrom] and Fajr;
/// - at most [Settings.dailyCap] reminders a day, by priority (occasions first);
/// - never two reminders within 30 minutes of each other, or within 10 minutes of an adhan;
/// - nothing already done today (adhkar read, wird finished);
/// - each category has its own switch.
class Planner {
  static const gap = Duration(minutes: 30);

  /// T-11: short, authentic adhkar for the periodic reminder, in turn.
  static const dhikrPool = [
    'سبحان الله وبحمده، سبحان الله العظيم',
    'لا إله إلا الله وحده لا شريك له، له الملك وله الحمد، وهو على كل شيء قدير',
    'أستغفر الله وأتوب إليه',
    'اللهم صلِّ وسلِّم على نبينا محمد',
    'لا حول ولا قوة إلا بالله',
    'سبحان الله، والحمد لله، ولا إله إلا الله، والله أكبر',
    'حسبي الله لا إله إلا هو، عليه توكلت، وهو رب العرش العظيم',
    'رب اغفر لي وتب عليّ، إنك أنت التواب الرحيم',
  ];

  /// Diversified spiritual reminders: Qur'an virtues, warning against forsaking
  /// the Qur'an, virtues of Dhikr, and sending Salawat — each with verified proof.
  static const List<
    ({
      String titleAr,
      String titleEn,
      String body,
      String proof,
      String payload,
    })
  >
  reflections = [
    (
      titleAr: 'فضل قراءة القرآن',
      titleEn: 'Virtue of reading the Qur’an',
      body: '«اقرءوا القرآن فإنه يأتي يوم القيامة شفيعاً لأصحابه»',
      proof: '«اقْرَءُوا الْقُرْآنَ فَإِنَّهُ يَأْتِي يَوْمَ الْقِيَامَةِ شَفِيعًا لِأَصْحَابِهِ»\nرواه مسلم (٨٠٤)، افتح وردك ولو صفحة واحدة اليوم',
      payload: 'quran',
    ),
    (
      titleAr: 'تنبيه: لا تهجر القرآن',
      titleEn: 'Reminder: Do not forsake the Qur’an',
      body: '﴿وَقَالَ الرَّسُولُ يَا رَبِّ إِنَّ قَوْمِي اتَّخَذُوا هَٰذَا الْقُرْآنَ مَهْجُورًا﴾',
      proof: '﴿وَقَالَ الرَّسُولُ يَا رَبِّ إِنَّ قَوْمِي اتَّخَذُوا هَٰذَا الْقُرْآنَ مَهْجُورًا﴾ [الفرقان: ٣٠]\n«تَعَاهَدُوا الْقُرْآنَ، فَوَالَّذِي نَفْسِي بِيَدِهِ لَهُوَ أَشَدُّ تَفَصِّيًا مِنَ الْإِبِلِ فِي عُقُلِهَا» (متفق عليه)',
      payload: 'quran',
    ),
    (
      titleAr: 'فضل الذكر وثوابه',
      titleEn: 'Virtue of remembering Allah',
      body: '«مَثَلُ الَّذِي يَذْكُرُ رَبَّهُ وَالَّذِي لَا يَذْكُرُ رَبَّهُ مَثَلُ الْحَيِّ وَالْمَيِّتِ»',
      proof: '«مَثَلُ الَّذِي يَذْكُرُ رَبَّهُ وَالَّذِي لَا يَذْكُرُ رَبَّهُ مَثَلُ الْحَيِّ وَالْمَيِّتِ»\nصحيح البخاري (٦٤٠٧)، رطّب لسانك بالذكر الآن',
      payload: 'adhkar',
    ),
    (
      titleAr: 'أجر الحرف الواحد من القرآن',
      titleEn: 'Reward of every letter of the Qur’an',
      body: '«مَنْ قَرَأَ حَرْفًا مِنْ كِتَابِ اللَّهِ فَلَهُ بِهِ حَسَنَةٌ، وَالْحَسَنَةُ بِعَشْرِ أَمْثَالِهَا»',
      proof: '«مَنْ قَرَأَ حَرْفًا مِنْ كِتَابِ اللَّهِ فَلَهُ بِهِ حَسَنَةٌ، وَالْحَسَنَةُ بِعَشْرِ أَمْثَالِهَا»\nرواه الترمذي (٢٩١٠) وقال: حديث حسن صحيح غريب',
      payload: 'quran',
    ),
    (
      titleAr: 'خطر الغفلة وهجر التلاوة',
      titleEn: 'Guard your heart from neglecting the Qur’an',
      body: '«الْمَاهِرُ بِالْقُرْآنِ مَعَ السَّفَرَةِ الْكِرَامِ الْبَرَرَةِ»',
      proof: '«الْمَاهِرُ بِالْقُرْآنِ مَعَ السَّفَرَةِ الْكِرَامِ الْبَرَرَةِ، وَالَّذِي يَقْرَأُ الْقُرْآنَ وَيَتَتَعْتَعُ فِيهِ وَهُوَ عَلَيْهِ شَاقٌّ لَهُ أَجْرَانِ»\nمتفق عليه: البخاري (٤٩٣٧) ومسلم (٧٩٨)',
      payload: 'quran',
    ),
    (
      titleAr: 'فضل التسبيح المائة',
      titleEn: 'Virtue of SubhanAllah wa bihamdihi',
      body: '«مَنْ قَالَ سُبْحَانَ اللَّهِ وَبِحَمْدِهِ مِائَةَ مَرَّةٍ حُطَّتْ خَطَايَاهُ»',
      proof: '«مَنْ قَالَ سُبْحَانَ اللَّهِ وَبِحَمْدِهِ فِي يَوْمٍ مِائَةَ مَرَّةٍ حُطَّتْ خَطَايَاهُ وَإِنْ كَانَتْ مِثْلَ زَبَدِ الْبَحْرِ»\nمتفق عليه: البخاري (٦٤٠٥) ومسلم (٢٦٩١)',
      payload: 'adhkar',
    ),
    (
      titleAr: 'فضل الصلاة على النبي ﷺ',
      titleEn: 'Virtue of sending Salawat upon the Prophet ﷺ',
      body:
          '«مَنْ صَلَّى عَلَيَّ صَلَاةً صَلَّى اللَّهُ عَلَيْهِ بِهَا عَشْرًا»',
      proof: '«مَنْ صَلَّى عَلَيَّ صَلَاةً وَاحِدَةً صَلَّى اللَّهُ عَلَيْهِ بِهَا عَشْرًا»\nصحيح مسلم (٤٠٨)، اللهم صلِّ وسلِّم على نبينا محمد',
      payload: 'adhkar',
    ),
    (
      titleAr: 'السابقون بالذكر',
      titleEn: 'The foremost in remembrance',
      body: '«سَبَقَ الْمُفَرِّدُونَ: الذَّاكِرُونَ اللَّهَ كَثِيرًا وَالذَّاكِرَاتُ»',
      proof: '«سَبَقَ الْمُفَرِّدُونَ: الذَّاكِرُونَ اللَّهَ كَثِيرًا وَالذَّاكِرَاتُ»\nصحيح مسلم (٢٦٧٦)، ﴿أَلَا بِذِكْرِ اللَّهِ تَطْمَئِنُّ الْقُلُوبُ﴾',
      payload: 'adhkar',
    ),
    (
      titleAr: 'الصالح العام وإماطة الأذى',
      titleEn: 'Public care & removing harm',
      body: '«الْإِيمَانُ بِضْعٌ وَسَبْعُونَ شُعْبَةً... وَأَدْنَاهَا إِمَاطَةُ الْأَذَى عَنِ الطَّرِيقِ»',
      proof: '«الْإِيمَانُ بِضْعٌ وَسَبْعُونَ شُعْبَةً... وَأَدْنَاهَا إِمَاطَةُ الْأَذَى عَنِ الطَّرِيقِ»\nصحيح مسلم (٣٥)، احفظ نظافة بيتك وطريقك والناس من حولك',
      payload: 'adhkar',
    ),
    (
      titleAr: 'برّ الوالدين وجبر الخواطر',
      titleEn: 'Honoring parents & helping people',
      body: '﴿وَقُل رَّبِّ ارْحَمْهُمَا كَمَا رَبَّيَانِي صَغِيرًا﴾',
      proof: '﴿وَقُل رَّبِّ ارْحَمْهُمَا كَمَا رَبَّيَانِي صَغِيرًا﴾ [الإسراء: ٢٤]\nوتفقّد والديك وجيرانك بالكلمة الطيبة والدعاء بظهر الغيب',
      payload: 'dua',
    ),
  ];

  /// T-11: a short dhikr or spiritual reflection every [Settings.dhikrEvery] minutes,
  /// from half an hour after Fajr until quiet hours, never within 10 minutes of an adhan.
  /// Not counted in the daily cap: the user asked for this rhythm explicitly. [max] keeps
  /// the OS queue small (iOS holds 64 pending notifications in all).
  static List<Ping> dhikrPings({
    required DateTime now,
    Settings? settings,
    int hours = 36,
    int max = 40,
  }) {
    final s = settings ?? Settings.I;
    final out = <Ping>[];
    final every = s.effectiveDhikrEvery;
    if (every <= 0) return out;
    final step = Duration(minutes: every);
    final end = now.add(Duration(hours: hours));
    var n =
        now.millisecondsSinceEpoch ~/
        step.inMilliseconds; // stable rotation through the pool
    for (var d = 0; d < 3 && out.length < max; d++) {
      final day = DateTime(now.year, now.month, now.day).plusDays(d);
      final t = PrayerEngine.forDate(day, s).times;
      final adhans = [
        t[Prayer.fajr]!,
        t[Prayer.dhuhr]!,
        t[Prayer.asr]!,
        t[Prayer.maghrib]!,
        t[Prayer.isha]!,
      ];
      final quietStart = DateTime(
        day.year,
        day.month,
        day.day,
      ).add(Duration(minutes: s.quietFrom));
      for (
        var w = adhans.first.add(const Duration(minutes: 30));
        w.isBefore(quietStart) && out.length < max;
        w = w.add(step)
      ) {
        if (!w.isAfter(now) || w.isAfter(end)) continue;
        if (adhans.any((a) => w.difference(a).inMinutes.abs() < 10)) continue;
        final slot = n++;
        // T-61: one reflection in four, the rest from the varied pool
        if (slot % 4 == 3) {
          final r = reflections[(slot ~/ 4) % reflections.length];
          out.add(
            Ping(
              PingKind.dhikr,
              w,
              L10n.tr(r.titleAr, r.titleEn),
              r.body,
              big: r.proof,
              payload: r.payload,
            ),
          );
        } else {
          // T-61: a varied rotation (adhkar, duas, Qur'anic duas, virtues,
          // the morning / evening adhkar in their time, the blessed season)
          final it = notifPick(
            slot - (slot + 1) ~/ 4,
            w,
            morning: w.isBefore(t[Prayer.dhuhr]!),
            evening: !w.isBefore(t[Prayer.asr]!),
            adjust: s.hijriAdjust,
          );
          out.add(
            Ping(
              PingKind.dhikr,
              w,
              it.title,
              it.text,
              big: it.big,
              payload: it.payload,
            ),
          );
        }
      }
    }
    return out;
  }

  /// T-42: the separate «الصلاة على النبي ﷺ» reminder — every [Settings.salawatEvery]
  /// minutes inside the user's window, never in quiet hours or before Fajr,
  /// never within 10 minutes of an adhan; twice as often on Friday if chosen.
  static List<Ping> salawatPings({
    required DateTime now,
    Settings? settings,
    int hours = 36,
    int max = 40,
  }) {
    final s = settings ?? Settings.I;
    final out = <Ping>[];
    final every = s.salawatEvery;
    if (every <= 0) return out;
    final end = now.add(Duration(hours: hours));
    var n =
        now.millisecondsSinceEpoch ~/ Duration(minutes: every).inMilliseconds;
    for (var d = 0; d < 3 && out.length < max; d++) {
      final day = DateTime(now.year, now.month, now.day).plusDays(d);
      final friday = day.weekday == DateTime.friday && s.salawatFriday;
      final step = Duration(
        // T-48: halve on Friday only when that still leaves ≥ 5 minutes
        // (clamp(5, every) threw for the new 1–4 minute intervals)
        minutes: friday && every >= 10 ? every ~/ 2 : every,
      );
      final t = PrayerEngine.forDate(day, s).times;
      final adhans = [
        t[Prayer.fajr]!,
        t[Prayer.dhuhr]!,
        t[Prayer.asr]!,
        t[Prayer.maghrib]!,
        t[Prayer.isha]!,
      ];
      final from = day.add(Duration(minutes: s.salawatFrom));
      final to = day.add(Duration(minutes: s.salawatTo));
      final quiet = day.add(Duration(minutes: s.quietFrom));
      final stop = to.isBefore(quiet) ? to : quiet;
      // offset by 7 minutes so it never lands on the same minute as a dhikr ping
      for (
        var w = from.add(const Duration(minutes: 7));
        w.isBefore(stop) && out.length < max;
        w = w.add(step)
      ) {
        if (!w.isAfter(now) || w.isAfter(end)) continue;
        if (w.isBefore(adhans.first)) continue;
        if (adhans.any((a) => w.difference(a).inMinutes.abs() < 10)) continue;
        final (body, big) = salawatText(n++);
        out.add(
          Ping(
            PingKind.salawat,
            w,
            L10n.tr('صلِّ على النبي ﷺ', 'Send blessings on the Prophet ﷺ'),
            body,
            big: big,
            payload: 'salawat',
          ),
        );
      }
    }
    return out;
  }

  /// The wording + virtue of the [slot]-th salawat reminder (body, expanded text).
  static (String, String) salawatText(int slot) {
    final f = salawatForms[slot % salawatForms.length];
    final v = salawatVirtues[slot % salawatVirtues.length];
    return (
      L10n.tr(f.ar, f.en),
      L10n.tr(
        '${f.ar}${f.source.isEmpty ? '' : '\n(${f.source})'}\n\n${v.ar}\n${v.source}',
        '${f.en}\n\n${v.en} (${v.source})',
      ),
    );
  }

  /// Every distinct salawat text, for the native Android chain to rotate through.
  static List<(String, String)> salawatTexts() {
    final n = salawatForms.length * salawatVirtues.length;
    return [for (var i = 0; i < n.clamp(1, 60); i++) salawatText(i)];
  }

  static List<Ping> plan({
    required DateTime now,
    int days = 10,
    Settings? settings,
    WirdState? wird,
  }) {
    final s = settings ?? Settings.I;
    final out = <Ping>[];
    for (var d = 0; d < days; d++) {
      final day = DateTime(now.year, now.month, now.day).plusDays(d);
      out.addAll(
        _day(
          day,
          now,
          s,
          d == 0
              ? wird
              : (wird == null
                    ? null
                    : WirdState(
                        active: wird.active,
                        leftToday: wird.target,
                        target: wird.target,
                      )),
        ),
      );
    }
    if (s.eclipseReminder) out.addAll(eclipsePings(now, s));
    if (s.nightReminder) out.addAll(nightPings(now, s, days: days));
    out.addAll(
      reflectionPings(now, s, days: days, avoid: [for (final p in out) p.when]),
    );
    out.sort((a, b) => a.when.compareTo(b.when));
    return out;
  }

  /// T-86: «محاسبة النفس» keeps asking from a quarter of an hour after Isha,
  /// every [Settings.reflectEvery] minutes until quiet hours, and stops as soon
  /// as that night is done ([Muhasabah]). A late Isha still gets one. Outside the
  /// daily cap: the owner asked for this rhythm. Later nights carry three each,
  /// so a phone whose app stays closed is still asked and the queue stays small.
  static List<Ping> reflectionPings(
    DateTime now,
    Settings s, {
    int days = 10,
    int perNight = 16,
    List<DateTime> avoid = const [],
  }) {
    final out = <Ping>[];
    final today = DateTime(now.year, now.month, now.day);
    for (var d = 0; d < days; d++) {
      final day = today.plusDays(d);
      if (Muhasabah.I.doneOn(Settings.dayKey(day))) continue;
      final first = PrayerEngine.forDate(
        day,
        s,
      ).times[Prayer.isha]!.add(const Duration(minutes: 15));
      final quiet = day.add(Duration(minutes: s.quietFrom));
      final most = d == 0 ? perNight : math.min(3, perNight);
      for (var i = 0, n = 0; n < most; i++) {
        final at = first.add(Duration(minutes: i * s.reflectEvery));
        if (i > 0 && !at.isBefore(quiet)) break;
        if (i > 0 && avoid.any((a) => a.difference(at).inMinutes.abs() < 10)) {
          continue;
        }
        n++;
        if (!at.isAfter(now)) continue;
        out.add(
          Ping(
            PingKind.reflection,
            at,
            L10n.tr('محاسبة النفس', 'Nightly self-reflection'),
            switch (i % 3) {
              0 => L10n.tr(
                'خمس أسئلة ودقيقة هدوء قبل النوم',
                'Five questions and a quiet minute before sleep',
              ),
              1 => L10n.tr(
                'محاسبة الليلة لسه مستنياك',
                'Tonight’s reflection is still waiting for you',
              ),
              _ => L10n.tr(
                'قبل ما تنام، راجع يومك مع نفسك',
                'Before you sleep, look back over your day',
              ),
            },
            big: '﴿وَلْتَنظُرْ نَفْسٌ مَّا قَدَّمَتْ لِغَدٍ﴾ [الحشر: ١٨]',
            payload: 'muhasabah',
          ),
        );
      }
    }
    return out;
  }

  /// T-79: the night prayer, as the last third of the night begins (from
  /// maghrib to the next fajr). Off until chosen, so it rings in quiet hours.
  static List<Ping> nightPings(DateTime now, Settings s, {int days = 10}) {
    final out = <Ping>[];
    final today = DateTime(now.year, now.month, now.day);
    // the night that began yesterday may still have its last third ahead
    for (var d = -1; d < days; d++) {
      final day = today.plusDays(d);
      final at = PrayerEngine.night(day).$2;
      if (!at.isAfter(now)) continue;
      final fajr = fmtTimeUi(
        PrayerEngine.forDate(day.plusDays(1), s).times[Prayer.fajr]!,
      );
      out.add(
        Ping(
          PingKind.night,
          at,
          L10n.tr('بدأ الثلث الأخير من الليل', 'The last third of the night'),
          L10n.tr(
            'وقت القيام والدعاء والاستغفار، والفجر $fajr',
            'Time for night prayer and dua. Fajr is at $fajr',
          ),
          big: [
            L10n.tr(
              '«يَنْزِلُ رَبُّنَا كُلَّ لَيْلَةٍ إِلَى السَّمَاءِ الدُّنْيَا حِينَ يَبْقَى ثُلُثُ اللَّيْلِ الْآخِرُ يَقُولُ: مَنْ يَدْعُونِي فَأَسْتَجِيبَ لَهُ»',
              '“Our Lord descends in the last third of the night saying: Who will supplicate to Me so I may answer him?”',
            ),
            L10n.tr(
              'البخاري (١١٤٥) ومسلم (٧٥٨)',
              'Bukhari (1145) & Muslim (758)',
            ),
          ].join('\n'),
          payload: 'dua',
        ),
      );
    }
    return out;
  }

  /// Solar / lunar eclipses visible from the user's city: one reminder 24 hours
  /// before (moved to the previous day's Dhuhr if that falls in quiet hours) and
  /// one as it begins — the eclipse prayer is sunnah at the event itself, so this
  /// opt-in reminder may ring outside the usual quiet hours.
  static List<Ping> eclipsePings(DateTime now, Settings s) {
    final out = <Ping>[];
    List<LocalEclipse> list;
    try {
      list = upcomingEclipses(now, s.lat, s.lng, limit: 2);
    } catch (_) {
      return out;
    }
    for (final l in list) {
      final start = l.start.toLocal();
      final peak = l.peak.toLocal();
      final hhmm = L10n.isEn
          ? fmtTime(peak)
          : '${arabicNum(peak.hour % 12 == 0 ? 12 : peak.hour % 12)}:${arabicNum(peak.minute).padLeft(2, '٠')} ${peak.hour < 12 ? 'ص' : 'م'}';
      final e = l.eclipse;
      final ename = L10n.tr(e.nameAr, e.nameEn);
      var before = start.subtract(const Duration(hours: 24));
      try {
        final t = PrayerEngine.forDate(before, s).times;
        final quietStart = DateTime(
          before.year,
          before.month,
          before.day,
        ).add(Duration(minutes: s.quietFrom));
        if (before.isBefore(t[Prayer.fajr]!) || !before.isBefore(quietStart)) {
          before = t[Prayer.dhuhr]!;
        }
      } catch (_) {}
      final big =
          '${e.nameAr} بكرة، ذروته حوالي $hhmm.\nيُسنّ عند رؤيته ${e.prayerAr} والذكر والدعاء والصدقة: «فإذا رأيتم ذلك فادعوا الله وكبّروا وصلّوا وتصدّقوا» متفق عليه';
      if (before.isAfter(now)) {
        out.add(
          Ping(
            PingKind.eclipse,
            before,
            L10n.tr('${e.nameAr} بكرة', '$ename tomorrow'),
            L10n.tr(
              'ظاهر في مدينتك · الذروة $hhmm',
              'Visible from your city · peak $hhmm',
            ),
            big: big,
            payload: 'eclipse',
          ),
        );
      }
      if (start.isAfter(now)) {
        out.add(
          Ping(
            PingKind.eclipse,
            start,
            L10n.tr('بدأ ${e.nameAr}', '$ename has begun'),
            L10n.tr(
              '${e.prayerAr} · الذروة $hhmm',
              '${e.prayerEn} · peak $hhmm',
            ),
            big: big,
            payload: 'eclipse',
          ),
        );
      }
    }
    return out;
  }

  static List<Ping> _day(
    DateTime day,
    DateTime now,
    Settings s,
    WirdState? wird,
  ) {
    final t = PrayerEngine.forDate(day, s).times;
    final fajr = t[Prayer.fajr]!,
        dhuhr = t[Prayer.dhuhr]!,
        asr = t[Prayer.asr]!,
        maghrib = t[Prayer.maghrib]!,
        isha = t[Prayer.isha]!;
    final today = Settings.dayKey(day) == Settings.dayKey(now);
    final c = <Ping>[];

    if (s.occasionReminder) c.addAll(_occasions(day, s, fajr, dhuhr, maghrib));

    // T-111: the evening before, so it is known before the greetings start
    if (s.feastNotes) {
      final f = neighbourFeastOn(day.plusDays(1), PrayerEngine.zone);
      if (f != null) {
        c.add(
          Ping(
            PingKind.occasion,
            maghrib.add(const Duration(minutes: 20)),
            L10n.tr('بكره ${f.name}', 'Tomorrow: ${f.name}'),
            L10n.tr(
              'اعرف اللي ينصّ عليه الدين فيه',
              'See what the religion says about it',
            ),
            big: [for (final r in feastRulings()) '${r.$2}\n${r.$3}']
                .join('\n\n'),
            payload: 'occasion',
          ),
        );
      }
    }

    if (s.morningReminder && !(today && s.adhkarRead('morning'))) {
      c.add(
        Ping(
          PingKind.morning,
          fajr.add(const Duration(minutes: 25)),
          L10n.tr('أذكار الصباح', 'Morning adhkar'),
          L10n.tr(
            'صباحك يبتدي بذكر ربنا · الأذكار كلها جوّه',
            'Your morning opens with dhikr · all inside',
          ),
          big: adhkarDigest(chapters[0]),
          payload: 'adhkar:morning',
          actions: [('read_morning', L10n.tr('قريتها ✓', 'Read them ✓'))],
        ),
      );
    }
    if (s.eveningReminder && !(today && s.adhkarRead('evening'))) {
      c.add(
        Ping(
          PingKind.evening,
          asr.add(const Duration(minutes: 30)),
          L10n.tr('أذكار المساء', 'Evening adhkar'),
          L10n.tr(
            'المسا داخل · دقايق مع أذكار المساء',
            'Evening is near · a few minutes with the evening adhkar',
          ),
          big: adhkarDigest(chapters[1]),
          payload: 'adhkar:evening',
          actions: [('read_evening', L10n.tr('قريتها ✓', 'Read them ✓'))],
        ),
      );
    }
    if (isFriday(day) && s.kahfReminder) {
      c.add(
        Ping(
          PingKind.kahf,
          dhuhr.subtract(const Duration(hours: 2)),
          L10n.tr('سورة الكهف', 'Surah Al-Kahf'),
          L10n.tr(
            'نور ما بين الجمعتين · اقرا الكهف قبل الصلاة',
            'Light between two Fridays · read Al-Kahf before Jumu\'ah',
          ),
          big: '«من قرأ سورة الكهف في يوم الجمعة أضاء له من النور ما بين الجمعتين»\nرواه الحاكم والبيهقي، وصحّحه الألباني',
          payload: 'quran:18',
        ),
      );
    }
    if (isFriday(day) && s.fridayHour) {
      c.add(
        Ping(
          PingKind.fridayHour,
          maghrib.subtract(const Duration(minutes: 50)),
          L10n.tr('آخر ساعة في يوم الجمعة', 'The last hour of Friday'),
          L10n.tr(
            'ساعة يُرجى فيها الإجابة، ادعُ بما تحب',
            'An hour when prayers are answered, ask for what you love',
          ),
          big: '«يوم الجمعة ثنتا عشرة ساعة… فالتمسوها آخر ساعة بعد العصر»\nرواه أبو داود والنسائي',
          payload: 'dua',
        ),
      );
    }
    if (s.wirdReminder && wird != null && wird.active && wird.leftToday > 0) {
      c.add(
        Ping(
          PingKind.wird,
          isha.add(const Duration(minutes: 25)),
          L10n.tr('وِرد النهارده لسه مفتوح', 'Today\'s portion is still open'),
          L10n.tr(
            'فاضل ${arabicNum(wird.leftToday)} ${wird.leftToday == 1 ? 'صفحة' : 'صفحات'} النهارده',
            '${wird.leftToday} ${wird.leftToday == 1 ? 'page' : 'pages'} left today',
          ),
          payload: 'khatma',
        ),
      );
    }
    // Daily rotating reflections (Qur'an virtue, warning against forsaking it,
    // Dhikr virtue, and public good) — always scheduled into notifications even
    // when floating Side Dhikr overlay is active.
    final sunrise = t[Prayer.sunrise]!;
    final refMorning = reflections[(day.day * 2) % reflections.length];
    c.add(
      Ping(
        PingKind.dhikr,
        sunrise.add(const Duration(minutes: 115)),
        L10n.tr(refMorning.titleAr, refMorning.titleEn),
        refMorning.body,
        big: refMorning.proof,
        payload: refMorning.payload,
      ),
    );
    final refAfternoon = reflections[(day.day * 2 + 1) % reflections.length];
    c.add(
      Ping(
        PingKind.dhikr,
        asr.add(const Duration(minutes: 75)),
        L10n.tr(refAfternoon.titleAr, refAfternoon.titleEn),
        refAfternoon.body,
        big: refAfternoon.proof,
        payload: refAfternoon.payload,
      ),
    );
    if (day.weekday == DateTime.friday && s.occasionReminder) {
      c.add(
        Ping(
          PingKind.occasion,
          sunrise.add(const Duration(minutes: 45)),
          L10n.tr('فضل يوم الجمعة والصلاة على النبي ﷺ', 'Friday · Salawat'),
          L10n.tr(
            'أكثر اليوم من الصلاة على النبي ﷺ وقراءة سورة الكهف',
            'Increase blessings upon the Prophet ﷺ and read Al-Kahf',
          ),
          big: '«أَكْثِرُوا الصَّلَاةَ عَلَيَّ فِيهِ، فَإِنَّ صَلَاتَكُمْ مَعْرُوضَةٌ عَلَيَّ»\nأبو داود (١٠٤٧)، الأعظمي: صحيح',
          payload: 'adhkar',
        ),
      );
    }
    if ((day.weekday == DateTime.monday || day.weekday == DateTime.thursday) &&
        s.occasionReminder) {
      final dAr = day.weekday == DateTime.monday ? 'الإثنين' : 'الخميس';
      final dEn = day.weekday == DateTime.monday ? 'Monday' : 'Thursday';
      c.add(
        Ping(
          PingKind.occasion,
          fajr.add(const Duration(minutes: 90)),
          L10n.tr('فضل يوم $dAr وعرض الأعمال', '$dEn · Deeds raised'),
          L10n.tr(
            'يوم تُعرض فيه الأعمال وتُفتح أبواب الجنة، بارك يومك بالطاعة أو الصيام',
            'A day deeds are presented and Paradise gates open',
          ),
          big: '«تُعْرَضُ الْأَعْمَالُ يَوْمَ الاِثْنَيْنِ وَالْخَمِيسِ، فَأُحِبُّ أَنْ يُعْرَضَ عَمَلِي وَأَنَا صَائِمٌ»\nالترمذي (٧٤٧) وصحيح مسلم (٢٥٦٥)',
          payload: 'adhkar',
        ),
      );
    }
    if (s.occasionReminder && day.weekday != DateTime.friday) {
      c.add(
        Ping(
          PingKind.dhikr,
          sunrise.add(const Duration(minutes: 55)),
          L10n.tr('وقت صلاة الضحى والأوابين', 'Duha · Prayer of the penitent'),
          L10n.tr(
            'ركعتان تجزئ عن صدقة كل مفصل في جسدك',
            'Two rak‘ahs count as charity for every joint',
          ),
          big: '«يُصْبِحُ عَلَى كُلِّ سُلَامَى مِنْ أَحَدِكُمْ صَدَقَةٌ... وَيُجْزِئُ مِنْ ذَلِكَ رَكْعَتَانِ يَرْكَعُهُمَا مِنَ الضُّحَى»\nصحيح مسلم (٧٢٠)',
          payload: 'pray',
        ),
      );
    }

    // quiet hours: from quietFrom until this day's Fajr, and before Fajr itself
    final quietStart = DateTime(
      day.year,
      day.month,
      day.day,
    ).add(Duration(minutes: s.quietFrom));
    bool quiet(DateTime w) => w.isBefore(fajr) || !w.isBefore(quietStart);
    // keep away from the adhan itself
    final adhans = [fajr, dhuhr, asr, maghrib, isha];
    DateTime clear(DateTime w) {
      for (final a in adhans) {
        if (w.difference(a).inMinutes.abs() < 10) {
          return a.add(const Duration(minutes: 10));
        }
      }
      return w;
    }

    final kept = <Ping>[];
    c.sort((a, b) => a.kind.index.compareTo(b.kind.index));
    for (final p in c) {
      if (kept.length >= s.dailyCap) break;
      p.when = clear(p.when);
      // spread: move after any reminder already kept that is too close
      for (var tries = 0; tries < 4; tries++) {
        final clash = kept
            .where((k) => k.when.difference(p.when).abs() < gap)
            .toList();
        if (clash.isEmpty) break;
        p.when = clear(clash.first.when.add(gap));
      }
      if (quiet(p.when) || !p.when.isAfter(now)) continue;
      kept.add(p);
    }
    kept.sort((a, b) => a.when.compareTo(b.when));
    return kept;
  }

  /// Hijri occasions, each with an authentic text and its source.
  static List<Ping> _occasions(
    DateTime day,
    Settings s,
    DateTime fajr,
    DateTime dhuhr,
    DateTime maghrib,
  ) {
    HijriCalendar h(DateTime d) =>
        HijriCalendar.fromDate(d.plusDays(s.hijriAdjust));
    final today = h(day);
    final tomorrow = h(day.plusDays(1));
    final eve = maghrib.add(const Duration(minutes: 20));
    final morning = fajr.add(const Duration(minutes: 60));
    final out = <Ping>[];
    void add(
      DateTime w,
      String title,
      String body,
      String big, {
      PingKind k = PingKind.occasion,
    }) => out.add(Ping(k, w, title, body, big: big, payload: 'occasion'));

    final m = today.hMonth, d = today.hDay;
    if (m == 12 && d == 1) {
      add(
        morning,
        L10n.tr('العشر من ذي الحجة', 'The ten days of Dhul-Hijjah'),
        L10n.tr(
          'أحبّ أيام السنة للعمل الصالح بدأت',
          'The most beloved days for good deeds have begun',
        ),
        '«ما من أيامٍ العملُ الصالح فيهن أحبُّ إلى الله من هذه الأيام العشر»\nرواه أبو داود والترمذي، وأصله في صحيح البخاري',
      );
    }
    if (tomorrow.hMonth == 12 && tomorrow.hDay == 9) {
      add(
        eve,
        L10n.tr('بكرة يوم عرفة', 'Tomorrow is the Day of Arafah'),
        L10n.tr(
          'صيامه بيكفّر السنة اللي فاتت واللي جاية',
          'Fasting it expiates the past year and the coming one',
        ),
        '«صيام يوم عرفة أحتسب على الله أن يكفّر السنة التي قبله والسنة التي بعده»\nرواه مسلم',
      );
    }
    if (m == 12 && d == 9) {
      add(
        dhuhr.add(const Duration(minutes: 60)),
        L10n.tr('يوم عرفة', 'The Day of Arafah'),
        L10n.tr(
          'خير الدعاء دعاء يوم عرفة',
          'The best supplication is on the Day of Arafah',
        ),
        '«خير الدعاء دعاء يوم عرفة، وخير ما قلتُ أنا والنبيون من قبلي: لا إله إلا الله وحده لا شريك له، له الملك وله الحمد، وهو على كل شيء قدير»\nرواه الترمذي وحسّنه الألباني',
      );
    }
    if ((m == 12 && d == 10) || (m == 10 && d == 1)) {
      add(
        fajr.add(const Duration(minutes: 20)),
        m == 12
            ? L10n.tr('عيد الأضحى مبارك', 'Eid al-Adha Mubarak')
            : L10n.tr('عيد الفطر مبارك', 'Eid al-Fitr Mubarak'),
        L10n.tr(
          'تقبّل الله منا ومنكم',
          'May Allah accept from us and from you',
        ),
        'اللهُ أكبرُ، اللهُ أكبرُ، لا إلهَ إلا الله، واللهُ أكبرُ، اللهُ أكبرُ، ولله الحمد\nثابت عن ابن مسعود رضي الله عنه (مصنف ابن أبي شيبة)',
      );
    }
    if (tomorrow.hMonth == 1 && tomorrow.hDay == 9) {
      add(
        eve,
        L10n.tr('بكرة تاسوعاء', 'Tomorrow is Tasu\'a'),
        L10n.tr(
          'صيام التاسع مع عاشوراء سُنّة',
          'Fasting the 9th with Ashura is Sunnah',
        ),
        '«لئن بقيتُ إلى قابلٍ لأصومنّ التاسع»\nرواه مسلم',
      );
    }
    if (tomorrow.hMonth == 1 && tomorrow.hDay == 10) {
      add(
        eve,
        L10n.tr('بكرة عاشوراء', 'Tomorrow is Ashura'),
        L10n.tr(
          'صيامه يكفّر السنة اللي فاتت',
          'Fasting it expiates the past year',
        ),
        '«صيام يوم عاشوراء أحتسب على الله أن يكفّر السنة التي قبله»\nرواه مسلم',
      );
    }
    if (m == 9 && d == 1) {
      add(
        morning,
        L10n.tr('رمضان كريم', 'Ramadan Kareem'),
        L10n.tr(
          'أول يوم في رمضان، تقبّل الله صيامك',
          'The first day of Ramadan, may Allah accept your fast',
        ),
        '«من صام رمضان إيمانًا واحتسابًا غُفر له ما تقدّم من ذنبه»\nمتفق عليه',
      );
    }
    if (m == 9 && d == 20) {
      add(
        eve,
        L10n.tr('العشر الأواخر', 'The last ten nights'),
        L10n.tr(
          'الليلة تبدأ العشر الأواخر، التمسوا ليلة القدر',
          'The last ten nights begin tonight, seek Laylat al-Qadr',
        ),
        'اللَّهُمَّ إِنَّكَ عَفُوٌّ تُحِبُّ الْعَفْوَ فَاعْفُ عَنِّي\nرواه الترمذي، وعلّمه النبي ﷺ لعائشة رضي الله عنها لليلة القدر',
      );
    }
    // Blessed Hijri month arrival eve & morning reminders across the full Hijri year
    final nextMonth = blessedHijriMonths[tomorrow.hMonth];
    if (tomorrow.hDay == 1 && nextMonth != null) {
      final ev = nextMonth.entryFor(day.plusDays(1));
      add(
        eve,
        L10n.tr(
          'الليلة غرّة شهر ${nextMonth.nameAr}',
          'Tonight begins the month of ${nextMonth.nameEn}',
        ),
        ev.virtue,
        '${ev.virtue}\n${ev.proof}\n${ev.source}',
      );
    }
    final curMonth = blessedHijriMonths[m];
    if (curMonth != null) {
      final ev = curMonth.entryFor(day);
      if (d == 1 && m != 9 && m != 12 && m != 10) {
        add(
          morning,
          L10n.tr(
            'أول أيام شهر ${curMonth.nameAr} · ${curMonth.badgeAr}',
            'First of ${curMonth.nameEn} · ${curMonth.badgeEn}',
          ),
          ev.virtue,
          '${ev.virtue}\n${ev.proof}\n${ev.source}',
        );
      } else if (m == 10 && d == 2) {
        add(
          morning,
          L10n.tr('ستّ من شوّال', 'Six days of Shawwal'),
          ev.virtue,
          '${ev.virtue}\n${ev.proof}\n${ev.source}',
        );
      } else if (d == 10 || d == 15) {
        add(
          morning,
          L10n.tr(
            'من فضائل شهر ${curMonth.nameAr}',
            'Virtue of ${curMonth.nameEn}',
          ),
          ev.virtue,
          '${ev.virtue}\n${ev.proof}\n${ev.source}',
        );
      }
    }
    // the white days (13, 14, 15), except Ramadan and Dhul-Hijjah (13 is a day of tashriq)
    if (tomorrow.hDay == 13 && tomorrow.hMonth != 9 && tomorrow.hMonth != 12) {
      add(
        eve,
        L10n.tr('بكرة أول الأيام البيض', 'The White Days start tomorrow'),
        L10n.tr(
          'صيام ١٣ و١٤ و١٥ من الشهر',
          'Fasting the 13th, 14th and 15th of the month',
        ),
        '«صيام ثلاثة أيام من كل شهر صيامُ الدهر كله»\nمتفق عليه، وتعيينها بالأيام البيض عند الترمذي والنسائي',
        k: PingKind.whiteDays,
      );
    }
    return out;
  }
}

/// As many whole adhkar of a chapter as fit in a notification (never cut mid-dhikr).
String adhkarDigest(Chapter c, {int limit = 3600}) {
  final b = StringBuffer();
  for (final d in c.items) {
    final line =
        '${d.text}${d.count > 1 ? ' (${arabicNum(d.count)} ${d.count <= 10 ? 'مرات' : 'مرة'})' : ''}\n— ${d.source}\n\n';
    if (b.length + line.length > limit) break;
    b.write(line);
  }
  return b.toString().trim();
}

String arabicNum(int n) {
  const a = '٠١٢٣٤٥٦٧٨٩';
  return n.toString().split('').map((c) => a[int.parse(c)]).join();
}
