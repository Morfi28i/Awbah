// T-77: following a reciter word by word from the sounds the in-app model
// hears (the model itself is measured outside the suite; see PROJECT_STATUS).
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sakina/services/tasmee/tajweed/tajweed_ref.dart';
import 'package:sakina/services/tasmee/tasmee_aligner.dart';
import 'package:sakina/services/tasmee/tasmee_quran_engine.dart';
import 'package:sakina/services/tasmee/tasmee_sounds.dart';
import 'package:sakina/services/tasmee/tasmee_text.dart';

void main() {
  final data = TajweedRefData.fromText(
    File('assets/quran/tajweed_ref.jsonl').readAsStringSync(),
  );
  final mulk =
      ((jsonDecode(File('assets/quran/quran.json').readAsStringSync())
              as List)[66]['v']
          as List);
  final words = [
    for (var a = 1; a <= 5; a++)
      for (final w in tajweedAppWords(mulk[a - 1] as String))
        TasmeeWord(a, w, [
          [w],
        ]),
  ];
  final line = tasmeeLine(data, 67, words);
  String sounds(int from, int to) => String.fromCharCodes(
    line.codes.sublist(line.start[from], line.start[to]),
  );

  test('every stretch is found at its own words', () {
    for (var i = 0; i + 6 <= line.words; i += 3) {
      final at = locate(line, sounds(i, i + 6), near: i);
      expect(
        [for (final s in at.said) s.word],
        [for (var w = i; w < i + 6; w++) w],
        reason: 'from word $i',
      );
      expect(at.said.every((s) => s.off == 0), isTrue);
    }
  });

  test('a word that was dropped is noticed', () {
    final at = locate(line, sounds(0, 4) + sounds(5, 9), near: 0);
    final clean = {
      for (final s in at.said)
        if (s.off == 0) s.word,
    };
    expect(clean, isNot(contains(4)));
    expect(clean, containsAll([1, 2, 7, 8]));
  });

  test('every tanween sign counts, the open ones too («تَفَـٰوُتٍۢ»)', () {
    final i = words.indexWhere((w) => w.display.startsWith('تَفَ'));
    expect(i, greaterThan(0));
    expect(line.tanween, contains(i));
  });

  test('words passed over are missed once the reciter has moved on', () {
    final al = TasmeeAligner(words);
    al.hearAt([0, 1, 2, 4, 5, 6, 7], isFinal: true);
    expect(al.progress.missed, {3});
    expect(al.progress.revealed, 8);
  });

  test('release builds keep the engine classes R8 used to strip', () {
    expect(
      File('android/app/proguard-rules.pro').readAsStringSync(),
      contains('-keep class ai.onnxruntime.** { *; }'),
    );
  });
}
