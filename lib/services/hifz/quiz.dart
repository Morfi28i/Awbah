// T-101: «كمّل الآية» and the look-alike ayat. Every question is asked of one
// named ayah, so it has one right answer, and every choice is words as they
// stand in the Mushaf. A wrong choice is never written into the ayah.

import 'dart:math';

import 'ayah_words.dart';

enum QuizKind {
  /// The words that go on from here.
  next,

  /// How the following ayah opens.
  after,

  /// Shared words that go on differently in another ayah.
  alike,
}

/// Words [from]..[to] (not included) of ayah [ayah] (0..6235).
class QuizOption {
  const QuizOption(this.ayah, this.from, this.to, this.text, this.letters);
  final int ayah, from, to;
  final String text, letters;
}

class QuizQuestion {
  const QuizQuestion(
    this.kind,
    this.ayah,
    this.start,
    this.cut,
    this.options,
    this.right,
  );
  final QuizKind kind;

  /// The ayah asked about ([QuizKind.after]: the one before the answer).
  final int ayah;

  /// Its words [start]..[cut] are shown.
  final int start, cut;
  final List<QuizOption> options;
  final int right;

  QuizOption get answer => options[right];
}

class HifzQuiz {
  HifzQuiz(this.x, [Random? random]) : _r = random ?? Random();
  final AyahWords x;
  final Random _r;

  static const round = 10;

  /// Words nothing should stop on: the meaning is cut, or turned around.
  static const _hang = {
    'لا', 'ما', 'لم', 'لن', 'الا', 'ان', 'انما', 'غير', 'ليس', 'اله', 'من', //
    'في', 'على', 'الى', 'عن', 'كلا', 'لو', 'لولا', 'قال', 'قالوا', 'يقولون',
    'وقالت', 'قالت', 'قل', 'لقد', 'قد', 'الذين', 'الذي', 'يايها', 'ثم', 'او',
  };

  /// Ayat that quote what deniers said of Allah. Out of their sentence those
  /// words should not stand alone, so none is cut there or offered from there.
  static const quoted = {
    (2, 116),
    (3, 181),
    (4, 171),
    (5, 17),
    (5, 18),
    (5, 64),
    (5, 72),
    (5, 73), //
    (5, 116), (6, 100), (9, 30), (10, 68), (16, 57), (17, 40), (18, 4),
    (19, 88), (19, 91), (21, 26), (21, 29), (23, 91), (28, 38), (36, 47),
    (37, 149), (37, 152), (37, 153), (37, 158), (39, 4), (43, 16), (43, 19),
    (43, 81), (52, 39), (53, 21), (72, 3), (79, 24),
  };

  late final _quoted = {for (final (s, a) in quoted) x.at(s, a)};

  bool _hangs(String w) =>
      _hang.contains(w) ||
      ((w.startsWith('و') || w.startsWith('ف')) &&
          _hang.contains(w.substring(1)));

  /// A round from [scope] (ayah numbers 0..6235), each ayah once.
  List<QuizQuestion> make(
    List<int> scope, {
    bool alike = false,
    int count = round,
  }) {
    final left = [...scope]..shuffle(_r);
    final out = <QuizQuestion>[];
    for (final a in left) {
      if (out.length == count) break;
      final q = alike
          ? _alike(a)
          : _r.nextInt(3) == 0
          ? _after(a) ?? _next(a)
          : _next(a) ?? _after(a);
      if (q != null) out.add(q);
    }
    return out;
  }

  /// Up to [want] words from [i], not ending where nothing should stop.
  QuizOption? _take(int a, int i, int want) {
    if (_quoted.contains(a)) return null;
    final w = x.words[a], l = x.letters[a];
    var end = min(i + want, w.length);
    while (end > i && end < w.length && _hangs(l[end - 1])) {
      end--;
    }
    if (end <= i || (end - i == 1 && end < w.length)) return null;
    return QuizOption(
      a,
      i,
      end,
      w.sublist(i, end).join(' '),
      l.sublist(i, end).join(' '),
    );
  }

  /// Neither is the other, or its beginning: a choice must be plainly wrong.
  static bool _differ(QuizOption p, QuizOption q) =>
      !'${p.letters} '.startsWith('${q.letters} ') &&
      !'${q.letters} '.startsWith('${p.letters} ');

  QuizQuestion? _ask(
    QuizKind kind,
    int a,
    int start,
    int cut,
    QuizOption right,
    Iterable<QuizOption?> wrong, {
    int need = 3,
  }) {
    final opts = [right];
    for (final o in wrong) {
      if (o == null || !opts.every((p) => _differ(p, o))) continue;
      if (kind != QuizKind.after && _couldBe(a, start, cut, o)) continue;
      opts.add(o);
      if (opts.length == 4) break;
    }
    if (opts.length - 1 < need) return null;
    opts.shuffle(_r);
    return QuizQuestion(kind, a, start, cut, opts, opts.indexOf(right));
  }

  /// The same surah has the same words shown, after the same ayah, going on as
  /// [o] does: nobody could tell which was meant.
  bool _couldBe(int a, int start, int cut, QuizOption o) {
    if (x.place(o.ayah).$1 != x.place(a).$1) return false;
    if (x.shared(a, cut, o.ayah, o.from) < cut - start) return false;
    return x.before(a) == x.before(o.ayah);
  }

  List<T> _mixed<T>(Iterable<T> l) => l.toList()..shuffle(_r);

  /// Choices from around [a]: the same surah first, so they sound possible.
  Iterable<QuizOption?> _near(int a, int want, {bool opening = false}) sync* {
    final (s, _) = x.place(a);
    final lo = x.at(s, 1), hi = lo + x.surahs[s - 1];
    final own = _mixed([
      for (var i = max(lo, a - 14); i < min(hi, a + 15); i++) i,
    ]);
    final around = _mixed([
      for (var i = max(0, lo - 40); i < min(x.length, hi + 40); i++)
        if (i < lo || i >= hi) i,
    ]);
    for (final b in [...own, ...around]) {
      if (opening) {
        yield _take(b, 0, want);
        continue;
      }
      final n = x.words[b].length;
      if (n < 3) continue;
      final i = 1 + _r.nextInt(n - 2);
      if (!_hangs(x.letters[b][i - 1])) yield _take(b, i, want);
    }
  }

  QuizQuestion? _next(int a) {
    final l = x.letters[a];
    if (l.length < 4 || _quoted.contains(a)) return null;
    final cuts = _mixed([
      for (var i = 2; i <= l.length - 2; i++)
        if (!_hangs(l[i - 1])) i,
    ]);
    // a place where the Mushaf really goes on in other ways comes first
    cuts.sort((i, j) => _rank(a, j) - _rank(a, i));
    for (final cut in cuts.take(4)) {
      final want = 3 + _r.nextInt(2);
      final right = _take(a, cut, want);
      if (right == null) continue;
      final q = _ask(QuizKind.next, a, max(0, cut - 14), cut, right, [
        for (final (b, j) in _mixed(x.alike(a, cut))) _take(b, j, want),
        ..._near(a, want),
      ]);
      if (q != null) return q;
    }
    return null;
  }

  int _rank(int a, int i) => min(3, x.alike(a, i).length);

  QuizQuestion? _after(int a) {
    final (s, n) = x.place(a);
    if (n >= x.surahs[s - 1]) return null;
    // said again in the same surah («فبأي آلاء ربكما تكذبان»): which one?
    final own = x.letters[a].join(' ');
    for (var i = 1; i <= x.surahs[s - 1]; i++) {
      if (i != n && x.letters[x.at(s, i)].join(' ') == own) return null;
    }
    final want = 4 + _r.nextInt(2);
    final right = _take(a + 1, 0, want);
    if (right == null) return null;
    final len = x.words[a].length;
    return _ask(QuizKind.after, a, max(0, len - 14), len, right, [
      // what follows this same ayah elsewhere
      for (final (b, _) in _mixed(x.alike(a, len - 1)))
        if (b + 1 < x.length &&
            x.letters[b].join(' ') == x.letters[a].join(' '))
          _take(b + 1, 0, want),
      ..._near(a + 1, want, opening: true),
    ]);
  }

  QuizQuestion? _alike(int a) {
    if (_quoted.contains(a)) return null;
    final l = x.letters[a], known = {...?x.twins[a]};
    // (cut, the other ayah, its word), best known first, then the longest run
    final found = <(int, int, int, int)>[];
    for (var i = 3; i < l.length; i++) {
      if (_hangs(l[i - 1])) continue;
      for (final (b, j) in x.alike(a, i)) {
        if (x.letters[b][j] == l[i]) continue;
        final run = x.shared(a, i, b, j);
        if (known.contains(b) ? run >= 3 : run >= 4) {
          found.add((i, b, j, run + (known.contains(b) ? 100 : 0)));
        }
      }
    }
    if (found.isEmpty) return null;
    found.sort((p, q) => q.$4 - p.$4);
    for (final (cut, b, j, _) in found.take(6)) {
      const want = 4;
      final right = _take(a, cut, want), twin = _take(b, j, want);
      if (right == null || twin == null || !_differ(right, twin)) continue;
      return _ask(QuizKind.alike, a, max(0, cut - 14), cut, right, [
        twin,
        for (final (c, o, k, _) in found)
          if (c == cut && o != b) _take(o, k, want),
      ], need: 1);
    }
    return null;
  }
}
