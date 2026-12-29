// T-77: the in-app Tasmee engine. No phone setting, no speech service and no
// internet after the first download: the microphone goes straight to the
// Quran model AWBAH already uses for tajweed (23 MB, once), on the device.

import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:record/record.dart';

import 'tajweed/log_mel.dart';
import 'tajweed/tajweed_engine.dart';
import 'tajweed/tajweed_pack.dart';
import 'tajweed/tajweed_ref.dart';
import 'tasmee_aligner.dart';
import 'tasmee_ear.dart';
import 'tasmee_session.dart';
import 'tasmee_sounds.dart';
import 'tasmee_text.dart';

/// The expected sounds of [words] (a run of whole ayat of [surah]), one
/// script per word; signs that are never spoken get none.
SoundLine tasmeeLine(TajweedRefData data, int surah, List<TasmeeWord> words) {
  final script = List.filled(words.length, '');
  final ends = <int>{}, tanween = <int>{};
  final mark = RegExp('[\u064B-\u064D\u0656\u0657\u065E\u08F0-\u08F2]');
  for (var i = 0; i < words.length;) {
    final ayah = words[i].ayah;
    final spoken = <int>[];
    for (; i < words.length && words[i].ayah == ayah; i++) {
      if (!words[i].spoken) continue;
      spoken.add(i);
      if (mark.hasMatch(words[i].display)) tanween.add(i);
    }
    final n = data.wordCount(surah, ayah);
    final ref = data.compose(surah, ayah, 0, n);
    for (var k = 0; k < n; k++) {
      final own = tajweedAppWordOf(surah, ayah, k);
      if (own >= spoken.length) continue;
      final (a, b) = ref.spans[k];
      script[spoken[own]] += ref.phonemes.substring(a, b);
    }
    if (spoken.isNotEmpty) ends.add(spoken.last);
  }
  return SoundLine(script, ayahEnds: ends, tanween: tanween);
}

class QuranEngine implements TasmeeEngine {
  QuranEngine(this.surah);
  final int surah;

  AudioRecorder? _rec;
  StreamSubscription<Uint8List>? _sub;
  TasmeeEar? _ear;
  SoundLine? _line;
  void Function(TasmeeBlock why)? _stopped;

  /// With no voice this long the microphone is let go.
  static const idle = 90.0;

  @override
  double get level => _ear?.level ?? 0;

  /// Whether the model is on the device already.
  Future<bool> ready() => TajweedPack.ready();

  /// Downloads (once) and opens the model.
  Future<void> prepare({void Function(double)? progress}) =>
      TajweedEngine.open(progress: progress);

  /// Opens the model ahead of the first tap, when it is on the device.
  Future<void> warm() async {
    try {
      if (await ready()) await TajweedEngine.open();
    } catch (_) {} // the tap itself will say what is wrong
  }

  late List<TasmeeWord> _words;
  late TasmeeAligner _aligner;
  late void Function() _said;

  /// What to follow: the session's words, where it stands, and whom to tell.
  void follow(
    List<TasmeeWord> words,
    TasmeeAligner aligner, {
    required void Function() onSaid,
    required void Function(TasmeeBlock why) onStopped,
  }) {
    _words = words;
    _aligner = aligner;
    _said = onSaid;
    _stopped = onStopped;
  }

  @override
  Future<TasmeeBlock> start(HeardFn onHeard, void Function() onLevel) async {
    if (!await ready()) return TasmeeBlock.pack;
    warm().ignore(); // while the microphone is being asked for
    final rec = _rec ??= AudioRecorder();
    if (!await rec.hasPermission()) return TasmeeBlock.permission;
    final TajweedEngine model;
    try {
      model = await TajweedEngine.open();
      _line ??= tasmeeLine(await TajweedRefData.load(), surah, _words);
    } on TajweedPackException {
      return TasmeeBlock.pack;
    } catch (e) {
      if (kDebugMode) debugPrint('tasmee: $e');
      return TasmeeBlock.broken;
    }
    final ear = _ear = TasmeeEar(
      line: _line!,
      hear: model.hear,
      next: () => _aligner.settled,
      placed: () => _aligner.placed,
      onSaid: (said, stray, settled) {
        _aligner.hearAt(said, stray: stray, isFinal: settled);
        _said();
      },
      onBroken: () => _stopped?.call(TasmeeBlock.broken),
    );
    final Stream<Uint8List> mic;
    try {
      mic = await rec.startStream(
        const RecordConfig(
          encoder: AudioEncoder.pcm16bits,
          sampleRate: melSampleRate,
          numChannels: 1,
        ),
      );
    } catch (e) {
      if (kDebugMode) debugPrint('tasmee mic: $e');
      return TasmeeBlock.permission;
    }
    final left = BytesBuilder(copy: false);
    _sub = mic.listen((b) {
      left.add(b);
      if (left.length < 3200) return; // a tenth of a second at a time
      final all = left.takeBytes();
      final even = all.length & ~1;
      if (even < all.length) left.add(Uint8List.sublistView(all, even));
      final pcm = ByteData.sublistView(all, 0, even);
      final f = Float32List(even ~/ 2);
      for (var i = 0; i < f.length; i++) {
        f[i] = pcm.getInt16(i * 2, Endian.little) / 32768;
      }
      ear.add(f);
      onLevel();
      if (ear.quiet > idle) _stopped?.call(TasmeeBlock.none);
    });
    return TasmeeBlock.none;
  }

  @override
  Future<void> stop() async {
    _ear?.close();
    _ear = null;
    await _sub?.cancel();
    _sub = null;
    final rec = _rec;
    _rec = null;
    try {
      await rec?.stop();
      await rec?.dispose();
    } catch (_) {}
  }
}
