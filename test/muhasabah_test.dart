import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sakina/data/days.dart';
import 'package:sakina/data/muhasabah_data.dart';
import 'package:sakina/data/prayer.dart';
import 'package:sakina/data/settings.dart';
import 'package:sakina/data/sunnah_data.dart' show rawatibPrayers;
import 'package:sakina/screens/record.dart';
import 'package:sakina/services/achievements.dart';
import 'package:sakina/services/muhasabah.dart';
import 'package:sakina/services/planner.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;

/// T-86: «محاسبة النفس» asks after Isha until it is done.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(tzdata.initializeTimeZones);
  final s = Settings.I;
  final day = DateTime(2026, 12, 29);
  final isha = PrayerEngine.forDate(day).times[Prayer.isha]!;

  Future<void> stored(String day, Iterable<(String, int)> items) async {
    SharedPreferences.setMockInitialValues({
      Muhasabah.storeKey:
          '{"day":"$day","items":{${items.map((e) => '"${e.$1}":${e.$2}').join(',')}}}',
    });
    await Muhasabah.I.load();
  }

  final all = [for (final (i, id) in Muhasabah.ids.indexed) (id, i % 2)];
  List<Ping> pings(DateTime now) =>
      Planner.plan(now: now)
          .where((p) => p.kind == PingKind.reflection)
          .toList();

  tearDown(() {
    s.reflectEvery = 30;
    s.quietFrom = 1380;
    Muhasabah.autoOpen = false;
  });

  test('asks again and again after Isha, and stops at quiet hours', () async {
    await stored('', const []);
    final tonight = pings(day.add(const Duration(hours: 14)))
        .where((p) => p.when.isBefore(day.plusDays(1)))
        .toList();
    expect(tonight.length, greaterThan(3));
    expect(tonight.first.when.difference(isha).inMinutes, 15);
    for (var i = 1; i < tonight.length; i++) {
      final gap = tonight[i].when.difference(tonight[i - 1].when).inMinutes;
      expect(gap % 30, 0);
    }
    expect(
      tonight.last.when.isBefore(day.add(const Duration(hours: 23))),
      isTrue,
    );
    expect(tonight.every((p) => p.payload == 'muhasabah'), isTrue);
  });

  test('done means done: tonight goes silent, tomorrow asks again', () async {
    await stored('2026-12-29', all);
    final list = pings(isha.add(const Duration(minutes: 20)));
    expect(list, isNotEmpty);
    expect(list.every((p) => p.when.isAfter(day.plusDays(1))), isTrue);
    // one question short is not done
    await stored('2026-12-29', all.skip(1));
    expect(
      pings(isha.add(const Duration(minutes: 20)))
          .any((p) => p.when.isBefore(day.plusDays(1))),
      isTrue,
    );
  });

  test('the night lasts until Fajr, past midnight', () async {
    await stored('2026-12-29', all);
    final late = DateTime(2026, 12, 30, 1);
    expect(Settings.dayKey(Muhasabah.nightOf(late)), '2026-12-29');
    expect(Muhasabah.I.due(late), isFalse);
    await stored('2026-12-29', all.take(2));
    expect(Muhasabah.I.due(late), isTrue);
    expect(Muhasabah.I.due(DateTime(2026, 12, 30, 12)), isFalse);
    expect(Muhasabah.I.due(isha.subtract(const Duration(minutes: 1))), isFalse);
    expect(Muhasabah.I.due(isha), isTrue);
  });

  test('a late Isha inside quiet hours still gets one reminder', () async {
    await stored('', const []);
    s.quietFrom = isha.hour * 60;
    expect(
      pings(isha).where((p) => p.when.isBefore(day.plusDays(1))).length,
      1,
    );
  });

  test('the whole queue stays small, even every 15 minutes', () async {
    await stored('', const []);
    s.reflectEvery = 15;
    final list = pings(day.add(const Duration(hours: 14)));
    expect(list.length, lessThanOrEqualTo(16 + 9 * 3));
  });

  test(
    'opens by itself once a night, after the prayer has had its time',
    () async {
      await stored('', const []);
      expect(
        Muhasabah.I.takeAutoOpen(isha.add(const Duration(hours: 1))),
        isFalse,
      );
      Muhasabah.autoOpen = true;
      expect(
        Muhasabah.I.takeAutoOpen(isha.add(const Duration(minutes: 5))),
        isFalse,
      );
      expect(
        Muhasabah.I.takeAutoOpen(isha.add(const Duration(minutes: 20))),
        isTrue,
      );
      expect(
        Muhasabah.I.takeAutoOpen(isha.add(const Duration(hours: 2))),
        isFalse,
      );
    },
  );

  test('a corrupt store and a strange interval fall back', () async {
    SharedPreferences.setMockInitialValues({
      Muhasabah.storeKey: '{"day":3,"items":[1]}',
    });
    await Muhasabah.I.load();
    expect(Muhasabah.I.answers, isEmpty);
    SharedPreferences.setMockInitialValues({
      'sakina.settings.v1': '{"reflectEvery":0}',
    });
    await s.load();
    expect(s.reflectEvery, 30);
  });

  Widget app() => const MaterialApp(
    home: Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(body: MuhasabahCard()),
    ),
  );

  test('each prayer is its own question, and no id repeats', () {
    expect(Muhasabah.ids.take(5), muhasabahFard);
    expect(Muhasabah.ids.toSet().length, Muhasabah.ids.length);
    // T-108: short enough to finish before sleeping
    expect(Muhasabah.ids.length, lessThanOrEqualTo(17));
  });

  test('what AWBAH already knows is filled in, and can be changed', () async {
    final today = Settings.dayKey(Muhasabah.nightOf(PrayerEngine.now()));
    SharedPreferences.setMockInitialValues({
      'sakina.f.rawatib.v1':
          '{"day":"$today","items":{${rawatibPrayers.map((r) => '"${r.id}":true').join(',')}}}',
    });
    s.adhkarDone = {'morning': today, 'evening': '2020-01-01'};
    addTearDown(() => s.adhkarDone = {});
    await Muhasabah.I.load();
    expect(Muhasabah.I.answers, {
      'morning': Muhasabah.yes,
      'rawatib': Muhasabah.yes,
    });
    await Muhasabah.I.answer('rawatib', Muhasabah.short);
    expect(Muhasabah.I.answers['rawatib'], Muhasabah.short);
  });

  test(
    'an answered prayer is marked in the app; excused ones are not',
    () async {
      SharedPreferences.setMockInitialValues({});
      await s.load();
      await Muhasabah.I.load();
      final m = Muhasabah.I;
      final sameDay =
          Settings.dayKey(Muhasabah.nightOf(PrayerEngine.now())) ==
          Settings.dayKey();
      await m.answer('fajr', Muhasabah.short);
      expect(s.prayedToday['fajr'] ?? false, sameDay);
      await m.answer('fajr', Muhasabah.missed);
      expect(s.prayedToday['fajr'] ?? false, isFalse);
      await m.excusePrayers();
      expect(m.answers['fajr'], Muhasabah.missed);
      expect(m.answers['isha'], Muhasabah.excused);
      expect(s.prayedToday['isha'] ?? false, isFalse);
      expect(m.prayersDone, isTrue);
      expect(m.answers['witr'], Muhasabah.excused);
      expect(m.answers.containsKey('wird'), isFalse);
      await m.unexcuse();
      expect(m.answers.keys, ['fajr']);
      s.prayedToday = {};
    },
  );

  for (final width in [320.0, 412.0]) {
    testWidgets('two light steps to the summary, at $width', (tester) async {
      SharedPreferences.setMockInitialValues({});
      s.prayedToday = {};
      s.prayedLog = {};
      await Muhasabah.I.load();
      var finished = 0;
      Muhasabah.onDone = () async => finished++;
      addTearDown(() => Muhasabah.onDone = null);
      await tester.binding.setSurfaceSize(Size(width, 1500));
      await tester.pumpWidget(app());
      Future<void> tap(String label) async {
        await tester.tap(find.text(label).last);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
      }

      // each tap answers a prayer and opens the next one
      expect(Achievements.quiet, 1); // no banner over every answer
      await tap('تكبيرة الإحرام');
      await tap('لحقت الجماعة');
      await tap('المسجد لوحدي');
      await tap('في البيت');
      expect(Muhasabah.I.prayersDone, isFalse);
      await tap('بعد وقتها');
      expect(Muhasabah.I.prayersDone, isTrue);
      expect(
        [for (final p in muhasabahFard) Muhasabah.I.howOf(p)],
        [...muhasabahPlaces, null],
      );
      expect(find.text('فاتتني'), findsNothing); // nothing left open
      await tester.tap(find.text('العصر')); // and it can be changed
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      await tap('لحقت الجماعة');
      expect(Muhasabah.I.howOf('asr'), 'jamaah');

      await tap('التالي');
      await tap('الوتر');
      await tap('حفظ اللسان');
      await tap('حفظ اللسان'); // ticked by mistake
      expect(Muhasabah.I.done, isFalse);
      await tap('خلصت');
      expect(Muhasabah.I.done, isTrue);
      expect(finished, 1);
      expect(find.text('تمّت محاسبة الليلة'), findsOneWidget);
      expect(find.text('٣ من ٥'), findsOneWidget);
      expect(find.text('١ من ٥'), findsOneWidget);
      // three things at most to begin with, the late prayer first
      expect(find.text('العشاء في وقتها'), findsOneWidget);
      expect(find.text('السنن الرواتب'), findsOneWidget);
      expect(find.text('ورد القرآن'), findsOneWidget);
      expect(find.text('الخشوع في الصلاة'), findsNothing);
      // praying at home is never listed as a fault
      expect(find.text('المغرب في وقتها'), findsNothing);
      expect(tester.takeException(), isNull);
      s.prayedToday = {};
    });
  }

  testWidgets('a prayer passed over comes back before the end', (tester) async {
    SharedPreferences.setMockInitialValues({});
    s.prayedToday = {};
    s.prayedLog = {};
    await Muhasabah.I.load();
    await tester.binding.setSurfaceSize(const Size(360, 560));
    await tester.pumpWidget(app());
    for (final label in ['التالي', 'خلصت']) {
      await tester.tap(find.text(label));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
    }
    expect(find.text('صلّيت النهارده إزاي؟'), findsOneWidget);
    // and it says why it came back
    expect(find.textContaining('فاضل تقول صلّيت إزاي: الفجر'), findsOneWidget);
    expect(Muhasabah.I.done, isFalse);
    expect(tester.takeException(), isNull);
  });
}
