// Adhkar search finds the dhikr itself, whatever its tashkeel / spelling.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sakina/data/adhkar.dart';
import 'package:sakina/data/adhkar_meanings.dart';
import 'package:sakina/data/adhkar_search.dart';
import 'package:sakina/data/l10n.dart';

void main() {
  tearDown(() => L10n.lang = 'ar');

  test('folding drops tashkeel, Uthmani marks and spelling variants', () {
    expect(foldSearch('قَدَرُ اللَّهِ وَمَا شَاءَ فَعَلَ'), 'قدر الله وما شاء فعل');
    expect(foldSearch('«أَعُوذُ بِاللَّهِ»'), 'اعوذ بالله');
    expect(foldSearch('ٱلرَّحْمَٰنِ'), foldSearch('الرحمن'));
    expect(foldSearch('رَحْمَةً'), 'رحمه');
    expect(foldSearch('Café'), 'cafe');
  });

  test('plain Arabic words find the vowelled dhikr', () {
    final hits = searchAdhkar('قدر الله وما شاء فعل');
    expect(hits, isNotEmpty);
    expect(foldSearch(hits.first.dhikr.text), contains('قدر الله'));
    // the reader opens on that very dhikr
    expect(hits.first.chapter.items[hits.first.index], same(hits.first.dhikr));

    final kursi = searchAdhkar('الله لا اله الا هو الحي القيوم');
    expect(kursi, isNotEmpty);
    // one hit per chapter, never the same text twice in a chapter
    final keys = {for (final h in kursi) '${h.chapter.title}|${h.dhikr.text}'};
    expect(keys.length, kursi.length);
  });

  test('a single letter finds nothing; the limit holds', () {
    expect(searchAdhkar('ا'), isEmpty);
    expect(searchAdhkar('الله', limit: 10).length, 10);
  });

  test('the meaning in the app language is searched too', () {
    final raw = File('assets/adhkar/en.json').readAsStringSync();
    AdhkarMeanings.useTable(
      'en',
      (jsonDecode(raw) as Map).cast<String, dynamic>(),
    );
    L10n.lang = 'en';
    final hits = searchAdhkar('resurrection');
    expect(hits, isNotEmpty);
    expect(
      hits.any((h) => foldSearch(h.dhikr.text).contains('احيانا بعد ما اماتنا')),
      isTrue,
    );
  });

  test('chapters match by title or by any of their adhkar', () {
    final sleep = chapters.firstWhere((c) => c.title == 'أذكار النوم');
    expect(chapterMatches(sleep, sleep.title, 'النوم'), isTrue);
    expect(chapterMatches(sleep, sleep.title, 'باسمك ربي وضعت جنبي'), isTrue);
    expect(chapterMatches(sleep, sleep.title, 'xyz-not-there'), isFalse);
  });
}
