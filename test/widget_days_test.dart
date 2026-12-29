import 'package:flutter_test/flutter_test.dart';
import 'package:sakina/data/days.dart';
import 'package:sakina/data/prayer.dart';
import 'package:sakina/data/quran.dart';
import 'package:sakina/services/notify.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;

/// T-80: the home-screen widgets turn over at midnight by themselves, from the
/// ten days the app hands them.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('each day carries its own date, times and countdown', () async {
    tzdata.initializeTimeZones();
    final mushaf = await Quran.load();
    final days = Notify.widgetDays(PrayerEngine.now(), 5, mushaf);
    expect(days, hasLength(10));
    final first = PrayerEngine.todayDate();
    for (final (i, d) in days.indexed) {
      final start = first.plusDays(i);
      final end = first.plusDays(i + 1);
      expect(d['from'], start.millisecondsSinceEpoch);
      final today = d['today']! as List;
      expect(today, hasLength(6));
      final fajr = today.first as Map;
      expect(fajr['k'], 'fajr');
      expect(fajr['t'], greaterThanOrEqualTo(start.millisecondsSinceEpoch));
      expect(fajr['t'], lessThan(end.millisecondsSinceEpoch));
      expect(d['ayah'], isNotNull);
    }
    expect({for (final d in days) d['weekday']}, hasLength(7));
    expect({for (final d in days) d['greg']}, hasLength(10));
    expect({for (final d in days) d['hijriDay']}, hasLength(10));
    expect(days[1]['ramadanDays'], anyOf(4, 0));
  });
}
