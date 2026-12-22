import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sakina/data/l10n.dart';
import 'package:sakina/data/settings.dart';
import 'package:sakina/screens/ask_qaf.dart';
import 'package:sakina/services/qaf.dart';
import 'package:sakina/services/web_routes.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final opened = <(Uri, LaunchMode)>[];
  String? clip;
  var copyFails = false;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await Settings.I.load();
    L10n.sync(const Locale('ar'));
    opened.clear();
    clip = null;
    copyFails = false;
    Qaf.launcher = (u, m) async {
      opened.add((u, m));
      return true;
    };
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (c) async {
          if (c.method == 'Clipboard.setData') {
            if (copyFails) throw PlatformException(code: 'no');
            clip = (c.arguments as Map)['text'] as String;
          }
          return null;
        });
  });

  tearDown(() => L10n.sync(const Locale('ar')));

  Future<void> show(WidgetTester t, {double scale = 1, Size? size}) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = size ?? const Size(420, 1900);
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(
            size: size ?? const Size(420, 1900),
            textScaler: TextScaler.linear(scale),
          ),
          child: Directionality(
            textDirection: L10n.isRtl ? TextDirection.rtl : TextDirection.ltr,
            child: const Scaffold(body: AskQafScreen()),
          ),
        ),
      ),
    );
    await t.pump(const Duration(seconds: 2));
  }

  test('Qaf opens in the app language and the link never holds a question', () {
    expect(Qaf.home('ar').toString(), 'https://qaf.ai/ar');
    expect(Qaf.home('tr').toString(), 'https://qaf.ai/tr');
    // languages Qaf has no page for (404) use its English home
    for (final l in ['en', 'de', 'id', 'sw']) {
      expect(Qaf.home(l).toString(), 'https://qaf.ai/');
    }
    for (final (code, _) in L10n.languages) {
      expect(Qaf.home(code).hasQuery, isFalse);
    }
  });

  test('falls back to the browser when the in-app view fails', () async {
    Qaf.launcher = (u, m) async {
      opened.add((u, m));
      if (m == LaunchMode.inAppBrowserView) throw PlatformException(code: 'x');
      return true;
    };
    expect(await Qaf.open(Qaf.home('ar')), isTrue);
    expect(opened.map((e) => e.$2), [
      LaunchMode.inAppBrowserView,
      LaunchMode.externalApplication,
    ]);
    Qaf.launcher = (_, _) async => throw PlatformException(code: 'x');
    expect(await Qaf.open(Qaf.home('ar')), isFalse);
  });

  testWidgets('copies the question, then opens Qaf; two taps open one page', (
    t,
  ) async {
    await show(t);
    expect(find.text('افتح قاف'), findsOneWidget);
    await t.enterText(
      find.byKey(const ValueKey('qaf-question')),
      '  ما فضل الذكر؟ ',
    );
    await t.pump();
    final go = find.text('انسخ السؤال وافتح قاف');
    await t.tap(go);
    await t.tap(go);
    await t.pump(const Duration(milliseconds: 500));
    expect(clip, 'ما فضل الذكر؟');
    expect(opened, hasLength(1));
    expect(opened.single.$1.toString(), 'https://qaf.ai/ar');
    expect(find.text('سؤالك اتنسخ، الصقه في خانة قاف'), findsOneWidget);
    await t.pump(const Duration(seconds: 6));
  });

  testWidgets('empty question opens Qaf and leaves the clipboard alone', (
    t,
  ) async {
    await show(t);
    await t.tap(find.text('افتح قاف'));
    await t.pump(const Duration(milliseconds: 500));
    expect(opened, hasLength(1));
    expect(clip, isNull);
    await t.pump(const Duration(seconds: 1));
  });

  testWidgets('says so when the copy fails', (t) async {
    copyFails = true;
    await show(t);
    await t.tap(find.text('ما هي السنن الرواتب؟'));
    await t.pump();
    await t.tap(find.text('انسخ السؤال وافتح قاف'));
    await t.pump(const Duration(milliseconds: 500));
    expect(find.text('السؤال ماتنسخش، انسخه بنفسك من الخانة'), findsOneWidget);
    await t.pump(const Duration(seconds: 6));
  });

  testWidgets('warnings are on the screen before anything opens', (t) async {
    await show(t);
    expect(find.textContaining('مش فتوى'), findsOneWidget);
    expect(find.textContaining('خدمة مستقلة'), findsOneWidget);
    expect(find.textContaining('مش بتحفظ سؤالك'), findsOneWidget);
    // Qaf's rights and the people Qaf names on its own page
    expect(find.textContaining('Qaf LLC'), findsOneWidget);
    expect(Qaf.team, hasLength(5));
    for (final (name, work) in Qaf.team) {
      expect(find.text(name), findsOneWidget);
      expect(find.text(work), findsOneWidget);
    }
    expect(Qaf.about.toString(), 'https://qaf.ai/ar/about');
  });

  testWidgets('no overflow: long question, large text, narrow, English', (
    t,
  ) async {
    L10n.sync(const Locale('en'));
    await show(t, scale: 1.6, size: const Size(320, 640));
    await t.enterText(
      find.byKey(const ValueKey('qaf-question')),
      'word ' * 1000,
    );
    await t.pump();
    final field = t.widget<TextField>(
      find.byKey(const ValueKey('qaf-question')),
    );
    expect(field.controller!.text.length, Qaf.maxQuestion);
    expect(t.takeException(), isNull);
    await t.pump(const Duration(seconds: 1));
  });

  test('the web address is /ask (the «اسأل أوبة» tab since T-72)', () {
    expect(WebRoutes.tabPaths[3], '/ask');
  });
}
