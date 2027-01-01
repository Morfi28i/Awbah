import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/achievements.dart';
import 'days.dart';
import 'l10n.dart';
import 'settings.dart';

class Surah {
  Surah(this.n, this.name, this.meccan, this.ayat);
  final int n;
  final String name;
  final bool meccan;
  final List<String> ayat;

  /// The surah's name for the interface: transliterated in the English UI.
  String get displayName => L10n.isEn ? surahNamesEn[n - 1] : name;

  /// «سورة البقرة» / "Surah Al-Baqarah".
  String get titled =>
      L10n.isEn ? L10n.t('Surah ${surahNamesEn[n - 1]}') : 'سورة $name';
}

/// Standard transliterations, in mushaf order.
const surahNamesEn = [
  "Al-Fatihah",
  "Al-Baqarah",
  "Al-Imran",
  "An-Nisa",
  "Al-Ma'idah",
  "Al-An'am",
  "Al-A'raf",
  "Al-Anfal",
  "At-Tawbah",
  "Yunus",
  "Hud",
  "Yusuf",
  "Ar-Ra'd",
  "Ibrahim",
  "Al-Hijr",
  "An-Nahl",
  "Al-Isra",
  "Al-Kahf",
  "Maryam",
  "Ta-Ha",
  "Al-Anbiya",
  "Al-Hajj",
  "Al-Mu'minun",
  "An-Nur",
  "Al-Furqan",
  "Ash-Shu'ara",
  "An-Naml",
  "Al-Qasas",
  "Al-Ankabut",
  "Ar-Rum",
  "Luqman",
  "As-Sajdah",
  "Al-Ahzab",
  "Saba",
  "Fatir",
  "Ya-Sin",
  "As-Saffat",
  "Sad",
  "Az-Zumar",
  "Ghafir",
  "Fussilat",
  "Ash-Shura",
  "Az-Zukhruf",
  "Ad-Dukhan",
  "Al-Jathiyah",
  "Al-Ahqaf",
  "Muhammad",
  "Al-Fath",
  "Al-Hujurat",
  "Qaf",
  "Adh-Dhariyat",
  "At-Tur",
  "An-Najm",
  "Al-Qamar",
  "Ar-Rahman",
  "Al-Waqi'ah",
  "Al-Hadid",
  "Al-Mujadilah",
  "Al-Hashr",
  "Al-Mumtahanah",
  "As-Saff",
  "Al-Jumu'ah",
  "Al-Munafiqun",
  "At-Taghabun",
  "At-Talaq",
  "At-Tahrim",
  "Al-Mulk",
  "Al-Qalam",
  "Al-Haqqah",
  "Al-Ma'arij",
  "Nuh",
  "Al-Jinn",
  "Al-Muzzammil",
  "Al-Muddaththir",
  "Al-Qiyamah",
  "Al-Insan",
  "Al-Mursalat",
  "An-Naba",
  "An-Nazi'at",
  "Abasa",
  "At-Takwir",
  "Al-Infitar",
  "Al-Mutaffifin",
  "Al-Inshiqaq",
  "Al-Buruj",
  "At-Tariq",
  "Al-A'la",
  "Al-Ghashiyah",
  "Al-Fajr",
  "Al-Balad",
  "Ash-Shams",
  "Al-Layl",
  "Ad-Duha",
  "Ash-Sharh",
  "At-Tin",
  "Al-Alaq",
  "Al-Qadr",
  "Al-Bayyinah",
  "Az-Zalzalah",
  "Al-Adiyat",
  "Al-Qari'ah",
  "At-Takathur",
  "Al-Asr",
  "Al-Humazah",
  "Al-Fil",
  "Quraysh",
  "Al-Ma'un",
  "Al-Kawthar",
  "Al-Kafirun",
  "An-Nasr",
  "Al-Masad",
  "Al-Ikhlas",
  "Al-Falaq",
  "An-Nas",
];

/// Uthmani text bundled offline (CC BY-SA 4.0, see assets/quran/LICENSE.txt).
class Quran {
  static List<Surah>? _cache;

  static Future<List<Surah>> load() async {
    if (_cache != null) return _cache!;
    final raw = await rootBundle.loadString('assets/quran/quran.json');
    final list = (jsonDecode(raw) as List).cast<Map<String, dynamic>>();
    _cache = [
      for (final s in list)
        Surah(
          s['n'] as int,
          s['name'] as String,
          s['t'] == 'm',
          (s['v'] as List).cast<String>(),
        ),
    ];
    return _cache!;
  }
}

/// Madinah mushaf layout: where each of the 604 pages, 30 juz and 240 hizb quarters starts.
class QuranMeta {
  static List<(int, int)> pages = [], juzs = [], quarters = [];

  static Future<void> load() async {
    if (pages.isNotEmpty) return;
    final j = jsonDecode(
      await rootBundle.loadString('assets/quran/meta.json'),
    ) as Map<String, dynamic>;
    List<(int, int)> read(String k) => [
      for (final r in (j[k] as List)) ((r as List)[0] as int, r[1] as int),
    ];
    pages = read('p');
    juzs = read('j');
    quarters = read('h');
  }

  static int _cmp((int, int) a, (int, int) b) =>
      a.$1 != b.$1 ? a.$1 - b.$1 : a.$2 - b.$2;

  static int _indexOf(List<(int, int)> starts, int s, int a) {
    var i = 0;
    for (var k = 0; k < starts.length; k++) {
      if (_cmp(starts[k], (s, a)) <= 0) {
        i = k;
      } else {
        break;
      }
    }
    return i;
  }

  static int pageOf(int s, int a) => _indexOf(pages, s, a) + 1;
  static int juzOf(int s, int a) => _indexOf(juzs, s, a) + 1;
  static int hizbOf(int s, int a) => _indexOf(quarters, s, a) ~/ 4 + 1;

  /// The ayat on a page (1-based page), as (surah, ayah) pairs in reading order.
  static List<(int, int)> ayatOn(int page, List<Surah> all) {
    final start = pages[page - 1];
    final end = page < pages.length ? pages[page] : (115, 1);
    final out = <(int, int)>[];
    var s = start.$1, a = start.$2;
    while (_cmp((s, a), end) < 0 && s <= 114) {
      out.add((s, a));
      a++;
      if (a > all[s - 1].ayat.length) {
        s++;
        a = 1;
      }
    }
    return out;
  }
}

String arabicDigits(int n) {
  if (Settings.I.digits == 'latin') return '$n';
  const d = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];
  return n.toString().split('').map((c) => d[int.parse(c)]).join();
}

/// At small sizes the middle dot «·» has the same shape as the Arabic zero
/// «٠» («٣٠ جزءاً · ٦٠٤» reads «٣٠ جزءاً ٠٦٠٤»), so in Arabic a separator that
/// touches a number becomes the Arabic comma. Between words «·» stays.
String sepAr(String s) => L10n.isEn
    ? s
    : s
          .replaceAll(RegExp(r'(?<=[٠-٩0-9])\s*·\s*'), '، ')
          .replaceAll(RegExp(r'\s*·\s*(?=[٠-٩0-9])'), '، ');

/// Bare numbers in the interface (stat tiles, counters): Latin in the English
/// UI. Numbers inside Arabic text (ayah markers, Arabic sentences) keep
/// [arabicDigits].
String uiDigits(int n) => L10n.isEn ? '$n' : arabicDigits(n);

/// A number someone typed, whatever keyboard they have: «١٬٥٠٠٫٥» and «1,500.5»
/// are the same. Null when it is not a number.
///
/// A comma separates thousands, unless [decimalComma]: in a coordinate there
/// are no thousands, so «30,04» can only mean 30.04.
double? typedNumber(String text, {bool decimalComma = false}) {
  final b = StringBuffer();
  for (final c in text.trim().runes) {
    if (c >= 0x660 && c <= 0x669) {
      b.write(c - 0x660); // Arabic
    } else if (c >= 0x6F0 && c <= 0x6F9) {
      b.write(c - 0x6F0); // Persian, Urdu
    } else if (c >= 0x9E6 && c <= 0x9EF) {
      b.write(c - 0x9E6); // Bengali
    } else if (c == 0x66B) {
      b.write('.'); // ٫
    } else if (c == 0x2C || c == 0x60C) {
      if (decimalComma) b.write('.'); // , ،
    } else if (c == 0x2212) {
      b.write('-'); // −
    } else if (c != 0x66C && c != 0x20 && c != 0xA0 && c != 0x202F) {
      b.writeCharCode(c); // ٬ and spaces only group digits
    }
  }
  final n = double.tryParse(b.toString());
  return n != null && n.isFinite ? n : null;
}

/// Where the reader stopped: the exact ayah, saved while reading (surah reader and mushaf).
class ReadMark {
  ReadMark(this.s, this.a, this.at);
  final int s;
  final int a;
  final DateTime at;

  static final notifier = ValueNotifier<ReadMark?>(null);
  static const _key = 'read.mark';

  static Future<ReadMark?> load() async {
    final sp = await SharedPreferences.getInstance();
    final v = sp.getString(_key);
    if (v == null) {
      // Older builds only kept the surah.
      final s = sp.getInt('quran.last');
      notifier.value = s == null ? null : ReadMark(s, 1, DateTime.now());
      return notifier.value;
    }
    // a damaged mark means "no mark", never a crash on every launch
    final p = v.split(':').map(int.tryParse).toList();
    if (p.length != 3 || p.contains(null) || p[0]! < 1 || p[0]! > 114) {
      return notifier.value = null;
    }
    return notifier.value = ReadMark(
      p[0]!,
      p[1]!,
      DateTime.fromMillisecondsSinceEpoch(p[2]!),
    );
  }

  static Future<void> save(int s, int a) async {
    final m = ReadMark(s, a, DateTime.now());
    notifier.value = m;
    final sp = await SharedPreferences.getInstance();
    await sp.setString(_key, '$s:$a:${m.at.millisecondsSinceEpoch}');
    await sp.setInt('quran.last', s);
  }

  /// "من شوية" / "من ٣ ساعات" / "امبارح" / "من ٤ أيام".
  String get ago {
    final d = DateTime.now().difference(at);
    if (L10n.isEn) {
      if (d.inMinutes < 10) return 'just now';
      if (d.inHours < 1) return '${d.inMinutes} min ago';
      if (d.inHours < 24) {
        return d.inHours == 1 ? '1 hour ago' : '${d.inHours} hours ago';
      }
      if (d.inDays == 1) return 'yesterday';
      return '${d.inDays} days ago';
    }
    if (d.inMinutes < 10) return 'من شوية';
    if (d.inHours < 1) return 'من ${arabicDigits(d.inMinutes)} دقيقة';
    if (d.inHours < 24) {
      return d.inHours == 1 ? 'من ساعة' : 'من ${arabicDigits(d.inHours)} ساعات';
    }
    if (d.inDays == 1) return 'امبارح';
    return 'من ${arabicDigits(d.inDays)} أيام';
  }
}

/// A khatma that follows your reading by itself: progress is the mushaf page of your last stop,
/// and each day gets a wird (pages) so you finish on time. No ticking boxes by hand.
class KhatmaPlan {
  KhatmaPlan({
    required this.days,
    required this.started,
    this.completed = 0,
    this.dayKey = '',
    this.dayStartPage = 1,
    this.dayTarget = 0,
    this.intent = '',
    this.celebrated = false,
    this.streak = 0,
    List<Map<String, dynamic>>? history,
  }) : history = history ?? [];
  int days;
  DateTime started;
  int completed;
  String dayKey;
  int dayStartPage;
  int dayTarget;

  /// The niyyah: "لروح جدتي", "بنية الشفاء لأمي"… shown on the card and at the celebration.
  String intent;
  bool celebrated;

  /// Days in a row the daily wird was finished.
  int streak;

  /// Finished khatmas: {'at': millis, 'days': n, 'intent': s}.
  final List<Map<String, dynamic>> history;

  static const _key = 'khatma.plan';
  static const pages = 604;
  static final notifier = ValueNotifier<KhatmaPlan?>(null);

  static String _today() {
    final n = DateTime.now();
    return '${n.year}-${n.month}-${n.day}';
  }

  static Future<KhatmaPlan?> load() async {
    final v = (await SharedPreferences.getInstance()).getString(_key);
    if (v == null) return notifier.value = null;
    try {
      final j = jsonDecode(v) as Map<String, dynamic>;
      return notifier.value = KhatmaPlan(
        // a stored/restored 0 or garbage would break clamp(1, days) later
        days: ((j['days'] as num?)?.toInt() ?? 30).clamp(1, 3650),
        started: DateTime.fromMillisecondsSinceEpoch(j['started'] ?? 0),
        completed: j['completed'] ?? 0,
        dayKey: j['dayKey'] ?? '',
        dayStartPage: j['dayStartPage'] ?? 1,
        dayTarget: j['dayTarget'] ?? 0,
        intent: j['intent'] ?? '',
        celebrated: j['celebrated'] ?? false,
        streak: j['streak'] ?? 0,
        history: [
          for (final h in (j['history'] as List? ?? []))
            Map<String, dynamic>.from(h as Map),
        ],
      );
    } catch (_) {
      return notifier.value = null; // damaged plan
    }
  }

  Future<void> save() async {
    notifier.value = this;
    await (await SharedPreferences.getInstance()).setString(
      _key,
      jsonEncode({
        'days': days,
        'started': started.millisecondsSinceEpoch,
        'completed': completed,
        'dayKey': dayKey,
        'dayStartPage': dayStartPage,
        'dayTarget': dayTarget,
        'intent': intent,
        'celebrated': celebrated,
        'streak': streak,
        'history': history,
      }),
    );
  }

  /// Start (or restart) a khatma of [days] days from the first page.
  static Future<KhatmaPlan> start(int days, {String intent = ''}) async {
    final old = await load();
    final p = KhatmaPlan(
      days: days.clamp(1, 3650),
      started: DateTime.now(),
      completed: old?.completed ?? 0,
      intent: intent,
      history: old?.history,
      streak: old?.streak ?? 0,
    );
    await ReadMark.save(1, 1);
    p._newDay(1);
    await p.save();
    return p;
  }

  int get daysLeft =>
      (days - daysBetween(started, DateTime.now())).clamp(1, days);

  void _newDay(int page) {
    dayKey = _today();
    dayStartPage = page;
    dayTarget = ((pages - page + 1) / daysLeft).ceil().clamp(1, pages);
  }

  /// Call with the page of your current stop; rolls the daily wird over at midnight.
  Future<void> sync(int page) async {
    if (dayKey != _today()) {
      // Yesterday's wird done? Keep the streak; a missed day resets it.
      if (dayKey.isNotEmpty) {
        streak = page - dayStartPage >= dayTarget ? streak + 1 : 0;
      }
      _newDay(page);
      await save();
    }
  }

  /// Records the finished khatma (once) for the history and the count.
  Future<void> markFinished() async {
    if (celebrated) return;
    celebrated = true;
    completed++;
    final daysTaken = DateTime.now().difference(started).inDays + 1;
    history.insert(0, {
      'at': DateTime.now().millisecondsSinceEpoch,
      'days': daysTaken,
      'intent': intent,
    });
    await save();
    await Achievements.I
        .recordKhatma(completed, daysTaken: daysTaken)
        .catchError((_) {});
  }

  int readToday(int page) => (page - dayStartPage).clamp(0, pages);
  int leftToday(int page) => (dayTarget - readToday(page)).clamp(0, dayTarget);

  /// Today's portion is finished (nothing to say before the day's first page).
  bool readTodaysWird(int page) =>
      !celebrated &&
      dayKey == _today() &&
      dayTarget > 0 &&
      leftToday(page) == 0;
  double progress(int page) => (page / pages).clamp(0, 1);
  bool finished(int page) => page >= pages;
}
