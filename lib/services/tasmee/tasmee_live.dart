// T-51: Tasmee inside the reader itself. One live session at a time; the
// Surah reader and the Mushaf both draw their ayat through [spanFor], so the
// words disappear in their exact place on the page and come back as heard.

import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../data/quran.dart';
import '../../theme.dart';
import '../audio.dart';
import 'tasmee_history.dart';
import 'tasmee_quran_engine.dart';
import 'tasmee_review.dart';
import 'tasmee_session.dart';
import 'tasmee_text.dart';

/// What a Tasmee run left behind: shown in the bar after it ends, with the
/// mistakes still marked on the (now complete) page.
class TasmeeResult {
  TasmeeResult({
    required this.surah,
    required this.from,
    required this.to,
    required this.words,
    required this.missed,
    required this.hinted,
    required this.recited,
    required this.complete,
    required this.took,
    this.clean = const [],
    this.review = false,
  });

  final Surah surah;
  final int from, to;
  final List<TasmeeWord> words;

  /// Words passed over without being said, and words shown by «لمحة».
  final Set<int> missed, hinted;

  /// Spoken words covered (said, missed or peeked).
  final int recited;
  final bool complete;
  final Duration took;

  /// Ayat said whole, without a mistake or a peek.
  final List<int> clean;

  /// T-79: this run was part of the spaced review.
  final bool review;

  /// The next ayat due for review, once this run is counted.
  ReviewGroup? next;

  /// True once the run is saved, so [next] is known.
  bool counted = false;

  /// Mistakes the last time this same range was recited (null: first time).
  int? before;

  /// Ayat of the range with 3+ mistakes over all sessions.
  List<int> weak = const [];

  int get mistakes => missed.length;

  /// Share of the covered words said from memory.
  int get accuracy => recited == 0
      ? 0
      : ((recited - missed.length - hinted.length).clamp(0, recited) *
                100 /
                recited)
            .round();

  /// Ayat that had a mistake or a peek, in order.
  List<int> get mistakeAyat => {
    for (final i in {...missed, ...hinted}) words[i].ayah,
  }.toList()..sort();
}

class TasmeeLive extends ChangeNotifier {
  TasmeeLive._() {
    // a recitation started by hand would be heard as the user: stop listening
    Recitation.I.addListener(() {
      final s = session;
      if (s != null && s.listening && Recitation.I.playing) s.stop();
    });
  }
  static final I = TasmeeLive._();

  TasmeeSession? session;
  Surah? surah;
  int from = 1, to = 0;
  TasmeeEngine? _engine;

  /// T-79: the current run reviews ayat that slipped before.
  bool reviewing = false;

  /// The last run's summary, until the reader closes it.
  TasmeeResult? result;

  /// True while Tasmee or its summary is on screen.
  bool get showing => session != null || result != null;

  /// Global word index of each ayah's first word, for ayat from..to.
  final List<int> _first = [];

  bool get active => session != null;

  /// Starts Tasmee from ayah [from] of [s] to [to] (default: end of surah).
  Future<void> begin(
    Surah s,
    int from, {
    int? to,
    TasmeeEngine? engine,
    bool listen = true,
    bool review = false,
  }) async {
    end(summary: false);
    result = null;
    reviewing = review;
    _engine = engine;
    surah = s;
    this.from = from.clamp(1, s.ayat.length);
    this.to = (to ?? s.ayat.length).clamp(this.from, s.ayat.length);
    final words = tasmeeWords(
      s.ayat.sublist(this.from - 1, this.to),
      firstAyah: this.from,
    );
    _first.clear();
    var last = -1;
    for (var i = 0; i < words.length; i++) {
      if (words[i].ayah != last) {
        _first.add(i);
        last = words[i].ayah;
      }
    }
    session = TasmeeSession(words, engine: engine ?? QuranEngine(s.n))
      ..addListener(_changed);
    _readFirstWords();
    notifyListeners();
    final e = session!.engine;
    if (!listen && e is QuranEngine) e.warm().ignore();
    if (listen) await session!.start();
  }

  void _changed() {
    notifyListeners();
    // the whole range said: straight to the summary
    if (session?.done ?? false) Future.microtask(end);
  }

  /// Same range, from the beginning.
  Future<void> again() async {
    final s = surah;
    if (s == null) return;
    await begin(s, from, to: to, engine: _engine, review: reviewing);
  }

  /// Again, from the first ayah that had a mistake to the last one.
  Future<void> reciteMistakes() async {
    final r = result;
    if (r == null || r.mistakeAyat.isEmpty) return;
    await begin(
      r.surah,
      r.mistakeAyat.first,
      to: r.mistakeAyat.last,
      engine: _engine,
      review: reviewing,
    );
  }

  Object? _reader;

  /// The reader on screen. One that is replaced by another must not end the
  /// run the new one has started, so only the last to [enter] can [leave].
  void enter(Object reader) => _reader = reader;

  void leave(Object reader) {
    if (_reader != null && !identical(_reader, reader)) return;
    _reader = null;
    end(summary: false);
    dismiss();
  }

  /// Ends Tasmee: the page comes back whole. With [summary], a run that
  /// covered any word leaves its [result] (mistakes marked) until closed.
  void end({bool summary = true}) {
    final s = session;
    if (s == null) return;
    session = null;
    s.removeListener(_changed);
    final p = s.progress;
    var recited = 0;
    final slipped = <int>{}, said = <int>{};
    for (var i = 0; i < s.words.length; i++) {
      final w = s.words[i];
      if (!w.spoken) continue;
      if (p.shows(i)) recited++;
      said.add(w.ayah);
      if (!p.shows(i) || p.missed.contains(i) || p.hinted.contains(i)) {
        slipped.add(w.ayah);
      }
    }
    if (summary && recited > 0) {
      result = TasmeeResult(
        surah: surah!,
        from: from,
        to: to,
        words: s.words,
        missed: p.missed,
        hinted: {...p.hinted},
        recited: recited,
        complete: s.done,
        took: s.took,
        clean: said.difference(slipped).toList(),
        review: reviewing,
      );
      _record(result!);
    }
    s.dispose();
    notifyListeners();
  }

  /// Closes the summary.
  void dismiss() {
    if (result == null) return;
    result = null;
    notifyListeners();
  }

  /// Keeps, on this device only, the mistakes per ayah and per range.
  Future<void> _record(TasmeeResult r) async {
    try {
      final (before, weak) = await TasmeeHistory.record(
        TasmeeEntry(
          at: DateTime.now(),
          surah: r.surah.n,
          from: r.from,
          to: r.to,
          accuracy: r.accuracy,
          mistakes: r.mistakes,
          peeks: r.hinted.length,
          seconds: r.took.inSeconds,
          complete: r.complete,
        ),
        [for (final i in r.missed) r.words[i].ayah],
      );
      r
        ..before = before
        ..weak = weak;
      await TasmeeReview.record(
        r.surah.n,
        slipped: r.mistakeAyat,
        clean: r.clean,
      );
      if (r.review) r.next = TasmeeReview.groups().firstOrNull;
      r.counted = true;
      if (identical(result, r)) notifyListeners();
    } catch (_) {}
  }

  /// «أول كلمة من كل آية»: the first word of each hidden ayah shows faintly.
  bool firstWords = false;
  bool _firstWordsRead = false;
  static const _firstWordsKey = 'tasmee.firstWords';

  Future<void> _readFirstWords() async {
    if (_firstWordsRead) return;
    _firstWordsRead = true;
    try {
      final sp = await SharedPreferences.getInstance();
      firstWords = sp.getBool(_firstWordsKey) ?? false;
      notifyListeners();
    } catch (_) {}
  }

  Future<void> toggleFirstWords() async {
    firstWords = !firstWords;
    notifyListeners();
    try {
      final sp = await SharedPreferences.getInstance();
      await sp.setBool(_firstWordsKey, firstWords);
    } catch (_) {}
  }

  bool covers(int s, int a) =>
      session != null && surah?.n == s && a >= from && a <= to;

  /// The (surah, ayah) of the next word to say, or null.
  (int, int)? get current {
    final s = session;
    if (s == null || surah == null) return null;
    final i = s.progress.revealed.clamp(0, s.words.length - 1);
    return (surah!.n, s.words[i].ayah);
  }

  static final _token = RegExp('[^  ]+');

  /// The ayah as word-by-word spans while it is part of the session, or null.
  /// The text is exactly the original, so lines and pages never move: a
  /// hidden word is only painted transparent, with a soft line under it.
  InlineSpan? spanFor(
    int s,
    int a,
    String text, {
    GestureRecognizer? recognizer,
    Color? ink,
  }) {
    if (session == null) return _marked(s, a, text, recognizer);
    if (!covers(s, a)) return null;
    final sess = session!;
    final p = sess.progress;
    final base = _first[a - from];
    final pen = ink ?? SK.pearl;
    // A hidden word is a soft line in its own place — a blank waiting to be
    // filled — rather than a block over the whole line height.
    final blank = TextStyle(
      color: Colors.transparent,
      decoration: TextDecoration.underline,
      decorationColor: pen.withValues(alpha: SK.isDark ? 0.16 : 0.20),
      decorationThickness: 1.6,
    );
    final waiting = blank.copyWith(
      decorationColor: SK.candle.withValues(alpha: 0.95),
      decorationThickness: 2.6,
    );
    final aid = firstWords;
    final children = <InlineSpan>[];
    var last = 0, j = 0;
    for (final m in _token.allMatches(text)) {
      if (m.start > last) {
        children.add(TextSpan(text: text.substring(last, m.start)));
      }
      final i = base + j;
      final shown = p.shows(i);
      final next = i == p.revealed && sess.listening;
      // the word just heard glows in candle until the next one comes
      final fresh = i == p.revealed - 1 && sess.listening;
      children.add(
        TextSpan(
          text: m[0],
          recognizer: recognizer,
          style: shown
              ? (p.skipped.contains(i)
                    ? TextStyle(color: _tone(p.hinted.contains(i)))
                    : fresh
                    ? TextStyle(color: Color.lerp(pen, SK.candle, 0.6))
                    : null)
              : next
              ? waiting
              : aid && j == 0
              ? TextStyle(color: pen.withValues(alpha: 0.38))
              : blank,
        ),
      );
      last = m.end;
      j++;
    }
    if (last < text.length) children.add(TextSpan(text: text.substring(last)));
    return TextSpan(recognizer: recognizer, children: children);
  }

  /// Mistake ink: soft red for a word passed over, candle for a peek.
  static Color _tone(bool peek) => peek
      ? SK.candle.withValues(alpha: 0.9)
      : Color.lerp(SK.danger, SK.pearl, 0.15)!;

  /// After a run, the ayah in full with only its mistakes coloured.
  InlineSpan? _marked(int s, int a, String text, GestureRecognizer? r) {
    final res = result;
    if (res == null || res.surah.n != s || a < res.from || a > res.to) {
      return null;
    }
    final base = _first[a - res.from];
    final marks = <int, bool>{
      for (final i in res.missed) i: false,
      for (final i in res.hinted) i: true,
    };
    if (!marks.keys.any((i) => res.words[i].ayah == a)) return null;
    final children = <InlineSpan>[];
    var last = 0, j = 0;
    for (final m in _token.allMatches(text)) {
      if (m.start > last) {
        children.add(TextSpan(text: text.substring(last, m.start)));
      }
      final peek = marks[base + j];
      children.add(
        TextSpan(
          text: m[0],
          recognizer: r,
          style: peek == null ? null : TextStyle(color: _tone(peek)),
        ),
      );
      last = m.end;
      j++;
    }
    if (last < text.length) children.add(TextSpan(text: text.substring(last)));
    return TextSpan(recognizer: r, children: children);
  }
}
