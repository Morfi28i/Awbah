// T-51 tajweed: what a correct Hafs recitation of a passage sounds like.
//
// The phonetic script and the rule units of every ayah are precomputed by
// tool/tajweed/build_tajweed_ref.py (HisnLabs imam.expected over
// quran-transcript) into assets/quran/tajweed_ref.jsonl: one line per surah,
// per word its script and units, plus the forms a word takes when a breath
// starts on it (S), ends on it (E) or holds it alone (A). Composing a passage
// from those forms gives exactly what imam.expected gives (checked on random
// passages by tool/tajweed/check_compose.py and test/tajweed_test.dart).
import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

import 'edit_ops.dart';

/// One thing a teacher listens for, at [s, e) of the expected script.
class TajweedUnit {
  final int s, e;
  final String
  kind; // madd, qalqalah, ikhfa, iqlab, ghunnah, idgham_ghunnah, shadda, idgham
  final int word;
  final int golden;
  final Set<int> allowed;
  final String rule; // the madd's rule class (NormalMaddRule…), '' otherwise
  final String char;
  const TajweedUnit(
    this.s,
    this.e,
    this.kind,
    this.word, {
    this.golden = 0,
    this.allowed = const {},
    this.rule = '',
    this.char = '',
  });

  TajweedUnit shift(int by, int words) => TajweedUnit(
    s + by,
    e + by,
    kind,
    word + words,
    golden: golden,
    allowed: allowed,
    rule: rule,
    char: char,
  );
}

/// A passage as it should sound, breath by breath.
class TajweedRef {
  final int words; // how many words were recited (a repeated word counts twice)
  final String phonemes;
  final List<(int, int)> spans; // per word: [s, e) in phonemes
  final List<TajweedUnit> units;
  final List<int> index; // per word: its index in the passage
  final List<int> stops; // passage indices of the words the reciter stopped on
  final List<int> restarts; // passage index each breath started from
  final List<int> ends; // positions in the word list where a breath ends
  const TajweedRef(
    this.words,
    this.phonemes,
    this.spans,
    this.units,
    this.index,
    this.stops,
    this.restarts,
    this.ends,
  );
}

class TajweedRefData {
  final List<String> kinds, rules;
  final List<String> _lines; // [header, surah 1, …, surah 114]
  final _surahs = <int, List<dynamic>>{};
  TajweedRefData._(this.kinds, this.rules, this._lines);

  /// From the asset's text (also used by the tests, which read the file).
  factory TajweedRefData.fromText(String text) {
    final lines = const LineSplitter().convert(text);
    final h = jsonDecode(lines.first) as Map<String, dynamic>;
    return TajweedRefData._(
      List<String>.from(h['kinds'] as List),
      List<String>.from(h['rules'] as List),
      lines,
    );
  }

  static TajweedRefData? _cached;
  static Future<TajweedRefData> load() async =>
      _cached ??= TajweedRefData.fromText(
        await rootBundle.loadString('assets/quran/tajweed_ref.jsonl'),
      );

  Map<String, dynamic> _ayah(int s, int a) {
    final su = _surahs[s] ??= jsonDecode(_lines[s]) as List<dynamic>;
    return su[a - 1] as Map<String, dynamic>;
  }

  int wordCount(int s, int a) => (_ayah(s, a)['w'] as List).length;

  /// Words [i, j) of ayah s:a recited in one breath.
  TajweedRef compose(int s, int a, int i, int j) {
    final ay = _ayah(s, a);
    final w = ay['w'] as List;
    final n = w.length;
    final v = (ay['v'] as Map<String, dynamic>?) ?? const {};
    final ph = StringBuffer();
    var len = 0;
    final spans = <(int, int)>[];
    final units = <TajweedUnit>[];
    for (var k = i; k < j; k++) {
      var f = w[k] as List;
      final vk = (v['$k'] as Map<String, dynamic>?) ?? const {};
      List? pick(String key) => vk[key] as List?;
      if (j - i == 1 && n > 1) {
        if (i == 0) {
          f = pick('E') ?? f;
        } else if (j == n) {
          f = pick('S') ?? f;
        } else {
          f = pick('A') ?? f;
        }
      } else if (k == i && i > 0) {
        f = pick('S') ?? f;
      } else if (k == j - 1 && j < n) {
        f = pick('E') ?? f;
      }
      final text = f[0] as String;
      for (final u in f[1] as List) {
        final mask = u[4] as int;
        units.add(
          TajweedUnit(
            (u[0] as int) + len,
            (u[1] as int) + len,
            kinds[u[2] as int],
            k - i,
            golden: u[3] as int,
            allowed: {
              for (var c = 0; c < 8; c++)
                if (mask & (1 << c) != 0) c,
            },
            rule: rules[u[5] as int],
            char: u[6] as String,
          ),
        );
      }
      spans.add((len, len + text.length));
      ph.write(text);
      len += text.length;
    }
    units.sort((x, y) => x.s.compareTo(y.s));
    final count = j - i;
    return TajweedRef(
      count,
      ph.toString(),
      spans,
      units,
      [for (var k = 0; k < count; k++) k],
      const [],
      const [0],
      [count - 1],
    );
  }

  /// The passage (words [from, to) of s:a) as the reciter actually delivered
  /// it: where they stopped and where they started again, often a few words
  /// back. Each breath is judged against its own form, so a correct stop is
  /// not taken for a mistake (imam.recited: greedy splits that explain at
  /// least [margin] sounds better).
  TajweedRef recited(
    int s,
    int a,
    String heard, {
    int? from,
    int? to,
    int back = 4,
    int margin = 3,
  }) {
    heard = heard.replaceAll(' ', '');
    final f0 = from ?? 0, n = (to ?? wordCount(s, a)) - f0;
    final cache = <(int, int), TajweedRef>{};
    TajweedRef ref(int x, int y) =>
        cache[(x, y)] ??= compose(s, a, f0 + x, f0 + y);
    int cost(List<(int, int)> phr) =>
        editDistance(phr.map((p) => ref(p.$1, p.$2).phonemes).join(), heard);
    var phr = <(int, int)>[(0, n)];
    var best = cost(phr);
    while (true) {
      List<(int, int)>? win;
      var c = 0;
      for (var i = 0; i < phr.length; i++) {
        final (x, y) = phr[i];
        for (var k = x + 1; k < y; k++) {
          for (var j = (x + 1 > k - back ? x + 1 : k - back); j <= k; j++) {
            final cand = [
              ...phr.sublist(0, i),
              (x, k),
              (j, y),
              ...phr.sublist(i + 1),
            ];
            final cc = cost(cand);
            if (win == null || cc < c || (cc == c && _lexLess(cand, win))) {
              win = cand;
              c = cc;
            }
          }
        }
      }
      if (win == null || c > best - margin) break;
      best = c;
      phr = win;
    }
    return _join([for (final (x, y) in phr) (ref(x, y), x)]);
  }

  // Python's min over (cost, phrases) tuples: equal costs fall to the
  // lexicographically smaller list of (a, b) pairs
  static bool _lexLess(List<(int, int)> p, List<(int, int)> q) {
    for (var i = 0; i < p.length && i < q.length; i++) {
      if (p[i].$1 != q[i].$1) return p[i].$1 < q[i].$1;
      if (p[i].$2 != q[i].$2) return p[i].$2 < q[i].$2;
    }
    return p.length < q.length;
  }

  static TajweedRef _join(List<(TajweedRef, int)> parts) {
    final ph = StringBuffer();
    var len = 0, words = 0;
    final spans = <(int, int)>[],
        units = <TajweedUnit>[],
        index = <int>[],
        ends = <int>[];
    for (final (r, a) in parts) {
      for (var k = 0; k < r.words; k++) {
        index.add(a + k);
      }
      for (final (x, y) in r.spans) {
        spans.add((x + len, y + len));
      }
      for (final u in r.units) {
        units.add(u.shift(len, words));
      }
      ph.write(r.phonemes);
      len += r.phonemes.length;
      words += r.words;
      ends.add(words - 1);
    }
    return TajweedRef(
      words,
      ph.toString(),
      spans,
      units,
      index,
      [for (final e in ends.sublist(0, ends.length - 1)) index[e]],
      [for (final (_, a) in parts) a],
      ends,
    );
  }
}

/// The app's words of an ayah (waqf marks are not words) and which of them
/// each reference word belongs to: in three ayat the phonetic reference
/// splits one written word in two (لَّوۡمَا ← لو ما، مَالِيَ ← ما لي).
List<String> tajweedAppWords(String text) => text
    .replaceAll(' ', ' ')
    .split(' ')
    .where((w) => w.isNotEmpty && !RegExp(r'^[ۖ-۞۩]+$').hasMatch(w))
    .toList();

int tajweedAppWordOf(int surah, int ayah, int refWord) {
  const merged = {
    (15, 7): 0,
    (27, 20): 3,
    (36, 22): 0,
  }; // the split word's first reference index
  final m = merged[(surah, ayah)];
  if (m == null || refWord <= m) return refWord;
  return refWord - 1;
}
