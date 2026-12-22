// T-50: the meaning of each dhikr in the app language (hisnmuslim.com).
import 'dart:convert';
import 'dart:io';
import 'dart:ui' show Locale;

import 'package:flutter_test/flutter_test.dart';
import 'package:sakina/data/adhkar.dart';
import 'package:sakina/data/adhkar_meanings.dart';
import 'package:sakina/data/l10n.dart';
import 'package:sakina/data/short_adhkar.dart';

final _arabic = RegExp('[؀-ۿ]');

Map<String, dynamic> _table(String lang) =>
    (jsonDecode(File('assets/adhkar/$lang.json').readAsStringSync()) as Map)
        .cast<String, dynamic>();

void main() {
  final keys = {
    for (final c in chapters)
      if (!c.quran)
        for (final d in c.items) dhikrKey(d.text),
    for (final d in shortAdhkar) dhikrKey(d.ar),
  };

  test('key is stable FNV-1a (same as the data files)', () {
    expect(dhikrKey(''), '811c9dc5');
    expect(dhikrKey('a'), 'e40c292c'); // published FNV-1a 32 test vector
  });

  for (final lang in adhkarMeaningLanguages) {
    test('$lang: every entry belongs to a dhikr in the app and is clean', () {
      final t = _table(lang);
      // hisnmuslim.com covers most adhkar; the IslamHouse books (fr, de, tr,
      // ru, ms) only what could be matched and checked — the rest is English.
      expect(t.length, greaterThan(90), reason: 'a real share of the adhkar');
      final en = _table('en');
      for (final MapEntry(:key, :value) in t.entries) {
        expect(keys, contains(key), reason: 'stale key $key in $lang.json');
        final text = (value as Map)['t'] as String;
        expect(text.trim(), isNotEmpty);
        if (en[key] case final Map e) {
          expect(
            value['id'],
            e['id'],
            reason: '$lang and en must name the same dua for $key',
          );
        }
        expect(
          RegExp(r'(^|\s)\d{1,2}\s+[A-ZÄÖÜÇĞİŞА-ЯЁ]').hasMatch(text),
          isFalse,
          reason: 'no footnote text inside the meaning: $text',
        );
        expect(RegExp('<[a-zA-Z/]').hasMatch(text), isFalse, reason: 'no HTML');
        if (lang != 'fa') {
          expect(
            _arabic.allMatches(text).length,
            lessThan(text.length ~/ 3),
            reason: '$lang meaning should not be Arabic: $text',
          );
        }
      }
    });
  }

  test('Arabic UI shows no meaning; others use their table, else English', () {
    const ar = 'سُبْحَانَ اللَّهِ';
    final k = dhikrKey(ar);
    AdhkarMeanings.useTable('en', {
      k: {'t': 'How perfect Allah is', 'n': ''},
    });
    AdhkarMeanings.useTable('es', {
      k: {'t': 'Glorificado sea Allah', 'n': 'Muslim'},
    });
    L10n.sync(const Locale('ar'));
    expect(AdhkarMeanings.of(ar), isNull);
    L10n.sync(const Locale('es'));
    expect(AdhkarMeanings.of(ar)!.text, 'Glorificado sea Allah');
    expect(AdhkarMeanings.of(ar)!.fallback, isFalse);
    // ur has no checked translation yet (its PDF text is not clean): English
    L10n.sync(const Locale('ur'));
    final ur = AdhkarMeanings.of(ar)!;
    expect(ur.text, 'How perfect Allah is');
    expect(ur.fallback, isTrue);
    L10n.sync(const Locale('ar'));
  });

  test(
    'short adhkar (Today card, «نسمة ذكر»): book meaning, else own English',
    () {
      final inBook = shortAdhkar.first; // سبحان الله وبحمده
      const other = ShortDhikr(
        'رَبِّ زِدْنِي عِلْمًا',
        'My Lord, increase me in knowledge',
        'طه: 114',
        'Ta-Ha 114',
      );
      AdhkarMeanings.useTable('es', {
        dhikrKey(inBook.ar): {'t': 'Glorificado sea Allah y alabado', 'n': ''},
      });
      L10n.sync(const Locale('ar'));
      expect(inBook.meaning, isNull);
      expect(
        inBook.sideLine,
        inBook.sideMeta,
        reason: 'Arabic keeps the virtue',
      );
      L10n.sync(const Locale('es'));
      expect(inBook.meaning!.text, 'Glorificado sea Allah y alabado');
      expect(inBook.sideLine, 'Glorificado sea Allah y alabado');
      expect(other.meaning!.text, other.en);
      expect(other.meaning!.fallback, isTrue);
      // no table entry in this language: the app's own English, not the book's
      AdhkarMeanings.useTable('en', {
        dhikrKey(other.ar): {'t': '(My Lord, increase me.)(often)', 'n': ''},
      });
      expect(other.meaning!.text, other.en);
      L10n.sync(const Locale('ar'));
    },
  );
}
