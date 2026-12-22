import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sakina/data/hijri_virtues.dart';
import 'package:sakina/data/notify_pool.dart';
import 'package:sakina/data/adhkar.dart';
import 'package:sakina/data/prayer.dart';
import 'package:sakina/data/settings.dart';
import 'package:sakina/data/short_adhkar.dart';
import 'package:sakina/services/planner.dart';
import 'package:sakina/theme.dart';
import 'package:sakina/widgets/living_bg.dart';
import 'package:sakina/widgets/side_dhikr_overlay.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// T-11: the periodic dhikr reminder.
void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await Settings.I.load();
    Settings.I
      ..lat = 30.0444
      ..lng = 31.2357;
  });

  test('off by default and when the interval is 0', () {
    Settings.I.dhikrEvery = 0;
    expect(Planner.dhikrPings(now: DateTime(2026, 12, 4, 9)), isEmpty);
  });

  test('every hour: spaced, after Fajr, before quiet hours, clear of the adhan, capped', () {
    final s = Settings.I
      ..dhikrEvery = 60
      ..quietFrom = 22 * 60;
    final now = DateTime(2026, 12, 4, 3);
    final pings = Planner.dhikrPings(now: now, max: 40);
    expect(pings, isNotEmpty);
    expect(pings.length, lessThanOrEqualTo(40));
    for (final p in pings) {
      expect(p.kind, PingKind.dhikr);
      expect(p.when.isAfter(now), isTrue);
      final t = PrayerEngine.forDate(p.when, s).times;
      expect(p.when.isAfter(t[Prayer.fajr]!), isTrue);
      expect(p.when.hour * 60 + p.when.minute, lessThan(22 * 60));
      for (final a in [Prayer.fajr, Prayer.dhuhr, Prayer.asr, Prayer.maghrib, Prayer.isha].map((p) => t[p]!)) {
        expect(p.when.difference(a).inMinutes.abs() >= 10, isTrue, reason: '${p.when} vs adhan $a');
      }
      final allowed = <String>{
        for (final i in notifPool) i.text,
        for (final i in notifSeason(p.when)) i.text,
        for (final r in Planner.reflections) r.body,
      };
      expect(allowed, contains(p.body));
    }
    expect(
      pings.any((p) => p.title.contains('القرآن') || p.title.contains('الذكر')),
      isTrue,
    );
    expect(
      Planner.reflections.any((r) => r.body.contains('مَهْجُورًا')),
      isTrue,
    );
    for (var i = 1; i < pings.length; i++) {
      expect(pings[i].when.difference(pings[i - 1].when).inMinutes >= 60, isTrue);
    }
    expect(Planner.dhikrPings(now: now, max: 12).length, lessThanOrEqualTo(12));
  });

  // T-61: «عايز اشعارات التلفون تكون متنوعة… مش مقتصر على حاجات بسيطة»
  test('varied reminders: many kinds, in turn, every one sourced', () {
    final pool = notifPool;
    final kinds = {for (final i in pool) i.kind};
    expect(kinds, containsAll([
      NotifKind.dhikr,
      NotifKind.dua,
      NotifKind.quranDua,
      NotifKind.virtue,
      NotifKind.morning,
      NotifKind.evening,
    ]));
    expect(pool.length, greaterThan(150));
    for (final i in pool) {
      expect(i.text.trim(), isNotEmpty);
      expect(i.source.trim(), isNotEmpty, reason: i.text);
      expect(i.text.length, lessThanOrEqualTo(notifMaxChars));
      expect(i.text, isNot(startsWith('يَقُولُ')));
      if (i.payload.startsWith('chapter:')) {
        final c = int.parse(i.payload.substring(8));
        expect(c, inInclusiveRange(0, chapters.length - 1));
      }
    }

    Settings.I
      ..dhikrEvery = 30
      ..quietFrom = 23 * 60;
    final pings = Planner.dhikrPings(now: DateTime(2026, 12, 4, 3), max: 40);
    final titles = [for (final p in pings) p.title];
    expect(titles.toSet().length, greaterThanOrEqualTo(6), reason: '$titles');
    for (var i = 1; i < titles.length; i++) {
      expect(titles[i], isNot(titles[i - 1]), reason: '$titles');
    }
    expect(pings.map((p) => p.body).toSet().length, pings.length);
    for (final p in pings) {
      final t = PrayerEngine.forDate(
        DateTime(p.when.year, p.when.month, p.when.day),
        Settings.I,
      ).times;
      if (p.title == 'من أذكار الصباح') {
        expect(p.when.isBefore(t[Prayer.dhuhr]!), isTrue);
      }
      if (p.title == 'من أذكار المساء') {
        expect(p.when.isBefore(t[Prayer.asr]!), isFalse);
      }
    }
  });

  test('settings survive save + reload', () async {
    Settings.I
      ..dhikrEvery = 120
      ..dhikrFloat = true
      ..todayHidden = {'ayah'};
    await Settings.I.save();
    Settings.I
      ..dhikrEvery = 0
      ..dhikrFloat = false
      ..todayHidden = {};
    await Settings.I.load();
    expect(Settings.I.dhikrEvery, 120);
    expect(Settings.I.dhikrFloat, isTrue);
    expect(Settings.I.todayHidden, {'ayah'});
  });

  test('synced interval helper updates reminders and migrates sideEvery', () async {
    Settings.I.setSyncedDhikrEvery(1);
    expect(Settings.I.dhikrEvery, 1);
    expect(Settings.I.sideEvery, 0);
    expect(Settings.I.effectiveDhikrEvery, 1);
    expect(Planner.dhikrPings(now: DateTime(2026, 12, 4, 9)), isNotEmpty);

    await Settings.I.save();
    Settings.I.sideEvery = 2;
    expect(Settings.I.effectiveDhikrEvery, 2);
  });

  test('sideAdhkar shows Surah/Ayah for verses and brief virtues for adhkar', () {
    expect(sideAdhkar.length, greaterThanOrEqualTo(40));
    for (final d in sideAdhkar) {
      expect(d.sideMeta.trim(), isNotEmpty);
      if (d.virtue == null && d.src.contains(':')) {
        expect(d.sideMeta, startsWith('سورة '));
      } else {
        expect(d.virtue?.trim(), isNotEmpty);
      }
    }
  });

  test('hijriMonthHighlight resolves current or upcoming blessed Hijri month and enters sideAdhkarFor', () {
    // 2026-12-11 corresponds to 1 Rajab 1448 (a Sacred Month)
    final inRajab = hijriMonthHighlight(DateTime(2026, 12, 11));
    expect(inRajab, isNotNull);
    expect(inRajab!.isCurrent, isTrue);
    expect(inRajab.info.month, 7);

    // 2026-12-08 corresponds to 28 Jumada al-Akhirah 1448 (before Rajab)
    final beforeRajab = hijriMonthHighlight(DateTime(2026, 12, 8));
    expect(beforeRajab, isNotNull);
    expect(beforeRajab!.isCurrent, isFalse);
    expect(beforeRajab.info.month, 7);
    expect(beforeRajab.daysUntil, greaterThan(0));

    final rajabPool = sideAdhkarFor(DateTime(2026, 12, 11));
    expect(rajabPool.any((d) => d.ar.contains('شهر رجب')), isTrue);
    final seasonal = rajabPool.where((d) => d.ar.contains('شهر رجب')).toList();
    expect(seasonal.length, greaterThanOrEqualTo(2));
    expect(seasonal.first.sideMeta, isNotEmpty);

    for (final m in blessedHijriMonths.values) {
      expect(m.entries.length, greaterThanOrEqualTo(2));
      for (final e in m.entries) {
        expect(e.virtueAr, isNotEmpty);
        expect(e.proofAr, isNotEmpty);
        expect(e.sourceAr, isNotEmpty);
      }
      final first = m.entryFor(DateTime(2026, 12, 1), shift: 0);
      final second = m.entryFor(DateTime(2026, 12, 1), shift: 1);
      expect(second.proofAr, isNot(equals(first.proofAr)));
    }
  });

  test('Planner schedules eve and day-1 notifications for blessed Hijri months', () {
    final pings = Planner.plan(now: DateTime(2026, 12, 9, 12), days: 4);
    final occasions = pings.where((p) => p.kind == PingKind.occasion).toList();
    expect(occasions.any((p) => p.title.contains('رجب')), isTrue);
  });

  testWidgets('SideDhikrHost renders in-app side dhikr capsule for iOS/Web parity', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: SideDhikrHost(child: Scaffold(body: SizedBox.shrink())),
        ),
      ),
    );
    SideDhikrOverlay.I.previewNow();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(SideDhikrOverlay.I.visible, isTrue);
    expect(SideDhikrOverlay.I.current, isNotNull);
    expect(find.text(SideDhikrOverlay.I.current!.ar), findsOneWidget);
    SideDhikrOverlay.I.dismiss();
    await tester.pump(const Duration(milliseconds: 350));
  });

  test('LivingBackground keeps dark celestial backdrop in Light Mode while tracking day Sun vs night Moon', () {
    SK.sync(Brightness.light);
    expect(LivingBackground.isNightNow(DateTime(2026, 12, 8, 22, 0)), isTrue);
    expect(LivingBackground.isSkyDarkNow(DateTime(2026, 12, 8, 22, 0)), isTrue);
    expect(LivingBackground.isNightNow(DateTime(2026, 12, 8, 12, 0)), isFalse);
    expect(LivingBackground.isSkyDarkNow(DateTime(2026, 12, 8, 12, 0)), isTrue);
    SK.sync(Brightness.dark);
  });

  test('Day and time virtues enrich Today, Side Adhkar, and Planner reminders', () {
    // 2026-12-11 is Friday morning (Duha hour)
    final friMorning = DateTime(2026, 12, 11, 8, 30);
    final friVirtues = dayAndTimeVirtues(friMorning);
    expect(friVirtues.any((v) => v.tagAr.contains('الجمعة')), isTrue);
    expect(friVirtues.any((v) => v.tagAr.contains('الضحى')), isTrue);

    final sideFri = sideAdhkarFor(friMorning);
    expect(sideFri.any((d) => d.ar.contains('هجر القرآن')), isTrue);

    // 2026-12-10 is Thursday
    final thu = DateTime(2026, 12, 10, 4, 0);
    final thuPlan = Planner.plan(now: thu, days: 2);
    expect(thuPlan.any((p) => p.title.contains('الخميس') || p.title.contains('الجمعة')), isTrue);
  });
}
