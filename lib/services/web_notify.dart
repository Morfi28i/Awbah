/// T-20: adhan & reminder notifications in the browser PWA.
///
/// The browser has no OS alarms, so these fire from in-page timers while an
/// AWBAH tab is open (also in the background, a little late if the browser
/// throttles it). Only the next 36 hours are armed; [WebNotify.schedule] is
/// called again on every reschedule.
library;

export 'web_notify_stub.dart'
    if (dart.library.js_interop) 'web_notify_web.dart';

/// One browser notification to fire at [when].
class WebPing {
  const WebPing(
    this.when,
    this.title,
    this.body,
    this.tag, {
    this.sound,
    this.silent = false,
  });
  final DateTime when;

  /// A sound the open AWBAH tab plays with the notification (T-42), since a
  /// browser notification can't carry its own sound.
  final String? sound;
  final bool silent;
  final String title;
  final String body;
  final String tag;
}
