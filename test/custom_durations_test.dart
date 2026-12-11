import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sakina/data/l10n.dart';
import 'package:sakina/data/settings.dart';
import 'package:sakina/screens/today.dart';
import 'package:sakina/services/planner.dart';
import 'package:sakina/widgets/duration_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// T-48: shorter intervals, custom durations everywhere, and the log on Today.
void main() {
  Future<void> loadWith(Map<String, Object?> j) async {
    SharedPreferences.setMockInitialValues({
      'sakina.settings.v1': jsonEncode({'onboarded': true, ...j}),
    });
    await Settings.I.load();
  }

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await Settings.I.load();
    Settings.I.appLocale = 'ar';
    L10n.sync(const Locale('ar'));
  });

  test('durationLabel reads naturally', () {
    L10n.sync(const Locale('en'));
    expect(durationLabel(0), 'Off');
    expect(durationLabel(7), '7m');
    expect(durationLabel(60), '1h');
    expect(durationLabel(90), '1h 30m');
    expect(durationLabel(12, seconds: true), '12s');
    L10n.sync(const Locale('ar'));
    expect(durationLabel(120), 'ساعتين');
  });

  test('shorter salawat presets exist', () {
    expect(Settings.salawatIntervals, containsAll([1, 2, 5, 10]));
  });

  test('custom intervals survive a restart (1, 2, 7, 10 used to reset)', () async {
    await loadWith({'dhikrEvery': 7, 'salawatEvery': 1});
    expect(Settings.I.dhikrEvery, 7);
    expect(Settings.I.salawatEvery, 1);
    await loadWith({'dhikrEvery': 10, 'salawatEvery': 95});
    expect(Settings.I.dhikrEvery, 10);
    expect(Settings.I.salawatEvery, 95);
  });

  test('crafted durations are clamped, never crash loading', () async {
    await loadWith({
      'salawatEvery': 999999,
      'dhikrEvery': 'x',
      'quietPrayerAfter': 'evil',
      'quietPrayerDur': 100000,
      'alerts': {
        'fajr': {'mode': 3, 'pre': 'evil', 'iq': 'yes', 'iqa': 500},
      },
    });
    final s = Settings.I;
    expect(s.salawatEvery, Settings.maxEvery);
    expect(s.dhikrEvery, 30);
    expect(s.quietPrayerAfter, 5);
    expect(s.quietPrayerDuration, 240);
  });

  test('1-minute salawat on a Friday does not throw and keeps its pace', () {
    final s = Settings.I
      ..lat = 30.0444
      ..lng = 31.2357
      ..salawatEvery = 1
      ..salawatFriday = true;
    // 2026-12-11 is a Friday; 1 < 10 so it is not halved
    final p = Planner.salawatPings(now: DateTime(2026, 12, 11, 7), max: 20);
    expect(p, isNotEmpty);
    for (var i = 1; i < p.length; i++) {
      final gap = p[i].when.difference(p[i - 1].when).inMinutes;
      expect(gap == 1 || gap > 10, isTrue, reason: 'gap $gap');
    }
    s.salawatEvery = 30;
    final f = Planner.salawatPings(now: DateTime(2026, 12, 11, 7), max: 3);
    expect(f[1].when.difference(f[0].when).inMinutes, 15); // halved on Friday
  });

  test('the native chain gets every salawat text', () {
    final t = Planner.salawatTexts();
    expect(t, isNotEmpty);
    expect(t.every((e) => e.$1.isNotEmpty && e.$2.isNotEmpty), isTrue);
  });

  test('the log card is on Today by default and added for old layouts', () async {
    expect(Settings.todayCards, contains('log'));
    await loadWith({
      'todayOrder': ['ayah', 'date', 'prayers', 'night', 'context', 'features'],
    });
    expect(Settings.I.todayOrder, contains('log'));
  });

  testWidgets('LogCard shows the log and opens it', (tester) async {
    var opened = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(
            body: Center(child: LogCard(onOpen: () => opened = true)),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('سجلّ العبادات والإنجازات'), findsOneWidget);
    await tester.tap(find.byType(LogCard));
    await tester.pump(const Duration(milliseconds: 300));
    expect(opened, isTrue);
  });

  testWidgets('custom duration picker returns the chosen value', (tester) async {
    int? got;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (c) => Scaffold(
            body: TextButton(
              onPressed: () async => got = await pickDuration(
                c,
                titleAr: 'كل',
                titleEn: 'Every',
                initial: 7,
                min: 1,
                max: 1440,
              ),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('duration_value')), findsOneWidget);
    await tester.tap(find.text('تمام'));
    await tester.pumpAndSettle();
    expect(got, 7);
  });
}
