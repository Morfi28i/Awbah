import 'dart:math';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sakina/data/quran.dart';
import 'package:sakina/data/settings.dart';
import 'package:sakina/screens/hifz/fade_screen.dart';
import 'package:sakina/screens/hifz/hifz_screen.dart';
import 'package:sakina/screens/hifz/quiz_screen.dart';
import 'package:sakina/services/hifz/ayah_words.dart';
import 'package:sakina/services/hifz/fade.dart';
import 'package:sakina/services/hifz/quiz.dart';
import 'package:sakina/services/tasmee/tasmee_review.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// T-102: words go a few at a time; and the two exercises' screens.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late AyahWords words;
  setUpAll(() async {
    Settings.I.reduceMotion = true;
    // the living sky listens to the phone's tilt
    for (final c in ['sensors/method', 'sensors/accelerometer']) {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
            MethodChannel('dev.fluttercommunity.plus/$c'),
            (_) async => null,
          );
    }
    await QuranMeta.load();
    words = AyahWords.build([for (final s in await Quran.load()) s.ayat]);
  });
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await TasmeeReview.load();
  });

  bool gone(int stage, int ayah, int w, int n) =>
      Fade.hidden(stage, surah: 2, ayah: ayah, word: w, words: n);

  test('what is hidden stays hidden, and the steps grow', () {
    for (final n in [1, 2, 5, 17, 40]) {
      for (var a = 1; a < 9; a++) {
        final count = [
          for (var s = 0; s < Fade.stages; s++)
            [for (var w = 0; w < n; w++) gone(s, a, w, n)]
                .where((h) => h)
                .length,
        ];
        expect(count.first, 0);
        expect(count.last, n);
        expect(count[3], n - 1);
        for (var s = 1; s < Fade.stages; s++) {
          for (var w = 0; w < n; w++) {
            if (gone(s - 1, a, w, n)) expect(gone(s, a, w, n), isTrue);
          }
        }
        if (n == 17) {
          expect(count[1], 4);
          expect(count[2], 8);
        }
      }
    }
  });

  Future<void> show(WidgetTester t, Widget w, {double width = 360}) async {
    await t.binding.setSurfaceSize(Size(width, 2600));
    addTearDown(() => t.binding.setSurfaceSize(null));
    await t.pumpWidget(
      MaterialApp(
        home: Directionality(textDirection: TextDirection.rtl, child: w),
      ),
    );
    await t.runAsync(() => Future<void>.delayed(const Duration(seconds: 1)));
    await t.pump();
    await t.pump(const Duration(seconds: 1));
  }

  testWidgets('the passage: hide, peek, add to the review', (t) async {
    await show(t, const FadeScreen(surah: 112, ayah: 1), width: 320);
    expect(find.byType(FadeAyah), findsNWidgets(4));
    final size = t.getSize(find.byType(FadeAyah).first);
    for (var i = 0; i < 4; i++) {
      await t.tap(find.text('اخفي أكتر'));
      await t.pump(const Duration(milliseconds: 400));
      // nothing moves when words go
      expect(t.getSize(find.byType(FadeAyah).first), size);
    }
    expect(find.text('اخفي أكتر'), findsNothing);
    expect(find.text('سمّعها'), findsOneWidget);
    expect(find.textContaining('للمراجعة'), findsNothing);
    // the first word of the first ayah: the top right corner
    final r = t.getRect(find.byType(FadeAyah).first);
    await t.tapAt(r.topRight + const Offset(-14, 34));
    await t.pump(const Duration(milliseconds: 400));
    expect(TasmeeReview.items.value, isEmpty); // only if the user wants it
    await t.tap(find.textContaining('للمراجعة'));
    await t.runAsync(() => Future<void>.delayed(Duration.zero));
    await t.pump(const Duration(milliseconds: 400));
    expect(TasmeeReview.items.value.map((i) => (i.surah, i.ayah)), [(112, 1)]);
    expect(t.takeException(), isNull);
  });

  testWidgets('a round: a wrong choice is never written in the ayah', (
    t,
  ) async {
    await show(t, HifzQuizScreen(quiz: HifzQuiz(words, Random(4))), width: 320);
    await t.tap(find.text('ابدأ الأسئلة'));
    await t.pump(const Duration(milliseconds: 400));
    // the same quiz again tells which answer is right
    final twin = HifzQuiz(
      words,
      Random(4),
    ).make([for (var i = 1; i <= 6; i++) words.at(114, i)]);
    var n = 0;
    for (final (k, q) in twin.indexed) {
      final bad = q.options.firstWhere((o) => !identical(o, q.answer));
      final choose = k == 0 ? bad : q.answer;
      await t.tap(find.text(choose.text).last);
      await t.pump(const Duration(milliseconds: 400));
      final ayah = t
          .widgetList<RichText>(find.byType(RichText))
          .map((w) => w.text.toPlainText())
          .firstWhere(
            (s) => s.contains(' ${q.answer.text}') && s != q.answer.text,
          );
      expect(ayah, contains(q.answer.text));
      if (k == 0) {
        expect(ayah, isNot(contains(bad.text)));
        expect(find.textContaining('دي من '), findsOneWidget);
      }
      n++;
      await t.tap(
        find.text(k + 1 < twin.length ? 'السؤال اللي بعده' : 'شوف النتيجة'),
      );
      await t.pump(const Duration(milliseconds: 400));
    }
    expect(n, twin.length);
    expect(find.text('جولة كمان'), findsOneWidget);
    await t.runAsync(() => Future<void>.delayed(Duration.zero));
    final (s, a) = words.place(twin.first.answer.ayah);
    expect(TasmeeReview.items.value.map((i) => (i.surah, i.ayah)), [(s, a)]);
    expect(t.takeException(), isNull);
  });

  testWidgets('no mistakes yet: says so, and does not start', (t) async {
    await show(t, HifzQuizScreen(quiz: HifzQuiz(words)));
    await t.tap(find.text('غلطاتي'));
    await t.pump(const Duration(milliseconds: 600));
    expect(find.textContaining('لسه مفيش آيات'), findsOneWidget);
    await t.tap(find.text('ابدأ الأسئلة'));
    await t.pump();
    expect(find.text('السؤال اللي بعده'), findsNothing);
    expect(find.text('ابدأ الأسئلة'), findsOneWidget);
  });

  testWidgets('the memorizing page leads to both', (t) async {
    await show(t, const HifzScreen(), width: 320);
    expect(find.text('كمّل الآية'), findsOneWidget);
    expect(find.text('إخفاء الكلمات'), findsOneWidget);
    expect(find.text('مراجعة الغلطات'), findsOneWidget);
    expect(find.byType(Slider), findsOneWidget);
    expect(t.takeException(), isNull);
  });
}
