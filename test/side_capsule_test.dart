// T-52 (ثالثاً) + T-63: every Side Dhikr capsule item over a whole year fits
// the native capsule (SideDhikr.kt: MAX_CHARS = 160, 2-line second line),
// has a real text/source/count, and its kind · isnad words come first.
import 'dart:convert';
import 'dart:io';
import 'dart:ui' show Locale;

import 'package:flutter_test/flutter_test.dart';
import 'package:sakina/data/dhikr_kind.dart';
import 'package:sakina/data/hisn_takhrij.dart';
import 'package:sakina/data/l10n.dart';
import 'package:sakina/data/short_adhkar.dart';

const maxChars = 160; // SideDhikr.kt MAX_CHARS
final arDigitNearDot = RegExp('[٠-٩]\\s*·|·\\s*[٠-٩]');

void main() {
  setUpAll(() {
    final raw = File('assets/adhkar/takhrij.json').readAsStringSync();
    HisnTakhrij.useTable((jsonDecode(raw) as Map).cast<String, dynamic>());
  });
  tearDown(() => L10n.sync(const Locale('ar')));

  for (final lang in ['ar', 'en']) {
    test('a year of capsule items is complete and fits ($lang)', () {
      L10n.sync(Locale(lang));
      var days = 0, withIsnad = 0, items = 0, longOnes = 0;
      for (
        var d = DateTime(2026, 1, 1);
        d.isBefore(DateTime(2027, 1, 1));
        d = d.add(const Duration(days: 1))
      ) {
        days++;
        final pool = sideAdhkarFor(d);
        expect(pool, isNotEmpty, reason: '$d');
        for (final x in pool) {
          items++;
          final where = '$d ${x.ar}';
          expect(x.ar.trim(), isNotEmpty, reason: where);
          expect(x.src.trim(), isNotEmpty, reason: where);
          expect(x.count, greaterThanOrEqualTo(1), reason: where);
          expect(
            x.capsuleText.length,
            lessThanOrEqualTo(maxChars),
            reason: where,
          );
          if (x.ar.length > maxChars) {
            longOnes++;
            expect(x.capsuleText, contains('…'), reason: where);
            // cut at a word, never inside one
            final body = x.capsuleText.replaceAll(RegExp('…»?\$'), '');
            expect(x.ar.startsWith(body), isTrue, reason: where);
            expect(
              x.ar.substring(body.length).startsWith(RegExp(r'[\s.،…«]')),
              isTrue,
              reason: where,
            );
          }
          if (x.ar.contains(' · «') && !x.src.contains(':')) {
            // a season/day card quotes a hadith
            expect(
              kindOf(x.ar, source: x.src),
              DhikrKind.hadith,
              reason: where,
            );
          }
          final line = x.capsuleLine;
          expect(line, isNotEmpty, reason: where);
          // kind + isnad come before the meaning and leave room for it
          final head = x.isnadWord;
          if (head.isNotEmpty) {
            withIsnad++;
            expect(line.indexOf(head), lessThan(16), reason: where);
            expect(head.length, lessThanOrEqualTo(lang == 'ar' ? 45 : 20));
          }
          if (lang == 'ar') {
            expect(arDigitNearDot.hasMatch(line), isFalse, reason: line);
          }
        }
      }
      expect(days, 365);
      expect(longOnes, greaterThan(0)); // the Friday virtue is one
      // T-66: only what a source writes, so only some items have the word
      expect(withIsnad, lessThan(items));
    });
  }
}
