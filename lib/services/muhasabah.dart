import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/days.dart';
import '../data/muhasabah_data.dart';
import '../data/prayer.dart';
import '../data/settings.dart';
import '../data/sunnah_data.dart' show rawatibPrayers;

/// T-86: tonight's self-reflection. It belongs to a night, not a date: from the
/// evening until Fajr the answers are the same evening's, so one given after
/// midnight still counts. Once every question has an answer (yes or «قصّرت») the
/// night is done and nothing asks again until the next Isha.
///
/// T-89: the questions go part by part ([muhasabahSections]). What AWBAH already
/// knows about the day fills in by itself and can be changed.
class Muhasabah extends ChangeNotifier {
  Muhasabah._();
  static final I = Muhasabah._();

  static const storeKey = 'sakina.f.muhasabah.v1';
  static const _shownKey = 'awbah.reflect.shown';

  /// Minutes between reminders the user can choose from. There is no «off»: the
  /// owner asked for it to keep asking until it is done (T-86).
  static const intervals = [15, 30, 60];

  /// Opens the sheet by itself once a night (set by main(); tests leave it off).
  static bool autoOpen = false;

  /// Called when the last question is answered, to silence tonight's reminders.
  static Future<void> Function()? onDone;

  /// The answers: yes (for a prayer: on time), short (late), missed, and
  /// excused — menstruation or postnatal bleeding, when prayer isn't due.
  static const yes = 0, short = 1, missed = 2, excused = 3;
  static const _rawatibKey = 'sakina.f.rawatib.v1'; // ticked in the Oasis

  String _day = '';
  Map<String, int> _answers = {};
  String _rawatibDay = '';
  String _shown = '';
  bool _loaded = false;

  /// The calendar day whose night [now] is in (before Fajr: yesterday's).
  static DateTime nightOf(DateTime now) {
    final day = DateTime(now.year, now.month, now.day);
    return now.isBefore(PrayerEngine.forDate(day).times[Prayer.fajr]!)
        ? day.plusDays(-1)
        : day;
  }

  static String _tonight([DateTime? now]) =>
      Settings.dayKey(nightOf(now ?? PrayerEngine.now()));

  static List<String> _ids(MuhasabahSection part) => [
    for (final (id, _) in part.items) id,
  ];
  static List<String> get ids => [
    for (final part in muhasabahSections) ..._ids(part),
  ];
  static int get total => ids.length;

  /// What was already marked elsewhere in the app that day. A prayer marked
  /// prayed is not here: only the user knows whether it was on time.
  Map<String, int> _known(String day) => {
    for (final w in const ['morning', 'evening'])
      if (Settings.I.adhkarDone[w] == day) w: yes,
    if (_rawatibDay == day) 'rawatib': yes,
  };

  Map<String, int> answersFor(String day) => {
    ..._known(day),
    if (_day == day) ..._answers,
  };
  Map<String, int> get answers => answersFor(_tonight());
  int get count => ids.where(answers.containsKey).length;

  bool partDone(MuhasabahSection part) => _ids(part).every(answers.containsKey);

  bool doneOn(String day) => ids.every(answersFor(day).containsKey);

  bool get done => doneOn(_tonight());

  /// Isha has come in, and tonight's questions are not all answered.
  bool due([DateTime? now]) {
    if (!_loaded) return false;
    final n = now ?? PrayerEngine.now();
    final night = nightOf(n);
    return !doneOn(Settings.dayKey(night)) &&
        !n.isBefore(PrayerEngine.forDate(night).times[Prayer.isha]!);
  }

  /// True the first time tonight that the sheet may open by itself: from a
  /// quarter of an hour after Isha, so it never lands on the prayer.
  bool takeAutoOpen([DateTime? now]) {
    final n = now ?? PrayerEngine.now();
    if (!autoOpen || !due(n.subtract(const Duration(minutes: 15)))) {
      return false;
    }
    final night = _tonight(n);
    if (_shown == night) return false;
    _shown = night;
    SharedPreferences.getInstance().then(
      (sp) => sp.setString(_shownKey, night),
    );
    return true;
  }

  Future<void> load() async {
    final sp = await SharedPreferences.getInstance();
    _shown = sp.getString(_shownKey) ?? '';
    _day = '';
    _answers = {};
    try {
      final d = jsonDecode(sp.getString(storeKey) ?? '{}') as Map;
      _day = '${d['day'] ?? ''}';
      _answers = {
        for (final e in ((d['items'] ?? const {}) as Map).entries)
          if (e.value case final int v when v >= yes && v <= excused)
            '${e.key}': v,
      };
    } catch (_) {}
    _rawatibDay = '';
    try {
      final d = jsonDecode(sp.getString(_rawatibKey) ?? '{}') as Map;
      final items = d['items'] as Map;
      if (rawatibPrayers.every((r) => items[r.id] == true)) {
        _rawatibDay = '${d['day']}';
      }
    } catch (_) {}
    _loaded = true;
    notifyListeners();
  }

  Future<void> answer(String id, int value) => _set({id: value});

  /// The prayers not answered yet are not due (and can be answered after all).
  Future<void> excusePrayers() => _set({
    for (final id in _ids(muhasabahSections.first))
      if (!answers.containsKey(id)) id: excused,
  });

  /// Takes the excuse back: those prayers are asked about again.
  Future<void> unexcuse() => _set(
    const {},
    drop: [
      for (final e in answers.entries)
        if (e.value == excused) e.key,
    ],
  );

  Future<void> _set(
    Map<String, int> change, {
    List<String> drop = const [],
  }) async {
    final night = _tonight();
    if (_day != night) {
      _day = night;
      _answers = {};
    }
    final before = done;
    _answers = {..._answers, ...change}
      ..removeWhere((k, _) => drop.contains(k));
    notifyListeners();
    // the prayers' own marks follow, as long as the night is still today
    final s = Settings.I;
    if (night == Settings.dayKey()) {
      for (final MapEntry(:key, :value) in change.entries) {
        if (!muhasabahFard.contains(key) || value == excused) continue;
        final prayed = value != missed;
        if (s.prayedOn(night, key) != prayed) s.markPrayed(key, prayed);
      }
    }
    final sp = await SharedPreferences.getInstance();
    await sp.setString(storeKey, jsonEncode({'day': _day, 'items': _answers}));
    if (!before && done) await onDone?.call();
  }
}
