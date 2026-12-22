import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sakina/data/astro.dart';
import 'package:sakina/data/prayer.dart';
import 'package:sakina/data/settings.dart';
import 'package:sakina/theme.dart';
import 'package:sakina/widgets/living_bg.dart';

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
    await Settings.I.load();
  });

  void applyLoc(
    double lat,
    double lng,
    String city,
    String tzId,
    String method,
  ) {
    Settings.I
      ..lat = lat
      ..lng = lng
      ..city = city
      ..timeZoneId = tzId
      ..method = method;
  }

  tearDown(() async {
    LivingBackground.debugNow = null;
    SK.sync(Brightness.dark);
    applyLoc(30.0444, 31.2357, 'القاهرة', 'Africa/Cairo', 'egyptian');
    await Settings.I.save();
  });

  test('MoonPhase.at traces every phase across a 30-day lunar month', () {
    // Start near the Dec 9, 2026 New Moon and step daily for 30 days.
    final start = DateTime.utc(2026, 12, 9, 0, 52);
    final seenNames = <String>{};
    var sawWaxing = false;
    var sawWaning = false;
    var minIllum = 1.0;
    var maxIllum = 0.0;

    for (var day = 0; day < 30; day++) {
      final p = MoonPhase.at(start.add(Duration(days: day)));
      expect(p.illumination.isFinite, isTrue);
      expect(p.elongation.isFinite, isTrue);
      expect(p.illumination, inInclusiveRange(0.0, 1.0));
      seenNames.add(p.nameAr);
      if (p.waxing) sawWaxing = true;
      if (!p.waxing) sawWaning = true;
      minIllum = math.min(minIllum, p.illumination);
      maxIllum = math.max(maxIllum, p.illumination);
    }

    expect(minIllum, lessThan(0.03)); // محاق reached
    expect(maxIllum, greaterThan(0.97)); // بدر reached
    expect(sawWaxing, isTrue);
    expect(sawWaning, isTrue);
    expect(
      seenNames,
      containsAll([
        'محاق',
        'هلال متزايد',
        'أحدب متزايد',
        'بدر',
        'أحدب متناقص',
        'هلال متناقص',
      ]),
    );
  });

  test(
    'solarNoonSine tracks all 12 months & North vs South seasons accurately',
    () {
      final northNoon = <int, double>{};
      final southNoon = <int, double>{};
      for (var m = 1; m <= 12; m++) {
        final d = DateTime.utc(2026, m, 21, 12);
        final n = solarNoonSine(d, 30.0444); // Cairo
        final s = solarNoonSine(d, -33.8688); // Sydney
        expect(n, inInclusiveRange(0.15, 1.0));
        expect(s, inInclusiveRange(0.15, 1.0));
        northNoon[m] = n;
        southNoon[m] = s;
      }
      // June sun is higher than December sun in Cairo; reverse in Sydney.
      expect(northNoon[6]!, greaterThan(northNoon[12]!));
      expect(southNoon[12]!, greaterThan(southNoon[6]!));
      // Equinox lies cleanly between winter & summer.
      expect(northNoon[3]!, greaterThan(northNoon[12]!));
      expect(northNoon[3]!, lessThan(northNoon[6]!));
    },
  );

  testWidgets(
    'LivingBackground paints cleanly across all 24 hours, seasons, and global latitudes',
    (tester) async {
      Future<void> pumpAt(DateTime when, Brightness b) async {
        LivingBackground.debugNow = when;
        SK.sync(b);
        await tester.pumpWidget(
          MaterialApp(
            theme: SK.theme(b),
            home: const Scaffold(
              body: LivingBackground(image: 'assets/bg/isha.jpg'),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 50));
        expect(tester.takeException(), isNull);
      }

      // 1. All 24 hours on equinox in Cairo (both Dark & Light)
      for (final b in Brightness.values) {
        for (var h = 0; h < 24; h++) {
          await pumpAt(DateTime(2026, 3, 21, h, 15), b);
        }
      }

      // 2. Summer solstice & winter solstice + New Moon day in Light & Dark
      for (final d in [
        DateTime(2026, 6, 21, 13, 0),
        DateTime(2026, 6, 21, 23, 30),
        DateTime(2026, 12, 9, 21, 0), // محاق
        DateTime(2026, 12, 21, 7, 15),
      ]) {
        await pumpAt(d, Brightness.dark);
        await pumpAt(d, Brightness.light);
      }

      // 3. Southern Hemisphere (Sydney) & High-latitude (Arctic Tromso) — zero NaN / crash
      Settings.I
        ..lat = -33.8688
        ..lng = 151.2093
        ..city = 'سيدني'
        ..timeZoneId = 'Australia/Sydney'
        ..method = 'mwl';
      await Settings.I.save();
      await pumpAt(
        PrayerEngine.forDate(DateTime.utc(2026, 12, 24)).times[Prayer.isha]!,
        Brightness.dark,
      );

      Settings.I
        ..lat = 69.6492
        ..lng = 18.9553
        ..city = 'ترومسو'
        ..timeZoneId = 'Europe/Oslo'
        ..method = 'mwl';
      await Settings.I.save();
      await pumpAt(DateTime.utc(2026, 6, 21, 12, 0), Brightness.light);
      await pumpAt(DateTime.utc(2026, 12, 21, 12, 0), Brightness.dark);
    },
  );

  testWidgets(
    'a short screen (landscape phone) paints the sky without throwing',
    (tester) async {
      // height × 0.65 < 240 used to make clamp(240, less) throw every frame
      for (final size in const [
        Size(800, 360),
        Size(640, 300),
        Size(400, 200),
      ]) {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        for (final h in [0, 6, 12, 18, 22]) {
          LivingBackground.debugNow = DateTime(2026, 6, 21, h, 10);
          SK.sync(Brightness.dark);
          await tester.pumpWidget(
            MaterialApp(
              theme: SK.theme(Brightness.dark),
              home: const Scaffold(
                body: LivingBackground(image: 'assets/bg/isha.jpg'),
              ),
            ),
          );
          await tester.pump(const Duration(milliseconds: 50));
          expect(tester.takeException(), isNull, reason: '$size $h:10');
        }
      }
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
      LivingBackground.debugNow = null;
    },
  );
}
