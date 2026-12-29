import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sakina/data/prayer.dart';
import 'package:sakina/data/settings.dart';

/// The website (site/) shows the next prayer with the app's own rules. This keeps
/// `site/prayers.golden.json` equal to what the app says; `node site/test.mjs`
/// then checks the website against it.
/// Regenerate: `AWBAH_SITE_GOLDEN=1 flutter test test/site_prayers_test.dart`.
void main() {
  test('website prayer times equal the app', () {
    final list =
        jsonDecode(File('site/cities.json').readAsStringSync()) as List;
    final out = <String, List<int>>{};
    for (final c in list) {
      final s = Settings.I
        ..lat = (c[2] as num).toDouble()
        ..lng = (c[3] as num).toDouble()
        ..method = c[4] as String
        ..timeZoneId = c[5] as String;
      for (final (y, m, d) in [(2026, 12, 26), (2027, 2, 20), (2027, 6, 21)]) {
        final t = PrayerEngine.forDate(DateTime(y, m, d), s);
        out['${c[0]}|$y|$m|$d'] = [
          for (final p in Prayer.values) t.times[p]!.millisecondsSinceEpoch,
        ];
      }
    }
    final f = File('site/prayers.golden.json');
    if (Platform.environment['AWBAH_SITE_GOLDEN'] == '1') {
      f.writeAsStringSync(jsonEncode(out));
    }
    expect(jsonDecode(f.readAsStringSync()), out);
  });
}
