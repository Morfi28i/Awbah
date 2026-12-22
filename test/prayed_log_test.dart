// T-60: prayers marked on earlier days stay marked when the Today screen goes back to them.
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sakina/data/settings.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('a new day keeps yesterday\'s marks in the per-day log', () async {
    SharedPreferences.setMockInitialValues({});
    final s = Settings.I;
    await s.load();
    s
      ..prayedDay = '2026-12-14'
      ..prayedToday = {'fajr': true, 'dhuhr': false, 'isha': true};
    await s.save(); // the day rolls over to today here
    expect(s.prayedDay, Settings.dayKey());
    expect(s.prayedToday, isEmpty);
    expect(s.prayedLog['2026-12-14'], ['fajr', 'isha']);
    expect(s.prayedOn('2026-12-14', 'fajr'), isTrue);
    expect(s.prayedOn('2026-12-14', 'dhuhr'), isFalse);
    // survives a restart
    s.prayedLog = {};
    await s.load();
    expect(s.prayedOn('2026-12-14', 'isha'), isTrue);
  });

  test('today reads the live marks', () async {
    SharedPreferences.setMockInitialValues({});
    final s = Settings.I;
    await s.load();
    s.prayedToday = {'asr': true};
    expect(s.prayedOn(Settings.dayKey(), 'asr'), isTrue);
    expect(s.prayedOn(Settings.dayKey(), 'maghrib'), isFalse);
  });

  test('a crafted backup can only bring real days and the five prayers', () async {
    SharedPreferences.setMockInitialValues({
      'sakina.settings.v1': jsonEncode({
        'prayedLog': {
          '2026-12-10': ['fajr', 'evil', 'asr'],
          '../../etc': ['fajr'],
          '2026-12-11': 'fajr',
          '2026-12-12': ['nope'],
        },
      }),
    });
    final s = Settings.I;
    await s.load();
    expect(s.prayedLog, {
      '2026-12-10': ['fajr', 'asr'],
    });
  });

  test('the old marks come back once from the activity feed', () async {
    SharedPreferences.setMockInitialValues({});
    final s = Settings.I;
    await s.load();
    s
      ..prayedLog = {}
      ..prayedLogSeeded = false;
    s.seedPrayedLog([
      ('2026-12-01', 'isha'),
      ('2026-12-01', 'fajr'),
      ('2026-12-01', 'fajr'),
      ('2026-12-02', 'dhuhr'),
      ('bad', 'fajr'),
      ('2026-12-03', 'witr'),
    ]);
    expect(s.prayedLog, {
      '2026-12-01': ['fajr', 'isha'],
      '2026-12-02': ['dhuhr'],
    });
    s.seedPrayedLog([('2026-12-05', 'asr')]); // only once
    expect(s.prayedLog.containsKey('2026-12-05'), isFalse);
  });

  test('the log keeps a bounded number of days', () async {
    SharedPreferences.setMockInitialValues({
      'sakina.settings.v1': jsonEncode({
        'prayedLog': {
          for (var i = 0; i < Settings.prayedLogDays + 30; i++)
            Settings.dayKey(DateTime(2024, 1, 1).add(Duration(days: i))): [
              'fajr',
            ],
        },
      }),
    });
    final s = Settings.I;
    await s.load();
    expect(s.prayedLog.length, Settings.prayedLogDays);
    expect(s.prayedLog.containsKey('2024-01-01'), isFalse);
  });
}
