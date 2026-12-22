// T-51: a Tasmee session — the microphone, the recognizer, the start/stop
// cues, and the aligner that decides which words to reveal.
//
// The recognizer sits behind [TasmeeEngine] so the one-time offline pack
// (sherpa_onnx + Tarteel's Quran Whisper, per T-54) can replace the phone's
// own recognizer without touching the screen. Today's engine is the system
// one: Android SpeechRecognizer, iOS SFSpeechRecognizer, Web Speech API.

import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:speech_to_text/speech_recognition_error.dart';
import 'package:speech_to_text/speech_to_text.dart';

import '../audio.dart';
import '../haptics.dart';
import '../radio.dart';
import 'tasmee_aligner.dart';
import 'tasmee_text.dart';

typedef HeardFn = void Function(String transcript, bool isFinal);

/// What made a session impossible to start.
enum TasmeeBlock { none, permission, unavailable, noArabic }

abstract class TasmeeEngine {
  /// Starts listening; [onHeard] gets the running transcript of each utterance.
  Future<TasmeeBlock> start(HeardFn onHeard, void Function() onLevel);
  Future<void> stop();
  double get level; // 0..1 microphone level, for the pulsing button
}

/// The phone's (or browser's) own recognizer, kept listening across pauses.
class SystemSpeechEngine implements TasmeeEngine {
  final SpeechToText _stt = SpeechToText();
  bool _on = false;
  String? _locale;
  HeardFn? _heard;
  void Function()? _onLevel;
  double _level = 0;
  Timer? _restart;

  @override
  double get level => _level;

  @override
  Future<TasmeeBlock> start(HeardFn onHeard, void Function() onLevel) async {
    _heard = onHeard;
    _onLevel = onLevel;
    bool ok;
    try {
      ok = await _stt.initialize(onStatus: _status, onError: _error);
    } catch (_) {
      ok = false;
    }
    if (!ok) {
      return await _stt.hasPermission
          ? TasmeeBlock.unavailable
          : TasmeeBlock.permission;
    }
    _locale ??= await _arabicLocale();
    if (_locale == null) return TasmeeBlock.noArabic;
    _on = true;
    await _listen();
    return TasmeeBlock.none;
  }

  Future<String?> _arabicLocale() async {
    if (kIsWeb) return 'ar-SA'; // the browser lists no locales; it takes this
    try {
      final all = await _stt.locales();
      final ar = all.where((l) => l.localeId.toLowerCase().startsWith('ar'));
      if (ar.isEmpty) return all.isEmpty ? 'ar-SA' : null;
      for (final pref in const ['ar_SA', 'ar-SA', 'ar_EG', 'ar-EG']) {
        for (final l in ar) {
          if (l.localeId == pref) return l.localeId;
        }
      }
      return ar.first.localeId;
    } catch (_) {
      return 'ar-SA';
    }
  }

  Future<void> _listen() async {
    if (!_on) return;
    try {
      await _stt.listen(
        onResult: (r) => _heard?.call(r.recognizedWords, r.finalResult),
        onSoundLevelChange: (db) {
          // Android reports about -2..10 dB, iOS 0..? — squash both to 0..1
          _level = ((db + 2) / 12).clamp(0.0, 1.0);
          _onLevel?.call();
        },
        listenOptions: SpeechListenOptions(
          localeId: _locale,
          partialResults: true,
          cancelOnError: false,
          listenMode: ListenMode.dictation,
          autoPunctuation: false,
          listenFor: const Duration(minutes: 10),
          pauseFor: const Duration(seconds: 6),
        ),
      );
    } catch (_) {
      _again();
    }
  }

  /// The system recognizer ends after each pause; Tasmee keeps going.
  void _again() {
    _restart?.cancel();
    if (!_on) return;
    _restart = Timer(const Duration(milliseconds: 120), () {
      if (_on && !_stt.isListening) _listen();
    });
  }

  void _status(String s) {
    if (s == SpeechToText.doneStatus || s == SpeechToText.notListeningStatus) {
      _again();
    }
  }

  void _error(SpeechRecognitionError e) {
    // no-match and timeouts are ordinary silence; anything else is retried too,
    // a refused permission surfaces on the next start instead
    _again();
  }

  @override
  Future<void> stop() async {
    _on = false;
    _restart?.cancel();
    _level = 0;
    try {
      await _stt.stop();
    } catch (_) {}
  }
}

/// The two Tasmee cues: different sounds and different pulses.
abstract final class TasmeeCues {
  static const startSound = 'sounds/awbah_tasmee_start.wav';
  static const stopSound = 'sounds/awbah_tasmee_stop.wav';
  static AudioPlayer? _p;

  /// Test hook: records the cues instead of playing them.
  @visibleForTesting
  static List<String>? log;

  static Future<void> start() => _cue(startSound, Haptics.mediumImpact);
  static Future<void> stop() => _cue(stopSound, Haptics.done);

  static Future<void> _cue(String sound, Future<void> Function() buzz) async {
    if (log != null) {
      log!.add(sound);
      return;
    }
    unawaited(buzz());
    try {
      final p = _p ??= AudioPlayer()..setReleaseMode(ReleaseMode.stop);
      await p.play(AssetSource(sound), volume: 0.7);
    } catch (_) {}
  }
}

/// One Tasmee run over [words].
class TasmeeSession extends ChangeNotifier {
  TasmeeSession(this.words, {TasmeeEngine? engine})
    : engine = engine ?? SystemSpeechEngine(),
      aligner = TasmeeAligner(words);

  final List<TasmeeWord> words;
  final TasmeeEngine engine;
  final TasmeeAligner aligner;

  bool listening = false;
  bool starting = false;
  TasmeeBlock block = TasmeeBlock.none;
  int hints = 0;
  String lastHeard = '';

  /// Time spent listening (pauses not counted).
  Duration get took =>
      _took +
      (_since == null ? Duration.zero : DateTime.now().difference(_since!));
  Duration _took = Duration.zero;
  DateTime? _since;
  int _mistakesFelt = 0;

  void _pause() {
    if (_since != null) _took += DateTime.now().difference(_since!);
    _since = null;
  }

  TasmeeProgress get progress => aligner.progress;
  bool get done => aligner.done;

  Future<void> start() async {
    if (listening || starting || done) return;
    starting = true;
    block = TasmeeBlock.none;
    notifyListeners();
    // the recitation player and its sleep timer let go of the audio first
    if (Recitation.I.playing) await Recitation.I.stop();
    await QuranRadio.I.stop();
    await TasmeeCues.start();
    block = await engine.start(_heard, notifyListeners);
    starting = false;
    listening = block == TasmeeBlock.none;
    if (listening) _since = DateTime.now();
    notifyListeners();
  }

  void _heard(String transcript, bool isFinal) {
    if (!listening) return;
    lastHeard = transcript;
    final before = aligner.revealed;
    aligner.hear(transcript, isFinal: isFinal);
    final missed = aligner.progress.missed.length;
    if (missed > _mistakesFelt) {
      // a word was passed over: a firmer pulse than the word-by-word tick
      _mistakesFelt = missed;
      Haptics.heavyImpact();
    } else if (aligner.revealed != before) {
      Haptics.selectionClick();
    }
    notifyListeners();
    if (aligner.done) stop();
  }

  /// The word whose first letter the first «لمحة» tap gave away.
  int? letterAt;

  /// «لمحة» in two steps: the next word's first letter, then the word
  /// itself (only that one counts as a peek).
  void hint() {
    if (done) return;
    if (letterAt != aligner.revealed) {
      letterAt = aligner.revealed;
      Haptics.selectionClick();
      notifyListeners();
      return;
    }
    letterAt = null;
    hints++;
    aligner.hint();
    Haptics.lightImpact();
    notifyListeners();
    if (aligner.done) stop();
  }

  Future<void> stop() async {
    if (!listening && !starting) return;
    listening = false;
    starting = false;
    _pause();
    notifyListeners();
    await engine.stop();
    await TasmeeCues.stop();
  }

  @override
  void dispose() {
    _pause();
    if (listening) {
      listening = false;
      engine.stop();
      TasmeeCues.stop();
    }
    super.dispose();
  }
}
