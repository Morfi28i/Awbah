// T-104: one record of what was done each day. The deeds journal, the Sunnah
// Oasis, the adhkar, the khatma, the sadaqah log, the misbaha and the nightly
// self-reflection each kept their own; now they all write here and read from
// here, so a deed ticked in one place is ticked in all of them.
//
// Only shared worship is in it. What the self-reflection asks about the heart,
// the tongue and other people stays in [Muhasabah] and never comes here.

import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/quran.dart';
import '../data/settings.dart';
import '../data/sunnah_data.dart' show rawatibPrayers;

class DayLog extends ChangeNotifier {
  DayLog._();
  static final I = DayLog._();

  /// The deeds journal's own store: day → the Arabic labels ticked that day.
  static const key = 'sakina.f.deeds';
  static const rawatibKey = 'sakina.f.rawatib.v1'; // the Oasis tracker
  static const gratitudeKey = 'sakina.f.gratitude.v1';
  static const sadaqahKey = 'sakina.f.sadaqa';

  static const fajrSunnah = 'سنة الفجر';
  static const rawatib = 'السنن الرواتب';
  static const night = 'قيام الليل / الوتر';
  static const wird = 'وِرد القرآن';
  static const morning = 'أذكار الصباح';
  static const evening = 'أذكار المساء';
  static const tasbih = '100 تسبيحة';
  static const sadaqah = 'صدقة اليوم';

  static const _adhkar = {'morning': morning, 'evening': evening};

  Map<String, List<String>> _days = {};
  String _rawatibDay = '';
  Map<String, bool> _rawatib = {};
  Set<String> _gratitude = {};

  /// Deeds the user unticked by hand today ('day:deed'): what the app works out
  /// by itself (the khatma's portion, a logged sadaqah) does not put them back.
  Set<String> _no = {};
  static const _noKey = 'awbah.deeds.no';
  bool _hooked = false;

  Set<String> on(String day) => {...?_days[day]};
  bool has(String day, String deed) => _days[day]?.contains(deed) ?? false;

  /// A blessing was written in the gratitude journal that day.
  bool thanked(String day) => _gratitude.contains(day);

  /// Whether [day] has anything ticked (the journal's streak).
  bool any(String day) => _days[day]?.isNotEmpty ?? false;

  Map<String, bool> rawatibOn(String day) =>
      _rawatibDay == day ? {..._rawatib} : {};

  Future<void> load() async {
    final sp = await SharedPreferences.getInstance();
    dynamic read(String k) {
      try {
        return jsonDecode(sp.getString(k) ?? 'null');
      } catch (_) {
        return null;
      }
    }

    final days = read(key),
        rows = read(rawatibKey),
        thanks = read(gratitudeKey);
    _days = {
      if (days is Map)
        for (final e in days.entries)
          if (e.value is List)
            '${e.key}': [
              for (final d in e.value as List)
                if (d is String) d,
            ],
    };
    _rawatibDay = '';
    _rawatib = {};
    if (rows is Map && rows['items'] is Map) {
      _rawatibDay = '${rows['day']}';
      _rawatib = {
        for (final e in (rows['items'] as Map).entries)
          if (e.value is bool) '${e.key}': e.value as bool,
      };
    }
    _gratitude = {
      if (thanks is List)
        for (final t in thanks)
          if (t is Map) '${t['d']}',
    };
    _no = {
      for (final k in sp.getStringList(_noKey) ?? const <String>[])
        if (k.startsWith(Settings.dayKey())) k,
    };
    if (!_hooked) {
      _hooked = true;
      Settings.onDone = recorded;
      ReadMark.notifier.addListener(_wird);
    }
    // what was recorded before the journal could hear about it
    for (final MapEntry(key: which, value: day)
        in Settings.I.adhkarDone.entries) {
      if (_adhkar[which] case final deed?) _infer(day, deed);
    }
    if (_allRawatib) _infer(_rawatibDay, rawatib);
    final sadaqahLog = read(sadaqahKey);
    if (sadaqahLog is List) {
      for (final e in sadaqahLog) {
        if (e is Map && e['d'] == Settings.dayKey()) {
          _infer(Settings.dayKey(), sadaqah);
        }
      }
    }
    _checkWird();
    notifyListeners();
  }

  bool get _allRawatib => rawatibPrayers.every((r) => _rawatib[r.id] == true);

  /// True when it changed anything.
  bool _tick(String day, String deed, bool v) {
    if (day.isEmpty || has(day, deed) == v) return false;
    final l = [...?_days[day]];
    v ? l.add(deed) : l.remove(deed);
    _days[day] = l;
    return true;
  }

  bool _infer(String day, String deed) =>
      !_no.contains('$day:$deed') && _tick(day, deed, true);

  Future<void> _save() async {
    notifyListeners();
    final sp = await SharedPreferences.getInstance();
    await sp.setString(key, jsonEncode(_days));
  }

  /// Ticks or unticks [deed] on [day] here and wherever else it is kept.
  Future<void> set(String day, String deed, bool v) async {
    _tick(day, deed, v);
    v ? _no.remove('$day:$deed') : _no.add('$day:$deed');
    SharedPreferences.getInstance().then(
      (sp) => sp.setStringList(_noKey, [..._no]),
    );
    final s = Settings.I;
    for (final MapEntry(key: which, value: label) in _adhkar.entries) {
      if (label != deed) continue;
      final said = s.adhkarDone[which] == day;
      if (v && !said && day == Settings.dayKey()) {
        s.adhkarDone[which] = day;
        unawaited(s.save());
      } else if (!v && said) {
        s.adhkarDone.remove(which);
        unawaited(s.save());
      }
    }
    if (deed == rawatib) {
      // the tracker holds one day: never write an older one over today's
      final free = _rawatibDay == day || _rawatibDay.compareTo(day) < 0;
      if (v && free) {
        await _putRawatib(day, {for (final r in rawatibPrayers) r.id: true});
        _tick(day, fajrSunnah, true);
      } else if (!v && _rawatibDay == day && _allRawatib) {
        await _putRawatib(day, {});
      }
    }
    if (deed == fajrSunnah && (_rawatibDay == day || v)) {
      if (_rawatibDay == day || _rawatibDay.compareTo(day) < 0) {
        final now = {...rawatibOn(day), 'fajr_pre': v};
        await _putRawatib(day, now);
        _tick(day, rawatib, _allRawatib);
      }
    }
    await _save();
  }

  /// One of the Oasis tracker's prayers.
  Future<void> setRawatib(String day, String id, bool v) async {
    await _putRawatib(day, {...rawatibOn(day), id: v});
    if (id == 'fajr_pre') _tick(day, fajrSunnah, v);
    _tick(day, rawatib, _allRawatib);
    await _save();
  }

  Future<void> _putRawatib(String day, Map<String, bool> items) async {
    _rawatibDay = day;
    _rawatib = items;
    final sp = await SharedPreferences.getInstance();
    await sp.setString(rawatibKey, jsonEncode({'day': day, 'items': items}));
  }

  /// Something finished elsewhere in the app today: 'morning' and 'evening'
  /// adhkar, or a hundred on the misbaha ('tasbih').
  void recorded(String what) {
    final deed = what == 'tasbih' ? tasbih : _adhkar[what];
    if (deed != null && _tick(Settings.dayKey(), deed, true)) _save();
  }

  void gave() {
    if (_tick(Settings.dayKey(), sadaqah, true)) _save();
  }

  void thankedToday() {
    if (_gratitude.add(Settings.dayKey())) notifyListeners();
  }

  void _wird() {
    if (_checkWird()) _save();
  }

  /// The khatma's portion for today is read.
  bool _checkWird() {
    final plan = KhatmaPlan.notifier.value, m = ReadMark.notifier.value;
    if (plan == null || m == null || QuranMeta.pages.isEmpty) return false;
    final page = QuranMeta.pageOf(m.s, m.a);
    if (!plan.readTodaysWird(page)) return false;
    return _infer(Settings.dayKey(), wird);
  }
}
