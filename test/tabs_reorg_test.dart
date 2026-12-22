import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sakina/data/l10n.dart';
import 'package:sakina/data/settings.dart';
import 'package:sakina/screens/more.dart';
import 'package:sakina/screens/qibla.dart';
import 'package:sakina/services/web_routes.dart';
import 'package:shared_preferences/shared_preferences.dart';

// T-72 (3): «اسأل أوبة» took tab 3, Qibla became a page, More has 4 sections.
void main() {
  test('whoever opened on Qibla opens on Today once', () async {
    SharedPreferences.setMockInitialValues({
      'sakina.settings.v1': '{"startTab":3}',
    });
    await Settings.I.load();
    expect(Settings.I.startTab, 0);

    // after the move, choosing tab 3 (Ask AWBAH) sticks
    SharedPreferences.setMockInitialValues({
      'sakina.settings.v1': '{"startTab":3,"tabsV2":true}',
    });
    await Settings.I.load();
    expect(Settings.I.startTab, 3);
  });

  test('tab 3 is Ask AWBAH, and every old way into Qibla still works', () {
    final home = File('lib/screens/home.dart').readAsStringSync();
    expect(home, contains("L10n.tr('اسأل أوبة', 'Ask')"));
    expect(home, contains('const AskAwbahScreen()'));
    expect(home, isNot(contains('QiblaTab()')));

    final routes = File('lib/services/web_routes.dart').readAsStringSync();
    expect(
      routes,
      contains("tabPaths = ['/', '/quran', '/adhkar', '/ask', '/more']"),
    );
    expect(WebRoutes.pageFor('/qibla'), isA<QiblaScreen>());

    // the Qibla home-screen widget still sends tab:3
    final main = File('lib/main.dart').readAsStringSync();
    expect(main, contains('if (tabIndex == 3)'));
    expect(main, contains('const QiblaScreen()'));
    final kt = File(
      'android/app/src/main/kotlin/app/sakina/app/SakinaWidget.kt',
    ).readAsStringSync();
    expect(kt, contains('route = "tab:3"'));

    // and a shortcut on Today
    expect(
      File('lib/screens/today.dart').readAsStringSync(),
      contains('_push(const QiblaScreen())'),
    );
  });

  testWidgets('More shows four sections with Qibla under Prayer', (
    tester,
  ) async {
    final errors = <String>[];
    final prev = FlutterError.onError;
    FlutterError.onError = (d) => errors.add(d.exceptionAsString());
    SharedPreferences.setMockInitialValues({});
    await Settings.I.load();
    Settings.I.appLocale = 'ar';
    Settings.I.reduceMotion = true;
    L10n.sync(const Locale('ar'));
    await tester.binding.setSurfaceSize(const Size(412, 915));
    await tester.pumpWidget(
      const MaterialApp(
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(body: MoreTab()),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 600));
    final seen = <String>[];
    for (final t in [
      'الصلاة',
      'القبلة',
      'سجلّي',
      'الطاعات والإنجازات والمحاسبة',
      'القضاء: صلاة وصيام',
      'أدوات',
      'زكاة مالك',
      'أوبة',
      'الإعدادات',
      'واجهات ساعة أوبة',
    ]) {
      await tester.scrollUntilVisible(
        find.text(t).first,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      seen.add(t);
    }
    // gone from More: the Ask card (now a tab) and «Look & language» (Settings)
    expect(find.text('المظهر واللغة'), findsNothing);
    FlutterError.onError = prev;
    expect(seen.length, 10);
    expect(errors.where((e) => e.contains('overflowed')), isEmpty);
  });
}
