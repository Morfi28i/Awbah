import 'package:timezone/timezone.dart' as tz;

/// Calendar-day steps. `add(Duration(days: 1))` adds 24 hours, which lands on
/// the same day on the night the clocks go back.
extension CalendarDays on DateTime {
  DateTime plusDays(int n) {
    final d = this;
    if (d is tz.TZDateTime) {
      return tz.TZDateTime(
        d.location,
        year,
        month,
        day + n,
        hour,
        minute,
        second,
        millisecond,
        microsecond,
      );
    }
    if (isUtc) return add(Duration(days: n));
    return DateTime(
      year,
      month,
      day + n,
      hour,
      minute,
      second,
      millisecond,
      microsecond,
    );
  }
}

/// Whole calendar days from [from]'s date to [to]'s date.
int daysBetween(DateTime from, DateTime to) => DateTime.utc(
  to.year,
  to.month,
  to.day,
).difference(DateTime.utc(from.year, from.month, from.day)).inDays;
