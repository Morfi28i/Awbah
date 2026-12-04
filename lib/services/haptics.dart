import 'package:flutter/services.dart';

import '../data/settings.dart';

/// AWBAH's haptics, honouring the «Haptics» switch in Customize.
/// Same API as Flutter's HapticFeedback, so call sites read the same.
abstract final class Haptics {
  static bool get _on => Settings.I.haptics;
  static Future<void> selectionClick() async { if (_on) await HapticFeedback.selectionClick(); }
  static Future<void> lightImpact() async { if (_on) await HapticFeedback.lightImpact(); }
  static Future<void> mediumImpact() async { if (_on) await HapticFeedback.mediumImpact(); }
  static Future<void> heavyImpact() async { if (_on) await HapticFeedback.heavyImpact(); }
  static Future<void> vibrate() async { if (_on) await HapticFeedback.vibrate(); }
}
