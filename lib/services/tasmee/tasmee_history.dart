// T-51: what Tasmee remembers, on this device only (SharedPreferences):
// mistakes per ayah, mistakes the last time a range was finished, and the
// last 100 sessions — for the summary, the streak and «محتاجة مراجعة».

import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../data/days.dart';

/// One finished or stopped run.
class TasmeeEntry {
  const TasmeeEntry({
    required this.at,
    required this.surah,
    required this.from,
    required this.to,
    required this.accuracy,
    required this.mistakes,
    required this.peeks,
    required this.seconds,
    required this.complete,
  });

  final DateTime at;
  final int surah, from, to, accuracy, mistakes, peeks, seconds;
  final bool complete;

  Map<String, dynamic> toJson() => {
    'd': at.millisecondsSinceEpoch,
    's': surah,
    'f': from,
    't': to,
    'a': accuracy,
    'm': mistakes,
    'h': peeks,
    'sec': seconds,
    'c': complete,
  };

  static TasmeeEntry? fromJson(Object? j) {
    if (j is! Map) return null;
    int n(String k) => (j[k] as num?)?.toInt() ?? 0;
    final s = n('s'), f = n('f'), t = n('t');
    if (s < 1 || s > 114 || f < 1 || t < f) return null;
    return TasmeeEntry(
      at: DateTime.fromMillisecondsSinceEpoch(n('d')),
      surah: s,
      from: f,
      to: t,
      accuracy: n('a').clamp(0, 100),
      mistakes: n('m'),
      peeks: n('h'),
      seconds: n('sec'),
      complete: j['c'] == true,
    );
  }
}

class TasmeeHistory {
  TasmeeHistory(this.sessions, this.perAyah);

  /// Newest first.
  final List<TasmeeEntry> sessions;

  /// 'surah:ayah' → words passed over in that ayah, over all sessions.
  final Map<String, int> perAyah;

  static const ayahKey = 'tasmee.ayahMistakes',
      lastKey = 'tasmee.last',
      sessionsKey = 'tasmee.sessions',
      reviewKey = 'tasmee.review',
      keep = 100,
      weakAt = 3;

  static Map<String, dynamic> _map(SharedPreferences sp, String k) {
    try {
      return (jsonDecode(sp.getString(k) ?? '{}') as Map)
          .cast<String, dynamic>();
    } catch (_) {
      return {};
    }
  }

  /// 'surah:ayah' of every weak ayah ([weakAt]+ mistakes), for the small
  /// mark on the ayah number in the readers. Kept current by [load] and
  /// [record].
  static final weakAyat = ValueNotifier<Set<String>>(const {});

  static bool isWeak(int s, int a) => weakAyat.value.contains('$s:$a');

  static void _setWeak(Map<String, dynamic> per) {
    final next = {
      for (final e in per.entries)
        if (e.value is num && (e.value as num) >= weakAt) e.key,
    };
    if (!setEquals(next, weakAyat.value)) weakAyat.value = next;
  }

  static Future<TasmeeHistory> load() async {
    final sp = await SharedPreferences.getInstance();
    var list = <TasmeeEntry>[];
    try {
      list = [
        for (final j in jsonDecode(sp.getString(sessionsKey) ?? '[]') as List)
          ?TasmeeEntry.fromJson(j),
      ];
    } catch (_) {}
    final per = {
      for (final e in _map(sp, ayahKey).entries)
        if (e.value is num) e.key: (e.value as num).toInt(),
    };
    _setWeak(per);
    return TasmeeHistory(list, per);
  }

  /// Saves a run; returns the mistakes the last time this range was
  /// finished (null the first time) and the run's weak ayat.
  static Future<(int?, List<int>)> record(
    TasmeeEntry e,
    Iterable<int> missedAyat,
  ) async {
    final sp = await SharedPreferences.getInstance();
    final per = _map(sp, ayahKey), last = _map(sp, lastKey);
    final range = '${e.surah}:${e.from}-${e.to}';
    final b = last[range];
    if (e.complete) last[range] = e.mistakes;
    for (final a in missedAyat) {
      final k = '${e.surah}:$a';
      per[k] = ((per[k] as num?) ?? 0).toInt() + 1;
    }
    var list = <Object?>[];
    try {
      list = jsonDecode(sp.getString(sessionsKey) ?? '[]') as List;
    } catch (_) {}
    list.insert(0, e.toJson());
    if (list.length > keep) list = list.sublist(0, keep);
    await sp.setString(ayahKey, jsonEncode(per));
    await sp.setString(lastKey, jsonEncode(last));
    await sp.setString(sessionsKey, jsonEncode(list));
    _setWeak(per);
    return (
      b is int ? b : null,
      [
        for (var a = e.from; a <= e.to; a++)
          if (((per['${e.surah}:$a'] as num?) ?? 0) >= weakAt) a,
      ],
    );
  }

  /// Days in a row with a session, ending today (or yesterday).
  int streak([DateTime? now]) {
    final today = _day(now ?? DateTime.now());
    final days = {for (final e in sessions) _day(e.at)};
    var d = days.contains(today) ? today : today.plusDays(-1);
    var n = 0;
    while (days.contains(d)) {
      n++;
      d = DateTime(d.year, d.month, d.day - 1);
    }
    return n;
  }

  int get averageAccuracy => sessions.isEmpty
      ? 0
      : (sessions.map((e) => e.accuracy).reduce((a, b) => a + b) /
                sessions.length)
            .round();

  /// (surah, ayah, mistakes) with [weakAt]+ mistakes, most first.
  List<(int, int, int)> get weak {
    final out = <(int, int, int)>[];
    for (final e in perAyah.entries) {
      if (e.value < weakAt) continue;
      final p = e.key.split(':');
      final s = int.tryParse(p.first), a = int.tryParse(p.last);
      if (s != null && a != null) out.add((s, a, e.value));
    }
    out.sort((x, y) => y.$3.compareTo(x.$3));
    return out;
  }

  /// Tasmee's keys that travel in the backup, with the one value type each
  /// may hold. A restored value of another type, or a huge one, is dropped.
  static const backupKeys = {
    ayahKey: String,
    lastKey: String,
    sessionsKey: String,
    reviewKey: String,
    'tasmee.firstWords': bool,
  };
  static const _maxBackupChars = 256 * 1024;

  static bool restorable(String key, Object? value) {
    final type = backupKeys[key];
    if (type == bool) return value is bool;
    if (type != String || value is! String) return false;
    if (value.length > _maxBackupChars) return false;
    try {
      final j = jsonDecode(value);
      return key == sessionsKey ? j is List : j is Map;
    } catch (_) {
      return false;
    }
  }

  static DateTime _day(DateTime t) => DateTime(t.year, t.month, t.day);
}
