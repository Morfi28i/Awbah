import 'package:geolocator/geolocator.dart';

import '../data/l10n.dart';
import '../data/places.dart';
import '../data/settings.dart';
import 'notify.dart';

/// Gets the device location once and stores it; the app then works fully offline.
class Loc {
  /// Returns null on success, or an Arabic error message.
  static Future<String?> detect() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        return L10n.tr(
          'شغّل الـ Location من إعدادات الموبايل',
          'Turn on Location in your phone settings',
        );
      }
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      if (perm == LocationPermission.denied ||
          perm == LocationPermission.deniedForever) {
        return L10n.tr(
          'محتاجين إذن الموقع، أو اختار مدينتك يدويًا',
          'We need location permission, or pick your city manually',
        );
      }
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 25),
        ),
      );
      final s = Settings.I;
      s.lat = pos.latitude;
      s.lng = pos.longitude;
      s.timeZoneId = null; // GPS uses the phone's current IANA time zone.
      s.manualLocation = false;
      s.method = methodFor(pos.latitude, pos.longitude);
      s.automaticMethod = true;
      s.city = await _nearestName(pos.latitude, pos.longitude);
      await s.save();
      await Notify.rescheduleAll().catchError((_) {});
      await Notify.refreshWidgets().catchError((_) {});
      return null;
    } catch (e) {
      return L10n.tr(
        'معرفناش نحدد موقعك، اختار مدينتك يدويًا',
        'Could not find your location, pick your city manually',
      );
    }
  }

  /// The nearest town's name: the hand-picked list, or the world list
  /// (T-27.1) when one of its towns is closer — so a village gets its own
  /// name instead of the big city 40 km away.
  static Future<String> _nearestName(double lat, double lng) async {
    final near = _nearestCityName(lat, lng);
    try {
      double d(double a, double b) =>
          (a - lat) * (a - lat) + (b - lng) * (b - lng);
      final c = cities.where((c) => c.name == near).firstOrNull;
      final cd = c == null ? 1e9 : d(c.lat, c.lng);
      Place? best;
      var bd = 0.04; // ≈ 20 km
      for (final p in await Places.load()) {
        final pd = d(p.lat, p.lng);
        if (pd < bd) {
          bd = pd;
          best = p;
        }
      }
      if (best != null && bd < cd) return best.name;
    } catch (_) {}
    return near;
  }

  static String _nearestCityName(double lat, double lng) {
    City? best;
    double bd = 1e9;
    for (final c in cities) {
      final d = (c.lat - lat) * (c.lat - lat) + (c.lng - lng) * (c.lng - lng);
      if (d < bd) {
        bd = d;
        best = c;
      }
    }
    return bd < 0.6 ? best!.name : 'موقعك الحالي';
  }

  static Future<void> setCity(City c) async {
    final s = Settings.I;
    s.city = c.name;
    s.lat = c.lat;
    s.lng = c.lng;
    s.manualLocation = true;
    s.timeZoneId = c.timeZoneId;
    if (s.automaticMethod) s.method = c.method;
    await s.save();
    await Notify.rescheduleAll().catchError((_) {});
    await Notify.refreshWidgets().catchError((_) {});
  }
}
