// T-79: the spaced review of Tasmee's mistakes, and a passage on repeat.
import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sakina/data/quran.dart';
import 'package:sakina/data/settings.dart';
import 'package:sakina/screens/quran_reader.dart';
import 'package:sakina/services/audio.dart';
import 'package:sakina/services/tasmee/tasmee_history.dart';
import 'package:sakina/services/tasmee/tasmee_review.dart';
import 'package:sakina/theme.dart';
import 'package:sakina/widgets/tasmee_review.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final m = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  // a player that is ready at once and lands every seek
  m.setMockMethodCallHandler(const MethodChannel('xyz.luan/audioplayers'), (
    c,
  ) async {
    final id = (c.arguments as Map)['playerId'] as String;
    final name = 'xyz.luan/audioplayers/events/$id';
    void send(Map<String, Object> e) => m.handlePlatformMessage(
      name,
      const StandardMethodCodec().encodeSuccessEnvelope(e),
      (_) {},
    );
    if (c.method == 'create') {
      m.setMockMethodCallHandler(MethodChannel(name), (_) async => null);
    } else if (c.method.startsWith('setSource')) {
      scheduleMicrotask(
        () => send({'event': 'audio.onPrepared', 'value': true}),
      );
    } else if (c.method == 'seek') {
      scheduleMicrotask(() => send({'event': 'audio.onSeekComplete'}));
    }
    return null;
  });
  for (final c in [
    'xyz.luan/audioplayers.global',
    'xyz.luan/audioplayers.global/events',
    'plugins.flutter.io/path_provider',
  ]) {
    m.setMockMethodCallHandler(
      MethodChannel(c),
      (_) async => c == 'plugins.flutter.io/path_provider' ? '/tmp' : null,
    );
  }

  setUpAll(() async {
    await Quran.load();
    await AyahTiming.load();
  });

  group('review', () {
    final d0 = DateTime(2026, 12, 29, 21);
    DateTime day(int n) => DateTime(2026, 12, 29 + n, 9);
    setUp(() => SharedPreferences.setMockInitialValues({}));

    Future<void> say(
      int n, {
      List<int> bad = const [],
      List<int> ok = const [],
    }) => TasmeeReview.record(2, slipped: bad, clean: ok, now: day(n));

    test('1 → 3 → 7 → 14 → 30 days, then it is let go', () async {
      await TasmeeReview.record(2, slipped: [255], clean: [], now: d0);
      expect(TasmeeReview.due(d0), isEmpty, reason: 'not the same night');
      var n = 0;
      for (final wait in TasmeeReview.steps) {
        expect(TasmeeReview.due(day(n + wait - 1)), isEmpty);
        n += wait;
        expect(TasmeeReview.due(day(n)).single.ayah, 255);
        await say(n, ok: [255]);
      }
      expect(TasmeeReview.items.value, isEmpty);
    });

    test(
      'a new mistake starts it over; an early recital changes nothing',
      () async {
        await say(0, bad: [10]);
        await say(1, ok: [10]); // now waits 3 days
        await say(2, ok: [10]); // too early to count
        expect(TasmeeReview.items.value.single.step, 1);
        expect(TasmeeReview.due(day(4)), hasLength(1));
        await say(4, bad: [10]);
        expect(TasmeeReview.items.value.single.step, 0);
        expect(TasmeeReview.due(day(5)), hasLength(1));
      },
    );

    test('neighbours are one run, no longer than ten ayat', () async {
      await say(0, bad: [1, 2, 3, 7, for (var a = 20; a < 32; a++) a]);
      expect(TasmeeReview.groups(day(1)), [
        (surah: 2, from: 1, to: 3),
        (surah: 2, from: 7, to: 7),
        (surah: 2, from: 20, to: 29),
        (surah: 2, from: 30, to: 31),
      ]);
    });

    test('known weak ayat are due at first; broken data is dropped', () async {
      SharedPreferences.setMockInitialValues({
        TasmeeHistory.ayahKey: jsonEncode({'18:10': 4, '18:11': 1, '999:1': 9}),
      });
      await TasmeeReview.load(d0);
      expect(TasmeeReview.due(d0).single.surah, 18);
      SharedPreferences.setMockInitialValues({
        TasmeeReview.key: jsonEncode({
          '2:5': [1, 20261229],
          'x:y': [1, 20261229],
          '2:6': 'no',
          '2:7': [9, 20261229],
          '2:8': [0, 5],
        }),
      });
      await TasmeeReview.load(d0);
      expect([for (final i in TasmeeReview.items.value) i.ayah], [5, 7]);
      SharedPreferences.setMockInitialValues({TasmeeReview.key: '{{'});
      await TasmeeReview.load(d0);
      expect(TasmeeReview.items.value, isEmpty);
    });

    test('it travels in the backup', () {
      expect(TasmeeHistory.restorable(TasmeeReview.key, '{"2:5":[1,1]}'), true);
      expect(TasmeeHistory.restorable(TasmeeReview.key, '[]'), false);
      expect(TasmeeHistory.restorable(TasmeeReview.key, 3), false);
    });

    testWidgets('the sheet offers what is due and says when all is done', (
      t,
    ) async {
      await Settings.I.load();
      final now = DateTime.now();
      SharedPreferences.setMockInitialValues({
        TasmeeReview.key: jsonEncode({
          for (final a in [255, 256])
            '2:$a': [0, now.year * 10000 + now.month * 100 + now.day],
        }),
      });
      ReviewGroup? picked;
      await t.pumpWidget(
        MaterialApp(
          theme: SK.theme(Brightness.dark),
          home: Scaffold(
            body: Builder(
              builder: (c) => TextButton(
                onPressed: () async => picked = await showTasmeeReview(c),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      );
      await t.tap(find.text('open'));
      await t.pump();
      await t.pump(const Duration(milliseconds: 500));
      await t.pump();
      expect(find.text('البقرة ٢٥٥–٢٥٦'), findsOneWidget);
      expect(reviewLine(), 'آيتين النهارده');
      await t.tap(find.bySemanticsLabel('سمّع البقرة ٢٥٥–٢٥٦'));
      await t.pumpAndSettle();
      expect(picked, (surah: 2, from: 255, to: 256));

      SharedPreferences.setMockInitialValues({TasmeeReview.key: '{}'});
      await t.tap(find.text('open'));
      await t.pump();
      await t.pump(const Duration(milliseconds: 500));
      await t.pump();
      expect(find.textContaining('مفيش آيات للمراجعة'), findsOneWidget);
    });
  });

  group('passage', () {
    late final r = Recitation.I;
    final byFile = reciters.firstWhere((x) => x.hasEveryAyah);
    final timed = reciters.firstWhere((x) => x.timed);
    final whole = reciters.where((x) => !x.byAyah);
    Future<void> settle() =>
        Future<void>.delayed(const Duration(milliseconds: 60));

    setUp(() async {
      await r.stop();
      r
        ..repeatAyah = false
        ..speed = 1;
    });
    tearDown(() => r.stop());

    test('goes round the chosen number of times, then rests', () async {
      await r.startLoop(const RangeLoop(1, 2, 3, times: 2), byFile.id);
      final heard = <(int, int)>[];
      while (r.playing && heard.length < 10) {
        heard.add((r.round, r.current!.$2));
        r.debugEnded();
        await settle();
      }
      expect(heard, [(1, 2), (1, 3), (2, 2), (2, 3)]);
      expect(r.loop, isNull);
    });

    test('until stopped; «repeat ayah» holds one ayah meanwhile', () async {
      await r.startLoop(const RangeLoop(1, 2, 3, times: 0), byFile.id);
      for (var i = 0; i < 9; i++) {
        r.debugEnded();
        await settle();
      }
      expect((r.round, r.current!.$2), (5, 3));
      r.toggleRepeat();
      r.debugEnded();
      await settle();
      expect((r.round, r.current!.$2), (5, 3));
    });

    test('the «end of surah» timer lets the round finish', () async {
      await r.startLoop(const RangeLoop(1, 2, 3, times: 0), byFile.id);
      r.setSleep(null, endOfSurah: true);
      r.debugEnded();
      await settle();
      expect(r.current!.$2, 3);
      r.debugEnded();
      await settle();
      expect(r.playing, isFalse);
    });

    test(
      'a silence as long as the ayah; pause holds it, skip ends it',
      () async {
        await r.startLoop(const RangeLoop(1, 2, 4, echo: true), byFile.id);
        r.debugAt(const Duration(milliseconds: 150));
        r.debugEnded();
        expect(r.echoing, isTrue);
        expect(r.current!.$2, 2, reason: 'still on the ayah to say back');
        await Future<void>.delayed(const Duration(milliseconds: 260));
        expect((r.echoing, r.current!.$2), (false, 3));

        r.debugAt(const Duration(milliseconds: 100));
        r.debugEnded();
        await r.togglePause();
        expect(r.paused, isTrue);
        await Future<void>.delayed(const Duration(milliseconds: 200));
        expect(r.current!.$2, 3);
        await r.togglePause();
        await settle();
        expect(r.current!.$2, 4);

        r.debugAt(const Duration(seconds: 20));
        r.debugEnded();
        await r.skip(-1);
        expect((r.echoing, r.current!.$2), (false, 3));
      },
    );

    test('inside one surah file, by its ayah timings', () async {
      await r.startLoop(const RangeLoop(2, 3, 4, times: 2), timed.id);
      final t = AyahTiming.of(timed.id, 2)!;
      final heard = <(int, int)>[];
      while (r.playing && heard.length < 10) {
        final a = r.current!.$2;
        heard.add((r.round, a));
        r.debugAt(Duration(milliseconds: t[a] + 20));
        await settle();
      }
      expect(heard, [(1, 3), (1, 4), (2, 3), (2, 4)]);
    });

    test('a passage ending with the surah file starts it again', () async {
      await r.startLoop(const RangeLoop(112, 3, 4, times: 2), timed.id);
      final t = AyahTiming.of(timed.id, 112)!;
      r.debugAt(Duration(milliseconds: t[3] + 20));
      await settle();
      expect(r.current!.$2, 4);
      r.debugEnded();
      await settle();
      expect((r.round, r.current!.$2), (2, 3));
    });

    test(
      'a plain recitation has no passage; whole-surah reciters refuse',
      () async {
        await r.startLoop(const RangeLoop(1, 2, 3), byFile.id);
        await r.start([(1, 1), (1, 2)], byFile.id);
        expect(r.loop, isNull);
        await r.stop();
        for (final w in whole.take(1)) {
          expect(await r.startLoop(const RangeLoop(1, 2, 3), w.id), isFalse);
        }
      },
    );

    for (final size in [const Size(320, 640), const Size(412, 915)]) {
      testWidgets('the sheet picks a passage and starts it at $size', (
        t,
      ) async {
        SharedPreferences.setMockInitialValues({});
        await Settings.I.load();
        Settings.I.reciter = byFile.id;
        await t.binding.setSurfaceSize(size);
        addTearDown(() => t.binding.setSurfaceSize(null));
        final fatiha = (await Quran.load())[0];
        await t.pumpWidget(
          MaterialApp(
            theme: SK.theme(Brightness.dark),
            home: Directionality(
              textDirection: TextDirection.rtl,
              child: Scaffold(
                body: Align(
                  alignment: Alignment.bottomCenter,
                  child: ReaderPlayerBar(
                    onPlay: () {},
                    label: '',
                    place: () => (fatiha, 2),
                  ),
                ),
              ),
            ),
          ),
        );
        await t.tap(find.text('كرّر'));
        await t.pumpAndSettle();
        expect(find.text('كرّر ٥ آيات'), findsOneWidget);
        await t.tap(find.text('٣').last);
        await t.pump();
        await t.ensureVisible(find.text('كرّر ٥ آيات'));
        await t.pumpAndSettle();
        await t.runAsync(() async {
          await t.tap(find.text('كرّر ٥ آيات'));
          await Future<void>.delayed(const Duration(milliseconds: 100));
        });
        await t.pump(const Duration(milliseconds: 500));
        expect((r.loop!.from, r.loop!.to, r.loop!.times), (2, 6, 3));
        expect(find.text('١ من ٣'), findsOneWidget);
        await t.runAsync(r.stop);
        await t.pump(const Duration(seconds: 5));
      });
    }
  });
}
