import 'dhikr_kind.dart';
import 'l10n.dart';
import 'hisn_sharh.dart';
import 'hisn_takhrij.dart';

/// T-63 / T-66: the isnad facts shown next to a dhikr's source: who narrated
/// it, its grading, and whether it is موقوف (a Companion's words).
///
/// Only what a source writes, in its own words; nothing is worked out here:
/// - the narrator: «شرح حصن المسلم» («صحابي الحديث هو …») or the hadith text
///   itself («عن أبي هريرة …»);
/// - the grading: the words of the book's footnote ([Takhrij.verdict]). A
///   grading written in the source line is already on screen there;
/// - موقوف / مقطوع: only where the footnote or the source line says the word.
///
/// «صحيح» is not derived from «البخاري/مسلم», and «مرفوع» is never shown: no
/// source of the app writes it.
class Isnad {
  const Isnad({this.narrator, this.verdict, this.chain, this.grading});
  final String? narrator;

  /// «حسنه الألباني في صحيح أبي داود 1/354», as the footnote writes it.
  final String? verdict;

  /// موقوف / مقطوع.
  final String? chain;

  /// T-69: a named grading from outside the book's footnotes.
  final Grading? grading;

  bool get isEmpty =>
      narrator == null && verdict == null && chain == null && grading == null;
}

final _hadithBook = RegExp(
  'رواه|متفق عليه|صحيح البخاري|صحيح مسلم|الموطأ|ابن السني|الأدب المفرد',
);
final _narratorInText = RegExp(
  r'^\s*\(*\s*عَ?نْ?\s+([^،:]{3,60}?)\s*(?:رَضِيَ|رضي)\s*(?:اللَّهُ|اللهُ|الله)\s*(عَنْهُمَا|عَنْهَا|عَنْهُمْ|عَنْهُ|عنهما|عنها|عنهم|عنه)',
);
final _harakat = RegExp('[ؐ-ًؚ-ٰٟ]');
final _gradeWord = RegExp(
  r'صحح|حسنه|حسن إسناده|[،(] ?(صحيح|حسن)\)|: (صحيح|حسن)',
);

String _plain(String s) => s.replaceAll(_harakat, '');

/// Whether the source line itself already writes a grading.
bool sourceStatesGrade(String source) => _gradeWord.hasMatch(_plain(source));

/// موقوف / مقطوع, only when the source line writes the word.
String? chainOf(String source) {
  final s = _plain(source);
  if (s.contains('موقوف')) return 'موقوف';
  if (s.contains('مقطوع')) return 'مقطوع';
  return null;
}

/// The isnad word in the app language.
/// [brief] (home line, capsule): the bare term, without the gloss that the
/// adhkar card has room for.
String isnadTerm(String ar, {bool brief = false}) => switch (ar) {
  'موقوف' =>
    brief
        ? L10n.tr('موقوف', 'Mawquf')
        : L10n.tr('موقوف', 'Mawquf (a Companion’s words)'),
  'مقطوع' =>
    brief
        ? L10n.tr('مقطوع', 'Maqtu‘')
        : L10n.tr('مقطوع', 'Maqtu‘ (a Successor’s words)'),
  _ => ar,
};

/// «صححه الألباني» for tight places (home line, capsule): what the book's
/// footnote adds to the source line, or ''. The grading is an Arabic quote,
/// so it stays out of the one-line places of the other languages (the adhkar
/// card shows it in every language).
String isnadBrief(String source, {Takhrij? takhrij, Grading? grading}) => [
  if (!L10n.isEn && !sourceStatesGrade(source))
    ?(takhrij?.grade ?? grading?.brief),
  if (takhrij?.chain != null && chainOf(source) == null)
    isnadTerm(takhrij!.chain!, brief: true),
].join(L10n.sep);

/// [shown] (the source as displayed, maybe translated) followed by the
/// [isnadBrief] of the Arabic [arSource].
String withIsnad(
  String shown,
  String arSource, {
  Takhrij? takhrij,
  Grading? grading,
}) {
  final b = isnadBrief(arSource, takhrij: takhrij, grading: grading);
  return b.isEmpty ? shown : '$shown${L10n.sep}$b';
}

Isnad isnadOf(
  String text,
  String source, {
  required DhikrKind kind,
  Takhrij? takhrij,
  Sharh? sharh,
  Grading? grading,
}) {
  final src = _plain(source);
  // a verse with no hadith behind it has no isnad
  if (kind.isQuran && !_hadithBook.hasMatch(src)) return const Isnad();

  String? narrator = sharh?.narrator;
  if (narrator == null) {
    final m = _narratorInText.firstMatch(text);
    if (m != null) {
      narrator = '${_plain(m[1]!).trim()} رضي الله ${_plain(m[2]!)}';
    }
  }
  // «من قول الحسن البصري»: not narrated from a Companion
  if (src.contains('من قول')) narrator = null;

  return Isnad(
    narrator: narrator,
    verdict: takhrij?.verdict,
    chain: takhrij?.chain ?? chainOf(source),
    grading: grading,
  );
}
