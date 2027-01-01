// T-105: money typed on any keyboard, and the shares of an estate.
import 'package:flutter_test/flutter_test.dart';
import 'package:sakina/data/inheritance.dart';
import 'package:sakina/data/quran.dart';

void main() {
  group('a typed number', () {
    test('is the same in every keyboard\'s digits', () {
      for (final t in [
        '1500.5',
        '1,500.5',
        '١٥٠٠٫٥',
        '١٬٥٠٠٫٥',
        '۱۵۰۰٫۵',
        '১৫০০.৫',
        ' 1 500.5 ',
      ]) {
        expect(typedNumber(t), 1500.5, reason: t);
      }
      expect(typedNumber('−٣١٫٢'), -31.2);
    });
    test('reads a comma in a coordinate as the decimal point', () {
      expect(typedNumber('30,04', decimalComma: true), 30.04);
      expect(typedNumber('٣٠،٠٤', decimalComma: true), 30.04);
    });
    test('is null when it isn\'t one', () {
      for (final t in [
        '',
        '  ',
        'abc',
        '1.2.3',
        'NaN',
        'Infinity',
        '-',
        '١٢س',
      ]) {
        expect(typedNumber(t), isNull, reason: t);
      }
    });
  });

  group('inheritance', () {
    Shares of({
      bool husband = false,
      bool mother = false,
      bool father = false,
      int sons = 0,
      int daughters = 0,
    }) => inheritance(
      husband: husband,
      mother: mother,
      father: father,
      sons: sons,
      daughters: daughters,
    );
    void parts(Shares s, List<num> want, num of) {
      final got = [s.spouse, s.mother, s.father, s.sons, s.daughters, s.rest];
      for (var i = 0; i < 6; i++) {
        expect(got[i], closeTo(want[i] / of, 1e-9), reason: 'share $i of $got');
      }
    }

    test('husband, a daughter and both parents: 12 raised to 13 (Dar al-Ifta 13930)', () {
      final s = of(husband: true, mother: true, father: true, daughters: 1);
      expect(s.reduced, isTrue);
      parts(s, [3, 2, 2, 0, 6, 0], 13);
    });
    test('husband, two daughters and both parents: 12 raised to 15 (Dar al-Ifta 13468)', () {
      parts(of(husband: true, mother: true, father: true, daughters: 2), [
        3,
        2,
        2,
        0,
        8,
        0,
      ], 15);
    });
    test(
      'wife, a daughter and the father: he takes the sixth and the rest',
      () {
        parts(of(father: true, daughters: 1), [3, 0, 9, 0, 12, 0], 24);
      },
    );
    test(
      'both parents and no children: the mother has a third of what is left',
      () {
        parts(of(husband: true, mother: true, father: true), [
          3,
          1,
          2,
          0,
          0,
          0,
        ], 6);
        parts(of(mother: true, father: true), [1, 1, 2, 0, 0, 0], 4);
      },
    );
    test('a son takes twice a daughter, and nothing is left', () {
      parts(of(sons: 1, daughters: 1), [3, 0, 0, 14, 7, 0], 24);
    });
    test(
      'with no son and no father the rest is said, not given to a daughter',
      () {
        parts(of(daughters: 1), [1, 0, 0, 0, 4, 3], 8);
        parts(of(), [1, 0, 0, 0, 0, 3], 4);
      },
    );
    test('always comes to the whole estate', () {
      for (final h in [true, false]) {
        for (final m in [true, false]) {
          for (final f in [true, false]) {
            for (var b = 0; b < 4; b++) {
              for (var g = 0; g < 4; g++) {
                final s = of(
                  husband: h,
                  mother: m,
                  father: f,
                  sons: b,
                  daughters: g,
                );
                final all = [
                  s.spouse,
                  s.mother,
                  s.father,
                  s.sons,
                  s.daughters,
                  s.rest,
                ];
                expect(all.reduce((x, y) => x + y), closeTo(1, 1e-9));
                expect(all.every((x) => x >= 0), isTrue);
              }
            }
          }
        }
      }
    });
  });
}
