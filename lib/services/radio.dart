import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

import '../data/l10n.dart';
import '../data/prayer.dart';
import '../data/quran_radio.dart';
import '../data/settings.dart';
import 'audio.dart';
import 'os.dart';

enum RadioState { idle, connecting, live, waiting, failed }

/// T-75: the live radio player. One station at a time, and never together with
/// the recitation or the adhkar audio (each stops the others when it starts).
///
/// Android keeps it alive in the background through `RadioService.kt` (a
/// notification with a stop button); iPhone through the audio background mode.
class QuranRadio extends ChangeNotifier {
  QuranRadio._();
  static final I = QuranRadio._();
  static const _ch = MethodChannel('awbah/radio');

  /// Tests put a silent player in place of the platform one.
  @visibleForTesting
  static Future<void> Function(String url)? debugPlay;

  static const headStart = Duration(seconds: 4);

  AudioPlayer? _p;
  final _subs = <StreamSubscription<dynamic>>[];
  RadioState state = RadioState.idle;
  RadioStation? station;
  int _gen = 0;
  int _drops = 0;

  bool get on => state != RadioState.idle && state != RadioState.failed;
  bool isOn(RadioStation s) => on && station?.id == s.id;

  void _to(RadioState s) {
    state = s;
    notifyListeners();
  }

  AudioPlayer _player() {
    final have = _p;
    if (have != null) return have;
    final p = _p = AudioPlayer();
    // a live stream has no end: «complete» or an error means it was cut
    _subs.add(p.onPlayerComplete.listen((_) => _dropped()));
    _subs.add(p.eventStream.listen((_) {}, onError: (Object _) => _dropped()));
    _ch.setMethodCallHandler((c) async {
      switch (c.method) {
        case 'stop':
          await stop();
        case 'adhanStart':
          await _adhanStart();
        case 'adhanEnd':
          await _adhanEnd();
      }
      return null;
    });
    return p;
  }

  Future<void> toggle(RadioStation s) => isOn(s) ? stop() : play(s);

  Future<void> play(RadioStation s) async {
    if (Recitation.I.playing) await Recitation.I.stop();
    if (Listen.now.value != null) await Listen.stop();
    if (station?.id != s.id) _drops = 0;
    station = s;
    if (Settings.I.radioLast != s.id) {
      Settings.I.radioLast = s.id;
      unawaited(Settings.I.save());
    }
    _watchPrayer();
    await _connect();
  }

  Future<void> _connect() async {
    final s = station;
    if (s == null) return;
    final gen = ++_gen;
    _to(RadioState.connecting);
    unawaited(_native('start', s));
    for (final url in s.urls) {
      try {
        if (debugPlay != null) {
          await debugPlay!(url);
        } else {
          final p = _player();
          await p.stop();
          await p.setVolume(Settings.I.radioVolume);
          final src = await secureUrl(url);
          if (gen != _gen) return;
          await p
              .setSource(UrlSource(src))
              .timeout(const Duration(seconds: 20));
          if (gen != _gen) return;
          // Android's player stops for some 15 s to refill if it runs dry in the
          // first moments, and a live stream only comes in at playing speed. A
          // short head start keeps it steady. (HLS comes in whole chunks.)
          if (OS.android && !src.contains('.m3u8')) {
            await Future<void>.delayed(headStart);
            if (gen != _gen) return;
          }
          await p.resume();
        }
        if (gen != _gen) return;
        _to(RadioState.live);
        _pulse(gen);
        return;
      } catch (_) {
        if (gen != _gen) return;
      }
    }
    await _halt();
    _to(RadioState.failed);
  }

  /// The stream was cut: try again a few times, then say so.
  void _dropped() {
    if (state != RadioState.live) return;
    if (_drops >= 3) {
      unawaited(_halt().then((_) => _to(RadioState.failed)));
      return;
    }
    _drops++;
    final gen = ++_gen;
    _to(RadioState.connecting);
    Timer(Duration(seconds: 2 * _drops), () {
      if (gen == _gen) unawaited(_connect());
    });
  }

  // ---- a stream can also just go quiet (no error, no end) ----
  Timer? _pulseT;
  void _pulse(int gen) {
    _pulseT?.cancel();
    if (debugPlay != null) return;
    Duration? last;
    var moved = false;
    var still = 0;
    _pulseT = Timer.periodic(const Duration(seconds: 5), (t) async {
      if (gen != _gen || state != RadioState.live) return t.cancel();
      Duration? at;
      try {
        at = await _p?.getCurrentPosition();
      } catch (_) {}
      if (gen != _gen || at == null) return;
      if (last != null && at != last) moved = true;
      still = at == last ? still + 1 : 0;
      last = at;
      if (!moved || still < 3) return;
      // Android pauses us without a word when another app or a call takes over
      final why = OS.android
          ? await _ch.invokeMethod<int>('busy').catchError((_) => 0) ?? 0
          : 0;
      if (gen != _gen || why == 2) return;
      if (why == 1) return stop();
      _dropped();
    });
  }

  Future<void> _halt() async {
    _gen++;
    _pulseT?.cancel();
    _sleepT?.cancel();
    _prayerT?.cancel();
    _resumeT?.cancel();
    sleepAt = null;
    unawaited(_native('stop'));
    try {
      await _p?.stop();
    } catch (_) {}
  }

  Future<void> stop() async {
    if (state == RadioState.idle) return;
    await _halt();
    _drops = 0;
    _to(RadioState.idle);
  }

  Future<void> setVolume(double v) async {
    Settings.I.radioVolume = v.clamp(0.05, 1.0);
    notifyListeners();
    try {
      await _p?.setVolume(Settings.I.radioVolume);
    } catch (_) {}
  }

  // ---- sleep timer: fades out over the last 10 seconds ----
  DateTime? sleepAt;

  /// The length picked for the running timer, in minutes.
  int? sleepChosen;
  Timer? _sleepT;
  int? get sleepMinutes => sleepAt == null
      ? null
      : (sleepAt!.difference(DateTime.now()).inSeconds / 60).ceil().clamp(
          0,
          999,
        );

  void setSleep(int? minutes) {
    _sleepT?.cancel();
    sleepChosen = minutes;
    sleepAt = minutes == null
        ? null
        : DateTime.now().add(Duration(minutes: minutes));
    final v = Settings.I.radioVolume;
    _p?.setVolume(v).ignore();
    if (sleepAt != null) {
      var last = sleepMinutes;
      _sleepT = Timer.periodic(const Duration(seconds: 1), (_) {
        final left = sleepAt!.difference(DateTime.now()).inMilliseconds / 1000;
        if (left <= 0) {
          stop();
          return;
        }
        if (left <= 10) _p?.setVolume(v * (left / 10)).ignore();
        if (sleepMinutes != last) {
          last = sleepMinutes;
          notifyListeners();
        }
      });
    }
    notifyListeners();
  }

  // ---- the adhan comes first ----
  // Android: AdhanService tells us when the adhan starts and ends. Elsewhere the
  // adhan is a notification sound, so the radio watches the prayer time itself.
  Timer? _prayerT, _resumeT;

  void _watchPrayer() {
    _prayerT?.cancel();
    if (OS.android || debugPlay != null) return;
    final left = PrayerEngine.next().$2.difference(DateTime.now());
    if (left.isNegative) return;
    _prayerT = Timer(left, () async {
      await _adhanStart();
      if (state != RadioState.waiting) return;
      _resumeT = Timer(const Duration(minutes: 5), _adhanEnd);
    });
  }

  Future<void> _adhanStart() async {
    if (state != RadioState.live && state != RadioState.connecting) return;
    if (!Settings.I.radioAfterAdhan) return stop();
    _gen++;
    _to(RadioState.waiting);
    try {
      await _p?.stop();
    } catch (_) {}
  }

  Future<void> _adhanEnd() async {
    if (state != RadioState.waiting) return;
    _watchPrayer();
    await _connect();
  }

  @visibleForTesting
  Future<void> debugAdhan({required bool start}) =>
      start ? _adhanStart() : _adhanEnd();

  Future<void> _native(String method, [RadioStation? s]) async {
    if (!OS.android || debugPlay != null) return;
    try {
      await _ch.invokeMethod<void>(method, {
        if (s != null) ...{
          'name': s.name,
          'sub': L10n.tr('بث مباشر · ${s.place}', 'Live · ${s.place}'),
          'stop': L10n.tr('إيقاف', 'Stop'),
          'channel': L10n.tr('راديو القرآن', 'Qur’an radio'),
        },
      });
    } catch (_) {}
  }

  /// Some stations answer with a redirect to a plain `http://` address, which
  /// Android and iPhone refuse. The same servers speak HTTPS, so follow the
  /// redirect by hand and stay on HTTPS. (Browsers upgrade it themselves.)
  static Future<String> secureUrl(String url, {http.Client? client}) async {
    if (kIsWeb) return url;
    final c = client ?? http.Client();
    var at = Uri.parse(url);
    try {
      for (var hop = 0; hop < 4; hop++) {
        final r = await c
            .send(http.Request('GET', at)..followRedirects = false)
            .timeout(const Duration(seconds: 10));
        unawaited(r.stream.listen((_) {}).cancel());
        final to = r.headers['location'];
        if (r.statusCode < 300 || r.statusCode > 399 || to == null) break;
        at = at.resolve(to);
        if (at.scheme != 'https') at = at.replace(scheme: 'https');
      }
      return at.toString();
    } catch (_) {
      return url;
    } finally {
      if (client == null) c.close();
    }
  }
}
