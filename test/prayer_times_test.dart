import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sakina/data/prayer.dart';
import 'package:sakina/data/settings.dart';
import 'package:sakina/services/location.dart';

/// Reference: AlMosaly on the owner's phone, Badrashin (Egypt), Saturday 28 Nov 2026.
void main() {
  test('Egyptian method matches AlMosaly to the minute', () async {
    SharedPreferences.setMockInitialValues({});
    await Settings.I.load();
    Settings.I
      ..lat = 29.852
      ..lng = 31.277
      ..timeZoneId = 'Africa/Cairo'
      ..method = 'egyptian'
      ..offsets = {}
      ..dstShift = 0;
    final t = PrayerEngine.forDate(DateTime(2026, 11, 28)).times;
    String hm(DateTime d) => '${d.hour}:${d.minute.toString().padLeft(2, '0')}';
    expect(hm(t[Prayer.fajr]!), '4:57');
    expect(hm(t[Prayer.sunrise]!), '6:30');
    expect(hm(t[Prayer.dhuhr]!), '11:43');
    expect(hm(t[Prayer.asr]!), '14:36');
    expect(hm(t[Prayer.maghrib]!), '16:55');
    expect(hm(t[Prayer.isha]!), '18:17');
  });

  test(
    'manual city selection survives settings reload and updates coordinates',
    () async {
      SharedPreferences.setMockInitialValues({});
      await Settings.I.load();

      Settings.I
        ..automaticMethod = true
        ..hanafiAsr = true
        ..offsets = {Prayer.maghrib.name: 4};

      final selected = cities.firstWhere((c) => c.name == 'المدينة المنورة');
      await Loc.setCity(selected);
      await Settings.I.load();

      expect(Settings.I.city, selected.name);
      expect(Settings.I.lat, selected.lat);
      expect(Settings.I.lng, selected.lng);
      expect(Settings.I.timeZoneId, selected.timeZoneId);
      expect(
        PrayerEngine.today().times[Prayer.fajr]!.timeZoneOffset,
        const Duration(hours: 3),
      );
      expect(Settings.I.method, selected.method);
      expect(Settings.I.hanafiAsr, isTrue);
      expect(Settings.I.offsets[Prayer.maghrib.name], 4);
      expect(Settings.I.manualLocation, isTrue);
    },
  );

  test('manually chosen calculation method survives a city change', () async {
    SharedPreferences.setMockInitialValues({});
    await Settings.I.load();
    Settings.I
      ..automaticMethod = false
      ..method = 'muslim_world_league';

    await Loc.setCity(cities.firstWhere((c) => c.name == 'المدينة المنورة'));

    expect(Settings.I.method, 'muslim_world_league');
    expect(Settings.I.automaticMethod, isFalse);
  });

  test(
    'older manually selected cities migrate to their local timezone',
    () async {
      SharedPreferences.setMockInitialValues({
        'sakina.settings.v1': jsonEncode({
          'city': 'الإسكندرية',
          'lat': 31.2001,
          'lng': 29.9187,
          'manual': true,
          'method': 'egyptian',
        }),
      });
      await Settings.I.load();

      expect(Settings.I.timeZoneId, 'Africa/Cairo');
      expect(PrayerEngine.utcOffset(), const Duration(hours: 2));
      final saved = jsonDecode(
        (await SharedPreferences.getInstance()).getString(
          'sakina.settings.v1',
        )!,
      ) as Map<String, dynamic>;
      expect(saved['timeZoneId'], 'Africa/Cairo');
    },
  );
}
