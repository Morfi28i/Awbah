import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sakina/data/days.dart';
import 'package:sakina/data/prayer.dart';
import 'package:sakina/data/settings.dart';
import 'package:sakina/services/planner.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;

/// T-79: the shortcuts on AWBAH's icon, and the night-prayer reminder.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(tzdata.initializeTimeZones);

  group('icon shortcuts', () {
    const routes = ['mushaf', 'tasmee', 'adhkar', 'tab:3'];

    test('Dart, Android and iOS name the same four', () {
      for (final f in [
        'lib/services/notify.dart',
        'android/app/src/main/kotlin/app/sakina/app/MainActivity.kt',
        'ios/Runner/AppDelegate.swift',
      ]) {
        final src = File(f).readAsStringSync();
        for (final r in routes) {
          expect(
            src.contains("'$r'") || src.contains('"$r"'),
            isTrue,
            reason: '$r in $f',
          );
        }
      }
    });

    test('the web app has the same four, each with its icon', () {
      final m = jsonDecode(File('web/manifest.json').readAsStringSync()) as Map;
      final list = (m['shortcuts'] as List).cast<Map>();
      expect(
        [for (final s in list) s['url']],
        ['/mushaf', '/tasmee', '/adhkar', '/qibla'],
      );
      for (final s in list) {
        final icon = ((s['icons'] as List).first as Map)['src'];
        expect(File('web/$icon').existsSync(), isTrue, reason: '$icon');
      }
    });
  });

  group('night prayer', () {
    final now = DateTime(2026, 12, 29, 14);
    final s = Settings.I;
    tearDown(() => s.nightReminder = false);
    Iterable<Ping> nights() =>
        Planner.plan(now: now).where((p) => p.kind == PingKind.night);

    test('silent until chosen, and remembered', () async {
      expect(s.nightReminder, isFalse);
      expect(nights(), isEmpty);
      SharedPreferences.setMockInitialValues({});
      await s.load();
      expect(s.nightReminder, isFalse);
      s.nightReminder = true;
      await s.save();
      s.nightReminder = false;
      await s.load();
      expect(s.nightReminder, isTrue);
    });

    test('one a night, as the last third begins, before fajr', () {
      s.nightReminder = true;
      final list = nights().toList();
      expect(list, isNotEmpty);
      final days = <int>{};
      for (final p in list) {
        expect(p.when.isAfter(now), isTrue);
        // the night this ping belongs to began the evening before its fajr
        final night = [
          DateTime(p.when.year, p.when.month, p.when.day).plusDays(-1),
          DateTime(p.when.year, p.when.month, p.when.day),
        ].firstWhere((d) => PrayerEngine.night(d).$2.isAtSameMomentAs(p.when));
        expect(days.add(daysBetween(DateTime(2026), night)), isTrue);
        final fajr = PrayerEngine.forDate(night.plusDays(1))
            .times[Prayer.fajr]!;
        expect(p.when.isBefore(fajr), isTrue);
        expect(p.big, contains('('));
        expect(p.payload, 'dua');
      }
    });

    test('after midnight, tonight’s last third still rings', () {
      final early = DateTime(2026, 12, 30, 0, 30);
      final first = Planner.nightPings(early, s).first;
      expect(first.when.difference(early).inHours, lessThan(6));
    });
  });
}
