import 'package:flutter_test/flutter_test.dart';
import 'package:sakina/data/astro.dart';
import 'package:sakina/data/settings.dart';
import 'package:sakina/services/planner.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('moon is full at a total lunar eclipse and new at a solar one', () {
    final full = MoonPhase.at(DateTime.utc(2026, 3, 3, 11, 33));
    expect(full.illumination, greaterThan(0.99));
    expect(full.elongation, closeTo(180, 1.5));
    final fresh = MoonPhase.at(DateTime.utc(2027, 8, 2, 10, 7));
    expect(fresh.illumination, lessThan(0.01));
  });

  test('waxing / waning and names follow the month', () {
    // a week after the 2027-08-02 new moon → first quarter, waxing
    final q = MoonPhase.at(DateTime.utc(2027, 8, 9, 12));
    expect(q.waxing, isTrue);
    expect(q.illumination, inInclusiveRange(0.35, 0.75));
    // a week after the 2026-03-03 full moon → waning
    expect(MoonPhase.at(DateTime.utc(2026, 3, 10, 12)).waxing, isFalse);
  });

  test('2 Aug 2027 total solar eclipse is near-total in Luxor and deep in Cairo', () {
    final e = eclipses.firstWhere((e) => e.greatest.year == 2027 && e.greatest.month == 8);
    final luxor = localEclipse(e, 25.6872, 32.6396)!;
    expect(luxor.magnitude, greaterThan(0.97));
    final cairo = localEclipse(e, 30.0444, 31.2357)!;
    expect(cairo.magnitude, inInclusiveRange(0.85, 1.0));
    expect(cairo.start.isBefore(cairo.peak) && cairo.peak.isBefore(cairo.end), isTrue);
  });

  test('12 Aug 2026 solar eclipse is not visible from Jakarta (night there)', () {
    final e = eclipses.firstWhere((e) => e.greatest.year == 2026 && e.greatest.month == 8 && e.kind == EclipseKind.solar);
    expect(localEclipse(e, -6.2, 106.8), isNull);
  });

  test('a lunar eclipse is visible only where the Moon is up', () {
    final e = eclipses.firstWhere((e) => e.kind == EclipseKind.lunar && e.greatest.year == 2028 && e.greatest.month == 12);
    // 31 Dec 2028 16:53 UT: evening in Cairo (Moon up), early morning... in Hawaii it's 06:53 (Moon set soon) 
    expect(localEclipse(e, 30.0444, 31.2357), isNotNull);
    // Mexico City 10:53 local: Moon below the horizon
    expect(localEclipse(e, 19.43, -99.13), isNull);
  });

  test('planner reminds a day before and at the start of a visible eclipse', () async {
    SharedPreferences.setMockInitialValues({});
    await Settings.I.load();
    Settings.I.lat = 30.0444;
    Settings.I.lng = 31.2357; // Cairo
    final all = Planner.eclipsePings(DateTime.utc(2027, 7, 25), Settings.I);
    expect(all.length, greaterThanOrEqualTo(2)); // Aug 2027 + the next one Cairo sees
    final pings = all.take(2).toList();
    final e = eclipses.firstWhere((e) => e.greatest.year == 2027 && e.greatest.month == 8);
    final local = localEclipse(e, 30.0444, 31.2357)!;
    expect(pings.last.when, local.start.toLocal());
    final gap = local.start.toLocal().difference(pings.first.when);
    expect(gap.inHours, inInclusiveRange(12, 24));
    expect(pings.first.title, contains('كسوف'));
  });
}
