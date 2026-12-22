import 'dart:async';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:web/web.dart' as web;

import 'web_notify.dart';

abstract final class WebNotify {
  static final _timers = <Timer>[];
  static Future<web.ServiceWorkerRegistration?>? _reg;

  static bool get supported => web.window.has('Notification');

  /// 'default' | 'granted' | 'denied' | 'unsupported'
  static String get permission =>
      supported ? web.Notification.permission : 'unsupported';

  /// True while the AWBAH tab is in the background (another app or tab is in
  /// front, or the phone screen is off).
  static bool get pageHidden => web.document.hidden;

  /// Must be called from a user gesture (a tap), as browsers require.
  static Future<bool> request() async {
    if (!supported) return false;
    final r = await web.Notification.requestPermission().toDart;
    unawaited(_registration());
    return r.toDart == 'granted';
  }

  /// Phones (Android Chrome, iOS home-screen apps) only show notifications
  /// through a service worker — `new Notification()` is refused there — and
  /// that is also what puts them in the phone's own notification shade.
  static Future<web.ServiceWorkerRegistration?> _registration() =>
      _reg ??= () async {
        try {
          if (!web.window.navigator.has('serviceWorker')) return null;
          final sw = web.window.navigator.serviceWorker;
          await sw.register('/sw.js'.toJS).toDart;
          return await sw.ready.toDart;
        } catch (_) {
          return null;
        }
      }();

  static void schedule(List<WebPing> pings) {
    for (final t in _timers) {
      t.cancel();
    }
    _timers.clear();
    if (permission != 'granted') return;
    unawaited(_registration());
    final now = DateTime.now();
    for (final p in pings) {
      final d = p.when.difference(now);
      if (d.isNegative || d > const Duration(hours: 36)) continue;
      _timers.add(
        Timer(d, () {
          show(p.title, p.body, p.tag, silent: p.silent || p.sound != null);
          final snd = p.sound;
          if (snd != null) play(snd);
        }),
      );
    }
  }

  /// Plays a short sound in the open tab (the browser may refuse before the
  /// first tap on the page; then the notification still shows).
  /// T-54: keep `<html lang dir>` in step with the app language (screen readers,
  /// browser translate and text selection read it; index.html ships `ar/rtl`).
  static void setDocumentLocale(String lang, bool rtl) {
    final html = web.document.documentElement;
    if (html == null) return;
    html.setAttribute('lang', lang);
    html.setAttribute('dir', rtl ? 'rtl' : 'ltr');
  }

  static void play(String url) {
    try {
      final a = web.HTMLAudioElement()..src = url;
      unawaited(a.play().toDart.then((_) {}, onError: (_) {}));
    } catch (_) {}
  }

  /// Posts one system notification now (no-op without permission).
  static Future<void> show(
    String title,
    String body,
    String tag, {
    bool silent = false,
  }) async {
    if (permission != 'granted') return;
    final opts = web.NotificationOptions(
      body: body,
      tag: tag,
      icon: '/icons/Icon-192.png',
      badge: '/icons/Icon-192.png',
      lang: 'ar',
      dir: 'auto',
      silent: silent,
      requireInteraction: tag.startsWith('adhan'),
    );
    final reg = await _registration();
    try {
      if (reg != null) {
        await reg.showNotification(title, opts).toDart;
        return;
      }
    } catch (_) {}
    try {
      web.Notification(title, opts); // desktop browsers without a worker
    } catch (_) {}
  }
}
