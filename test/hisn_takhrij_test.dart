// T-52 (13): the takhrij (volume/page) and the few extra virtues taken from
// the footnotes of «حصن المسلم» must belong to a dhikr the app really has,
// and their books must agree with that dhikr's own source line.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sakina/data/adhkar.dart';
import 'package:sakina/data/adhkar_meanings.dart';
import 'package:sakina/data/hisn_takhrij.dart';

const _books = {
  'البخاري': 'البخاري',
  'مسلم': r'(^|[^ا-ي])مسلم',
  'أبو داود': r'(أبو|ابو|أبي) ?داود',
  'الترمذي': 'الترمذي',
  'النسائي': 'النسائي',
  'ابن ماجه': 'ابن ماجه',
  'أحمد': r'(^|[^ا-ي])أحمد',
  'الحاكم': 'الحاكم',
  'مالك': 'مالك|الموطأ',
  'البيهقي': 'البيهقي',
  'ابن السني': 'ابن السني',
  'الطبراني': 'الطبراني',
  'ابن حبان': 'ابن حبان',
  'البغوي': 'البغوي',
  'عبد الرزاق': 'عبد الرزاق',
};

Set<String> _bookSet(String s) {
  s = s
      .replaceAll('متفق عليه', 'البخاري مسلم')
      .replaceAll('أصحاب السنن الأربعة', 'أبو داود الترمذي النسائي ابن ماجه')
      .replaceAll('أصحاب السنن إلا النسائي', 'أبو داود الترمذي ابن ماجه')
      .replaceAll(
        RegExp(r'صحيح (الترمذي|ابن ماجه|أبي? داود|الجامع|الترغيب|سنن)[^،.]*'),
        '',
      );
  return {
    for (final e in _books.entries)
      if (RegExp(e.value).hasMatch(s)) e.key,
  };
}

void main() {
  final table = (jsonDecode(
    File('assets/adhkar/takhrij.json').readAsStringSync(),
  ) as Map).cast<String, dynamic>();
  final byKey = <String, List<Dhikr>>{};
  for (final c in chapters) {
    for (final d in c.items) {
      (byKey[dhikrKey(d.text)] ??= []).add(d);
    }
  }

  test('every takhrij belongs to a dhikr of the app', () {
    expect(table.length, greaterThan(200));
    final orphans = table.keys.where((k) => !byKey.containsKey(k)).toList();
    expect(orphans, isEmpty);
  });

  test('the books of each takhrij agree with the dhikr source', () {
    final bad = <String>[];
    for (final e in table.entries) {
      final ref = (e.value as Map)['r'] as String;
      expect(ref.trim(), isNotEmpty);
      final fb = _bookSet(ref);
      expect(fb, isNotEmpty, reason: ref);
      for (final d in byKey[e.key]!) {
        final ab = _bookSet(d.source);
        if (ab.isNotEmpty && ab.intersection(fb).isEmpty) {
          bad.add('${d.text.length > 20 ? d.text.substring(0, 20) : d.text} | ${d.source} | $ref');
        }
      }
    }
    expect(bad, isEmpty);
  });

  test('extra virtues only fill dhikr that had none', () {
    var n = 0;
    for (final e in table.entries) {
      final v = (e.value as Map)['v'];
      if (v == null) continue;
      n++;
      expect(byKey[e.key]!.every((d) => d.virtue == null), isTrue);
    }
    expect(n, 6);
    HisnTakhrij.useTable(table);
    final qadar = chapters
        .expand((c) => c.items)
        .firstWhere((d) => d.text.contains('مَا شَاءَ فَعَلَ'));
    final t = HisnTakhrij.of(qadar.text)!;
    expect(t.ref, contains('مسلم'));
    expect(t.virtue, contains('تفتح عمل الشيطان'));
  });
}
