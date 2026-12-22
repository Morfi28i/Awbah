// T-52 (phase 1): the Hisn al-Muslim duas that were missing from AWBAH's
// own chapters, each with a real reference (never the bare book name).
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sakina/data/adhkar.dart';
import 'package:sakina/data/adhkar_meanings.dart';

final _harakat = RegExp('[ً-ٰٟـ]');
String _plain(String t) => t.replaceAll(_harakat, '');

Chapter _ch(String title) => chapters.firstWhere((c) => c.title == title);

/// The chapter holds a dhikr starting with [start] (diacritics ignored).
Dhikr _has(String chapter, String start) {
  final c = _ch(chapter);
  return c.items.firstWhere(
    (d) => _plain(d.text).startsWith(_plain(start)),
    orElse: () => fail('«$start» missing from «$chapter»'),
  );
}

void main() {
  const added = {
    'أذكار الصباح': [
      'اللَّهُمَّ إِنِّي أَصْبَحْتُ أُشْهِدُكَ',
      'اللَّهُمَّ مَا أَصْبَحَ بِي',
      'اللَّهُمَّ عَافِنِي فِي بَدَنِي',
      'اللَّهُمَّ إِنِّي أَسْأَلُكَ الْعَفْوَ وَالْعَافِيَةَ',
      'اللَّهُمَّ عَالِمَ الغَيْبِ',
      'أَصْبَحْنَا وَأَصْبَحَ الْمُلْكُ لِلَّهِ رَبِّ الْعَالَمِينَ',
      'أَصْبَحْنا عَلَى فِطْرَةِ الْإِسْلاَمِ',
    ],
    'أذكار المساء': [
      'اللَّهُمَّ إِنِّي أَمْسَيْتُ أُشْهِدُكَ',
      'اللَّهُمَّ مَا أَمْسَى بِي',
      'أَمْسَيْنَا وَأَمْسَى الْمُلْكُ لِلَّهِ رَبِّ الْعَالَمِينَ',
      'أَمْسَيْنَا عَلَى فِطْرَةِ الْإِسْلاَمِ',
    ],
    'أذكار النوم': [
      'بسم الله الرحمن الرحيم ﴿قُلْ هُوَ اللَّهُ أَحَدٌ',
      '﴿آمَنَ الرَّسُولُ',
      'بِاسْمِكَ رَبِّي وَضَعْتُ جَنْبِي',
      'اللَّهُمَّ إِنَّكَ خَلَقْتَ نَفْسِي',
      'اللَّهُمَّ رَبَّ السَّمَوَاتِ السَّبْعِ',
      'الْحَمْدُ لِلَّهِ الَّذِي أَطْعَمَنَا وَسَقَانَا',
      'اللَّهُمَّ أَسْلَمْتُ نَفْسِي إِلَيْكَ',
    ],
    'أذكار الاستيقاظ': ['الْحَمْدُ لِلَّهِ الَّذِي عَافَانِي فِي جَسَدِي'],
    'الخروج من المنزل': ['اللَّهُمَّ إِنِّي أَعُوذُ بِكَ أَنْ أَضِلَّ'],
    'دخول المسجد': ['أَعُوذُ بِاللَّهِ العَظِيمِ'],
    'الأذكار بعد الأذان': ['وَأَنَا أَشْهَدُ'],
    'الأذكار بعد السلام': ['اللَّهُمَّ إِنِّي أَسْأَلُكَ عِلْماً نافِعاً'],
    'دعاء الكرب': ['اللَّهُ اللَّهُ رَبِّي'],
    'دعاء الركوب والسفر': [
      'اللَّهُ أَكْبَرُ، اللَّهُ أَكْبَرُ، اللَّهُ أَكْبَرُ',
    ],
    'أذكار الطعام': ['الْحَمْدُ لِلَّهِ حَمْداً كَثِيراً'],
    'للميت': [
      'اللَّهُمَّ اغْفِرْ لِحَيِّنَا',
      'اللَّهُمَّ عَبْدُكَ وَابْنُ أَمَتِكَ',
    ],
    'القنوت': ['اللَّهُمَّ إِيَّاكَ نعْبُدُ'],
  };

  test('the missing Hisn al-Muslim duas are in their chapters, sourced', () {
    for (final e in added.entries) {
      for (final start in e.value) {
        final d = _has(e.key, start);
        expect(d.source.trim(), isNotEmpty);
        expect(d.source, isNot('حصن المسلم'), reason: start);
        expect(d.count, greaterThan(0));
        // the book's markup never leaks into the text
        expect(d.text, isNot(contains('((')), reason: start);
        expect(d.text, isNot(contains('))')), reason: start);
      }
    }
    // the counts the book gives
    expect(_has('أذكار الصباح', 'اللَّهُمَّ إِنِّي أَصْبَحْتُ').count, 4);
    expect(_has('أذكار الصباح', 'اللَّهُمَّ عَافِنِي').count, 3);
    expect(_has('أذكار النوم', 'بسم الله الرحمن الرحيم').count, 3);
    // the funeral dua is the book's full wording now, not the shortened one
    final mayyit = _ch('للميت').items;
    expect(mayyit.any((d) => d.source.contains('مختصر')), isFalse);
    expect(
      _plain(mayyit.first.text),
      contains(_plain('وَأَدْخِلْهُ الْجَنَّةَ')),
    );
  });

  test('evening adhkar say «أمسى», never the morning wording', () {
    for (final d in evening) {
      expect(_plain(d.text), isNot(contains('أصبحت')), reason: d.text);
      expect(_plain(d.text), isNot(contains('ما أصبح بي')), reason: d.text);
    }
  });

  test('an evening dhikr never carries the book’s morning meaning', () {
    for (final lang in adhkarMeaningLanguages) {
      final t = (jsonDecode(
        File('assets/adhkar/$lang.json').readAsStringSync(),
      ) as Map);
      for (final d in evening) {
        final m = t[dhikrKey(d.text)];
        if (m == null) continue;
        final text = (m['t'] as String).toLowerCase();
        if (lang == 'en') {
          expect(text, isNot(contains('reached the morning')), reason: d.text);
          expect(text, isNot(contains('risen upon')), reason: d.text);
          expect(text, isNot(contains('we rise')), reason: d.text);
        }
      }
    }
  });

  test(
    'phase 2: Hisn al-Muslim entries name the collection that narrates them',
    () {
      const known = [
        'البخاري',
        'مسلم',
        'أبو داود',
        'الترمذي',
        'النسائي',
        'ابن ماجه',
        'أحمد',
        'مالك',
        'البيهقي',
        'الحاكم',
        'ابن السني',
        'الطبراني',
        'ابن حبان',
        'ابن خزيمة',
        'الدارمي',
        'ابن أبي شيبة',
      ];
      var bare = 0, sourced = 0;
      for (final c in chapters) {
        for (final d in c.items) {
          if (d.source == 'حصن المسلم') bare++;
          if (!d.source.startsWith('رواه ')) continue;
          sourced++;
          expect(known.any(d.source.contains), isTrue, reason: d.source);
        }
      }
      expect(sourced, greaterThan(180));
      // every Hisn al-Muslim entry names its narrator (2026-12-17)
      expect(bare, 0);
    },
  );

  test('Al Imran 190–200 on waking is the Mushaf text, verse by verse', () {
    final q =
        jsonDecode(File('assets/quran/quran.json').readAsStringSync()) as List;
    final v = (q[2]['v'] as List).cast<String>();
    const digits = '٠١٢٣٤٥٦٧٨٩';
    String ar(int n) =>
        n.toString().split('').map((c) => digits[int.parse(c)]).join();
    final want = [for (var a = 190; a <= 200; a++) '${v[a - 1]} ﴿${ar(a)}﴾']
        .join(' ');
    final d = _ch('أذكار الاستيقاظ').items.firstWhere(
      (d) => d.text.contains('ٱ'),
      orElse: () => fail('Al Imran 190–200 missing from waking'),
    );
    expect(d.text, want);
    expect(d.source, 'رواه البخاري ومسلم');
    expect(d.virtue, contains('آل عمران'));
  });

  test('the book\'s guidance lines (22, 24, 26, 110) are in place', () {
    final adhan = _ch('الأذكار بعد الأذان').items;
    // the book's order: answer the caller, the shahada, salawat, the dua,
    // then supplicate until the iqama
    expect(adhan.first.text, startsWith('لاَ حَوْلَ'));
    expect(adhan.first.virtue, contains('حيّ على الفلاح'));
    expect(adhan[2].text, contains('كَمَا صَلَّيْتَ عَلَى إِبْرَاهِيمَ'));
    expect(adhan[2].source, 'رواه مسلم');
    expect(adhan[3].text, contains('الدَّعْوَةِ التَّامَّةِ'));
    expect(adhan.last.text, contains('بَيْنَ الْأَذَانِ وَالْإِقَامَةِ'));
    expect(adhan.last.virtue, contains('لا يُرَدّ'));
    final sleep = _ch('أذكار النوم').items.last;
    expect(sleep.text, contains('السَّجْدَةِ'));
    expect(sleep.text, contains('الْمُلْكِ'));
    expect(sleep.source, contains('الترمذي'));
    // the book's own translation of each instruction is its meaning line
    final en = jsonDecode(File('assets/adhkar/en.json').readAsStringSync())
        as Map<String, dynamic>;
    expect(en[dhikrKey(adhan.last.text)]['id'], 26);
    expect(en[dhikrKey(sleep.text)]['id'], 110);
  });
}
