import 'package:geolocator/geolocator.dart';

import '../data/settings.dart';
import 'notify.dart';

/// Gets the device location once and stores it; the app then works fully offline.
class Loc {
  /// Returns null on success, or an Arabic error message.
  static Future<String?> detect() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled())
        return 'شغّل الـ Location من إعدادات الموبايل';
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied)
        perm = await Geolocator.requestPermission();
      if (perm == LocationPermission.denied ||
          perm == LocationPermission.deniedForever)
        return 'محتاجين إذن الموقع، أو اختار مدينتك يدويًا';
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
      s.city = _nearestCityName(pos.latitude, pos.longitude);
      await s.save();
      await Notify.rescheduleAll().catchError((_) {});
      await Notify.refreshWidgets().catchError((_) {});
      return null;
    } catch (e) {
      return 'معرفناش نحدد موقعك، اختار مدينتك يدويًا';
    }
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
