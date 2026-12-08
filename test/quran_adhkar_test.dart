import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:sakina/data/hisn_more.dart';

/// T-35: «أدعية القرآن» and «الرقية» must be the Mushaf's own words, verse by
/// verse, exactly as in the bundled `assets/quran/quran.json` — never typed
/// from memory. Each entry's reference («سورة البقرة: ١٢٧» or «…: ١–٦») is
/// rebuilt from the Mushaf and must match the shown text letter for letter.
void main() {
  test('Qur’anic duas and ruqyah match the bundled Mushaf verbatim', () {
    final surahs = (jsonDecode(
      File('assets/quran/quran.json').readAsStringSync(),
    ) as List).cast<Map<String, dynamic>>();
    final byName = {for (final s in surahs) s['name'] as String: s};
    const digits = '٠١٢٣٤٥٦٧٨٩';
    int toInt(String t) =>
        int.parse([for (final c in t.split('')) digits.indexOf(c)].join());
    String toAr(int n) =>
        n.toString().split('').map((c) => digits[int.parse(c)]).join();
    final ref = RegExp(r'^سورة (.+): ([٠-٩]+)(?:–([٠-٩]+))?$');

    var count = 0;
    for (final chapter in quranAdhkar) {
      for (final d in chapter.items) {
        final m = ref.firstMatch(d.source);
        expect(m, isNotNull, reason: 'reference format: ${d.source}');
        final surah = byName[m!.group(1)];
        expect(surah, isNotNull, reason: 'unknown surah in ${d.source}');
        final verses = (surah!['v'] as List).cast<String>();
        final a = toInt(m.group(2)!);
        final b = m.group(3) == null ? a : toInt(m.group(3)!);
        final expected = [
          for (var k = a; k <= b; k++) '${verses[k - 1]} ﴿${toAr(k)}﴾',
        ].join(' ');
        expect(d.text, expected, reason: d.source);
        count++;
      }
    }
    expect(count, greaterThanOrEqualTo(72));
  });
}
