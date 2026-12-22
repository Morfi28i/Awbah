// T-62: what kind of text a dhikr card holds — a Qur'an passage, a hadith
// (the Prophet's ﷺ words, read rather than recited), a dua, a dhikr, or a
// guidance line (what to do, «يقرأ / يدعو / ينفث…») — so each one looks
// different on screen. One rule-based classifier, no hand-written field on
// 300+ entries; test/dhikr_kind_test.dart pins every rule.
import 'l10n.dart';

enum DhikrKind { quran, quranDua, hadith, dua, dhikr, guidance }

extension DhikrKindLabel on DhikrKind {
  /// Short label for the badge above the text (app language).
  String get label => switch (this) {
    DhikrKind.quran => L10n.tr('قرآن', 'Qur’an'),
    DhikrKind.quranDua => L10n.tr('دعاء من القرآن', 'A dua from the Qur’an'),
    DhikrKind.hadith => L10n.tr('حديث نبوي', 'Hadith'),
    DhikrKind.dua => L10n.tr('دعاء', 'Dua'),
    DhikrKind.dhikr => L10n.tr('ذكر', 'Dhikr'),
    DhikrKind.guidance => L10n.tr('سنّة عملية', 'Sunnah practice'),
  };

  /// Qur'an text (set in the Mushaf style).
  bool get isQuran => this == DhikrKind.quran || this == DhikrKind.quranDua;

  /// Words to read or follow rather than repeat (smaller, quoted, start-aligned).
  bool get isReading => this == DhikrKind.hadith || this == DhikrKind.guidance;

  /// Key into Ico.
  String get icon => switch (this) {
    DhikrKind.quran || DhikrKind.quranDua => 'quran',
    DhikrKind.hadith => 'book',
    DhikrKind.dua => 'hands',
    DhikrKind.dhikr => 'beads',
    DhikrKind.guidance => 'bulb',
  };
}

/// Chapters whose every entry is a hadith about a virtue, not words to say.
const hadithChapters = {
  'فضل التسبيح والتحميد، والتهليل، والتكبير',
  'الاستغفار والتوبة',
  'فضل الصلاة على النبي صلى الله عليه وسلم',
  'من أنواع الخير والآداب الجامعة',
  'ما يقول ويفعل من أذنب ذنبا',
};

final _harakat = RegExp('[ؐ-ًؚ-ٰٟۖ-ۭـ]');

/// First words with diacritics, brackets and punctuation removed.
List<String> _words(String t, [int n = 6]) => t
    .replaceAll(_harakat, '')
    .replaceAll('ٱ', 'ا')
    .replaceAll(RegExp(r'[^ء-ي\s]'), ' ')
    .split(RegExp(r'\s+'))
    .where((w) => w.isNotEmpty)
    .take(n)
    .toList();

// a narration: «قال ﷺ …», «عن ابن عمر …», «كان النبي ﷺ …», «طاف / ركب / لما دنا …»
const _narration = {
  'قال', 'وقال', 'عن', 'وعن', 'كان', 'طاف', 'ركب', 'لما', 'ثلاث', 'جعل',
  // the Prophet's ﷺ conditional sayings: «من قال…», «ما من عبد…», «إذا …»
  'من', 'ما', 'إذا',
};

// what to do, in the book's third person
const _guidance = {
  'يقول', 'يقرأ', 'يدعو', 'ينفث', 'يجمع', 'يصلي', 'يستعيذ', 'يتحول',
  'يقوم', 'ويقوم', 'يكبر', 'يبدأ', 'يضع', 'يمسح', 'يسمي', 'ضع',
  // the means of driving Satan away
  'الاستعاذة', 'الأذان', 'الأذكار',
};

// «الرعد: ٢٨», «البقرة: ١٥٢», «سورة البقرة 255 · …»
final _surahRef = RegExp(r'^(سورة\s+)?[\u0621-\u064A\s]{2,24}:?\s*[٠-٩0-9]+');

const _duaStart = {
  'يا',
  'اللهم',
  'ربنا',
  'رب',
  'أعوذ',
  'أعيذ',
  'أسألك',
  'أسأل',
  'أستودع',
  'أستودعكم',
  'بارك',
  'اغفر',
  'جزاك',
  'زودك',
  'باسمك',
};

/// The kind of [text] (a dhikr card's Arabic) inside the chapter [chapter].
/// [source] helps with verses quoted plainly: «الرعد: ٢٨» / «سورة البقرة 255».
DhikrKind kindOf(
  String text, {
  String? chapter,
  String? source,
  bool quranChapter = false,
}) {
  final t = text.trimLeft();
  final w = _words(t);
  if (quranChapter ||
      t.contains('ٱ') ||
      // the Mushaf's pause marks (ۚ ۖ ۗ) only appear in verses
      RegExp('[\u06D6-\u06DC]').hasMatch(t) ||
      (source != null && _surahRef.hasMatch(source)) ||
      t.replaceAll(RegExp(r'^[\s(\[]+'), '').startsWith('﴿') ||
      // «بسم الله الرحمن الرحيم ﴿…﴾»
      (w.take(4).join(' ') == 'بسم الله الرحمن الرحيم' && t.contains('﴿')) ||
      // the Quls written plainly (short adhkar)
      (w.length > 1 && w[0] == 'قل' && (w[1] == 'هو' || w[1] == 'أعوذ'))) {
    // a verse that is itself a supplication: «ربنا آتنا…», «وقل رب…»,
    // «الذين يقولون ربنا…»
    final dua =
        chapter == 'أدعية من القرآن' ||
        w.take(3).any((x) => x == 'رب' || x == 'ربنا' || x == 'اللهم');
    return dua ? DhikrKind.quranDua : DhikrKind.quran;
  }
  if (chapter != null && hadithChapters.contains(chapter)) {
    return DhikrKind.hadith;
  }
  if (w.isEmpty) return DhikrKind.dhikr;
  // the season/day cards of the side capsule: «فضل يوم الجمعة · «خير يوم…»»
  // (a verse there was already caught above by its source)
  if (RegExp(r'^[^«»\n]{2,40} · «').hasMatch(t)) return DhikrKind.hadith;
  if (t.startsWith('[') || _guidance.contains(w.first)) {
    return DhikrKind.guidance;
  }
  if (_narration.contains(w.first)) return DhikrKind.hadith;
  if (_duaStart.contains(w.first) || w.take(4).contains('اللهم')) {
    return DhikrKind.dua;
  }
  return DhikrKind.dhikr;
}
