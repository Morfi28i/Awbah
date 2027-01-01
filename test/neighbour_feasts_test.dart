// T-111: feasts of the non-Muslims of the user's country.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sakina/data/l10n.dart';
import 'package:sakina/data/neighbour_feasts.dart';
import 'package:sakina/data/settings.dart';
import 'package:sakina/services/planner.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  tzdata.initializeTimeZones();

  test('Easter falls on its known dates, East and West', () {
    final west = {2024: '3-31', 2025: '4-20', 2026: '4-5', 2027: '3-28'};
    final east = {2024: '5-5', 2025: '4-20', 2026: '4-12', 2027: '5-2'};
    String md(DateTime d) => '${d.month}-${d.day}';
    west.forEach((y, d) => expect(md(easterOf(y, eastern: false)), d));
    east.forEach((y, d) => expect(md(easterOf(y, eastern: true)), d));
    for (var y = 2024; y < 2100; y++) {
      for (final e in [true, false]) {
        expect(easterOf(y, eastern: e).weekday, DateTime.sunday);
      }
    }
  });

  test('each country gets the day its own people keep', () {
    NeighbourFeast? on(int y, int m, int d, String z) =>
        neighbourFeastOn(DateTime(y, m, d, 15), z);
    const c = NeighbourFeast.christmas;
    expect(on(2027, 1, 7, 'Africa/Cairo'), c);
    expect(on(2027, 12, 25, 'Africa/Cairo'), isNull);
    expect(on(2027, 5, 2, 'Africa/Cairo'), NeighbourFeast.easter);
    expect(on(2027, 12, 25, 'America/New_York'), c);
    expect(on(2027, 12, 25, 'Asia/Amman'), c);
    expect(on(2027, 10, 29, 'Asia/Kolkata'), NeighbourFeast.diwali);
    for (final z in ['Asia/Riyadh', 'Europe/Istanbul', 'Africa/Tripoli']) {
      for (var i = 0; i < 365; i++) {
        expect(neighbourFeastOn(DateTime(2027, 1, 1 + i), z), isNull);
      }
    }
    expect(neighbourFeastOn(DateTime(2027, 1, 7), null), isNull);
    expect(neighbourFeastNear(DateTime(2027, 1, 6, 9), 'Africa/Cairo'), (c, 1));
    expect(neighbourFeastNear(DateTime(2027, 1, 5), 'Africa/Cairo'), isNull);
  });

  test('the ayah is the Mushaf’s own text', () {
    final q = jsonDecode(File('assets/quran/quran.json').readAsStringSync());
    final s = (q as List).firstWhere((s) => s['n'] == 60);
    expect(birrAyah, s['v'][7]);
  });

  test('one notification, the evening before, and only when wanted', () {
    L10n.lang = 'ar';
    final s = Settings.I
      ..timeZoneId = 'Africa/Cairo'
      ..feastNotes = true;
    List<Ping> feast() => [
      for (final p in Planner.plan(now: DateTime(2027, 1, 5, 9)))
        if (p.title.contains('المسيحيين')) p,
    ];
    final on = feast();
    expect(on, hasLength(1));
    expect((on.single.when.day, on.single.when.hour), (6, 17));
    expect(on.single.big, allOf(contains('خلاف'), contains('ابن عثيمين')));
    s.feastNotes = false;
    expect(feast(), isEmpty);
    s.feastNotes = true;
  });
}
