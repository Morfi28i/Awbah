// T-77: turns the microphone's sound into «these words were said».
//
// Kept light on purpose: the model runs only when a voice was actually heard
// since the last look, over a few seconds at a time (words already settled
// are cut away), and never while the room is quiet.

import 'dart:math' as math;
import 'dart:typed_data';

import 'tajweed/tajweed_engine.dart';
import 'tasmee_sounds.dart';

const _rate = 16000, _frame = 480; // 30 ms

/// [said]: word indices in order; [stray]: heard words' worth of sound that
/// fits nothing in reach; [settled]: this stretch is over.
typedef SaidFn = void Function(List<int> said, int stray, bool settled);

class TasmeeEar {
  TasmeeEar({
    required this.line,
    required this.hear,
    required this.next,
    required this.placed,
    required this.onSaid,
    this.onBroken,
    double Function()? clock,
  }) : clock = clock ?? _seconds;

  final SoundLine line;
  final Future<TajweedHearing> Function(Float32List audio) hear;

  /// The next word expected, and whether the recitation was found yet.
  final int Function() next;
  final bool Function() placed;
  final SaidFn onSaid;

  /// Seconds from any fixed moment (tests bring their own).
  final double Function() clock;
  static final _watch = Stopwatch()..start();
  static double _seconds() => _watch.elapsedMicroseconds / 1e6;

  /// The model failed three times running: say so rather than sit silent.
  final void Function()? onBroken;
  int _failed = 0;

  /// How much new sound is worth another look (never less than the last look
  /// took, so a slow phone keeps up), and the pause that ends a stretch.
  static const lookEvery = 0.25, pause = 0.5;

  /// A stretch longer than this gives up its settled words.
  static const longest = 5.0, most = 10.0;

  Float32List _buf = Float32List(_rate * 16);
  int _len = 0; // samples held
  int _seen = 0; // frames of _buf already measured
  int _lastVoice = -1; // end (samples) of the last voiced frame, -1: none
  int _looked = 0; // samples held at the last look
  double _floor = 0.004;
  bool _busy = false, _closed = false;
  double _cost = 0; // seconds the last look took
  int looks = 0; // how many times the model ran

  /// 0..1 for the pulsing microphone.
  double level = 0;

  /// Seconds since a voice was last heard.
  double quiet = 0;

  void add(Float32List pcm) {
    if (_closed) return;
    if (_len + pcm.length > _buf.length) {
      final bigger = Float32List(math.max(_buf.length * 2, _len + pcm.length))
        ..setRange(0, _len, _buf);
      _buf = bigger;
    }
    _buf.setRange(_len, _len + pcm.length, pcm);
    _len += pcm.length;
    while ((_seen + 1) * _frame <= _len) {
      var e = 0.0;
      for (var i = _seen * _frame; i < (_seen + 1) * _frame; i++) {
        e += _buf[i] * _buf[i];
      }
      final rms = math.sqrt(e / _frame);
      _seen++;
      // the floor falls at once and climbs slowly, so it follows the room
      _floor = rms < _floor
          ? math.max(0.0006, _floor * 0.7 + rms * 0.3)
          : math.min(0.03, _floor * 1.002);
      final voiced = rms > math.max(0.004, _floor * 2.8);
      level = level * 0.6 + 0.4 * (rms * 7).clamp(0.0, 1.0);
      if (voiced) {
        _lastVoice = _seen * _frame;
        quiet = 0;
      } else {
        quiet += _frame / _rate;
      }
    }
    _pump();
  }

  void close() => _closed = true;

  void _drop(int samples) {
    final n = (samples ~/ _frame * _frame).clamp(0, _len);
    if (n == 0) return;
    _buf.setRange(0, _len - n, Float32List.sublistView(_buf, n, _len).toList());
    _len -= n;
    _seen -= n ~/ _frame;
    _lastVoice = _lastVoice <= n ? -1 : _lastVoice - n;
    _looked = math.max(0, _looked - n);
  }

  Future<void> _pump() async {
    if (_busy || _closed) return;
    if (_lastVoice < 0) {
      // nothing but the room: keep a breath of it before the next word
      if (_len > _rate) _drop(_len - _rate ~/ 3);
      return;
    }
    final over = _len - _lastVoice >= pause * _rate;
    if (!over &&
        (_len - _looked < math.max(lookEvery, _cost) * _rate ||
            _lastVoice <= _looked)) {
      return;
    }
    _busy = true;
    try {
      await _look(over);
      _failed = 0;
    } catch (_) {
      if (++_failed == 3) onBroken?.call();
      _drop(_len); // a stretch the model could not take: carry on listening
    } finally {
      _busy = false;
    }
    if (!_closed) _pump().ignore();
  }

  Future<void> _look(bool over) async {
    // a phone that fell behind takes the backlog a piece at a time
    final late = _len > most * _rate;
    if (late) over = false;
    final end = late
        ? (most * _rate).floor()
        : over
        ? math.min(_len, _lastVoice + _rate ~/ 5)
        : _len;
    _looked = end;
    looks++;
    final began = clock();
    final h = await hear(Float32List.fromList(_buf.sublist(0, end)));
    _cost = clock() - began;
    if (_closed) return;
    final plain = plainSounds(h.heard);
    final at = next();
    var r = locate(
      line,
      plain.text,
      near: at,
      lo: math.max(0, at - 8),
      hi: at + 40,
    );
    // not around here: the user may have started, or moved, elsewhere
    if (r.heard > 9 && r.score < r.heard * 0.45) {
      final far = locate(line, plain.text, near: at);
      if (far.said.length >= (placed() ? 5 : 3) &&
          far.score > r.score + 3 &&
          far.score > far.heard * 0.5) {
        r = far;
      }
    }
    final good = judge(h, plain.from, r, over: over);
    List<SaidWord> reached() => [
      for (final w in good)
        if (w.word >= at) w,
    ];
    var said = reached();
    final stray = r.said.isEmpty
        ? (r.heard > 6 ? 2 : 0)
        : (said.isEmpty || r.tail > 7 ? (r.tail > 7 ? 2 : 0) : 0);
    if (over) {
      await _again(h, plain.from, good, at, end, tail: r.tail > 2);
      if (_closed) return;
      said = reached();
      onSaid([for (final w in said) w.word], stray, true);
      _drop(end);
      return;
    }
    if (end > longest * _rate) {
      // (a move elsewhere needs its whole run of words: that waits)
      final near = said.isEmpty || said.first.word - at <= 3;
      if (good.length >= 4 && near) {
        // settle all but the last two words, and forget their sound
        final keep = good[good.length - 2];
        await _again(h, plain.from, good, at, end, upTo: keep.word);
        if (_closed) return;
        said = reached();
        // (from two sounds earlier, so its first letter is whole)
        final t = h.times[plain.from[math.max(0, keep.from - 2)]];
        onSaid(
          [
            for (final w in said)
              if (w.word < keep.word) w.word,
          ],
          0,
          true,
        );
        _drop(((t - 0.08) * _rate).floor().clamp(0, end));
        onSaid(
          [
            for (final w in said)
              if (w.word >= keep.word) w.word,
          ],
          stray,
          false,
        );
        return;
      }
      if (end >= most * _rate) {
        onSaid([for (final w in said) w.word], stray, true);
        _drop(end - 2 * _rate);
        return;
      }
    }
    onSaid([for (final w in said) w.word], stray, false);
  }

  /// No word is called a slip on one hearing: each one missing from [good] is
  /// listened to again, on its own between the words around it, and joins
  /// [good] if it is there. [tail]: sound was left after the last good word.
  Future<void> _again(
    TajweedHearing h,
    List<int> from,
    List<SaidWord> good,
    int at,
    int end, {
    int? upTo,
    bool tail = false,
  }) async {
    if (good.isEmpty) return;
    double timeAt(int plain) =>
        plain < from.length ? h.times[from[plain]] : end / _rate;
    for (var i = good.length; i >= 0; i--) {
      final left = i == 0 ? null : good[i - 1];
      final right = i == good.length ? null : good[i];
      if (right == null && !tail) continue;
      if (right != null && upTo != null && right.word > upTo) continue;
      final lo = left?.word ?? at;
      final hi = right == null ? math.min(lo + 3, line.words) : right.word + 1;
      final missing = [
        for (
          var w = left == null ? lo : lo + 1;
          w < hi - (right == null ? 0 : 1);
          w++
        )
          if (w >= at && line.has(w)) w,
      ];
      if (missing.isEmpty || missing.length > 4) continue;
      final a = left == null ? 0.0 : math.max(0.0, timeAt(left.from) - 0.3);
      final b = right == null ? end / _rate : timeAt(right.to) + 0.3;
      final cut = Float32List.fromList(
        _buf.sublist(
          (a * _rate).floor().clamp(0, end),
          (b * _rate).ceil().clamp(0, end),
        ),
      );
      if (cut.length < _rate ~/ 4) continue;
      looks++;
      final h2 = await hear(cut);
      if (_closed) return;
      final plain = plainSounds(h2.heard);
      final found = judge(
        h2,
        plain.from,
        locate(line, plain.text, near: lo, lo: lo, hi: hi),
        over: true,
        most: strict,
      );
      final sound = right?.from ?? from.length;
      // its neighbours have to be there too, or another word alike was heard
      final heard = {for (final w in found) w.word};
      if (left != null && !heard.contains(left.word) ||
          right != null && !heard.contains(right.word)) {
        continue;
      }
      good.insertAll(i, [
        for (final w in found)
          if (missing.contains(w.word) && w.off < 0.3)
            (word: w.word, from: sound, to: sound, off: 0, cut: false),
      ]);
    }
  }

  /// Above this, the sound itself says another word was spoken.
  static double limit = 12;

  /// The same, for a word being heard a second time.
  static const strict = 8.0;

  /// Test hook: every doubt weighed.
  static void Function(int word, double doubt)? weighed;

  /// The words of [r] that were really said. One heard exactly is taken as it
  /// is; for the others (and words with no sound of their own in between) the
  /// audio is asked again, between the good words around them.
  /// The last word may be only half spoken: it waits, unless the stretch is
  /// [over].
  List<SaidWord> judge(
    TajweedHearing h,
    List<int> from,
    Located r, {
    bool over = false,
    double? most,
  }) {
    final limit = most ?? TasmeeEar.limit;
    final s = [
      for (final w in r.said)
        if (!w.cut || (over && w == r.said.last)) w,
    ];
    if (s.isEmpty || h.lp.isEmpty) return s;
    double timeAt(int plain) =>
        plain < from.length ? h.times[from[plain]] : h.times.last;
    final out = <SaidWord>[];
    var bridged = -1; // the word whose gap before it was weighed already
    for (var i = 0; i < s.length;) {
      final prev = i == 0 ? null : s[i - 1];
      final gap = prev != null && s[i].word > prev.word + 1;
      if (s[i].off < 0.01 && (!gap || bridged == i)) {
        out.add(s[i]);
        i++;
        continue;
      }
      // the doubtful run, and the exact words on each side of it
      var j = i;
      while (j < s.length &&
          (s[j].off >= 0.01 || (j > i && s[j].word > s[j - 1].word + 1))) {
        j++;
      }
      final left = prev ?? s[i];
      final right = j < s.length ? s[j] : s[s.length - 1];
      if (right.word - left.word > 14) {
        // too far apart to be a slip: the aligner weighs that itself
        out.addAll([
          for (var k = i; k < j; k++)
            if (s[k].off < 1.2) s[k],
        ]);
        i = bridged = j;
        continue;
      }
      final d = doubts(
        h,
        line,
        left.word,
        right.word,
        timeAt(left.from) - 0.04,
        right.to < from.length && !right.cut
            ? timeAt(right.to) - 0.02
            : h.times.last + 0.1,
      );
      final have = {for (var k = i; k < j; k++) s[k].word: s[k]};
      final upto = j < s.length ? right.word - 1 : right.word;
      var at = i < s.length ? s[i].from : 0;
      for (var w = prev == null ? left.word : left.word + 1; w <= upto; w++) {
        weighed?.call(w, d[w]!);
        final own = have[w];
        if (d[w]! <= limit) {
          out.add(own ?? (word: w, from: at, to: at, off: d[w]!, cut: false));
        }
        if (own != null) at = own.to;
      }
      i = bridged = j;
    }
    return out;
  }
}
