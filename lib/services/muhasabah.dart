import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/days.dart';
import '../data/muhasabah_data.dart';
import '../data/prayer.dart';
import '../data/settings.dart';
import 'day_log.dart';

/// T-86: tonight's self-reflection. It belongs to a night, not a date: from the
/// evening until Fajr the answers are the same evening's, so one given after
/// midnight still counts. Once the prayers are answered and the day's list is
/// closed the night is done and nothing asks again until the next Isha.
///
/// T-108: two light steps. Where each prayer was prayed ([pray]), then a list
/// to tick ([finish] takes what was left unticked as «not today»).
///
/// T-104: it is in step with the rest of the app, both ways. What was marked in
/// the app that day answers its question, an answer marks it in the app, and
/// whichever came last is what every screen shows. Only worship that has its
/// own place in the app is shared ([_deeds], the prayers and their qada); the
/// questions about the heart, the tongue and people never leave this store.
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

  /// The answers: yes (for a prayer: in its time), short (late), missed, and
  /// excused — menstruation or postnatal bleeding, when prayer isn't due.
  static const yes = 0, short = 1, missed = 2, excused = 3;

  /// Questions that are the same thing as a line of the deeds journal.
  static const _deeds = {
    'morning': DayLog.morning,
    'evening': DayLog.evening,
    'rawatib': DayLog.rawatib,
    'witr': DayLog.night,
    'wird': DayLog.wird,
  };

  String _day = '';
  Map<String, int> _answers = {};

  /// Where each prayer was prayed ([muhasabahPlaces]); '' when it was answered
  /// by a version that did not ask.
  Map<String, String> _how = {};

  /// Prayers answered «missed» that were added to the qada count for it.
  Set<String> _owed = {};

  /// How the app's own record stood last time, to tell what changed in it.
  Map<String, bool> _seen = {};
  bool _hooked = false;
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

  static List<String> get dayIds => [
    for (final (_, items) in muhasabahDay)
      for (final (id, _) in items) id,
  ];
  static List<String> get ids => [...muhasabahFard, ...dayIds];

  /// What the app already knows about that day. That a prayer was prayed, but
  /// not where: [answered] still waits for it.
  Map<String, int> _known(String day) {
    final s = Settings.I, log = DayLog.I;
    final today = day == Settings.dayKey();
    return {
      for (final p in muhasabahFard)
        if (s.prayedOn(day, p)) p: yes,
      for (final MapEntry(:key, value: deed) in _deeds.entries)
        if (log.has(day, deed)) key: yes,
      if (log.has(day, DayLog.sadaqah)) 'help': yes,
      if (today && s.saidToday('istighfar') > 0) 'istighfar': yes,
    };
  }

  /// Where that prayer was prayed tonight, if it was said.
  String? howOf(String id) => _day == _tonight() ? _how[id] : null;

  bool _answeredOn(String day, String id, Map<String, int> all) =>
      switch (all[id]) {
        null => false,
        yes when muhasabahFard.contains(id) =>
          _day == day && _how.containsKey(id),
        _ => true,
      };

  /// Nothing left to ask about [id] tonight.
  bool answered(String id) => _answeredOn(_tonight(), id, answers);

  /// Its «missed» was added to the qada count.
  bool owed(String id) => _day == _tonight() && _owed.contains(id);

  /// The app's record of everything that is kept in both places.
  Map<String, bool> _record(String day) => {
    for (final p in muhasabahFard) p: Settings.I.prayedOn(day, p),
    for (final MapEntry(:key, value: deed) in _deeds.entries)
      key: DayLog.I.has(day, deed),
  };

  String _seenDay = '';

  /// Something was marked elsewhere in the app: an answer that says otherwise
  /// gives way to it.
  void _follow() {
    final night = _tonight();
    final now = _record(night);
    if (_seenDay != night) {
      _seenDay = night;
      _seen = now;
      return;
    }
    final gone = [
      if (_day == night)
        for (final MapEntry(key: id, value: v) in now.entries)
          if (v != _seen[id])
            if (_answers[id] case final int a
                when v !=
                    (a == yes || (a == short && muhasabahFard.contains(id))))
              id,
    ];
    final changed = now.entries.any((e) => _seen[e.key] != e.value);
    _seen = now;
    if (gone.isNotEmpty) {
      _answers = {..._answers}..removeWhere((k, _) => gone.contains(k));
      _how.removeWhere((k, _) => gone.contains(k));
      _settleQada();
      _store();
    }
    if (changed) notifyListeners();
  }

  /// A missed prayer is owed: it joins the qada count, and leaves it again if
  /// the answer changes.
  void _settleQada() {
    final s = Settings.I;
    final now = {
      for (final p in muhasabahFard)
        if (_answers[p] == missed) p,
    };
    if (setEquals(now, _owed)) return;
    final q = [...s.qada];
    for (final (i, p) in muhasabahFard.indexed) {
      if (now.contains(p) && !_owed.contains(p)) q[i]++;
      if (!now.contains(p) && _owed.contains(p) && q[i] > 0) q[i]--;
    }
    _owed = now;
    s.qada = q;
    s.save();
  }

  Future<void> _store() async {
    final sp = await SharedPreferences.getInstance();
    await sp.setString(
      storeKey,
      jsonEncode({
        'day': _day,
        'items': _answers,
        'how': _how,
        'owed': [..._owed],
      }),
    );
  }

  Map<String, int> answersFor(String day) => {
    ..._known(day),
    if (_day == day) ..._answers,
  };
  Map<String, int> get answers => answersFor(_tonight());

  /// Something was answered here tonight, not only known from the app.
  bool get started => _day == _tonight() && _answers.isNotEmpty;

  bool get prayersDone => muhasabahFard.every(answered);

  bool doneOn(String day) {
    final all = answersFor(day);
    return ids.every((id) => _answeredOn(day, id, all));
  }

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
    _how = {};
    _owed = {};
    try {
      final d = jsonDecode(sp.getString(storeKey) ?? '{}') as Map;
      _day = '${d['day'] ?? ''}';
      _answers = {
        for (final e in ((d['items'] ?? const {}) as Map).entries)
          if (e.value case final int v when v >= yes && v <= excused)
            '${e.key}': v,
      };
      final how = d['how'];
      _how = {
        for (final p in muhasabahFard)
          if (_answers[p] == yes)
            if (how is! Map)
              p: ''
            else if (muhasabahPlaces.contains(how[p]) || how[p] == '')
              p: '${how[p]}',
      };
      _owed = {
        for (final p in (d['owed'] ?? const []) as List)
          if (_answers[p] == missed) '$p',
      };
    } catch (_) {}
    await DayLog.I.load();
    if (!_hooked) {
      _hooked = true;
      Settings.I.addListener(_follow);
      DayLog.I.addListener(_follow);
    }
    _seenDay = '';
    _follow();
    _loaded = true;
    notifyListeners();
  }

  Future<void> answer(String id, int value) => _set({id: value});

  /// Prayed in its time, [place] being one of [muhasabahPlaces].
  Future<void> pray(String id, String place) => _set({id: yes}, place: place);

  /// The day's list is closed: what was not ticked was not done today.
  Future<void> finish() => _set({
    for (final id in dayIds)
      if (!answers.containsKey(id)) id: short,
  });

  /// The prayers not answered yet are not due (and can be answered after all).
  Future<void> excusePrayers() => _set({
    for (final id in muhasabahPrayers)
      if (!answered(id)) id: excused,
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
    String? place,
  }) async {
    final night = _tonight();
    if (_day != night) {
      _day = night;
      _answers = {};
      _how = {};
      _owed = {}; // last night's stay in the qada count
    }
    final before = done;
    _answers = {..._answers, ...change}
      ..removeWhere((k, _) => drop.contains(k));
    for (final id in change.keys) {
      place == null ? _how.remove(id) : _how[id] = place;
    }
    _settleQada();
    notifyListeners();
    final stored = _store();
    // the app's own marks follow, on the night's day even past midnight
    final s = Settings.I;
    for (final MapEntry(:key, :value) in change.entries) {
      if (value == excused) continue;
      if (muhasabahFard.contains(key)) {
        final prayed = value != missed;
        if (s.prayedOn(night, key) != prayed) {
          s.markPrayedOn(night, key, prayed);
        }
      } else if (_deeds[key] case final deed?) {
        if (DayLog.I.has(night, deed) != (value == yes)) {
          await DayLog.I.set(night, deed, value == yes);
        }
      }
    }
    await stored;
    if (!before && done) await onDone?.call();
  }
}
