import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:sakina/services/hifz/ayah_words.dart';
import 'package:sakina/services/hifz/quiz.dart';
import 'package:sakina/services/tasmee/tasmee_text.dart';

/// T-101: over the whole Mushaf, a question has one right answer and every
/// choice is words of the Mushaf as they are written.
void main() {
  final raw = [
    for (final s in jsonDecode(
      File('assets/quran/quran.json').readAsStringSync(),
    ) as List)
      [for (final v in s['v'] as List) '$v'],
  ];
  final flat = [for (final s in raw) ...s];
  final x = AyahWords.build(raw);
  final pairs = jsonDecode(
    File('assets/quran/mutashabihat.json').readAsStringSync(),
  ) as List;
  for (final p in pairs) {
    (x.twins[p[0] - 1] ??= []).add(p[1] - 1);
    (x.twins[p[1] - 1] ??= []).add(p[0] - 1);
  }

  test('the words are the Mushaf’s own, none lost', () {
    expect(x.length, 6236);
    for (var i = 0; i < x.length; i++) {
      expect(
        x.words[i].join(' '),
        flat[i]
            .replaceAll('\u00a0', ' ')
            .split(' ')
            .where((w) => w != '')
            .join(' '),
      );
    }
    expect(x.place(x.at(2, 255)), (2, 255));
    expect(x.place(0), (1, 1));
    expect(x.place(6235), (114, 6));
    for (final w in x.words[x.at(2, 255)]) {
      expect(wordLetters(w), plainLetters(w));
    }
  });

  test('look-alike pairs are in range, once each', () {
    expect(pairs.length, greaterThan(800));
    expect({for (final p in pairs) '$p'}.length, pairs.length);
    for (final p in pairs) {
      expect(p[0] >= 1 && p[0] < p[1] && p[1] <= 6236, isTrue);
    }
  });

  void check(QuizQuestion q) {
    final where = '${x.place(q.ayah)} ${q.kind}';
    final a = q.answer;
    if (q.kind == QuizKind.after) {
      expect((a.ayah, a.from), (q.ayah + 1, 0), reason: where);
      expect(x.place(a.ayah).$1, x.place(q.ayah).$1, reason: where);
    } else {
      expect((a.ayah, a.from), (q.ayah, q.cut), reason: where);
    }
    expect(q.cut, greaterThan(q.start), reason: where);
    expect(q.options.length, inInclusiveRange(2, 4));
    for (final o in q.options) {
      expect(
        o.text,
        x.words[o.ayah].sublist(o.from, o.to).join(' '),
        reason: where,
      );
      expect(HifzQuiz.quoted.contains(x.place(o.ayah)), isFalse);
      if (identical(o, a)) continue;
      // plainly different, and not what this very place could also be
      expect('${o.letters} '.startsWith('${a.letters} '), isFalse);
      expect('${a.letters} '.startsWith('${o.letters} '), isFalse);
      if (q.kind != QuizKind.after &&
          x.place(o.ayah).$1 == x.place(q.ayah).$1) {
        expect(
          x.shared(q.ayah, q.cut, o.ayah, o.from) >= q.cut - q.start &&
              x.before(q.ayah) == x.before(o.ayah),
          isFalse,
          reason: where,
        );
      }
    }
  }

  test('every ayah of the Mushaf: one right answer', () {
    final quiz = HifzQuiz(x, Random(7));
    var n = 0;
    for (var a = 0; a < x.length; a++) {
      for (final q in quiz.make([a])) {
        check(q);
        n++;
      }
    }
    // short ayat still get asked, through the ayah that follows
    expect(n, greaterThan(5600));
  });

  test('look-alikes: the shared words are really shared', () {
    final quiz = HifzQuiz(x, Random(3));
    var n = 0;
    for (var a = 0; a < x.length; a++) {
      for (final q in quiz.make([a], alike: true)) {
        check(q);
        n++;
        for (final o in q.options) {
          if (identical(o, q.answer)) continue;
          expect(
            x.shared(q.ayah, q.cut, o.ayah, o.from),
            greaterThanOrEqualTo(2),
          );
        }
      }
    }
    expect(n, greaterThan(1000));
  });

  test('every surah has something to ask, and a round has no repeats', () {
    final quiz = HifzQuiz(x, Random(1));
    for (var s = 1; s <= 114; s++) {
      final scope = [for (var i = 1; i <= x.surahs[s - 1]; i++) x.at(s, i)];
      final qs = quiz.make(scope);
      expect(qs, isNotEmpty, reason: 'surah $s');
      expect(qs.length, lessThanOrEqualTo(HifzQuiz.round));
      expect({for (final q in qs) q.ayah}.length, qs.length);
    }
    expect(quiz.make(const []), isEmpty);
  });
}
