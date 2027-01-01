// T-109: what is ticked on a widget is found inside AWBAH, on the day it was
// ticked. T-110: AWBAH carries on from where it was left.
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:sakina/data/days.dart';
import 'package:sakina/data/settings.dart';
import 'package:sakina/services/day_log.dart';
import 'package:sakina/services/notify.dart';
import 'package:sakina/services/resume.dart';
import 'package:sakina/services/web_routes.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  tzdata.initializeTimeZones();
  final s = Settings.I;
  final now = DateTime.now();
  final today = Settings.dayKey(now);
  final yesterday = Settings.dayKey(now.plusDays(-1));
  DateTime at(DateTime d, int h, [int m = 0]) =>
      DateTime(d.year, d.month, d.day, h, m);

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await s.load();
    s
      ..prayedToday = {}
      ..prayedLog = {}
      ..prayedDay = today
      ..tasbihTotal = 0
      ..streak = 0;
    await DayLog.I.load();
  });

  test('left open since yesterday: this morning’s Fajr is not lost', () {
    s
      ..prayedDay = yesterday
      ..prayedToday = {'fajr': true, 'dhuhr': true};
    expect(Inbox.apply('prayed_set', 'fajr:1', now), isTrue);
    expect(s.prayedOn(today, 'fajr'), isTrue);
    expect(s.prayedOn(today, 'dhuhr'), isFalse);
    expect(s.prayedOn(yesterday, 'dhuhr'), isTrue);
  });

  test('yesterday’s ticks stay yesterday’s when AWBAH opens next day', () {
    final y = now.plusDays(-1);
    for (final p in ['fajr', 'dhuhr', 'asr', 'maghrib', 'isha']) {
      expect(Inbox.apply('prayed_set', '$p:1', at(y, 23, 40)), isTrue);
    }
    expect(s.prayedLog[yesterday], hasLength(5));
    expect(s.prayedToday, isEmpty);
    expect(s.streak, 1);
    expect(Inbox.apply('prayed_set', 'asr:0', at(y, 23, 41)), isTrue);
    expect(s.prayedOn(yesterday, 'asr'), isFalse);
    expect(Inbox.apply('tasbih', '33', at(y, 23, 50)), isTrue);
    expect((s.tasbihTotal, s.saidToday()), (33, 0));
    expect(Inbox.apply('read_evening', '', at(y, 20)), isTrue);
    expect(DayLog.I.has(yesterday, DayLog.evening), isTrue);
    expect(DayLog.I.has(today, DayLog.evening), isFalse);
  });

  test('«prayed» on the Isha notification after midnight is last night’s', () {
    final d = now.plusDays(-2);
    expect(Inbox.apply('prayed', 'adhan:isha', at(d, 0, 30)), isTrue);
    expect(s.prayedOn(Settings.dayKey(now.plusDays(-3)), 'isha'), isTrue);
    expect(s.prayedOn(Settings.dayKey(d), 'isha'), isFalse);
  });

  test('a date or a prayer that cannot be right is left out', () {
    expect(Inbox.apply('prayed_set', 'fajr:1', DateTime(1970)), isFalse);
    expect(Inbox.apply('prayed_set', 'fajr:1', now.plusDays(2)), isFalse);
    expect(Inbox.apply('prayed_set', 'nope:1', now), isFalse);
  });

  test('two readings at once count a bead once', () async {
    final sp = await SharedPreferences.getInstance();
    await sp.setString(
      'sakina.inbox.native',
      jsonEncode([
        for (var i = 0; i < 3; i++)
          {'a': 'tasbih', 'p': '1', 't': now.millisecondsSinceEpoch},
      ]),
    );
    await Future.wait([Inbox.drain(), Inbox.drain()]);
    expect(s.tasbihTotal, 3);
  });

  group('carrying on', () {
    test('no intro soon after; it plays again after hours away', () async {
      await Resume.restore(routed: false);
      expect(Resume.quick, isFalse, reason: 'first opening ever');
      await Resume.remember(now.subtract(const Duration(hours: 2)));
      await Resume.restore(routed: false, now: now);
      expect(Resume.quick, isTrue);
      await Resume.remember(now.subtract(const Duration(hours: 5)));
      await Resume.restore(routed: false, now: now);
      expect(Resume.quick, isFalse);
      await Resume.restore(routed: true, now: now);
      expect(Resume.quick, isTrue, reason: 'a widget or a notification');
    });

    test('the same screen and tab within the hour', () async {
      expect(WebRoutes.initialTab, isNull, reason: 'the chosen start tab');
      SharedPreferences.setMockInitialValues({
        'awbah.last.at': now
            .subtract(const Duration(minutes: 5))
            .millisecondsSinceEpoch,
        'awbah.last.path': '/mushaf/25',
        'awbah.last.tab': 1,
      });
      await Resume.restore(routed: true, now: now);
      expect(WebRoutes.initialPath, '/');
      await Resume.restore(routed: false, now: now);
      expect((WebRoutes.initialPath, WebRoutes.initialTab), ('/mushaf/25', 1));
    });
  });
}
