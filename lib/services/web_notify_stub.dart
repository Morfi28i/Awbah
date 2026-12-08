import 'web_notify.dart';

/// Non-web platforms use real OS notifications (notify.dart); nothing to do here.
abstract final class WebNotify {
  static bool get supported => false;
  static String get permission => 'unsupported';
  static Future<bool> request() async => false;
  static void schedule(List<WebPing> pings) {}
}
