import 'package:flutter_test/flutter_test.dart';
import 'package:sakina/data/prayer.dart';
import 'package:sakina/data/settings.dart';
import 'package:sakina/data/short_adhkar.dart';
import 'package:sakina/services/planner.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// T-11: the periodic dhikr reminder.
void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await Settings.I.load();
    Settings.I
      ..lat = 30.0444
      ..lng = 31.2357;
  });

  test('off by default and when the interval is 0', () {
    Settings.I.dhikrEvery = 0;
    expect(Planner.dhikrPings(now: DateTime(2026, 12, 4, 9)), isEmpty);
  });

  test('every hour: spaced, after Fajr, before quiet hours, clear of the adhan, capped', () {
    final s = Settings.I
      ..dhikrEvery = 60
      ..quietFrom = 22 * 60;
    final now = DateTime(2026, 12, 4, 3);
    final pings = Planner.dhikrPings(now: now, max: 40);
    expect(pings, isNotEmpty);
    expect(pings.length, lessThanOrEqualTo(40));
    for (final p in pings) {
      expect(p.kind, PingKind.dhikr);
      expect(p.when.isAfter(now), isTrue);
      final t = PrayerEngine.forDate(p.when, s).times;
      expect(p.when.isAfter(t[Prayer.fajr]!), isTrue);
      expect(p.when.hour * 60 + p.when.minute, lessThan(22 * 60));
      for (final a in [Prayer.fajr, Prayer.dhuhr, Prayer.asr, Prayer.maghrib, Prayer.isha].map((p) => t[p]!)) {
        expect(p.when.difference(a).inMinutes.abs() >= 10, isTrue, reason: '${p.when} vs adhan $a');
      }
      expect(Planner.dhikrPool, contains(p.body));
    }
    for (var i = 1; i < pings.length; i++) {
      expect(pings[i].when.difference(pings[i - 1].when).inMinutes >= 60, isTrue);
    }
    expect(Planner.dhikrPings(now: now, max: 12).length, lessThanOrEqualTo(12));
  });

  test('settings survive save + reload', () async {
    Settings.I
      ..dhikrEvery = 120
      ..dhikrFloat = true
      ..todayHidden = {'ayah'};
    await Settings.I.save();
    Settings.I
      ..dhikrEvery = 0
      ..dhikrFloat = false
      ..todayHidden = {};
    await Settings.I.load();
    expect(Settings.I.dhikrEvery, 120);
    expect(Settings.I.dhikrFloat, isTrue);
    expect(Settings.I.todayHidden, {'ayah'});
  });

  test('synced interval helper updates reminders and migrates sideEvery', () async {
    Settings.I.setSyncedDhikrEvery(1);
    expect(Settings.I.dhikrEvery, 1);
    expect(Settings.I.sideEvery, 0);
    expect(Settings.I.effectiveDhikrEvery, 1);
    expect(Planner.dhikrPings(now: DateTime(2026, 12, 4, 9)), isNotEmpty);

    await Settings.I.save();
    Settings.I.sideEvery = 2;
    expect(Settings.I.effectiveDhikrEvery, 2);
  });

  test('sideAdhkar shows Surah/Ayah for verses and brief virtues for adhkar', () {
    expect(sideAdhkar, isNotEmpty);
    for (final d in sideAdhkar) {
      expect(d.sideMeta.trim(), isNotEmpty);
      if (d.src.contains(':')) {
        expect(d.sideMeta, startsWith('سورة '));
      } else {
        expect(d.virtue?.trim(), isNotEmpty);
      }
    }
  });
}
