// T-51: follows the user's recitation through the expected words.
//
// A recognizer reports one "utterance" at a time: partial transcripts that
// keep growing (and may be revised), then a final one, then a new utterance
// starts from nothing. The aligner commits progress at the end of each
// utterance and re-plays the current one from that point on every update,
// so a revised partial never un-reveals a committed word.
//
// Matching only looks at the next word and at most [lookahead] words after
// it: a recognizer that drops a word does not stall the session, while a
// similar phrase far ahead (common between ayat) is not jumped to by one word.
//
// The user may start anywhere: until the first words are placed, the aligner
// looks for what was heard across the whole range (3 words in a row, one
// place only) and starts there; later it moves to another place only on 5
// words in a row. Words passed over by such a move stay hidden — Tasmee only
// shows what was recited.

import 'tasmee_text.dart';

class TasmeeProgress {
  /// Index of the next expected word: words before it are shown, except
  /// the ones inside [gaps].
  final int revealed;

  /// Words that were passed over without being heard (shown dimmed). The
  /// ones not in [hinted] are the mistakes.
  final Set<int> skipped;

  /// Words shown by «لمحة» rather than recited.
  final Set<int> hinted;

  /// Heard words that matched nothing in reach since the last match. Two or
  /// more in a row suggest the user went off the text.
  final int strayRun;

  /// Ranges [start, end) the user moved past without reciting: they stay
  /// hidden (the words before where Tasmee picked them up, for instance).
  final List<(int, int)> gaps;

  const TasmeeProgress(
    this.revealed,
    this.skipped,
    this.strayRun, [
    this.gaps = const [],
    this.hinted = const {},
  ]);

  /// Words passed over without being said: the session's mistakes.
  Set<int> get missed => skipped.difference(hinted);

  /// True when word [i] has been recited (or hinted) and is on show.
  bool shows(int i) {
    if (i >= revealed) return false;
    for (final g in gaps) {
      if (i >= g.$1 && i < g.$2) return false;
    }
    return true;
  }
}

class TasmeeAligner {
  final List<TasmeeWord> words;
  final int lookahead;
  TasmeeAligner(this.words, {this.lookahead = 3}) {
    _committed = _skipSilent(0);
    _revealed = _committed;
  }

  /// Words in a row needed to pick up the recitation somewhere else: before
  /// anything was placed, then once the session is under way.
  static const startRun = 3, moveRun = 5;

  late int _committed;
  late int _revealed;
  final Set<int> _committedSkips = {};
  Set<int> _skips = {};
  final List<(int, int)> _committedGaps = [];
  List<(int, int)> _gaps = const [];
  int _stray = 0;
  bool _placed = false;
  final Set<int> _hinted = {};

  int get revealed => _revealed;
  bool get done => _revealed >= words.length;
  int get spokenTotal => words.where((w) => w.spoken).length;

  /// Signs such as ۞ are revealed together with the word before them.
  int _skipSilent(int i) {
    while (i < words.length && !words[i].spoken) {
      i++;
    }
    return i;
  }

  /// How many heard words (from [i]) say word [at], or 0.
  int _says(List<String> heard, int i, int at) {
    for (final alt in words[at].alts) {
      if (i + alt.length > heard.length) continue;
      var ok = true;
      for (var m = 0; m < alt.length && ok; m++) {
        ok = sameWord(heard[i + m], alt[m]);
      }
      if (ok) return alt.length;
    }
    return 0;
  }

  /// Follows [heard] from word [pos] with the small lookahead.
  ({int pos, int matched, int stray}) _walk(
    List<String> heard,
    int i,
    int pos,
    Set<int> skips,
  ) {
    var matched = 0, stray = 0;
    while (i < heard.length && pos < words.length) {
      var hit = false;
      var at = pos;
      for (var k = 0; k <= lookahead && !hit; k++) {
        if (k > 0) at = _skipSilent(at + 1);
        if (at >= words.length) break;
        final n = _says(heard, i, at);
        if (n == 0) continue;
        for (var p = pos; p < at; p++) {
          if (words[p].spoken) skips.add(p);
        }
        pos = _skipSilent(at + 1);
        i += n;
        matched++;
        stray = 0;
        hit = true;
      }
      if (!hit) {
        stray++;
        i++;
      }
    }
    return (pos: pos, matched: matched, stray: stray);
  }

  /// The one place after [from] where [need]+ heard words run in a row
  /// (heard words before it, such as the isti'adha, are allowed). When two
  /// places fit equally, waits for more words — or, on a final transcript,
  /// takes the nearer one.
  ({int at, int off})? _find(
    List<String> heard,
    int from,
    int need,
    bool isFinal,
  ) {
    ({int at, int off})? best;
    var bestRun = 0;
    var tie = false;
    final lastOff = (heard.length - need).clamp(-1, 6);
    for (var off = 0; off <= lastOff; off++) {
      for (var c = from; c < words.length; c++) {
        if (!words[c].spoken || _says(heard, off, c) == 0) continue;
        var run = 0, h = off, at = c;
        while (h < heard.length && at < words.length) {
          final n = _says(heard, h, at);
          if (n == 0) break;
          run++;
          h += n;
          at = _skipSilent(at + 1);
        }
        if (run < need) continue;
        if (run > bestRun) {
          best = (at: c, off: off);
          bestRun = run;
          tie = false;
        } else if (run == bestRun && c != best!.at) {
          tie = true;
        }
      }
      if (best != null) break; // the fewest leading extra words wins
    }
    if (tie && !isFinal) return null;
    return best;
  }

  /// Feeds the transcript of the current utterance (all of it so far).
  TasmeeProgress hear(String transcript, {bool isFinal = false}) {
    final heard = transcript
        .split(RegExp(r'\s+'))
        .map(skeleton)
        .where((w) => w.isNotEmpty)
        .toList();
    final from = _committed;
    var skips = <int>{..._committedSkips};
    final gaps = [..._committedGaps];
    var r = _walk(heard, 0, from, skips);
    // Not where expected (or barely): the user may have started — or moved —
    // somewhere else in the range.
    final need = _placed ? moveRun : startRun;
    if (heard.length >= need && r.matched < need && from < words.length) {
      final f = _find(heard, from + 1, need, isFinal);
      if (f != null) {
        final moved = <int>{..._committedSkips};
        final r2 = _walk(heard, f.off, f.at, moved);
        if (r2.matched > r.matched) {
          gaps.add((from, f.at));
          skips = moved;
          r = r2;
        }
      }
    }
    _revealed = r.pos;
    _skips = skips;
    _gaps = gaps;
    _stray = r.stray;
    if (isFinal) {
      if (r.matched > 0) _placed = true;
      _committed = r.pos;
      _committedSkips
        ..clear()
        ..addAll(skips);
      _committedGaps
        ..clear()
        ..addAll(gaps);
    }
    return progress;
  }

  /// Feeds the words found by the in-app model ([said]: indices in order) for
  /// the stretch being heard. Same rules as [hear], with exact places: a word
  /// passed over counts once two words after it were said (or the stretch is
  /// over), and a far jump needs a run of words.
  TasmeeProgress hearAt(List<int> said, {int stray = 0, bool isFinal = false}) {
    final skips = <int>{..._committedSkips};
    final gaps = [..._committedGaps];
    var pos = _committed, matched = 0;
    for (var i = 0; i < said.length; i++) {
      final w = said[i];
      if (w < pos || w >= words.length) continue;
      final between = [
        for (var p = pos; p < w; p++)
          if (words[p].spoken) p,
      ];
      if (between.isNotEmpty) {
        final after = said.length - i;
        if (between.length > lookahead) {
          if (after < (_placed || matched > 0 ? moveRun : startRun)) break;
          gaps.add((pos, w));
        } else if (!_placed && matched == 0 && pos == 0 && after >= startRun) {
          gaps.add((pos, w)); // started a little after the first word
        } else {
          if (after < 2 && !isFinal) break;
          skips.addAll(between);
        }
      }
      pos = _skipSilent(w + 1);
      matched++;
    }
    _revealed = pos;
    _skips = skips;
    _gaps = gaps;
    _stray = matched > 0 && stray == 0 ? 0 : stray;
    if (isFinal) {
      if (matched > 0) _placed = true;
      _committed = pos;
      _committedSkips
        ..clear()
        ..addAll(skips);
      _committedGaps
        ..clear()
        ..addAll(gaps);
    }
    return progress;
  }

  /// The words settled so far, and whether the recitation was found.
  int get settled => _committed;
  bool get placed => _placed;

  TasmeeProgress get progress =>
      TasmeeProgress(_revealed, _skips, _stray, _gaps, {..._hinted});

  /// «لمحة»: shows the next word without it being heard.
  void hint() {
    if (done) return;
    _placed = true;
    _hinted.add(_revealed);
    _committedSkips.add(_revealed);
    _skips = {..._skips, _revealed};
    _committed = _skipSilent(_revealed + 1);
    _revealed = _committed;
    _committedGaps
      ..clear()
      ..addAll(_gaps);
    _stray = 0;
  }
}
