import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sakina/data/l10n.dart';
import 'package:sakina/data/prayer.dart';
import 'package:sakina/data/settings.dart';
import 'package:sakina/screens/record.dart';
import 'package:sakina/services/muhasabah.dart';
import 'package:sakina/services/web_routes.dart';
import 'package:shared_preferences/shared_preferences.dart';

// T-72 (4): every thing has one home — the Qur’an's places beside the Mushaf,
// every du’a in Adhkar, one «سجلّي» screen, fasting qada with prayer qada.
void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await Settings.I.load();
    Settings.I.appLocale = 'ar';
    Settings.I.reduceMotion = true;
    L10n.sync(const Locale('ar'));
  });

  test('each moved place has its new home, and left the Sunnah Oasis', () {
    String src(String f) => File('lib/screens/$f').readAsStringSync();
    final quran = src('quran_screens.dart');
    for (final w in [
      'KhatmaScreen()',
      'SavedAyatScreen()',
      'HifzScreen()',
      'SurahVirtuesScreen()',
    ]) {
      expect(quran, contains(w), reason: w);
    }
    final hisn = src('hisn.dart');
    for (final w in [
      'DuaScreen()',
      'RuqyahAndCalmScreen(calmMode: false)',
      'AsmaAlHusnaScreen()',
      'SocialAdabDuasScreen()',
      'TasbihScreen()',
    ]) {
      expect(hisn, contains(w), reason: w);
    }
    final more = src('more.dart');
    for (final w in [
      'RecordScreen()',
      'InheritanceBasicsScreen()',
      'UmrahHajjScreen()',
      'FiqhGuidesScreen()',
      'const FastQadaCard()',
    ]) {
      expect(more, contains(w), reason: w);
    }
    expect(more, isNot(contains('KhatmaCard(')));
    final hub = src('sunnah_hub.dart');
    for (final w in [
      'push(const AsmaAlHusnaScreen())',
      'push(const HifzScreen())',
      'push(const UmrahHajjScreen())',
      'push(const InheritanceBasicsScreen())',
      'push(const SurahVirtuesScreen())',
      'push(const FiqhGuidesScreen())',
      'push(const SocialAdabDuasScreen())',
      'RuqyahAndCalmScreen(calmMode: false)',
      'muhasabahSections',
      'sakina.f.fastQada.v1',
    ]) {
      expect(hub, isNot(contains(w)), reason: w);
    }
    // the calm mode and the rest stay in the Oasis
    expect(hub, contains('RuqyahAndCalmScreen(calmMode: true)'));
    // /deeds still opens, now on «سجلّي»
    expect(WebRoutes.pageFor('/deeds'), isA<RecordScreen>());
    expect(WebRoutes.pathFor(const RecordScreen()), '/deeds');
  });

  testWidgets('fasting qada keeps the old saved count', (tester) async {
    SharedPreferences.setMockInitialValues({FastQadaCard.storeKey: 4});
    await tester.pumpWidget(
      const MaterialApp(
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(body: FastQadaCard()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('٤'), findsOneWidget);
    await tester.tap(find.byTooltip('يوم أقل'));
    await tester.pumpAndSettle();
    final sp = await SharedPreferences.getInstance();
    expect(sp.getInt(FastQadaCard.storeKey), 3);
  });

  testWidgets('«سجلّي» has three tabs and reflection keeps today’s ticks', (
    tester,
  ) async {
    final errors = <String>[];
    final prev = FlutterError.onError;
    FlutterError.onError = (d) => errors.add(d.exceptionAsString());
    SharedPreferences.setMockInitialValues({
      Muhasabah.storeKey:
          '{"day":"${Settings.dayKey(Muhasabah.nightOf(PrayerEngine.now()))}","items":{"fajr":0}}',
    });
    await Muhasabah.I.load();
    await tester.binding.setSurfaceSize(const Size(412, 915));
    await tester.pumpWidget(
      const MaterialApp(
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: RecordScreen(initial: 2),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 800));
    for (final t in ['الطاعات', 'الإنجازات', 'المحاسبة']) {
      expect(find.text(t), findsOneWidget);
    }
    expect(find.text('بعد وقتها'), findsOneWidget); // one prayer open at a time
    expect(Muhasabah.I.answers.length, 1);
    await tester.tap(find.text('الطاعات'), warnIfMissed: false);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('بعد وقتها'), findsNothing);
    FlutterError.onError = prev;
    expect(errors.where((e) => e.contains('overflowed')), isEmpty);
  });
}
