// T-52 (14) + T-63: the explanation from «شرح حصن المسلم» (Majdi al-Ahmad,
// corrected by al-Qahtani) belongs to real adhkar of the app, keeps the
// book's own words, and gives each one the Companion who narrated it.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sakina/data/adhkar.dart';
import 'package:sakina/data/adhkar_meanings.dart';
import 'package:sakina/data/hisn_sharh.dart';

void main() {
  final table = (jsonDecode(
    File('assets/adhkar/sharh.json').readAsStringSync(),
  ) as Map).cast<String, dynamic>();
  final keys = {
    for (final c in chapters)
      for (final d in c.items) dhikrKey(d.text),
  };

  test('every explanation belongs to a dhikr of the app', () {
    expect(table.length, greaterThan(250));
    expect(table.keys.where((k) => !keys.contains(k)), isEmpty);
  });

  test('entries are clean: book number, page, paragraphs, narrator', () {
    var narrators = 0;
    for (final e in table.values.cast<Map>()) {
      final n = e['n'] as int;
      expect(n, inInclusiveRange(1, 267));
      expect(e['p'] as int, inInclusiveRange(1, 354));
      for (final p in (e['s'] as List).cast<String>()) {
        expect(p.trim(), isNotEmpty);
        expect(p, isNot(contains('- ﷺ -')));
      }
      // the narrator line moved to `r` (a second one stays only when the
      // entry explains two hadith)
      expect(
        (e['s'] as List).where((p) => (p as String).startsWith('صحابي')).length,
        lessThan(2),
      );
      final r = e['r'] as String?;
      if (r != null) {
        narrators++;
        expect(r, contains('رضي الله'), reason: r);
        expect(r.length, lessThan(100));
      }
    }
    expect(narrators, greaterThan(200));
  });

  test('HisnSharh reads the table', () {
    HisnSharh.useTable(table);
    final wake = chapters
        .firstWhere((c) => c.title == 'أذكار الاستيقاظ')
        .items
        .first;
    final s = HisnSharh.of(wake.text)!;
    expect(s.number, 1);
    expect(s.narrator, contains('حذيفة'));
    expect(s.paragraphs.any((p) => p.startsWith('قوله:')), isTrue);
  });
}
