import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sakina/data/quran.dart';
import 'package:sakina/data/settings.dart';
import 'package:sakina/services/tasmee/tasmee_live.dart';
import 'package:sakina/theme.dart';
import 'package:sakina/widgets/tasmee_dock.dart';
import 'package:sakina/services/tasmee/tasmee_session.dart';
import 'package:sakina/services/tasmee/tasmee_aligner.dart';
import 'package:sakina/services/tasmee/tasmee_history.dart';
import 'package:sakina/services/tasmee/tasmee_text.dart';

List<String> surah(int n) {
  final d =
      jsonDecode(File('assets/quran/quran.json').readAsStringSync()) as List;
  return (d[n - 1]['v'] as List).cast<String>();
}

void main() {
  test('skeleton unifies Uthmani and everyday spelling', () {
    expect(skeleton('ٱلرَّحۡمَٰنِ'), skeleton('الرحمن'));
    expect(skeleton('ٱلۡعَٰلَمِينَ'), skeleton('العالمين'));
    expect(skeleton('مَٰلِكِ'), skeleton('مالك'));
    expect(skeleton('هُدٗى'), skeleton('هدى'));
    expect(sameWord(skeleton('الصلاة'), skeleton('ٱلصَّلَوٰةَ')), isTrue);
    expect(skeleton('۞'), isEmpty);
  });

  test('every word of the Mushaf has a skeleton or is a silent sign', () {
    final d =
        jsonDecode(File('assets/quran/quran.json').readAsStringSync()) as List;
    var words = 0, silent = 0, letters = 0;
    for (final s in d) {
      for (final w in tasmeeWords((s['v'] as List).cast<String>())) {
        words++;
        if (!w.spoken) silent++;
        if (w.alts.length == 2) letters++;
      }
    }
    expect(words, greaterThan(77000));
    expect(silent, lessThan(300)); // ۞ and ۩ only
    expect(letters, 30); // 29 surahs open with letters; Ash-Shura has two
  });

  test('Al-Fatihah recited in everyday spelling reveals every word', () {
    final a = TasmeeAligner(tasmeeWords(surah(1)));
    a.hear('بسم الله الرحمن الرحيم الحمد لله رب العالمين', isFinal: true);
    a.hear('الرحمن الرحيم مالك يوم الدين اياك نعبد واياك نستعين');
    a.hear(
      'الرحمن الرحيم مالك يوم الدين اياك نعبد واياك نستعين',
      isFinal: true,
    );
    a.hear(
      'اهدنا الصراط المستقيم صراط الذين انعمت عليهم غير المغضوب عليهم ولا الضالين',
      isFinal: true,
    );
    expect(a.done, isTrue);
    expect(a.progress.skipped, isEmpty);
  });

  test('a dropped word is passed over, a far jump is not taken', () {
    final a = TasmeeAligner(tasmeeWords(surah(1)));
    a.hear('بسم الرحمن الرحيم'); // «الله» missed by the recognizer
    expect(a.revealed, 4);
    expect(a.progress.skipped, {1});
    // once under way, one stray word far ahead is not jumped to
    final b = TasmeeAligner(tasmeeWords(surah(1)));
    b.hear('بسم الله الرحمن الرحيم', isFinal: true);
    b.hear('الدين');
    expect(b.revealed, 4);
    expect(b.progress.strayRun, 1);
  });

  test('picks up wherever the user starts, and shows only from there', () {
    final w = tasmeeWords(surah(1));
    final a = TasmeeAligner(w);
    a.hear('مالك يوم الدين');
    final p = a.progress;
    expect(w[p.revealed - 1].ayah, 4, reason: 'picked up at ayah 4');
    expect(p.shows(0), isFalse, reason: 'ayat 1–3 were not recited');
    expect(p.shows(p.revealed - 1), isTrue);
    a.hear('مالك يوم الدين اياك نعبد واياك نستعين', isFinal: true);
    expect(w[a.revealed].ayah, 6, reason: 'and follows on from there');
    // the isti'adha before it does not stop the pick-up
    final b = TasmeeAligner(w);
    b.hear('اعوذ بالله من الشيطان الرجيم اهدنا الصراط المستقيم');
    expect(w[b.revealed - 1].ayah, 6);
    expect(b.progress.shows(0), isFalse);
  });

  test('later, it moves elsewhere only on 5 words in a row', () {
    final w = tasmeeWords(surah(112));
    final a = TasmeeAligner(w);
    a.hear('قل هو الله احد', isFinal: true);
    a.hear('ولم يكن له');
    expect(a.revealed, 4, reason: '3 words are not enough to move');
    a.hear('ولم يكن له كفوا احد', isFinal: true);
    expect(a.done, isTrue);
    expect(a.progress.shows(5), isFalse, reason: 'ayat 2–3 stay hidden');
    expect(a.progress.shows(0), isTrue);
  });

  test('a short phrase that fits two places waits for more words', () {
    // «الرحمن الرحيم» is in ayah 1 and ayah 3 of Al-Fatihah
    final w = tasmeeWords(surah(1));
    final a = TasmeeAligner(w);
    a.hint(); // «بسم»
    a.hear('الحمد لله رب العالمين الرحمن الرحيم', isFinal: true);
    expect(w[a.revealed - 1].ayah, 3);
  });

  test('partials never un-reveal committed words', () {
    final a = TasmeeAligner(tasmeeWords(surah(112)));
    a.hear('قل هو الله احد', isFinal: true);
    expect(a.revealed, 4);
    a.hear('كلام'); // noise in the next utterance
    expect(a.revealed, 4);
    a.hear('الله الصمد', isFinal: true);
    expect(a.revealed, 6);
  });

  test('disconnected letters: said as names or as one word', () {
    final w = tasmeeWords(surah(2));
    final a = TasmeeAligner(w);
    a.hear('الف لام ميم ذلك الكتاب لا ريب فيه');
    expect(a.revealed, 6);
    final b = TasmeeAligner(tasmeeWords(surah(19)));
    b.hear('كاف ها يا عين صاد');
    expect(b.revealed, 1);
    final c = TasmeeAligner(tasmeeWords(surah(36)));
    c.hear('يس والقران الحكيم');
    expect(c.revealed, 3);
  });

  test('hint reveals one word and keeps following', () {
    final a = TasmeeAligner(tasmeeWords(surah(112)));
    a.hint();
    expect(a.revealed, 1);
    a.hear('هو الله احد', isFinal: true);
    expect(a.revealed, 4);
    expect(a.progress.skipped, {0});
  });

  test('history keeps sessions, weak ayat and the streak', () async {
    SharedPreferences.setMockInitialValues({});
    TasmeeEntry run(DateTime at, int m) => TasmeeEntry(
      at: at,
      surah: 112,
      from: 1,
      to: 4,
      accuracy: 90,
      mistakes: m,
      peeks: 0,
      seconds: 30,
      complete: true,
    );
    final now = DateTime(2026, 12, 16, 10);
    var (before, weak) = await TasmeeHistory.record(
      run(now.subtract(const Duration(days: 2)), 2),
      [2, 2],
    );
    expect(before, isNull, reason: 'first time for this range');
    (before, weak) = await TasmeeHistory.record(
      run(now.subtract(const Duration(days: 1)), 1),
      [2],
    );
    expect(before, 2);
    expect(weak, [2], reason: '3 mistakes in ayah 2 over all sessions');
    await TasmeeHistory.record(run(now, 0), const []);
    final h = await TasmeeHistory.load();
    expect(h.sessions.length, 3);
    expect(h.sessions.first.mistakes, 0, reason: 'newest first');
    expect(h.streak(now), 3);
    expect(h.streak(now.add(const Duration(days: 3))), 0);
    expect(h.weak, [(112, 2, 3)]);
    expect(h.averageAccuracy, 90);
  });

  test('weak ayat are known to the readers and travel in the backup', () async {
    SharedPreferences.setMockInitialValues({
      'tasmee.ayahMistakes': '{"112:2":3,"112:3":1}',
    });
    await TasmeeHistory.load();
    expect(TasmeeHistory.isWeak(112, 2), isTrue);
    expect(TasmeeHistory.isWeak(112, 3), isFalse);
    // only well-formed values come back from a backup
    expect(TasmeeHistory.restorable('tasmee.sessions', '[]'), isTrue);
    expect(TasmeeHistory.restorable('tasmee.sessions', '{}'), isFalse);
    expect(
      TasmeeHistory.restorable('tasmee.ayahMistakes', '{"1:1":2}'),
      isTrue,
    );
    expect(TasmeeHistory.restorable('tasmee.ayahMistakes', 7), isFalse);
    expect(TasmeeHistory.restorable('tasmee.last', '{broken'), isFalse);
    expect(TasmeeHistory.restorable('tasmee.firstWords', true), isTrue);
    expect(TasmeeHistory.restorable('tasmee.firstWords', 'true'), isFalse);
    expect(
      TasmeeHistory.restorable('tasmee.sessions', '[${'0,' * 200000}0]'),
      isFalse,
      reason: 'too big',
    );
    expect(TasmeeHistory.restorable('update.url', '{}'), isFalse);
  });

  test('a broken history file is ignored, not fatal', () async {
    SharedPreferences.setMockInitialValues({
      'tasmee.sessions': '{not json',
      'tasmee.ayahMistakes': '[1,2]',
    });
    final h = await TasmeeHistory.load();
    expect(h.sessions, isEmpty);
    expect(h.perAyah, isEmpty);
  });

  group('screen', widgetTests);
}

/// A recognizer that says what the test tells it to.
class ScriptedEngine implements TasmeeEngine {
  HeardFn? heard;
  bool on = false;
  TasmeeBlock answer = TasmeeBlock.none;
  @override
  double get level => 0.5;
  @override
  Future<TasmeeBlock> start(HeardFn onHeard, void Function() onLevel) async {
    heard = onHeard;
    on = answer == TasmeeBlock.none;
    return answer;
  }

  @override
  Future<void> stop() async => on = false;
}

void widgetTests() {
  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await Settings.I.load();
    Settings.I.haptics = false;
  });
  setUp(() => TasmeeCues.log = []);
  tearDown(() {
    TasmeeLive.I.end();
    TasmeeCues.log = null;
  });

  final ikhlas = Surah(112, 'الإخلاص', true, surah(112));

  /// Paints ayah [a] the way the readers do, plus the floating bar.
  Widget page(int a) => MaterialApp(
    home: Scaffold(
      body: ListenableBuilder(
        listenable: TasmeeLive.I,
        builder: (_, _) => Column(
          children: [
            Text.rich(
              TasmeeLive.I.spanFor(112, a, ikhlas.ayat[a - 1]) ??
                  TextSpan(text: ikhlas.ayat[a - 1]),
              key: const ValueKey('ayah'),
            ),
            const Spacer(),
            const TasmeeDock(),
          ],
        ),
      ),
    ),
  );

  /// The colour each word of the ayah is painted in (transparent = hidden).
  List<Color?> paint(WidgetTester t) {
    final rich = t.widget<RichText>(
      find.descendant(
        of: find.byKey(const ValueKey('ayah')),
        matching: find.byType(RichText),
      ),
    );
    final out = <Color?>[];
    rich.text.visitChildren((s) {
      if (s is TextSpan && (s.text ?? '').trim().isNotEmpty) {
        out.add(s.style?.color);
      }
      return true;
    });
    return out;
  }

  testWidgets('words hide in place, appear as heard, cues differ', (t) async {
    final e = ScriptedEngine();
    await t.pumpWidget(page(1));
    expect(find.byType(Glass), findsNothing, reason: 'no bar before Tasmee');
    String text() => t
        .widget<RichText>(
          find.descendant(
            of: find.byKey(const ValueKey('ayah')),
            matching: find.byType(RichText),
          ),
        )
        .text
        .toPlainText();
    final plain = text();

    await TasmeeLive.I.begin(ikhlas, 1, engine: e);
    await t.pump();
    expect(e.on, isTrue);
    expect(TasmeeCues.log, [TasmeeCues.startSound]);
    expect(paint(t), everyElement(Colors.transparent));
    expect(text(), plain, reason: 'the same text, so the same lines');
    expect(find.text('بسمعك…'), findsOneWidget);

    // hidden words are soft lines under transparent text — never blocks
    List<TextStyle?> styles() {
      final out = <TextStyle?>[];
      t
          .widget<RichText>(
            find.descendant(
              of: find.byKey(const ValueKey('ayah')),
              matching: find.byType(RichText),
            ),
          )
          .text
          .visitChildren((s) {
            if (s is TextSpan && (s.text ?? '').trim().isNotEmpty) {
              out.add(s.style);
            }
            return true;
          });
      return out;
    }

    for (final st in styles()) {
      expect(st!.decoration, TextDecoration.underline);
      expect(st.backgroundColor, isNull);
    }
    final lines = styles().map((st) => st!.decorationColor).toList();
    expect(lines.first, isNot(lines[1]), reason: 'the next word is marked');

    e.heard!('قل هو', false);
    await t.pump();
    final now = paint(t);
    expect(now[0], isNull, reason: 'heard words in the page ink');
    expect(now[1], isNot(Colors.transparent), reason: 'the word just heard');
    expect(now[1], isNotNull, reason: 'glows until the next one');
    expect(now.sublist(2), [Colors.transparent, Colors.transparent]);

    e.heard!(
      'قل هو الله احد الله الصمد لم يلد ولم يولد ولم يكن له كفوا احد',
      true,
    );
    await t.pump(const Duration(milliseconds: 400));
    expect(e.on, isFalse, reason: 'the session ends by itself at the end');
    expect(TasmeeCues.log, [TasmeeCues.startSound, TasmeeCues.stopSound]);
    expect(TasmeeCues.startSound, isNot(TasmeeCues.stopSound));
    await t.pump(const Duration(milliseconds: 400)); // the summary fades in
    expect(find.textContaining('ما شاء الله'), findsOneWidget);
    expect(find.textContaining('دقة ١٠٠٪'), findsOneWidget);
    expect(TasmeeLive.I.active, isFalse, reason: 'a full run ends by itself');
    expect(paint(t), everyElement(isNull));
    expect(text(), plain);

    await t.tap(find.bySemanticsLabel('إغلاق'));
    await t.pump(const Duration(milliseconds: 400));
    expect(TasmeeLive.I.showing, isFalse);
    expect(paint(t), [null]);
  });

  testWidgets('mistakes are marked, summed up and can be recited again', (
    t,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final e = ScriptedEngine();
    await t.pumpWidget(page(1));
    await TasmeeLive.I.begin(ikhlas, 1, engine: e);
    await t.pump();
    // «هو» passed over, then a peek at «احد»
    e.heard!('قل الله', true);
    await t.pump();
    TasmeeLive.I.session!.hint(); // first: only the first letter
    await t.pump();
    expect(find.textContaining('بتبدأ بحرف «ا»'), findsOneWidget);
    expect(TasmeeLive.I.session!.hints, 0, reason: 'a letter is not a peek');
    TasmeeLive.I.session!.hint(); // second: the word itself
    await t.pump(const Duration(milliseconds: 400));
    await t.tap(find.bySemanticsLabel('إنهاء التسميع'));
    await t.pump(const Duration(milliseconds: 400));
    await t.runAsync(() => Future.delayed(const Duration(milliseconds: 50)));
    await t.pump();
    await t.pump(const Duration(milliseconds: 400)); // the summary fades in

    final r = TasmeeLive.I.result!;
    expect(r.missed.length, 1);
    expect(r.hinted.length, 1);
    expect(r.accuracy, 50);
    expect(r.mistakeAyat, [1]);
    expect(find.textContaining('نتيجة التسميع'), findsOneWidget);
    expect(find.textContaining('دقة ٥٠٪'), findsOneWidget);
    // the page is whole again, only the two words coloured
    final colours = paint(t);
    expect(colours, isNot(contains(Colors.transparent)));
    expect(colours.where((c) => c != null).length, 2);
    expect(colours[1], isNot(colours[3]), reason: 'mistake ≠ peek');

    final sp = await SharedPreferences.getInstance();
    expect(sp.getString('tasmee.ayahMistakes'), contains('112:1'));

    await t.tap(find.bySemanticsLabel('سمّع غلطاتك'));
    await t.pump(const Duration(milliseconds: 400));
    expect(TasmeeLive.I.active, isTrue);
    expect((TasmeeLive.I.from, TasmeeLive.I.to), (1, 1));
    expect(TasmeeLive.I.result, isNull);
    TasmeeLive.I
      ..end(summary: false)
      ..dismiss();
    await t.pump(const Duration(milliseconds: 400));
  });

  testWidgets('stopping pauses: the ayat stay hidden until End', (t) async {
    final e = ScriptedEngine();
    await t.pumpWidget(page(1));
    await TasmeeLive.I.begin(ikhlas, 1, engine: e);
    await t.pump();
    e.heard!('قل هو', false);
    await t.pump();
    await t.pump(const Duration(milliseconds: 400)); // the bar slides in
    await t.tap(find.bySemanticsLabel('إيقاف التسميع'));
    await t.pump(const Duration(milliseconds: 400));
    expect(TasmeeLive.I.active, isTrue);
    expect(e.on, isFalse);
    expect(paint(t), contains(Colors.transparent));
    await t.tap(find.bySemanticsLabel('إنهاء التسميع'));
    await t.pump(const Duration(milliseconds: 400));
    expect(TasmeeLive.I.active, isFalse);
    expect(paint(t), [null], reason: 'the plain ayah, nothing hidden');
  });

  testWidgets('«أول كلمة» shows each hidden ayah\'s first word faintly', (
    t,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await t.pumpWidget(page(1));
    // not listening, so the first word isn't the marked «next» one
    await TasmeeLive.I.begin(
      ikhlas,
      1,
      engine: ScriptedEngine(),
      listen: false,
    );
    await t.pump();
    if (TasmeeLive.I.firstWords) await TasmeeLive.I.toggleFirstWords();
    await t.pump();
    expect(paint(t), everyElement(Colors.transparent));
    await TasmeeLive.I.toggleFirstWords();
    await t.pump();
    final aided = paint(t);
    expect(aided.first, isNot(Colors.transparent), reason: '«قل» shows');
    expect(aided.first!.a, lessThan(0.5), reason: 'faintly');
    expect(aided.skip(1), everyElement(Colors.transparent));
    final sp = await SharedPreferences.getInstance();
    expect(sp.getBool('tasmee.firstWords'), isTrue);
    await TasmeeLive.I.toggleFirstWords();
    TasmeeLive.I
      ..end(summary: false)
      ..dismiss();
    await t.pump(const Duration(milliseconds: 400));
  });

  testWidgets('a refused microphone explains itself', (t) async {
    final e = ScriptedEngine()..answer = TasmeeBlock.permission;
    await t.pumpWidget(page(1));
    await TasmeeLive.I.begin(ikhlas, 1, engine: e);
    await t.pump();
    expect(find.textContaining('إذن الميكروفون'), findsOneWidget);
    expect(find.text('افتح الإعدادات'), findsOneWidget);
  });

  testWidgets('starts at the tapped ayah; earlier ayat stay visible', (
    t,
  ) async {
    await TasmeeLive.I.begin(ikhlas, 3, engine: ScriptedEngine());
    expect(TasmeeLive.I.covers(112, 2), isFalse);
    expect(TasmeeLive.I.covers(112, 3), isTrue);
    expect(TasmeeLive.I.current, (112, 3));
    await t.pumpWidget(page(2));
    expect(paint(t), everyElement(isNull));
    await t.pumpWidget(page(3));
    expect(paint(t), everyElement(Colors.transparent));
    expect(
      find.text('٠ من ٩ كلمة'),
      findsOneWidget,
    ); // ayat 3 and 4: 4 + 5 words
  });

  test('both cue files exist and are different sounds', () {
    final a = File('assets/${TasmeeCues.startSound}').readAsBytesSync();
    final b = File('assets/${TasmeeCues.stopSound}').readAsBytesSync();
    expect(a.length, greaterThan(10000));
    expect(b.length, greaterThan(10000));
    expect(a.length == b.length && a.toString() == b.toString(), isFalse);
  });
}
