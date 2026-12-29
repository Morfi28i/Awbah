// T-77: finds which words of the Mushaf a stretch of recitation says.
//
// The in-app model hears sounds, not words, so there is nothing to spell or
// guess: the sounds heard are laid over the sounds the passage should have
// (tajweed_ref.dart) with a local alignment, and each expected word is judged
// by how well its own stretch was said. Lengths (madd, shadda, ghunnah) are
// ignored here: Tasmee checks the memory, «صحّح تجويدك» checks the tajweed.

import 'dart:math' as math;
import 'dart:typed_data';

import 'tajweed/tajweed_engine.dart';

const _dropped = {'ڇ', '۪', 'ـ', 'ٲ', 'ۜ', 'ؙ'};
const _vowels = {'َ', 'ُ', 'ِ', 'ا', 'ۥ', 'ۦ'};
const _short = {'ا': 'َ', 'ۥ': 'ُ', 'ۦ': 'ِ', 'ں': 'ن', '۾': 'م'};

/// Letters a microphone (or a learner) easily confuses count half.
const _near = {
  'سص', 'تط', 'ذز', 'ذظ', 'زظ', 'دض', 'ظض', 'هح', 'قك', 'ءع', //
  'سث', 'دت', 'نم', 'غخ', 'حخ', 'ذد', 'دط', 'ءه',
};

const _vowelCost = 0.35;

/// The sounds that matter for memory: lengths dropped, runs collapsed.
/// [from] gives, for each kept sound, its place in the original script.
({String text, List<int> from}) plainSounds(String phonemes) {
  final b = StringBuffer();
  final from = <int>[];
  var prev = '';
  for (var i = 0; i < phonemes.length; i++) {
    final c = phonemes[i];
    if (_dropped.contains(c)) continue;
    final p = _short[c] ?? c;
    if (p == prev) continue;
    b.write(p);
    from.add(i);
    prev = p;
  }
  return (text: b.toString(), from: from);
}

double _weight(int c) => _isVowel(c) ? _vowelCost : 1;
final _vowelCodes = {for (final v in _vowels) v.codeUnitAt(0)};
bool _isVowel(int c) => _vowelCodes.contains(c);
final _nearCodes = {
  for (final p in _near) ...{
    p.codeUnitAt(0) << 16 | p.codeUnitAt(1),
    p.codeUnitAt(1) << 16 | p.codeUnitAt(0),
  },
};

double _sub(int a, int b) {
  final va = _isVowel(a), vb = _isVowel(b);
  if (va && vb) return _vowelCost;
  if (va || vb) return 1.35;
  return _nearCodes.contains(a << 16 | b) ? 0.5 : 1;
}

/// The expected sounds of a run of words, ready for [locate].
class SoundLine {
  SoundLine._(
    this.codes,
    this.wordOf,
    this.start,
    this.weight,
    this.ayahEnds,
    this.tanween,
  );

  /// [words]: the phonetic script of each word, in order. [ayahEnds]: words an
  /// ayah ends on (their script is the stopping form); [tanween]: words whose
  /// closing «n» falls at a stop.
  factory SoundLine(
    List<String> words, {
    Set<int> ayahEnds = const {},
    Set<int> tanween = const {},
  }) {
    final codes = <int>[], wordOf = <int>[];
    final start = <int>[], weight = <double>[];
    for (var w = 0; w < words.length; w++) {
      start.add(codes.length);
      var sum = 0.0;
      for (final c in plainSounds(words[w]).text.codeUnits) {
        // the same sound across a word border is said once
        if (codes.isNotEmpty && codes.last == c && sum == 0) continue;
        codes.add(c);
        wordOf.add(w);
        sum += _weight(c);
      }
      weight.add(sum);
    }
    start.add(codes.length);
    return SoundLine._(
      Uint16List.fromList(codes),
      Int32List.fromList(wordOf),
      start,
      weight,
      ayahEnds,
      tanween,
    );
  }

  /// Whether word [w] has a sound of its own.
  bool has(int w) => start[w + 1] > start[w];

  final Uint16List codes;
  final Int32List wordOf;
  final List<int> start;
  final List<double> weight;
  final Set<int> ayahEnds, tanween;
  int get words => weight.length;
}

/// A word laid over what was heard: its place there, and how far off it was
/// (0: exactly as expected).
/// [cut]: its beginning or end lies outside what was heard.
typedef SaidWord = ({int word, int from, int to, double off, bool cut});

class Located {
  const Located(this.said, this.score, this.heard, this.tail);

  /// The words covered by what was heard, in order, good or not.
  final List<SaidWord> said;

  /// Alignment score, against [heard]: the weight of everything heard.
  final double score, heard;

  /// Weight of what was heard after the last word that fits.
  final double tail;

  static const none = Located([], 0, 0, 0);
}

/// Lays [heard] (from [plainSounds]) over words [lo, hi) of [line], close to
/// word [near] when several places fit alike.
Located locate(
  SoundLine line,
  String heard, {
  required int near,
  int lo = 0,
  int? hi,
}) {
  final last = math.min(hi ?? line.words, line.words);
  final a = line.start[lo], n = line.start[last] - a, m = heard.length;
  if (n <= 0 || m == 0) return Located.none;
  final h = heard.codeUnits;
  var total = 0.0;
  for (final c in h) {
    total += _weight(c);
  }
  // 0 start · 1 match/replace · 2 extra sound heard · 3 expected sound missing
  final back = Uint8List((m + 1) * (n + 1));
  final open = Float64List(n + 1);
  for (var j = 0; j <= n; j++) {
    final w = j < n ? line.wordOf[a + j] : last;
    open[j] = -math.min(3.0, 0.12 * (w - near).abs());
  }
  var prev = Float64List.fromList(open), cur = Float64List(n + 1);
  var best = 0.0, bi = 0, bj = 0;
  for (var i = 1; i <= m; i++) {
    final c = h[i - 1], extra = _weight(c);
    cur[0] = open[0];
    for (var j = 1; j <= n; j++) {
      final r = line.codes[a + j - 1];
      final gain = c == r ? _weight(r) : -_sub(c, r);
      var v = open[j], tag = 0;
      final d = prev[j - 1] + gain;
      if (d > v) {
        v = d;
        tag = 1;
      }
      final x = prev[j] - extra;
      if (x > v) {
        v = x;
        tag = 2;
      }
      final y = cur[j - 1] - 0.7 * _weight(r);
      if (y > v) {
        v = y;
        tag = 3;
      }
      cur[j] = v;
      back[i * (n + 1) + j] = tag;
      if (v > best) {
        best = v;
        bi = i;
        bj = j;
      }
    }
    final t = prev;
    prev = cur;
    cur = t;
  }
  if (best <= 0) return Located([], 0, total, total);
  // walk back, charging every difference to the word it falls in
  final cost = <int, double>{};
  final from = <int, int>{}, to = <int, int>{};
  var i = bi, j = bj;
  while (i > 0 && j > 0) {
    final tag = back[i * (n + 1) + j];
    if (tag == 0) break;
    final w = line.wordOf[a + j - 1], r = line.codes[a + j - 1];
    if (tag == 1) {
      final c = h[i - 1];
      if (c != r) {
        cost[w] = (cost[w] ?? 0) + _sub(c, r);
      }
      to[w] ??= i;
      from[w] = i - 1;
      i--;
      j--;
    } else if (tag == 2) {
      cost[w] = (cost[w] ?? 0) + _weight(h[i - 1]);
      i--;
    } else {
      cost[w] = (cost[w] ?? 0) + _weight(r);
      j--;
    }
  }
  final firstJ = j;
  final said = <SaidWord>[];
  for (final w in from.keys.toList()..sort()) {
    // sounds of the word that lie outside the aligned stretch were not heard
    var out = 0.0;
    for (var k = line.start[w]; k < line.start[w + 1]; k++) {
      if (k - a < firstJ || k - a >= bj) out += _weight(line.codes[k]);
    }
    // (a stop drops the last vowel and tanween: nothing is missing then)
    final cut = out > _vowelCost + (line.tanween.contains(w) ? 1 : 0) + 0.01;
    if (cut && out > 0.6 * line.weight[w]) continue;
    said.add((
      word: w,
      from: from[w]!,
      to: to[w]!,
      off: (cost[w] ?? 0) + (cut ? out : 0),
      cut: cut,
    ));
  }
  var tail = 0.0;
  for (var k = bi; k < m; k++) {
    tail += _weight(h[k]);
  }
  return Located(said, best, total, tail);
}

/// Which plain sound each of the model's classes stands for: 0 for silence
/// and lengths, else the sound's code.
final List<int> _classSound = [
  0,
  for (final p in tajweedPhonemes)
    _dropped.contains(p) ? 0 : (_short[p] ?? p).codeUnitAt(0),
];

/// How much the sound itself speaks against each word in [first, last]: the
/// audio between [fromSec] and [toSec] is walked through the expected sounds
/// (each may last as long as it likes), and every moment that sounds clearly
/// like something else is charged to the word it falls in. A letter the model
/// was merely unsure of costs little; a different word costs a lot.
Map<int, double> doubts(
  TajweedHearing h,
  SoundLine line,
  int first,
  int last,
  double fromSec,
  double toSec,
) {
  final frames = h.lp.length ~/ math.max(1, h.classes);
  final f0 = ((fromSec + h.lead) / h.step).floor().clamp(0, frames);
  final f1 = ((toSec + h.lead) / h.step).ceil().clamp(f0, frames);
  final t = f1 - f0;
  // the states: one per expected sound, plus what a reciter may add when
  // joining two ayat (a vowel, or tanween)
  final sound = <int>[], word = <int>[];
  final skip = <bool>[]; // may be left out
  for (var w = first; w <= last; w++) {
    final e = line.start[w + 1];
    for (var k = line.start[w]; k < e; k++) {
      final c = line.codes[k];
      sound.add(c);
      word.add(w);
      skip.add(
        (k == e - 1 && (_isVowel(c) || line.tanween.contains(w))) ||
            (k == e - 2 && line.tanween.contains(w) && _isVowel(c)),
      );
    }
    if (line.ayahEnds.contains(w)) {
      sound.addAll([-1, _nun]);
      word.addAll([w, w]);
      skip.addAll([true, true]);
    }
  }
  final n = sound.length;
  final out = {for (var w = first; w <= last; w++) w: 0.0};
  if (t == 0 || n == 0) return {for (final w in out.keys) w: 99};
  const worst = 7.0; // no single moment may condemn a word by itself
  // cost of hearing state [s] at frame [f], against the best sound there
  final fit = Float64List(t * n);
  final p = Float64List(_classSound.length);
  final enter = <List<double>>[];
  for (var f = 0; f < t; f++) {
    final row = (f0 + f) * h.classes;
    var silent = 0.0, top = 0.0, topVowel = 0.0;
    final by = <int, double>{};
    for (var c = 0; c < h.classes && c < _classSound.length; c++) {
      p[c] = math.exp(h.lp[row + c]);
      final s = _classSound[c];
      if (s == 0) {
        silent += p[c];
      } else {
        by[s] = (by[s] ?? 0) + p[c];
      }
    }
    var topIsVowel = false;
    by.forEach((s, v) {
      if (v > top) {
        top = v;
        topIsVowel = _isVowel(s);
      }
      if (_isVowel(s) && v > topVowel) topVowel = v;
    });
    final ceil = math.max(silent, top);
    for (var s = 0; s < n; s++) {
      final c = sound[s];
      final own = c == -1 ? topVowel : (by[c] ?? 0);
      var d = math.log(ceil / math.max(1e-9, math.max(own, silent)));
      if (top > silent && topIsVowel) d *= 0.4;
      fit[f * n + s] = math.min(worst, d);
    }
    // a sound must be heard at least once: charged on the frame it starts
    enter.add([
      for (var s = 0; s < n; s++)
        () {
          final c = sound[s];
          final own = c == -1 ? topVowel : (by[c] ?? 0);
          final d = math.log(ceil / math.max(1e-9, own));
          return math.min(worst, d) * (c == -1 || _isVowel(c) ? 0.4 : 1);
        }(),
    ]);
  }
  // best path: every frame in one state, states in order
  const inf = 1e18;
  final cost = List.generate(t, (_) => Float64List(n)..fillRange(0, n, inf));
  final came = List.generate(t, (_) => Int32List(n));
  bool reach(int from, int to) {
    for (var k = from + 1; k < to; k++) {
      if (!skip[k]) return false;
    }
    return true;
  }

  for (var s = 0; s < n && reach(-1, s); s++) {
    cost[0][s] = enter[0][s];
    came[0][s] = -1;
  }
  for (var f = 1; f < t; f++) {
    for (var s = 0; s < n; s++) {
      var v = cost[f - 1][s] + fit[f * n + s];
      var c = s;
      for (var q = s - 1; q >= 0 && s - q <= 5; q--) {
        final x = cost[f - 1][q] + enter[f][s];
        if (x < v) {
          v = x;
          c = q;
        }
        if (!skip[q]) break;
      }
      cost[f][s] = v;
      came[f][s] = c;
    }
  }
  var s = n - 1;
  for (var q = n - 1; q >= 0; q--) {
    if (cost[t - 1][q] < cost[t - 1][s]) s = q;
    if (!skip[q]) break;
  }
  if (cost[t - 1][s] >= inf / 2) return {for (final w in out.keys) w: 99};
  for (var f = t - 1; f >= 0; f--) {
    final c = came[f][s];
    out[word[s]] = out[word[s]]! + (c == s ? fit[f * n + s] : enter[f][s]);
    if (c < 0) break;
    s = c;
  }
  return out;
}

final _nun = 'ن'.codeUnitAt(0);
