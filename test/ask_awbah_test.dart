import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sakina/data/l10n.dart';
import 'package:sakina/data/settings.dart';
import 'package:sakina/screens/ask_awbah.dart';
import 'package:sakina/services/ask_awbah.dart';
import 'package:shared_preferences/shared_preferences.dart';

// T-71 «اسأل أوبة»: answers inside AWBAH from Qaf's books, with sources.
const _ok = {
  'status': 'ok',
  'answer': 'صلاة الفجر في جماعة لها فضل عظيم [1]. وفيها ذمة الله [2].',
  'sources': [
    {
      'n': 1,
      'title': 'فتح الباري — ابن حجر، ج ٢، ص ٣٠',
      'book': 'فتح الباري',
      'author': 'ابن حجر',
      'pages': [
        {'vol': '2', 'page': 30},
      ],
      'url': 'https://qaf.ai/passages/abc',
      'turathUrl': 'https://app.turath.io/book/1?print_page=30',
      'text': 'نص المقطع الأول كما هو.',
    },
    {
      'n': 2,
      'title': 'شرح مسلم',
      'book': 'شرح مسلم',
      'author': 'النووي',
      'url': 'javascript:alert(1)',
      'turathUrl': 'https://evil.example/x',
      'text': 'نص المقطع الثاني.',
    },
  ],
};

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await Settings.I.load();
    Settings.I.appLocale = 'ar';
    Settings.I.reduceMotion = true;
    L10n.sync(const Locale('ar'));
    AskAwbah.urlOverride = 'https://ask.example/ask';
    AskAwbah.clientOverride = null;
    AskAwbah.onHold = false;
  });
  tearDown(() {
    AskAwbah.onHold = true;
    AskAwbah.urlOverride = null;
    AskAwbah.clientOverride = null;
  });

  test('replies are read defensively', () {
    final r = AskAwbah.parse(200, jsonEncode(_ok));
    expect(r.found, isTrue);
    expect(r.sources.length, 2);
    expect(r.sources[0].url.toString(), 'https://qaf.ai/passages/abc');
    expect(r.sources[0].where, '2/30');
    expect(r.sources[1].url, isNull, reason: 'javascript: never opens');
    expect(r.sources[1].turathUrl, isNull, reason: 'only turath.io');
    expect(AskAwbah.parse(200, '{"status":"notFound"}').found, isFalse);
    expect(AskAwbah.parse(200, '{"status":"notFound"}').error, isNull);
    expect(
      AskAwbah.parse(429, '{"status":"limited","code":"device_day"}').error,
      AskError.limit,
    );
    expect(
      AskAwbah.parse(503, '{"status":"limited","code":"busy"}').error,
      AskError.busy,
    );
    expect(AskAwbah.parse(200, 'not json').error, AskError.server);
    expect(AskAwbah.parse(200, '[1,2]').error, AskError.server);
    expect(
      AskAwbah.parse(200, '{"status":"ok","answer":"x","sources":[]}').found,
      isFalse,
    );
    expect(
      AskAwbah.parse(200, '{"status":"ok","answer":5,"sources":[]}').error,
      AskError.server,
    );
  });

  test('the device id is random, stable and nothing personal', () async {
    final a = await AskAwbah.deviceId();
    expect(a, matches(RegExp(r'^[a-f0-9]{32}$')));
    expect(await AskAwbah.deviceId(), a);
  });

  test('a corrupt history is ignored, and it keeps 20 at most', () async {
    SharedPreferences.setMockInitialValues({AskAwbah.historyKey: '{oops'});
    expect(await AskAwbah.history(), isEmpty);
    for (var i = 0; i < 25; i++) {
      await AskAwbah.remember(AskTurn('س $i', 'ج', const [], DateTime(2026)));
    }
    final h = await AskAwbah.history();
    expect(h.length, AskAwbah.historyMax);
    expect(h.first.question, 'س 24');
    await AskAwbah.forget();
    expect(await AskAwbah.history(), isEmpty);
  });

  Future<void> pump(WidgetTester t, {Size size = const Size(412, 915)}) async {
    await t.binding.setSurfaceSize(size);
    await t.pumpWidget(
      const MaterialApp(
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: AskAwbahScreen(),
        ),
      ),
    );
    await t.pump(const Duration(milliseconds: 600));
  }

  testWidgets('without a server address it says so and offers Qaf', (t) async {
    AskAwbah.urlOverride = '';
    await pump(t);
    expect(find.text('تحت الإنشاء'), findsOneWidget);
    expect(find.byKey(const ValueKey('ask-question')), findsNothing);
  });

  testWidgets('on hold: under construction even with a server address', (t) async {
    AskAwbah.onHold = true;
    expect(AskAwbah.available, isFalse);
    expect((await AskAwbah.ask('ما حكم الوتر')).error, AskError.off);
    await pump(t);
    expect(find.text('تحت الإنشاء'), findsOneWidget);
    expect(find.byKey(const ValueKey('ask-consent')), findsNothing);
    expect(find.byKey(const ValueKey('ask-question')), findsNothing);
  });

  testWidgets('nothing leaves the phone before consent', (t) async {
    var calls = 0;
    AskAwbah.clientOverride = MockClient((_) async {
      calls++;
      return http.Response('{}', 200);
    });
    await pump(t);
    expect(find.byKey(const ValueKey('ask-consent')), findsOneWidget);
    expect(find.byKey(const ValueKey('ask-question')), findsNothing);
    await t.ensureVisible(find.text('موافق، ابدأ'));
    await t.tap(find.text('موافق، ابدأ'));
    await t.pump(const Duration(milliseconds: 300));
    expect(find.byKey(const ValueKey('ask-question')), findsOneWidget);
    expect(calls, 0);
    expect(await AskAwbah.hasConsent(), isTrue);
  });

  testWidgets('asks, shows the answer, its sources and keeps it here', (
    t,
  ) async {
    SharedPreferences.setMockInitialValues({AskAwbah.consentKey: true});
    late Map sent;
    AskAwbah.clientOverride = MockClient((req) async {
      sent = jsonDecode(req.body) as Map;
      return http.Response(
        jsonEncode(_ok),
        200,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );
    });
    await pump(t);
    await t.enterText(
      find.byKey(const ValueKey('ask-question')),
      'ما فضل صلاة الفجر؟',
    );
    await t.pump();
    await t.tap(find.byKey(const ValueKey('ask-send')));
    await t.pump();
    await t.pump(const Duration(milliseconds: 600));
    expect(sent.keys.toSet(), {'q', 'lang', 'device'});
    expect(sent['q'], 'ما فضل صلاة الفجر؟');
    expect(find.byKey(const ValueKey('ask-answer')), findsOneWidget);
    expect(find.text('المصادر'), findsOneWidget);
    expect(find.textContaining('فتح الباري'), findsWidgets);
    expect(
      find.text('افتح في قاف'),
      findsOneWidget,
      reason: 'unsafe link hidden',
    );
    expect(find.text('أسئلتك اللي فاتت'), findsOneWidget);
    final h = await AskAwbah.history();
    expect(h.single.sources.first.where, '2/30');
  });

  testWidgets('no answer, no connection and the daily limit each say so', (
    t,
  ) async {
    SharedPreferences.setMockInitialValues({AskAwbah.consentKey: true});
    final replies = [
      http.Response('{"status":"notFound"}', 200),
      http.Response('{"status":"limited","code":"device_day"}', 429),
    ];
    var i = 0;
    AskAwbah.clientOverride = MockClient((_) async {
      if (i >= replies.length) throw http.ClientException('offline');
      return replies[i++];
    });
    await pump(t);
    Future<void> ask() async {
      await t.enterText(
        find.byKey(const ValueKey('ask-question')),
        'سؤال تجربة',
      );
      await t.pump();
      await t.tap(find.byKey(const ValueKey('ask-send')));
      await t.pump();
      await t.pump(const Duration(milliseconds: 1500));
    }

    await ask();
    expect(find.text('ملقيتش إجابة واضحة في الكتب'), findsOneWidget);
    await ask();
    expect(find.text('خلصت أسئلة النهارده'), findsOneWidget);
    await ask();
    expect(find.text('مفيش اتصال'), findsOneWidget);
    expect(find.text('جرّب تاني'), findsOneWidget);
  });

  testWidgets('no overflow: narrow, large text, English', (t) async {
    SharedPreferences.setMockInitialValues({AskAwbah.consentKey: true});
    AskAwbah.clientOverride = MockClient(
      (_) async => http.Response(
        jsonEncode(_ok),
        200,
        headers: {'content-type': 'application/json; charset=utf-8'},
      ),
    );
    final errors = <String>[];
    final prev = FlutterError.onError;
    FlutterError.onError = (d) => errors.add(d.exceptionAsString());
    Settings.I.appLocale = 'en';
    L10n.sync(const Locale('en'));
    await t.binding.setSurfaceSize(const Size(320, 700));
    await t.pumpWidget(
      const MediaQuery(
        data: MediaQueryData(
          size: Size(320, 700),
          textScaler: TextScaler.linear(1.6),
        ),
        child: MaterialApp(home: AskAwbahScreen()),
      ),
    );
    await t.pump(const Duration(milliseconds: 600));
    await t.enterText(find.byKey(const ValueKey('ask-question')), 'x' * 500);
    await t.pump();
    await t.tap(find.byKey(const ValueKey('ask-send')));
    await t.pump();
    await t.pump(const Duration(milliseconds: 600));
    FlutterError.onError = prev;
    expect(errors.where((e) => e.contains('overflowed')), isEmpty);
  });
}
