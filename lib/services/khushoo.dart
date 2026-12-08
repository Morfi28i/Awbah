import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../services/haptics.dart';
import '../services/os.dart';

/// Shared focus / Khushoo Mode («وضع الخشوع») controller for Qur'an, Adhkar, and Tasbih.
///
/// Works identically across Android, iOS, and Web:
/// - Enables immersive full-screen chrome hiding (`immersiveSticky` on mobile).
/// - Keeps the screen awake on Android via the `awbah/adhan` channel without extra plugins.
/// - Mutes floating reminders (`SideDhikrHost`) and Tier 1-3 popups until exiting Khushoo.
/// - Exposes reactive listeners so readers smoothly hide secondary controls.
class KhushooMode extends ChangeNotifier {
  KhushooMode._();
  static final KhushooMode I = KhushooMode._();

  static const _ch = MethodChannel('awbah/adhan');

  bool _active = false;
  String? _scope;

  bool get active => _active;
  String? get scope => _scope;

  Future<void> toggle([String? scope]) =>
      _active ? exit() : enter(scope ?? 'focus');

  Future<void> enter([String scope = 'focus']) async {
    if (_active && _scope == scope) return;
    _active = true;
    _scope = scope;
    Haptics.mediumImpact();
    notifyListeners();
    if (!kIsWeb) {
      unawaited(
        SystemChrome.setEnabledSystemUIMode(
          SystemUiMode.immersiveSticky,
        ).catchError((_) {}),
      );
      if (OS.android) {
        unawaited(
          _ch.invokeMethod('keepScreen', {'on': true}).catchError((_) {}),
        );
      }
    }
  }

  Future<void> exit() async {
    if (!_active) return;
    _active = false;
    _scope = null;
    Haptics.selectionClick();
    notifyListeners();
    if (!kIsWeb) {
      unawaited(
        SystemChrome.setEnabledSystemUIMode(
          SystemUiMode.edgeToEdge,
        ).catchError((_) {}),
      );
      if (OS.android) {
        unawaited(
          _ch.invokeMethod('keepScreen', {'on': false}).catchError((_) {}),
        );
      }
    }
  }
}
