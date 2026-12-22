import 'web_notify.dart';

/// Non-web platforms use real OS notifications (notify.dart); nothing to do here.
abstract final class WebNotify {
  static bool get supported => false;
  static String get permission => 'unsupported';
  static bool get pageHidden => false;
  static Future<bool> request() async => false;
  static void schedule(List<WebPing> pings) {}
  static void play(String url) {}
  static void setDocumentLocale(String lang, bool rtl) {}
  static Future<void> show(
    String title,
    String body,
    String tag, {
    bool silent = false,
  }) async {}
}
