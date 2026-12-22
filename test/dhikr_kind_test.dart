// T-62: every dhikr card says what it is — Qur'an, a dua from the Qur'an,
// hadith, dua, dhikr or a Sunnah practice — so each one looks different.
import 'package:flutter_test/flutter_test.dart';
import 'package:sakina/data/adhkar.dart';
import 'package:sakina/data/dhikr_kind.dart';
import 'package:sakina/data/short_adhkar.dart';

DhikrKind _k(String chapter, String startsWith) {
  final c = chapters.firstWhere((c) => c.title == chapter);
  final d = c.items.firstWhere((d) => d.text.contains(startsWith));
  return kindOf(
    d.text,
    chapter: c.title,
    source: d.source,
    quranChapter: c.quran,
  );
}

void main() {
  test('every entry gets a kind, and each kind is used', () {
    final seen = <DhikrKind>{};
    for (final c in chapters) {
      for (final d in c.items) {
        seen.add(
          kindOf(
            d.text,
            chapter: c.title,
            source: d.source,
            quranChapter: c.quran,
          ),
        );
      }
    }
    for (final d in shortAdhkar) {
      seen.add(kindOf(d.ar, source: d.src));
    }
    expect(seen, DhikrKind.values.toSet());
  });

  test('virtue chapters are hadith; Qur’an chapters are Qur’an', () {
    for (final c in chapters) {
      for (final d in c.items) {
        final k = kindOf(
          d.text,
          chapter: c.title,
          source: d.source,
          quranChapter: c.quran,
        );
        if (hadithChapters.contains(c.title)) {
          expect(k, DhikrKind.hadith, reason: d.text);
        }
        if (c.quran) expect(k.isQuran, isTrue, reason: d.text);
      }
    }
  });

  test('fixed examples for each kind', () {
    expect(_k('أذكار الصباح', 'الْحَيُّ الْقَيُّومُ'), DhikrKind.quran);
    expect(_k('أذكار النوم', 'الْفَلَقِ'), DhikrKind.quran);
    expect(_k('للوالدين', 'ارْحَمْهُمَا'), DhikrKind.quranDua);
    expect(_k('الاستغفار والتوبة', 'سَبْعِينَ'), DhikrKind.hadith);
    expect(_k('إفشاء السلام', 'ثَلاَثٌ'), DhikrKind.hadith);
    expect(_k('أذكار النوم', 'قِنِي عَذَابَكَ'), DhikrKind.dua);
    expect(_k('أذكار قصيرة جامعة', 'يَا مُقَلِّبَ'), DhikrKind.dua);
    expect(_k('الأذكار بعد السلام', 'سُبْحَانَ اللَّهِ'), DhikrKind.dhikr);
    expect(_k('أذكار النوم', 'السَّجْدَةِ'), DhikrKind.guidance);
    expect(_k('الأذكار بعد الأذان', 'بَيْنَ الْأَذَانِ'), DhikrKind.guidance);
    expect(_k('دعاء طرد الشيطان ووساوسه', 'الْأَذَانُ'), DhikrKind.guidance);
    expect(
      kindOf('إِنَّ مَعَ الْعُسْرِ يُسْرًا', source: 'الشرح: ٦'),
      DhikrKind.quran,
    );
    expect(kindOf('سُبْحَانَ اللَّهِ', source: 'رواه مسلم'), DhikrKind.dhikr);
  });
}
