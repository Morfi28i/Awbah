import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sakina/data/l10n.dart';
import 'package:sakina/data/settings.dart';
import 'package:sakina/theme.dart';
import 'package:sakina/widgets/language_picker.dart';

/// T-74: the new language control — one capsule, and a sheet of glass tiles.
Future<void> _fonts() async {
  final l = FontLoader('ThmanyahSans');
  for (final f in [
    'ThmanyahSans-Light.otf',
    'ThmanyahSans-Regular.otf',
    'ThmanyahSans-Medium.otf',
    'ThmanyahSans-Bold.otf',
  ]) {
    l.addFont(rootBundle.load('assets/fonts/$f'));
  }
  await l.load();
  final p = FontLoader('Plex');
  for (final f in [
    'IBMPlexSansArabic-Regular.ttf',
    'IBMPlexSansArabic-Medium.ttf',
    'IBMPlexSansArabic-SemiBold.ttf',
  ]) {
    p.addFont(rootBundle.load('assets/fonts/$f'));
  }
  await p.load();
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
    await Settings.I.load();
  });
  tearDown(() {
    SK.sync(Brightness.dark);
    Settings.I.appLocale = 'system';
    L10n.sync(const Locale('ar'));
  });

  Future<void> open(WidgetTester t, {required bool dark}) async {
    t.view.physicalSize = const Size(412, 915) * 2;
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    await t.runAsync(_fonts);
    SK.sync(dark ? Brightness.dark : Brightness.light);
    Settings.I.appLocale = 'ar';
    L10n.sync(const Locale('ar'));
    await t.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: SK.theme(),
        builder: (c, w) =>
            Directionality(textDirection: TextDirection.rtl, child: w!),
        home: Scaffold(
          backgroundColor: dark ? Colors.black : const Color(0xFFEEF1F1),
          body: const Align(
            alignment: Alignment(0.9, -0.9),
            child: LanguageChip(),
          ),
        ),
      ),
    );
    await t.tap(find.byType(LanguageChip));
    await t.pumpAndSettle();
  }

  testWidgets('the capsule names the language and opens every language', (
    t,
  ) async {
    await open(t, dark: true);
    expect(find.text('لغة أوبة'), findsOneWidget);
    for (final (_, name) in L10n.languages) {
      expect(find.text(name), findsWidgets);
    }
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('shots/lang_sheet_dark.png'),
    );
  });

  testWidgets('light mode sheet', (t) async {
    await open(t, dark: false);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('shots/lang_sheet_light.png'),
    );
  });

  testWidgets('picking a tile saves it and closes; rapid taps pick once', (
    t,
  ) async {
    await open(t, dark: true);
    await t.tap(find.byKey(const ValueKey('lang-fr')));
    await t.tap(find.byKey(const ValueKey('lang-fr')), warnIfMissed: false);
    await t.pump(const Duration(milliseconds: 100));
    expect(Settings.I.appLocale, 'fr');
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('lang-fr')), findsNothing);
  });
}
