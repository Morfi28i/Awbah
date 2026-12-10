// Dumps every reciter's surah / ayah URLs as JSON for the source audit (T-43).
// Run: flutter test tool/dump_reciters.dart
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sakina/services/audio.dart';

void main() {
  test('dump', () {
    final out = [
      for (final r in reciters)
        {
          'id': r.id,
          'name': r.name,
          'everyAyah': r.everyAyah,
          'surahs': [for (var s = 1; s <= 114; s++) if (r.has(s)) s],
          'urls': {
            for (var s = 1; s <= 114; s++)
              if (r.has(s)) '$s': surahUrl(r, s),
          },
        },
    ];
    final path = Platform.environment['OUT'] ?? 'reciters.json';
    File(path).writeAsStringSync(jsonEncode(out));
  });
}
