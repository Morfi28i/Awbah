import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../data/l10n.dart';
import '../data/settings.dart';
import '../services/haptics.dart';
import '../services/os.dart';
import '../services/radio.dart';

/// Shared focus / Khushoo Mode («وضع الخشوع») controller for Qur'an, Adhkar, and Tasbih.
///
/// On every platform:
/// - Immersive full screen (`immersiveSticky` on mobile).
/// - AWBAH's own reminders wait ([holdUntil]): the floating dhikr, small
///   celebration banners, and the scheduled non-adhan reminders that fall
///   inside the session. The adhan and prayer times are never touched.
///
/// T-67, Android (the whole phone, by the user's choice in Customize):
/// - Keeps the screen awake.
/// - Ringer to vibrate / silent, and AWBAH's own «Do not disturb» rule that
///   lets alarms (the adhan) and media (recitation) through — see
///   `Khushoo.kt`. Everything comes back as it was when the session ends,
///   even after a force-close, a crash or a reboot.
/// iPhone and browsers let no app silence the phone: only AWBAH's own
/// reminders wait there.
class KhushooMode extends ChangeNotifier {
  KhushooMode._();
  static final KhushooMode I = KhushooMode._();

  static const _ch = MethodChannel('awbah/adhan');

  /// Called on enter / exit so scheduled reminders skip the session.
  /// (Set by [Notify] to `rescheduleAll`; kept loose to avoid an import loop.)
  static Future<void> Function()? onChange;

  bool _active = false;
  String? _scope;
  DateTime? _endsAt;
  Timer? _timer;

  /// What Android really did on the last enter (ringer / dnd / granted).
  @visibleForTesting
  Map<Object?, Object?>? lastNative;

  bool get active => _active;
  String? get scope => _scope;

  /// The planned end; null for «until I leave».
  DateTime? get endsAt => _endsAt;

  /// Reminders that fall before this wait (null when nothing is held).
  DateTime? get holdUntil {
    if (!_active || !Settings.I.khushooHold) return null;
    return _endsAt ??
        DateTime.now().add(const Duration(minutes: Settings.khushooSafety));
  }

  Future<void> toggle([String? scope]) =>
      _active ? exit() : enter(scope ?? 'focus');

  Future<void> enter([String scope = 'focus']) async {
    if (_active && _scope == scope) return;
    final wasActive = _active;
    _active = true;
    _scope = scope;
    final s = Settings.I;
    if (!wasActive) {
      final mins = s.khushooMinutes;
      _endsAt = mins > 0 ? DateTime.now().add(Duration(minutes: mins)) : null;
      _timer?.cancel();
      if (_endsAt != null) {
        _timer = Timer(_endsAt!.difference(DateTime.now()), () {
          Haptics.selectionClick();
          exit();
        });
      }
    }
    Haptics.mediumImpact();
    unawaited(QuranRadio.I.stop());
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
        if (!wasActive && _touchesPhone(s)) unawaited(_nativeOn(s));
      }
    }
    if (!wasActive) unawaited(_held());
  }

  Future<void> exit() async {
    if (!_active) return;
    _active = false;
    _scope = null;
    _endsAt = null;
    _timer?.cancel();
    _timer = null;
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
        // always: also undoes a session from before a settings change
        unawaited(_ch.invokeMethod('khushooOff').catchError((_) {}));
      }
    }
    unawaited(_held(always: true));
  }

  /// On launch: a session the app can't see any more (force-closed, crashed)
  /// gives the phone back at once.
  static Future<void> recover() async {
    if (kIsWeb || !OS.android) return;
    try {
      await _ch.invokeMethod('khushooOff');
    } catch (_) {}
  }

  static bool _touchesPhone(Settings s) =>
      s.khushooRinger > 0 || s.khushooDnd || s.khushooHold;

  Future<void> _nativeOn(Settings s) async {
    final end =
        _endsAt ??
        DateTime.now().add(const Duration(minutes: Settings.khushooSafety));
    try {
      final r = await _ch.invokeMethod<Map<Object?, Object?>>('khushooOn', {
        'ringer': s.khushooRinger,
        'dnd': s.khushooDnd,
        'calls': s.khushooCalls,
        'hold': s.khushooHold,
        'endAt': end.millisecondsSinceEpoch,
        'label': L10n.tr('أوبة: وضع الخشوع', 'AWBAH: Khushoo mode'),
      });
      lastNative = r;
    } catch (_) {}
  }

  Future<void> _held({bool always = false}) async {
    if (!always && !Settings.I.khushooHold) return;
    try {
      await onChange?.call();
    } catch (_) {}
  }

  @visibleForTesting
  void resetForTest() {
    _timer?.cancel();
    _timer = null;
    _active = false;
    _scope = null;
    _endsAt = null;
    lastNative = null;
  }
}
