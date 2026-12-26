// Stepping by calendar days across the night the clocks change (T-76).
// On a machine set to Cairo this also covers plain local DateTimes.
import 'package:flutter_test/flutter_test.dart';
import 'package:sakina/data/days.dart';
import 'package:sakina/data/prayer.dart';
import 'package:sakina/data/settings.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

void main() {
  setUpAll(tzdata.initializeTimeZones);

  // Egypt, October 2027: Thursday the 28th lasts 25 hours.
  tz.TZDateTime cairo(int m, int d, [int h = 0]) =>
      tz.TZDateTime(tz.getLocation('Africa/Cairo'), 2027, m, d, h);

  test('every day appears once when the clocks go back or forward', () {
    for (final start in [cairo(10, 25), cairo(4, 27)]) {
      final days = [for (var i = 0; i < 10; i++) start.plusDays(i)];
      expect(
        days.map((d) => '${d.month}-${d.day}').toSet(),
        hasLength(10),
        reason: '$days',
      );
      expect(days.first, isA<tz.TZDateTime>());
    }
    final local = [for (var i = 0; i < 366; i++) DateTime(2027).plusDays(i)]
        .map((d) => '${d.month}-${d.day}')
        .toSet();
    expect(local, hasLength(365));
    expect(cairo(10, 28, 23).plusDays(1).day, 29);
    expect(cairo(10, 29).plusDays(-1).day, 28);
  });

  test('days between two dates ignores 23 and 25 hour days', () {
    expect(daysBetween(DateTime(2027, 4, 30), DateTime(2027, 5, 1)), 1);
    expect(daysBetween(DateTime(2027, 10, 28), DateTime(2027, 10, 29, 5)), 1);
  });

  test('the last third of the night is inside the night of the change', () {
    final s = Settings.I
      ..lat = 30.0444
      ..lng = 31.2357
      ..timeZoneId = 'Africa/Cairo';
    final day = cairo(10, 28);
    final maghrib = PrayerEngine.forDate(day, s).times[Prayer.maghrib]!;
    final fajr = PrayerEngine.forDate(cairo(10, 29), s).times[Prayer.fajr]!;
    final (middle, lastThird) = PrayerEngine.night(day);
    expect(middle.isAfter(maghrib), isTrue, reason: '$middle vs $maghrib');
    expect(lastThird.isAfter(middle) && lastThird.isBefore(fajr), isTrue);
  });
}
