// T-51: Tasmee text model. Turns the bundled Uthmani text into the words
// the user is expected to say, and turns whatever a speech recognizer heard
// into comparable "skeletons" (no vowels, no alif, unified hamza and
// ta-marbuta), so the two can be matched word by word.

/// The disconnected letters that open 29 surahs, as they are read aloud.
const _letterNames = {
  'ا': 'الف',
  'ل': 'لام',
  'م': 'ميم',
  'ص': 'صاد',
  'ر': 'را',
  'ك': 'كاف',
  'ه': 'ها',
  'ي': 'يا',
  'ع': 'عين',
  'ط': 'طا',
  'س': 'سين',
  'ح': 'حا',
  'ق': 'قاف',
  'ن': 'نون',
};

/// Every opening of disconnected letters in the Mushaf (letters only).
const muqattaat = {
  'الم', 'المص', 'الر', 'المر', 'كهيعص', 'طه', 'طسم', 'طس', 'يس', 'ص', //
  'حم', 'عسق', 'ق', 'ن',
};

final _marks = RegExp('[ً-ٰٟۖ-ۭـࣰ-ࣿ]');
final _nonLetters = RegExp('[^ء-ي]');

/// The letters of a word with every vowel, Quranic sign and stop mark removed
/// and spelling variants unified. Alif is dropped entirely: Uthmani writes
/// «ٱلرَّحۡمَٰنِ» with a dagger alif and «ٱلۡعَٰلَمِينَ» the same way, while
/// everyday spelling writes the first without an alif and the second with one.
String skeleton(String word) {
  var w = word
      .replaceAll(_marks, '')
      .replaceAll(RegExp('[أإآٱا]'), '')
      .replaceAll('ؤ', 'و')
      .replaceAll('ئ', 'ي')
      .replaceAll('ء', '')
      .replaceAll('ى', 'ي')
      .replaceAll('ة', 'ه');
  w = w.replaceAll(_nonLetters, '');
  return w;
}

/// Letters only (alif kept); used to recognise disconnected-letter openings.
String plainLetters(String word) => word
    .replaceAll(_marks, '')
    .replaceAll(RegExp('[أإآٱ]'), 'ا')
    .replaceAll(_nonLetters, '');

/// One word of an ayah as shown on screen and as it may be heard.
class TasmeeWord {
  final int ayah; // 1-based ayah number
  final String display; // Uthmani token, untouched
  /// Ways the word may come out of a recognizer, each a list of skeletons
  /// (a disconnected-letter opening may come out as one word or as the
  /// letter names). Empty for signs such as ۞ that are never spoken.
  final List<List<String>> alts;
  const TasmeeWord(this.ayah, this.display, this.alts);
  bool get spoken => alts.isNotEmpty;
}

/// The words of [ayat] (Uthmani, 1-based numbers starting at [firstAyah]).
List<TasmeeWord> tasmeeWords(List<String> ayat, {int firstAyah = 1}) {
  final out = <TasmeeWord>[];
  for (var i = 0; i < ayat.length; i++) {
    final n = firstAyah + i;
    final tokens = ayat[i]
        .replaceAll(' ', ' ')
        .split(' ')
        .where((t) => t.isNotEmpty)
        .toList();
    for (var j = 0; j < tokens.length; j++) {
      final t = tokens[j];
      final sk = skeleton(t);
      if (sk.isEmpty) {
        out.add(TasmeeWord(n, t, const []));
        continue;
      }
      final letters = plainLetters(t);
      // Disconnected letters carry a maddah (ٓ) in the Uthmani text, or are
      // «طه» which has none; they only ever open an ayah.
      if (j == 0 &&
          muqattaat.contains(letters) &&
          (t.contains('ٓ') || letters == 'طه')) {
        final names = [
          for (final c in letters.split('')) skeleton(_letterNames[c] ?? c),
        ];
        out.add(
          TasmeeWord(n, t, [
            [sk],
            names,
          ]),
        );
        continue;
      }
      out.add(
        TasmeeWord(n, t, [
          [sk],
        ]),
      );
    }
  }
  return out;
}

/// Edit distance (Levenshtein) between two short strings.
int editDistance(String a, String b) {
  if (a == b) return 0;
  if (a.isEmpty) return b.length;
  if (b.isEmpty) return a.length;
  var prev = List<int>.generate(b.length + 1, (i) => i);
  var cur = List<int>.filled(b.length + 1, 0);
  for (var i = 1; i <= a.length; i++) {
    cur[0] = i;
    for (var j = 1; j <= b.length; j++) {
      final cost = a.codeUnitAt(i - 1) == b.codeUnitAt(j - 1) ? 0 : 1;
      final x = prev[j] + 1, y = cur[j - 1] + 1, z = prev[j - 1] + cost;
      cur[j] = x < y ? (x < z ? x : z) : (y < z ? y : z);
    }
    final t = prev;
    prev = cur;
    cur = t;
  }
  return prev[b.length];
}

/// Whether a heard skeleton is the expected one. Short words must match
/// exactly; longer ones may differ by about a quarter of their letters
/// (Uthmani spellings such as «ٱلصَّلَوٰةَ», recognizer slips).
bool sameWord(String heard, String expected) {
  if (heard == expected) return true;
  // two letters or fewer: exact only; three: one changed letter, same length
  if (expected.length <= 2) return false;
  if (expected.length == 3) {
    return heard.length == 3 && editDistance(heard, expected) <= 1;
  }
  final n = expected.length > heard.length ? expected.length : heard.length;
  return editDistance(heard, expected) <= (n / 4).ceil();
}
