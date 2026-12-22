// T-50: dumps every dhikr's Arabic text (with its chapter, «_short» for
// shortAdhkar) as JSON, so
// tool/l10n/hisn_meanings.py can match it to the Hisn al-Muslim translations.
// Run: OUT=/path/adhkar.json flutter test tool/l10n/dump_adhkar.dart
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sakina/data/adhkar.dart';
import 'package:sakina/data/adhkar_meanings.dart';
import 'package:sakina/data/short_adhkar.dart';

void main() {
  test('dump', () {
    final out = [
      for (final c in chapters)
        if (!c.quran)
          for (final d in c.items)
            {'chapter': c.title, 'key': dhikrKey(d.text), 'text': d.text},
      // the short adhkar of the Today card and the «نسمة ذكر» capsule
      for (final d in shortAdhkar)
        {'chapter': '_short', 'key': dhikrKey(d.ar), 'text': d.ar},
    ];
    final path = Platform.environment['OUT'] ?? 'adhkar.json';
    File(path).writeAsStringSync(jsonEncode(out));
  });
}
