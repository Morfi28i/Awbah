// Writes the adhkar the watch shows (with their sources) to the wear module, from lib/data/adhkar.dart,
// so both apps always carry the same, sourced text. Run: flutter test tool/export_wear_adhkar.dart
// (adhkar.dart reaches Flutter through l10n.dart, so plain `dart run` no longer compiles it)
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:sakina/data/adhkar.dart';

void main() {
  // wrapped in a test(): newer flutter_test fails a file with no tests (exit 79)
  test('export wear adhkar', () {
    const want = [
      'أذكار الصباح',
      'أذكار المساء',
      'أذكار النوم',
      'الأذكار بعد السلام',
      'دعاء الكرب',
      'الهم والحزن',
    ];
    final out = [
      for (final c in chapters.where((c) => want.contains(c.title)))
        {
          'title': c.title,
          'items': [
            for (final d in c.items)
              {'text': d.text, 'count': d.count, 'source': d.source},
          ],
        },
    ];
    File('android/wear/src/main/assets/adhkar.json')
        .writeAsStringSync(jsonEncode(out));
    stdout.writeln('wrote ${out.length} chapters');
    expect(out.length, want.length);
  });
}
