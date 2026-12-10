import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sakina/data/prayer.dart';
import 'package:sakina/data/salawat.dart';
import 'package:sakina/data/settings.dart';
import 'package:sakina/services/audio.dart';
import 'package:sakina/services/planner.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// T-42: the separate «الصلاة على النبي ﷺ» reminder; T-44: ayah timings.
void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await Settings.I.load();
    Settings.I
      ..lat = 30.0444
      ..lng = 31.2357;
  });

  test('on by default every hour with its own voice; off at 0', () {
    expect(Settings.I.salawatEvery, 60);
    expect(Settings.I.salawatSound, 'voice');
    expect(Planner.salawatPings(now: DateTime(2026, 12, 9, 3)), isNotEmpty);
    Settings.I.salawatEvery = 0;
    expect(Planner.salawatPings(now: DateTime(2026, 12, 9, 3)), isEmpty);
  });

  test('inside the window, before quiet hours, clear of the adhan', () {
    final s = Settings.I
      ..salawatEvery = 30
      ..salawatFrom = 10 * 60
      ..salawatTo = 20 * 60
      ..quietFrom = 23 * 60;
    final now = DateTime(2026, 12, 9, 3); // a Wednesday
    final pings = Planner.salawatPings(now: now, hours: 20);
    expect(pings, isNotEmpty);
    final t = PrayerEngine.forDate(DateTime(2026, 12, 9), s).times;
    for (final p in pings) {
      expect(p.kind, PingKind.salawat);
      expect(p.payload, 'salawat');
      final m = p.when.hour * 60 + p.when.minute;
      expect(m >= 10 * 60 && m < 20 * 60, isTrue, reason: '${p.when}');
      for (final a in t.values) {
        if (a.day != p.when.day) continue;
        expect(p.when.difference(a).inMinutes.abs() >= 10, isTrue);
      }
      expect(salawatForms.any((f) => f.ar == p.body), isTrue);
      expect(p.big, isNotNull);
    }
  });

  test('twice as often on Friday when chosen', () {
    final s = Settings.I
      ..salawatEvery = 60
      ..salawatFrom = 8 * 60
      ..salawatTo = 22 * 60;
    final fri = DateTime(2026, 12, 11, 3); // Friday
    s.salawatFriday = true;
    final more = Planner.salawatPings(now: fri, hours: 20).length;
    s.salawatFriday = false;
    final normal = Planner.salawatPings(now: fri, hours: 20).length;
    expect(more, greaterThan(normal + 5));
  });

  test('quiet hours win over a late window', () {
    final s = Settings.I
      ..salawatEvery = 15
      ..salawatFrom = 12 * 60
      ..salawatTo = 24 * 60
      ..quietFrom = 21 * 60;
    for (final p in Planner.salawatPings(
      now: DateTime(2026, 12, 9, 3),
      hours: 20,
    )) {
      expect(p.when.hour < 21, isTrue);
    }
    expect(s.salawatTo, 24 * 60);
  });

  test('settings survive save and load', () async {
    Settings.I
      ..salawatEvery = 120
      ..salawatFrom = 6 * 60
      ..salawatTo = 18 * 60
      ..salawatFriday = false
      ..salawatSound = 'silent';
    await Settings.I.save();
    await Settings.I.load();
    expect(Settings.I.salawatEvery, 120);
    expect(Settings.I.salawatFrom, 6 * 60);
    expect(Settings.I.salawatTo, 18 * 60);
    expect(Settings.I.salawatFriday, isFalse);
    expect(Settings.I.salawatSound, 'silent');
  });

  test('the salawat voice ships on Android, iOS and the web', () {
    expect(
      File('android/app/src/main/res/raw/awbah_salawat.mp3').existsSync(),
      isTrue,
    );
    expect(File('assets/sounds/awbah_salawat.wav').existsSync(), isTrue);
    expect(File('web/sounds/awbah_salawat.mp3').existsSync(), isTrue);
    expect(
      File('android/app/src/main/res/raw/keep.xml').readAsStringSync(),
      contains('@raw/awbah_salawat'),
    );
  });

  test('every timed reciter has all 114 surahs, every ayah, in order', () {
    final all = jsonDecode(
      File('assets/quran/ayat_timing.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    expect(all.keys.toSet(), timedReciters);
    for (final id in timedReciters) {
      final r = reciterById(id);
      expect(r.id, id);
      expect(r.timed && r.byAyah && !r.hasEveryAyah, isTrue);
      final m = all[id] as Map<String, dynamic>;
      for (var s = 1; s <= 114; s++) {
        final t = (m['$s'] as List).cast<int>();
        for (var i = 1; i < t.length; i++) {
          expect(t[i] >= t[i - 1], isTrue, reason: '$id $s $i');
        }
      }
      expect((m['2'] as List).length - 1, 286);
      expect((m['1'] as List).length - 1, 7);
    }
    expect(AyahTiming.ayahAt([0, 100, 200, 300], 50), 1);
    expect(AyahTiming.ayahAt([0, 100, 200, 300], 150), 2);
    expect(AyahTiming.ayahAt([0, 100, 200, 300], 999), 3);
    // Minshawi stays on everyayah; whole-surah-only reciters are flagged
    expect(reciterById('muhammad-minshawi/r1').byAyah, isTrue);
    expect(reciterById('islam-sobhi/r1').byAyah, isTrue);
    expect(reciters.any((r) => !r.byAyah), isTrue);
  });
}
