import 'adhkar.dart';
import 'adhkar_meanings.dart';
import 'hijri_virtues.dart';
import 'l10n.dart';
import 'short_adhkar.dart';
import 'sunnah_data.dart';

/// T-61: what the periodic dhikr notification says — a varied rotation over
/// AWBAH's own sourced content (never text without a source): short adhkar,
/// comprehensive duas, Qur'anic duas, Prophetic virtues, the morning / evening
/// adhkar in their time, and the blessed month / day of the Hijri calendar.
enum NotifKind {
  dhikr,
  dua,
  quranDua,
  virtue,
  morning,
  evening,
  season,
  name,
  surah,
  sunnah,
}

class NotifItem {
  const NotifItem(
    this.kind,
    this.text,
    this.source,
    this.payload, [
    this.note,
    this.en,
  ]);
  final NotifKind kind;

  /// The Arabic text, as it is in the app's data (without the book's outer brackets).
  final String text;
  final String source;

  /// Opens the chapter it came from (`chapter:<i>` → [chapters]) or a screen.
  final String payload;

  /// Its virtue, when the data has one.
  final String? note;

  /// The app's own English line for it (names, calm duas, surah virtues,
  /// Sunnahs), shown to non-Arabic users when the book has no meaning.
  final String? en;

  String get title => switch (kind) {
    NotifKind.dhikr => L10n.tr('ذكر', 'Dhikr'),
    NotifKind.dua => L10n.tr('دعاء', 'Dua'),
    NotifKind.quranDua => L10n.tr('دعاء من القرآن', 'A dua from the Qur’an'),
    NotifKind.virtue => L10n.tr(
      'من هدي النبي ﷺ',
      'From the Prophet’s guidance ﷺ',
    ),
    NotifKind.morning => L10n.tr('من أذكار الصباح', 'From the morning adhkar'),
    NotifKind.evening => L10n.tr('من أذكار المساء', 'From the evening adhkar'),
    NotifKind.season => L10n.tr('فضل الوقت', 'Virtue of this time'),
    NotifKind.name => L10n.tr(
      'من أسماء الله الحسنى',
      'From the names of Allah',
    ),
    NotifKind.surah => L10n.tr('فضل سورة', 'Virtue of a surah'),
    NotifKind.sunnah => L10n.tr('سنّة تُحيِيها', 'A Sunnah to revive'),
  };

  /// The expanded notification: the text, its virtue and source, and its
  /// meaning in the app language when the book has it (T-50).
  String get big {
    final m = L10n.isEn ? AdhkarMeanings.of(text) : null;
    final meaning = m != null && m.text.isNotEmpty
        ? m.text
        : (L10n.isEn ? en : null);
    return [
      text,
      if (meaning != null && meaning.isNotEmpty) meaning,
      if (note != null && note!.trim().isNotEmpty) note!.trim(),
      if (source.trim().isNotEmpty) '— ${source.trim()}',
    ].join('\n\n');
  }
}

/// Longest text a notification carries (Android expands it; iOS shows ~4 lines).
const notifMaxChars = 520;

// Chapters that fit any hour of the day (situational ones — the toilet, rain,
// travel, a funeral — would be out of place as a random reminder).
const _duaChapters = {
  'أدعية جامعة',
  'الهم والحزن',
  'دعاء الكرب',
  'للوالدين',
  'دعاء من استصعب عليه أمر',
  'دعاء قضاء الدين',
  'الدعاء بعد التشهد الأخير قبل السلام',
  'ليلة القدر وعرفة',
  'الدعاء حينما يقع ما لا يرضاه أو ُ غلب على أمره',
  'دعاء الخوف من الشرك',
  'كفارة المجلس',
};
const _virtueChapters = {
  'ما يقول ويفعل من أذنب ذنبا',
  'الاستغفار والتوبة',
  'فضل التسبيح والتحميد، والتهليل، والتكبير',
  'فضل الصلاة على النبي صلى الله عليه وسلم',
  'من أنواع الخير والآداب الجامعة',
};

final _harakat = RegExp('[ً-ٰٟۖ-ۭـ]');

/// Book entries that describe an action instead of words to say
/// («يقول…», «يقرأ…», «ينفث…») don't make a reminder.
bool _isInstruction(String t) {
  final s = t.replaceAll(_harakat, '').replaceAll(RegExp(r'^[\s(\[﴿«]+'), '');
  return RegExp(r'^(يقول|يقرأ|يجمع|ينفث|يبدأ|يدعو|يستعيذ|يصلي|يكبر|إذا|من\s)')
      .hasMatch(s);
}

/// The book's text without its outer brackets and trailing full stop.
String notifText(String t) {
  var s = t.trim().replaceAll('((', '«').replaceAll('))', '»');
  s = s.replaceAll(RegExp(r'[.\s]+$'), '');
  if (s.startsWith('(') && s.endsWith(')') && '('.allMatches(s).length == 1) {
    s = s.substring(1, s.length - 1).trim();
  }
  if (s.startsWith('«') && s.endsWith('»') && '«'.allMatches(s).length == 1) {
    s = s.substring(1, s.length - 1).trim();
  }
  return s;
}

bool _fits(String t) => t.length <= notifMaxChars && !_isInstruction(t);

/// Letters only, for spotting the same dua in two chapters.
String _letters(String t) => t
    .replaceAll('ٱ', 'ا')
    .replaceAll(RegExp('[أإآ]'), 'ا')
    .replaceAll(RegExp(r'[^\u0621-\u064A]'), '');

/// A Qur'anic dua reminder starts with the supplication itself (رب / ربنا,
/// possibly after «قال» / «وقل»), not with the story around it.
bool _startsAsDua(String t) {
  final words = t
      .replaceAll(_harakat, '')
      .replaceAll('ٱ', 'ا')
      .split(RegExp(r'\s+'))
      .where((w) => w.isNotEmpty)
      .take(3)
      .map(_letters);
  return words.any((w) => RegExp(r'^(و|ف)?(رب|ربنا|اللهم)$').hasMatch(w));
}

List<NotifItem> _fromChapter(
  NotifKind kind,
  bool Function(Chapter) pick, {
  bool Function(String)? keep,
}) {
  final out = <NotifItem>[];
  for (var i = 0; i < chapters.length; i++) {
    final c = chapters[i];
    if (!pick(c)) continue;
    for (final d in c.items) {
      final t = notifText(d.text);
      if (_fits(t) && (keep == null || keep(t))) {
        out.add(NotifItem(kind, t, d.source, 'chapter:$i', d.virtue));
      }
    }
  }
  return out;
}

List<NotifItem>? _static;

/// Every non-seasonal item, by kind (built once).
Map<NotifKind, List<NotifItem>> get _byKind {
  final all = _static ??= [
    for (final d in shortAdhkar)
      if (_fits(d.ar))
        NotifItem(NotifKind.dhikr, d.ar, d.src, 'adhkar', d.virtue),
    ..._fromChapter(NotifKind.dua, (c) => _duaChapters.contains(c.title)),
    ..._fromChapter(
      NotifKind.quranDua,
      (c) => c.title == 'أدعية من القرآن',
      keep: _startsAsDua,
    ),
    ..._fromChapter(NotifKind.virtue, (c) => _virtueChapters.contains(c.title)),
    for (final d in calmDuas)
      if (_fits(notifText(d.$3)))
        NotifItem(NotifKind.dua, notifText(d.$3), d.$5, 'dua', d.$1, d.$4),
    for (final n in asmaAlHusna)
      NotifItem(
        NotifKind.name,
        '${n.$1} — ${n.$3}',
        'الأعراف: ١٨٠ ﴿وَلِلَّهِ الْأَسْمَاءُ الْحُسْنَىٰ فَادْعُوهُ بِهَا﴾',
        'adhkar',
        null,
        '${n.$2} — ${n.$4}',
      ),
    for (final v in surahVirtues)
      if (_fits(v.$4))
        NotifItem(
          NotifKind.surah,
          '${v.$2} · ${notifText(v.$4)}',
          v.$6,
          'quran:${v.$1}',
          null,
          '${v.$3} · ${v.$5}',
        ),
    for (final a in dailySunnahAdab)
      if (_fits(a.$3))
        NotifItem(
          NotifKind.sunnah,
          '${a.$1} · ${a.$3}',
          a.$5,
          'adhkar',
          null,
          '${a.$2} · ${a.$4}',
        ),
    ..._fromChapter(NotifKind.morning, (c) => c.title == 'أذكار الصباح'),
    ..._fromChapter(NotifKind.evening, (c) => c.title == 'أذكار المساء'),
  ];
  // the same words in two chapters (or a short dhikr that is also in a
  // chapter) stay once — the first, curated one wins
  final seen = <String>{};
  final unique = [
    for (final i in all)
      if (seen.add(_letters(i.text))) i,
  ];
  return {
    for (final k in NotifKind.values)
      k: [
        for (final i in unique)
          if (i.kind == k) i,
      ],
  };
}

/// The static pool (for tests and the widget fallback).
List<NotifItem> get notifPool => [for (final l in _byKind.values) ...l];

/// Seasonal items for [date]: the current / upcoming blessed month and the
/// day's virtue (Friday, Monday/Thursday, the White Days…).
List<NotifItem> notifSeason(DateTime date, {int adjust = 0}) {
  final out = <NotifItem>[];
  final hi = hijriMonthHighlight(date, adjust: adjust);
  if (hi != null) {
    final m = hi.info;
    for (final e in m.entries) {
      out.add(
        NotifItem(
          NotifKind.season,
          '${hi.isCurrent ? 'شهر' : 'قريباً شهر'} ${m.nameAr} · ${e.proofAr}',
          e.sourceAr,
          'adhkar',
          e.virtueAr,
        ),
      );
    }
  }
  for (final dt in dayAndTimeVirtues(date, adjust: adjust)) {
    out.add(
      NotifItem(
        NotifKind.season,
        '${dt.tagAr} · ${dt.entry.proofAr}',
        dt.entry.sourceAr,
        'adhkar',
        dt.entry.virtueAr,
      ),
    );
  }
  return out;
}

/// The kinds in turn: no two reminders in a row of the same kind. The
/// morning / evening adhkar take a turn only in their time of day; reflections
/// (Planner.reflections) take one slot in four, so this covers the other three.
const _cycle = [
  NotifKind.dhikr,
  NotifKind.dua,
  NotifKind.quranDua,
  NotifKind.virtue,
  NotifKind.morning, // or evening / season / dhikr — see [notifPick]
  NotifKind.name,
  NotifKind.dua,
  NotifKind.surah,
  NotifKind.dhikr,
  NotifKind.sunnah,
];

/// The reminder for the [n]-th even slot, at [when]. [morning] / [evening]
/// say whether [when] falls in the time of those adhkar.
NotifItem notifPick(
  int n,
  DateTime when, {
  bool morning = false,
  bool evening = false,
  int adjust = 0,
}) {
  var kind = _cycle[n % _cycle.length];
  final season = notifSeason(when, adjust: adjust);
  if (kind == NotifKind.morning) {
    kind = morning
        ? NotifKind.morning
        : evening
        ? NotifKind.evening
        : season.isNotEmpty
        ? NotifKind.season
        : NotifKind.dhikr;
  }
  final list = kind == NotifKind.season ? season : _byKind[kind]!;
  // [n] keeps counting across days (Planner's stable rotation), so the
  // list is walked through before anything repeats
  final pos = n % _cycle.length;
  final slot = _cycle[pos];
  final per = _cycle.where((k) => k == slot).length;
  final before = _cycle.take(pos).where((k) => k == slot).length;
  final occ = (n ~/ _cycle.length) * per + before;
  return list[occ % list.length];
}
