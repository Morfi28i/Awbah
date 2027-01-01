// T-101: the Mushaf's words, indexed for the memorizing exercises. The text is
// the app's own, untouched; only a copy without vowels is compared.

import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;

import '../../data/quran.dart';

/// The letters of a word: no vowels or Quranic signs, one shape of alif. The
/// same as Tasmee's plainLetters, without its three regular expressions, for
/// the whole Mushaf is read at once.
String wordLetters(String w) {
  final b = StringBuffer();
  for (final c in w.codeUnits) {
    if (c == 0x622 || c == 0x623 || c == 0x625 || c == 0x671) {
      b.writeCharCode(0x627);
    } else if (c >= 0x621 && c <= 0x64a && c != 0x640) {
      b.writeCharCode(c);
    }
  }
  return b.toString();
}

class AyahWords {
  AyahWords._(this.surahs, this._first, this.words, this.letters, this._after);

  /// Built once; the first call takes a moment.
  static Future<AyahWords> load() => _loading ??= _load();
  static Future<AyahWords>? _loading;

  static Future<AyahWords> _load() async {
    final all = await Quran.load();
    final x = await compute(build, [for (final s in all) s.ayat]);
    try {
      final raw = jsonDecode(
        await rootBundle.loadString('assets/quran/mutashabihat.json'),
      );
      for (final p in raw as List) {
        final a = (p[0] as int) - 1, b = (p[1] as int) - 1;
        (x.twins[a] ??= []).add(b);
        (x.twins[b] ??= []).add(a);
      }
    } catch (_) {} // the exercise still finds pairs of its own
    return x;
  }

  @visibleForTesting
  static AyahWords build(List<List<String>> surahs) {
    final first = <int>[], words = <List<String>>[], letters = <List<String>>[];
    final after = <String, List<int>>{};
    for (final s in surahs) {
      first.add(words.length);
      for (final ayah in s) {
        final w = <String>[], l = <String>[];
        var sign = '';
        for (final t in ayah.replaceAll('\u00a0', ' ').split(' ')) {
          if (t.isEmpty) continue;
          final x = wordLetters(t);
          if (x.isEmpty) {
            sign = '$t '; // ۞ goes with the word it opens
            continue;
          }
          w.add('$sign$t');
          l.add(x);
          sign = '';
        }
        final n = words.length;
        for (var i = 2; i < l.length; i++) {
          (after['${l[i - 2]} ${l[i - 1]}'] ??= []).add(n << 8 | i);
        }
        words.add(w);
        letters.add(l);
      }
    }
    return AyahWords._(
      [for (final s in surahs) s.length],
      first,
      words,
      letters,
      after,
    );
  }

  /// How many ayat each surah has.
  final List<int> surahs;
  final List<int> _first;

  /// By ayah (0..6235): the words as written, and their letters.
  final List<List<String>> words, letters;
  final Map<String, List<int>> _after;

  /// Ayat often mixed up with one another (assets/quran/mutashabihat.json).
  final Map<int, List<int>> twins = {};

  int get length => words.length;
  int at(int surah, int ayah) => _first[surah - 1] + ayah - 1;

  /// (surah, ayah) of an index.
  (int, int) place(int i) {
    var lo = 0, hi = _first.length - 1;
    while (lo < hi) {
      final mid = (lo + hi + 1) ~/ 2;
      _first[mid] <= i ? lo = mid : hi = mid - 1;
    }
    return (lo + 1, i - _first[lo] + 1);
  }

  /// The letters of the ayah before [i] in its surah, or '' at its start.
  String before(int i) => place(i).$2 == 1 ? '' : letters[i - 1].join(' ');

  /// Where else the two words before word [i] of ayah [a] stand: (ayah, the
  /// word after them).
  Iterable<(int, int)> alike(int a, int i) sync* {
    if (i < 2) return;
    final l = letters[a];
    for (final v in _after['${l[i - 2]} ${l[i - 1]}'] ?? const <int>[]) {
      if (v != (a << 8 | i)) yield (v >> 8, v & 255);
    }
  }

  /// How many words in a row are the same before word [i] of [a] and [j] of [b].
  int shared(int a, int i, int b, int j) {
    var n = 0;
    while (n < i && n < j && letters[a][i - 1 - n] == letters[b][j - 1 - n]) {
      n++;
    }
    return n;
  }
}
