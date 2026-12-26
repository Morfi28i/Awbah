// T-51: a Tasmee session — the microphone, the recognizer, the start/stop
// cues, and the aligner that decides which words to reveal.
//
// The recognizer sits behind [TasmeeEngine]. The normal one is AWBAH's own
// (tasmee_quran_engine.dart, T-77): on the device, with nothing to set up on
// the phone. The phone's or browser's recognizer is only a way out where the
// model cannot run.

import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:speech_to_text/speech_recognition_error.dart';
import 'package:speech_to_text/speech_to_text.dart';

import '../audio.dart';
import '../haptics.dart';
import '../radio.dart';
import 'tajweed/tajweed_pack.dart';
import 'tasmee_aligner.dart';
import 'tasmee_quran_engine.dart';
import 'tasmee_text.dart';

typedef HeardFn = void Function(String transcript, bool isFinal);

/// What made a session impossible to start.
/// [pack]: the model is not on the device yet; [broken]: it cannot run here.
enum TasmeeBlock { none, permission, unavailable, noArabic, pack, broken }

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
  TasmeeEngine engine;
  final TasmeeAligner aligner;

  bool listening = false;

  /// Download of the model, 0..1, or null when nothing is being fetched.
  double? getting;

  /// Why the last download failed, or null.
  TajweedPackError? packError;
  bool _gone = false;

  /// One tap: fetch the model (once, ever), then start listening.
  Future<void> getPack() async {
    final e = engine;
    if (e is! QuranEngine || getting != null) return;
    getting = 0;
    packError = null;
    notifyListeners();
    try {
      await e.prepare(
        progress: (p) {
          if (_gone || (p - (getting ?? 0)).abs() < 0.01) return;
          getting = p;
          notifyListeners();
        },
      );
    } on TajweedPackException catch (x) {
      packError = x.error;
    } catch (_) {
      block = TasmeeBlock.broken;
    }
    if (_gone) return;
    getting = null;
    notifyListeners();
    if (packError == null && block == TasmeeBlock.pack) await start();
  }

  /// The way out where the model cannot run: the phone's own recognizer.
  Future<void> usePhone() async {
    await engine.stop();
    engine = SystemSpeechEngine();
    await start();
  }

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
    final e = engine;
    if (e is QuranEngine) {
      if (!await e.ready()) {
        block = TasmeeBlock.pack;
        if (!_gone) notifyListeners();
        return;
      }
      if (_gone || listening || starting) return;
      e.follow(
        words,
        aligner,
        onSaid: _moved,
        onStopped: (why) {
          if (!listening) return;
          block = why;
          stop();
        },
      );
    }
    starting = true;
    block = TasmeeBlock.none;
    notifyListeners();
    // the recitation player and its sleep timer let go of the audio first
    if (Recitation.I.playing) await Recitation.I.stop();
    await QuranRadio.I.stop();
    await TasmeeCues.start();
    block = await engine.start(_heard, _level);
    if (_gone) {
      // closed while the microphone was opening: let it go again
      await engine.stop();
      return;
    }
    starting = false;
    listening = block == TasmeeBlock.none;
    if (listening) _since = DateTime.now();
    notifyListeners();
  }

  void _heard(String transcript, bool isFinal) {
    if (!listening) return;
    lastHeard = transcript;
    aligner.hear(transcript, isFinal: isFinal);
    _moved();
  }

  void _level() {
    if (!_gone) notifyListeners();
  }

  int _shown = 0;

  /// The aligner took in what was heard: answer it with a touch.
  void _moved() {
    if (!listening) return;
    final before = _shown;
    _shown = aligner.revealed;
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
    _gone = true;
    _pause();
    if (listening) {
      listening = false;
      engine.stop();
      TasmeeCues.stop();
    }
    super.dispose();
  }
}
