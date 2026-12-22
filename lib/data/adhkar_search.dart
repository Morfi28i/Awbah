// Adhkar search: finds the dhikr itself (not only its chapter title) without
// caring about tashkeel, Uthmani marks or alef/ya/ta-marbuta spelling, and
// also through its meaning in the app language and its virtue line.
import 'adhkar.dart';
import 'adhkar_meanings.dart';
import 'places.dart' show Places;

/// One found dhikr: its chapter and its place in that chapter.
class DhikrHit {
  const DhikrHit(this.chapter, this.index);
  final Chapter chapter;
  final int index;
  Dhikr get dhikr => chapter.items[index];
}

final _uthmani = RegExp('[ۖ-ࣰۭ-ࣿ]');
final _punct = RegExp(r'[«»()\[\]﴿﴾.,،؛:!؟?"“”…\-–]');
final _spaces = RegExp(r'\s+');

/// Search form of any text (Arabic or Latin): no marks or punctuation,
/// one alef, ة = ه, ى = ي, lower case, single spaces.
String foldSearch(String s) =>
    Places.fold(s.replaceAll(_uthmani, '').replaceAll(_punct, ' '))
        .replaceAll(_spaces, ' ')
        .trim();

/// Folded Arabic text of every dhikr, built once.
final Map<Dhikr, String> _folded = {};
String _f(Dhikr d) => _folded[d] ??= foldSearch(d.text);

/// Every dhikr whose text, meaning (app language) or virtue contains [query],
/// chapters in their app order, at most [limit]. Empty for a 1-letter query.
List<DhikrHit> searchAdhkar(
  String query, {
  int limit = 40,
  List<Chapter>? within,
}) {
  final q = foldSearch(query);
  if (q.length < 2) return const [];
  final out = <DhikrHit>[];
  final seen = <String>{};
  for (final c in within ?? chapters) {
    for (var i = 0; i < c.items.length; i++) {
      final d = c.items[i];
      final hit =
          _f(d).contains(q) ||
          foldSearch(AdhkarMeanings.of(d.text)?.text ?? '').contains(q) ||
          foldSearch(d.virtue ?? '').contains(q);
      // the same dhikr repeated in many chapters (morning & evening…) once
      if (hit && seen.add('${c.title}|${d.text}')) {
        out.add(DhikrHit(c, i));
        if (out.length >= limit) return out;
      }
    }
  }
  return out;
}

/// Does [c]'s title (Arabic or shown) or any of its adhkar contain [query]?
bool chapterMatches(Chapter c, String shownTitle, String query) {
  final q = foldSearch(query);
  if (q.isEmpty) return true;
  return foldSearch(c.title).contains(q) ||
      foldSearch(shownTitle).contains(q) ||
      (q.length >= 2 && c.items.any((d) => _f(d).contains(q)));
}
