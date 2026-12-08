import 'dart:async';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:web/web.dart' as web;

import 'web_notify.dart';

abstract final class WebNotify {
  static final _timers = <Timer>[];

  static bool get supported => web.window.has('Notification');

  /// 'default' | 'granted' | 'denied' | 'unsupported'
  static String get permission =>
      supported ? web.Notification.permission : 'unsupported';

  /// Must be called from a user gesture (a tap), as browsers require.
  static Future<bool> request() async {
    if (!supported) return false;
    final r = await web.Notification.requestPermission().toDart;
    return r.toDart == 'granted';
  }

  static void schedule(List<WebPing> pings) {
    for (final t in _timers) {
      t.cancel();
    }
    _timers.clear();
    if (permission != 'granted') return;
    final now = DateTime.now();
    for (final p in pings) {
      final d = p.when.difference(now);
      if (d.isNegative || d > const Duration(hours: 36)) continue;
      _timers.add(Timer(d, () => _show(p)));
    }
  }

  static void _show(WebPing p) {
    try {
      web.Notification(
        p.title,
        web.NotificationOptions(
          body: p.body,
          tag: p.tag,
          icon: 'icons/Icon-192.png',
          lang: 'ar',
          requireInteraction: p.tag.startsWith('adhan'),
        ),
      );
    } catch (_) {}
  }
}
