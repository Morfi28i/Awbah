// T-79: spaced review of the ayat that slipped in Tasmee. An ayah with a
// mistake (or a peek) comes back after a day; each clean review pushes it
// further (1 → 3 → 7 → 14 → 30 days), a new mistake starts it over, and a
// clean review at the last step lets it go. On this device only.

import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../data/days.dart';
import 'tasmee_history.dart';

/// One ayah waiting for review.
class ReviewItem {
  const ReviewItem(this.surah, this.ayah, this.step, this.due);
  final int surah, ayah;

  /// Index in [TasmeeReview.steps] of the wait it is in now.
  final int step;
  final DateTime due;
}

/// A run of neighbouring ayat reviewed in one go.
typedef ReviewGroup = ({int surah, int from, int to});

abstract final class TasmeeReview {
  /// Days before an ayah comes back, by step.
  static const steps = [1, 3, 7, 14, 30];

  static const key = TasmeeHistory.reviewKey;

  /// Longest run offered at once, so a review stays short.
  static const maxGroup = 10;

  /// Everything waiting, in the Mushaf's order. Kept current by [load] and
  /// [record].
  static final items = ValueNotifier<List<ReviewItem>>(const []);

  static List<ReviewItem> due([DateTime? now]) {
    final n = now ?? DateTime.now();
    return [
      for (final i in items.value)
        if (daysBetween(i.due, n) >= 0) i,
    ];
  }

  /// The due ayat, neighbours together.
  static List<ReviewGroup> groups([DateTime? now]) {
    final out = <ReviewGroup>[];
    for (final i in due(now)) {
      final l = out.lastOrNull;
      if (l != null &&
          l.surah == i.surah &&
          i.ayah == l.to + 1 &&
          i.ayah - l.from < maxGroup) {
        out.last = (surah: l.surah, from: l.from, to: i.ayah);
      } else {
        out.add((surah: i.surah, from: i.ayah, to: i.ayah));
      }
    }
    return out;
  }

  static Future<void> load([DateTime? now]) async {
    final sp = await SharedPreferences.getInstance();
    final raw = sp.getString(key);
    if (raw == null) {
      // first time: the ayat already known to slip are due today
      final h = await TasmeeHistory.load();
      final today = now ?? DateTime.now();
      final seed = [
        for (final (s, a, _) in h.weak)
          if (_valid(s, a)) ReviewItem(s, a, 0, today),
      ];
      if (seed.isEmpty) {
        items.value = const [];
        return;
      }
      await _save(sp, seed);
      return;
    }
    items.value = _sorted(_parse(raw));
  }

  /// After a run: [slipped] ayat start over tomorrow, [clean] ones that were
  /// due move on a step. Reciting an ayah before its day changes nothing.
  static Future<void> record(
    int surah, {
    required Iterable<int> slipped,
    required Iterable<int> clean,
    DateTime? now,
  }) async {
    await load(now);
    final today = now ?? DateTime.now();
    final map = {for (final i in items.value) '${i.surah}:${i.ayah}': i};
    for (final a in clean) {
      final i = map['$surah:$a'];
      if (i == null || daysBetween(i.due, today) < 0) continue;
      final next = i.step + 1;
      if (next >= steps.length) {
        map.remove('$surah:$a');
      } else {
        map['$surah:$a'] = ReviewItem(
          surah,
          a,
          next,
          today.plusDays(steps[next]),
        );
      }
    }
    for (final a in slipped) {
      if (!_valid(surah, a)) continue;
      map['$surah:$a'] = ReviewItem(surah, a, 0, today.plusDays(steps[0]));
    }
    await _save(await SharedPreferences.getInstance(), map.values);
  }

  /// Takes an ayah out of the review.
  static Future<void> remove(int surah, int ayah) async => _save(
    await SharedPreferences.getInstance(),
    items.value.where((i) => i.surah != surah || i.ayah != ayah),
  );

  static bool _valid(int s, int a) => s >= 1 && s <= 114 && a >= 1 && a <= 286;

  static List<ReviewItem> _sorted(Iterable<ReviewItem> l) => l.toList()
    ..sort(
      (x, y) => x.surah != y.surah
          ? x.surah.compareTo(y.surah)
          : x.ayah.compareTo(y.ayah),
    );

  static Future<void> _save(
    SharedPreferences sp,
    Iterable<ReviewItem> list,
  ) async {
    final l = _sorted(list);
    await sp.setString(
      key,
      jsonEncode({
        for (final i in l)
          '${i.surah}:${i.ayah}': [
            i.step,
            i.due.year * 10000 + i.due.month * 100 + i.due.day,
          ],
      }),
    );
    items.value = l;
  }

  static List<ReviewItem> _parse(String raw) {
    final out = <ReviewItem>[];
    try {
      for (final e in (jsonDecode(raw) as Map).entries) {
        final k = '${e.key}'.split(':'), v = e.value;
        if (k.length != 2 || v is! List || v.length != 2) continue;
        final s = int.tryParse(k[0]), a = int.tryParse(k[1]);
        final step = v[0], d = v[1];
        if (s == null || a == null || step is! int || d is! int) continue;
        if (!_valid(s, a) || d < 20200101 || d > 21001231) continue;
        out.add(
          ReviewItem(
            s,
            a,
            step.clamp(0, steps.length - 1),
            DateTime(d ~/ 10000, d ~/ 100 % 100, d % 100),
          ),
        );
      }
    } catch (_) {}
    return out;
  }
}
