// T-51 tajweed: hear a recitation with the offline model and judge it.
//
// audio (16 kHz mono) → 0.4 s of silence each side → log-mel → HisnLabs
// tajweed-v2 (ONNX, riwaya Hafs) → CTC best path (blank 0, repeats
// collapsed): the phonetic script heard, with the model's confidence and the
// time of every symbol → imam rules (tajweed_listen.dart) against the
// expected script of the ayah (tajweed_ref.dart).
import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import 'log_mel.dart';
import 'tajweed_listen.dart';
import 'tajweed_pack.dart';
import 'tajweed_ref.dart';
import 'tajweed_runner.dart';

/// The model's 42 sounds (config.json), after the CTC blank.
const tajweedPhonemes = [
  'ء',
  'ب',
  'ت',
  'ث',
  'ج',
  'ح',
  'خ',
  'د',
  'ذ',
  'ر',
  'ز',
  'س',
  'ش',
  'ص',
  'ض',
  'ط',
  'ظ',
  'ع',
  'غ',
  'ف',
  'ق', //
  'ك',
  'ل',
  'م',
  'ن',
  'ه',
  'و',
  'ي',
  'ا',
  'ۦ',
  'ۥ',
  'َ',
  'ُ',
  'ِ',
  '۪',
  'ـ',
  'ٲ',
  'ڇ',
  'ں',
  '۾',
  'ۜ',
  'ؙ',
];

/// What the model heard.
class TajweedHearing {
  final String heard;
  final List<double> probs; // per symbol
  final List<double> times; // per symbol (s), plus the end of the last one

  /// The model's log-probabilities, [frames × classes], for a single clip;
  /// frame f sounds at `f * step - lead` seconds. Empty for a joined hearing.
  final List<double> lp;
  final int classes;
  final double step, lead;
  const TajweedHearing(
    this.heard,
    this.probs,
    this.times, {
    this.lp = const [],
    this.classes = 0,
    this.step = 0,
    this.lead = 0,
  });
}

/// CTC best path over [lp] (log-probs, row-major [frames × classes]) of a
/// clip of [samples] samples that includes [melLead] of silence each side.
TajweedHearing ctcDecode(
  List<double> lp,
  int frames,
  int classes,
  int samples,
) {
  final step = samples / melSampleRate / frames;
  const lead = melLead / melSampleRate;
  final out = StringBuffer(), probs = <double>[], times = <double>[];
  var prev = 0, last = -1;
  for (var t = 0; t < frames; t++) {
    var best = 0;
    var bv = lp[t * classes];
    for (var c = 1; c < classes; c++) {
      final v = lp[t * classes + c];
      if (v > bv) {
        bv = v;
        best = c;
      }
    }
    if (best != prev && best != 0) {
      out.write(tajweedPhonemes[best - 1]);
      probs.add(math.exp(bv));
      times.add((t + 0.5) * step - lead);
    }
    if (best != 0) last = t;
    prev = best;
  }
  times.add(last >= 0 ? (last + 1) * step - lead : 0.0);
  return TajweedHearing(
    out.toString(),
    probs,
    times,
    lp: lp,
    classes: classes,
    step: step,
    lead: lead,
  );
}

/// Where to cut a long recitation: the quietest 0.2 s between [from] and
/// [to] seconds (a breath), so no sound is split.
int quietCut(Float32List a, double from, double to) {
  const win = 3200;
  final s = (from * melSampleRate).floor(),
      e = math.min(a.length - win, (to * melSampleRate).floor());
  var best = e, bestE = double.infinity;
  for (var i = s; i <= e; i += 800) {
    var en = 0.0;
    for (var k = i; k < i + win; k += 4) {
      en += a[k] * a[k];
    }
    if (en < bestE) {
      bestE = en;
      best = i + win ~/ 2;
    }
  }
  return best;
}

class TajweedEngine {
  TajweedEngine._(this._runner);
  final TajweedRunner _runner;
  static TajweedEngine? _open;
  final tempo =
      <double>[]; // natural madds heard this session: the reciter's own pace

  /// Ready the model (download + check the first time). Throws
  /// [TajweedPackException].
  static Future<TajweedEngine> open({void Function(double)? progress}) async {
    if (_open != null) return _open!;
    final path = await TajweedPack.open(progress: progress);
    // two callers at once (the screen opening, the first tap) share one model
    final wait = _opening ??= _load(path);
    try {
      return await wait;
    } finally {
      if (identical(_opening, wait)) _opening = null;
    }
  }

  static Future<TajweedEngine>? _opening;

  static Future<TajweedEngine> _load(String path) async {
    if (_open != null) return _open!;
    final e = TajweedEngine._(await TajweedRunner.open(path));
    // the very first run sets the model up and is far slower than the rest:
    // spend it on silence, not on the user's first word
    try {
      await e._hear(Float32List(melSampleRate));
    } catch (_) {}
    return _open = e;
  }

  static Future<void> close() async {
    final e = _open;
    _open = null;
    await e?._runner.close();
  }

  /// [audio]: 16 kHz mono in [-1, 1]. Longer than ~29 s is heard in pieces
  /// cut at the quietest breath.
  Future<TajweedHearing> hear(Float32List audio) async {
    const maxSec = 29.0;
    if (audio.length / melSampleRate <= maxSec) return _hear(audio);
    final heard = StringBuffer(), probs = <double>[], times = <double>[];
    var at = 0;
    while (at < audio.length) {
      var end = audio.length;
      if ((end - at) / melSampleRate > maxSec) {
        end = at + quietCut(Float32List.sublistView(audio, at), 18, maxSec);
      }
      final h = await _hear(Float32List.sublistView(audio, at, end));
      final off = at / melSampleRate;
      heard.write(h.heard);
      probs.addAll(h.probs);
      times.addAll([for (var i = 0; i < h.heard.length; i++) h.times[i] + off]);
      at = end;
      if (at >= audio.length) times.add(h.times.last + off);
    }
    return TajweedHearing(heard.toString(), probs, times);
  }

  Future<TajweedHearing> _hear(Float32List clip) async {
    final padded = Float32List(clip.length + 2 * melLead)
      ..setRange(melLead, melLead + clip.length, clip);
    final (frames, mel) = await compute(_mel, padded);
    if (frames < 2) return const TajweedHearing('', [], [0.0]);
    final (lp, n, classes) = await _runner.run(mel, frames);
    return ctcDecode(lp, n, classes, padded.length);
  }

  /// Hear and judge one ayah (or words [from, to) of it).
  Future<List<TajweedWord>> check(
    int surah,
    int ayah,
    Float32List audio, {
    int? from,
    int? to,
  }) async {
    final h = await hear(audio);
    final data = await TajweedRefData.load();
    final ref = data.recited(surah, ayah, h.heard, from: from, to: to);
    return tajweedListen(
      ref,
      h.heard,
      probs: h.probs,
      times: h.times,
      tempo: tempo,
    );
  }
}

(int, Float32List) _mel(Float32List a) => logMel(a);
