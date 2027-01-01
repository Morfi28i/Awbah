import 'dart:ui' show CheckedState;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sakina/data/days.dart';
import 'package:sakina/data/muhasabah_data.dart';
import 'package:sakina/data/prayer.dart';
import 'package:sakina/data/quran.dart';
import 'package:sakina/data/settings.dart';
import 'package:sakina/data/sunnah_data.dart' show rawatibPrayers;
import 'package:sakina/screens/record.dart';
import 'package:sakina/services/day_log.dart';
import 'package:sakina/services/local_backup.dart';
import 'package:sakina/services/muhasabah.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;

/// T-104: «محاسبة النفس» and the rest of the app keep one record.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(tzdata.initializeTimeZones);
  final s = Settings.I, m = Muhasabah.I, log = DayLog.I;
  const yes = Muhasabah.yes, short = Muhasabah.short, missed = Muhasabah.missed;
  late String night, today;
  late DateTime nightDate;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await s.load();
    s
      ..prayedToday = {}
      ..prayedLog = {}
      ..prayedAt = {}
      ..adhkarDone = {}
      ..said = {}
      ..qada = [0, 0, 0, 0, 0];
    KhatmaPlan.notifier.value = null;
    ReadMark.notifier.value = null;
    await m.load();
    nightDate = Muhasabah.nightOf(PrayerEngine.now());
    night = Settings.dayKey(nightDate);
    today = Settings.dayKey();
  });

  DateTime at(Prayer p, [int minutes = 10]) =>
      PrayerEngine.forDate(nightDate).times[p]!.add(Duration(minutes: minutes));
  void marked(String p, DateTime when) {
    s.markPrayedOn(night, p, true);
    s.prayedAt['$night:$p'] = when.millisecondsSinceEpoch;
  }

  test('a prayer marked in the app still asks where it was prayed', () async {
    marked('dhuhr', at(Prayer.dhuhr));
    expect(m.answers['dhuhr'], yes);
    expect(m.answered('dhuhr'), isFalse);
    await m.pray('dhuhr', 'jamaah');
    expect(m.answered('dhuhr'), isTrue);
    expect(s.prayedOn(night, 'dhuhr'), isTrue);
    await m.load(); // kept when the app starts again
    expect(m.howOf('dhuhr'), 'jamaah');
    await m.answer('dhuhr', missed);
    expect(m.howOf('dhuhr'), isNull);
    await m.pray('dhuhr', 'home');
    s.markPrayedOn(night, 'dhuhr', false); // taken back on Today
    await Future<void>.delayed(Duration.zero);
    expect(m.howOf('dhuhr'), isNull);
    expect(m.answered('dhuhr'), isFalse);
  });

  test('every place counts as prayed, and owes nothing', () async {
    for (final place in muhasabahPlaces) {
      await m.pray('asr', place);
      expect(m.answers['asr'], yes);
      expect(s.qada, [0, 0, 0, 0, 0]);
    }
  });

  test('closing the list does not undo what the app knows', () async {
    await log.set(night, DayLog.evening, true);
    await m.finish();
    expect(m.answers['evening'], yes);
    expect(log.has(night, DayLog.evening), isTrue);
    expect(m.answers['wird'], short);
    expect(m.done, isFalse); // the prayers are still to answer
  });

  test('the last word wins, in the prayers', () async {
    await m.answer('asr', missed);
    expect(s.prayedOn(night, 'asr'), isFalse);
    s.markPrayedOn(night, 'asr', true); // marked on Today afterwards
    await Future<void>.delayed(Duration.zero);
    expect(m.answers['asr'], isNot(missed));
    await m.answer('asr', short);
    expect(s.prayedOn(night, 'asr'), isTrue);
    s.markPrayedOn(night, 'asr', false);
    await Future<void>.delayed(Duration.zero);
    expect(m.answers.containsKey('asr'), isFalse);
  });

  test('a missed prayer joins the qada count, and leaves it again', () async {
    s.qada = [0, 0, 3, 0, 0];
    await m.answer('asr', missed);
    await m.answer('asr', missed);
    expect(s.qada, [0, 0, 4, 0, 0]);
    expect(m.owed('asr'), isTrue);
    await m.load(); // the app starts again
    await m.answer('asr', short);
    expect(s.qada, [0, 0, 3, 0, 0]);
    // «missed» from a version that did not count it owes nothing
    SharedPreferences.setMockInitialValues({
      Muhasabah.storeKey: '{"day":"$night","items":{"fajr":$missed}}',
    });
    await m.load();
    await m.answer('fajr', yes);
    expect(s.qada, [0, 0, 3, 0, 0]);
  });

  test('answers tick the journal, the adhkar and the Oasis', () async {
    for (final id in ['morning', 'rawatib', 'witr', 'wird']) {
      await m.answer(id, yes);
    }
    expect(log.on(night), {
      DayLog.morning,
      DayLog.rawatib,
      DayLog.fajrSunnah,
      DayLog.night,
      DayLog.wird,
    });
    if (night == today) expect(s.adhkarRead('morning'), isTrue);
    expect(log.rawatibOn(night).length, rawatibPrayers.length);
    await m.answer('morning', short);
    expect(log.has(night, DayLog.morning), isFalse);
    expect(s.adhkarDone['morning'], isNot(night));
  });

  test('the journal answers the questions, and takes them back', () async {
    await log.set(night, DayLog.evening, true);
    expect(m.answers['evening'], yes);
    expect(m.answered('evening'), isTrue);
    await m.answer('evening', short);
    await log.set(night, DayLog.evening, true); // said them after all
    expect(m.answers['evening'], yes);
    await log.set(night, DayLog.evening, false);
    expect(m.answers.containsKey('evening'), isFalse);
  });

  test('the Oasis tracker and the journal agree', () async {
    for (final r in rawatibPrayers) {
      expect(log.has(night, DayLog.rawatib), isFalse);
      await log.setRawatib(night, r.id, true);
    }
    expect(m.answers['rawatib'], yes);
    expect(log.has(night, DayLog.fajrSunnah), isTrue);
    await log.setRawatib(night, 'fajr_pre', false);
    expect(log.on(night), isEmpty);
    expect(m.answers.containsKey('rawatib'), isFalse);
  });

  test('adhkar, misbaha, sadaqah and thanks come in by themselves', () async {
    s.markAdhkar('evening');
    s.countTasbih(99, phrase: 'اللَّهُمَّ صَلِّ عَلَى مُحَمَّدٍ');
    expect(log.has(today, DayLog.tasbih), isFalse);
    s.countTasbih(1, phrase: 'أَسْتَغْفِرُ اللهَ');
    expect(log.on(today), {DayLog.evening, DayLog.tasbih});
    expect((s.saidToday(), s.saidToday('salawat')), (100, 99));
    log
      ..gave()
      ..thankedToday();
    if (night == today) {
      for (final id in ['evening', 'istighfar', 'help']) {
        expect(m.answers[id], yes, reason: id);
      }
    }
  });

  test('today’s khatma portion ticks the wird, unless unticked', () async {
    await QuranMeta.load();
    final n = DateTime.now();
    KhatmaPlan.notifier.value = KhatmaPlan(
      days: 30,
      started: n,
      dayKey: '${n.year}-${n.month}-${n.day}',
      dayStartPage: 1,
      dayTarget: 5,
    );
    final (s3, a3) = QuranMeta.pages[2];
    final (s6, a6) = QuranMeta.pages[5];
    await ReadMark.save(s3, a3);
    expect(log.has(today, DayLog.wird), isFalse);
    await ReadMark.save(s6, a6);
    expect(log.has(today, DayLog.wird), isTrue);
    await log.set(today, DayLog.wird, false);
    await ReadMark.save(s6, a6);
    await log.load();
    expect(log.has(today, DayLog.wird), isFalse);
  });

  test('yesterday’s last prayer after midnight keeps the streak', () {
    final y = Settings.dayKey(DateTime.now().plusDays(-1));
    final b = Settings.dayKey(DateTime.now().plusDays(-2));
    s
      ..streak = 0
      ..prayedLog = {
        b: [...muhasabahFard],
        y: [...muhasabahFard]..remove('isha'),
      };
    s.markPrayedOn(y, 'isha', true);
    expect(s.prayedOn(y, 'isha'), isTrue);
    expect((s.streak, s.streakDay), (2, y));
  });

  test('private answers stay out of the journal and the backup', () async {
    await m.answer('envy', yes);
    await m.answer('gheebah', short);
    await m.answer('witr', yes);
    expect(log.on(night), {DayLog.night});
    final copy = '${await LocalBackup.I.buildBackup()}';
    expect(copy.contains('envy') || copy.contains('gheebah'), isFalse);
    expect(copy, contains(DayLog.night));
  });

  test('damaged stores mean nothing recorded, never a crash', () async {
    SharedPreferences.setMockInitialValues({
      DayLog.key: '{"$today":[1,"${DayLog.wird}"],"x":3}',
      DayLog.rawatibKey: '[]',
      DayLog.gratitudeKey: '{',
      DayLog.sadaqahKey: '[1]',
    });
    await log.load();
    expect(log.on(today), {DayLog.wird});
  });

  testWidgets('what the app knows is ticked already', (tester) async {
    await log.set(night, DayLog.evening, true);
    for (final p in muhasabahFard) {
      await m.pray(p, 'home');
    }
    await tester.binding.setSurfaceSize(const Size(320, 1500));
    await tester.pumpWidget(
      const MaterialApp(
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(body: MuhasabahCard()),
        ),
      ),
    );
    bool ticked(String label) =>
        tester
            .getSemantics(find.bySemanticsLabel(label))
            .flagsCollection
            .isChecked ==
        CheckedState.isTrue;
    expect(ticked('أذكار المساء'), isTrue);
    expect(ticked('أذكار الصباح'), isFalse);
    expect(tester.takeException(), isNull);
  });
}
