import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../data/settings.dart';

/// AWBAH's haptics, honouring the «Haptics» switch in Customize.
///
/// On Android the pulses go straight to the vibration motor (`Buzz.kt`) with a
/// real duration and amplitude, so they are felt in the hand even on phones that
/// drop Flutter's HapticFeedback. iOS uses the system impact generators; the web
/// does nothing. Same API as Flutter's HapticFeedback, so call sites read the same.
abstract final class Haptics {
  static const _ch = MethodChannel('awbah/adhan');
  static bool get _on => Settings.I.haptics;
  static bool get _native =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  /// [t]: off/on durations in ms (first one is a delay); [a]: amplitude 0..255 each.
  static Future<void> _buzz(
    List<int> t,
    List<int> a,
    Future<void> Function() fallback,
  ) async {
    if (!_on) return;
    if (_native) {
      try {
        if (await _ch.invokeMethod<bool>('buzz', {'t': t, 'a': a}) == true) {
          return;
        }
      } catch (_) {}
    }
    try {
      if (!kIsWeb) await fallback();
    } catch (_) {}
  }

  static Future<void> selectionClick() =>
      _buzz(const [0, 14], const [0, 70], HapticFeedback.selectionClick);
  static Future<void> lightImpact() =>
      _buzz(const [0, 20], const [0, 110], HapticFeedback.lightImpact);
  static Future<void> mediumImpact() =>
      _buzz(const [0, 32], const [0, 175], HapticFeedback.mediumImpact);
  static Future<void> heavyImpact() =>
      _buzz(const [0, 48], const [0, 255], HapticFeedback.heavyImpact);
  static Future<void> vibrate() =>
      _buzz(const [0, 60], const [0, 220], HapticFeedback.vibrate);

  /// A distinct double pulse in the hand: one dhikr done, on to the next.
  static Future<void> done() =>
      _buzz(const [0, 40, 70, 55], const [0, 190, 0, 255], () async {
        await HapticFeedback.mediumImpact();
        await Future<void>.delayed(const Duration(milliseconds: 110));
        await HapticFeedback.heavyImpact();
      });
}
