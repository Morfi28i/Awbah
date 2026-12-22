// T-63 / T-66: the isnad line (narrator · grading · موقوف) only ever states
// what a source writes, in the source's own words.
import 'dart:convert';
import 'dart:io';
import 'dart:ui' show Locale;

import 'package:flutter_test/flutter_test.dart';
import 'package:sakina/data/adhkar.dart';
import 'package:sakina/data/adhkar_meanings.dart' show dhikrKey;
import 'package:sakina/data/dhikr_kind.dart';
import 'package:sakina/data/hisn_takhrij.dart';
import 'package:sakina/data/isnad.dart';
import 'package:sakina/data/l10n.dart';
import 'package:sakina/services/qaf.dart';
import 'package:sakina/data/short_adhkar.dart';

void main() {
  final table = (jsonDecode(
    File('assets/adhkar/takhrij.json').readAsStringSync(),
  ) as Map).cast<String, dynamic>();
  final gradings = (jsonDecode(
    File('assets/adhkar/gradings.json').readAsStringSync(),
  ) as Map).cast<String, dynamic>();
  setUp(() {
    HisnTakhrij.useTable(table);
    HisnTakhrij.useGradings(gradings);
  });
  tearDown(() => L10n.sync(const Locale('ar')));

  test('al-Bukhari / Muslim alone: no «صحيح», no «مرفوع» worked out', () {
    for (final src in [
      'متفق عليه',
      'رواه البخاري ومسلم',
      'صحيح مسلم (٨٠٤)',
      'أبو داود (١٠٤٧)، الأعظمي: صحيح',
      'رواه أبو داود',
    ]) {
      expect(isnadBrief(src), '', reason: src);
      expect(withIsnad(src, src), src);
      expect(
        isnadOf('اللَّهُمَّ', src, kind: DhikrKind.dua).isEmpty,
        isTrue,
        reason: src,
      );
    }
  });

  test('the brief quotes the footnote, unless the source line grades', () {
    const t = Takhrij(
      'أبو داود',
      null,
      verdict: 'حسنه الألباني في …',
      grade: 'حسنه الألباني',
    );
    expect(
      withIsnad('رواه أبو داود', 'رواه أبو داود', takhrij: t),
      'رواه أبو داود، حسنه الألباني',
    );
    for (final stated in [
      'رواه أبو داود وحسّنه الألباني',
      'رواه أحمد وصححه الألباني',
      'أبو داود (٢٣٥٧، حسن)',
      'أبو داود (١٥٢١) والترمذي (صحيح)',
      'سنن النسائي (٢٣٥٧، حسّن إسناده الألباني)',
    ]) {
      expect(sourceStatesGrade(stated), isTrue, reason: stated);
      expect(isnadBrief(stated, takhrij: t), '', reason: stated);
    }
    expect(sourceStatesGrade('صحيح مسلم (٨٠٤)'), isFalse);
    expect(sourceStatesGrade('رواه ابن السني'), isFalse);
    // the Arabic quote stays out of the one-line places of other languages
    L10n.sync(const Locale('en'));
    expect(isnadBrief('رواه أبو داود', takhrij: t), '');
  });

  test('narrator and موقوف are kept only where they are written', () {
    expect(
      isnadOf(
        'اللَّهُ لَا إِلَهَ',
        'البقرة: ٢٥٥',
        kind: DhikrKind.quran,
      ).isEmpty,
      isTrue,
    );
    expect(chainOf('رواه البيهقي (موقوف على عمر رضي الله عنه)'), 'موقوف');
    expect(chainOf('متفق عليه'), isNull);
    // «من قول الحسن»: already in the source line; «مقطوع» is not written
    final hasan = isnadOf(
      'اللَّهُمَّ اجْعَلْهُ لَنَا فَرَطاً',
      'من قول الحسن البصري، رواه عبد الرزاق والبغوي، وعلّقه البخاري',
      kind: DhikrKind.dua,
    );
    expect(hasan.isEmpty, isTrue);
    final h = isnadOf(
      'عَنْ أَبِي هُرَيْرَةَ رَضِيَ اللَّهُ عَنْهُ قَالَ: قَالَ رَسُولُ اللَّهِ ﷺ',
      'متفق عليه',
      kind: DhikrKind.hadith,
    );
    expect(h.narrator, 'أبي هريرة رضي الله عنه');
    expect(h.verdict, isNull);
    expect(h.chain, isNull);
  });

  test('T-69: every added grading is named, placed, and used by a dhikr', () {
    const graders = {'الألباني', 'الأعظمي', 'ابن حجر', 'الترمذي', 'الحاكم'};
    for (final e in gradings.values.cast<Map>()) {
      expect(e['v'], matches(RegExp('^(إسناده |إسناد |حديث )?(صحيح|حسن)')));
      expect(graders, contains(e['by']));
      expect(e['b'], isNotEmpty);
      expect(e['p'], matches(RegExp(r'^\d+/\d+$')));
      expect(e['u'], startsWith('https://qaf.ai/'));
    }
    // found through Qaf: hidden while the owner keeps Qaf work on hold
    expect(Qaf.onHold, isTrue);
    expect(HisnTakhrij.gradingOf(chapters.first.items.first.text), isNull);
    final anyGraded = gradings.keys.first;
    Qaf.onHold = false;
    addTearDown(() => Qaf.onHold = true);
    expect(anyGraded, isNotEmpty);
    final used = <String>{
      for (final c in chapters)
        for (final d in c.items)
          if (HisnTakhrij.gradingOf(d.text) != null) dhikrKey(d.text),
      for (final d in shortAdhkar)
        if (HisnTakhrij.gradingOf(d.ar) != null) dhikrKey(d.ar),
    };
    expect(used, gradings.keys.toSet());
    Qaf.onHold = true;
    for (final c in chapters) {
      for (final d in c.items) {
        expect(HisnTakhrij.gradingOf(d.text), isNull);
      }
    }
    // one that the footnote already grades keeps the footnote's short words
    const g = Grading('حسن', 'الألباني', 'إرواء الغليل', '7/47');
    expect(isnadBrief('رواه أبو داود', grading: g), 'حسن (الألباني)');
    expect(isnadBrief('أبو داود (٢٣٥٧)، الأعظمي: حسن', grading: g), '');
    L10n.sync(const Locale('en'));
    expect(isnadBrief('رواه أبو داود', grading: g), '');
  });

  test('no source line states a grading without its grader', () {
    for (final f in [
      'lib/data/sunnah_data.dart',
      'lib/data/hijri_virtues.dart',
      'lib/data/short_adhkar.dart',
      'lib/services/planner.dart',
    ]) {
      final m = RegExp(r"\([^)'\n]*(صحيح|حسن)\)")
          .allMatches(File(f).readAsStringSync());
      expect(m.map((x) => x[0]), isEmpty, reason: f);
    }
  });

  test('every grading in the data names its grader or its book', () {
    final grader = RegExp(
      'صحح|حسن(ه)? |إسناده حسن|بسند صحيح|بإسناد صحيح|صحيح الإسناد|حديث صحيح|انظر:? صحيح',
    );
    final sahihayn = RegExp(r'(^|[^ا-ي])(البخاري(?! في الأدب)|مسلم)');
    var graded = 0;
    for (final e in table.values.cast<Map>()) {
      expect(e.containsKey('gb'), isFalse); // the old, worked-out fields
      final j = e['j'] as String?, g = e['g'] as String?;
      if (j == null) {
        expect(g, isNull);
        continue;
      }
      graded++;
      expect(j, matches(grader));
      expect(j, isNot(contains('ثابت')));
      expect(j, isNot(contains('مرفوع')));
      expect(sahihayn.hasMatch(e['r'] as String), isFalse, reason: j);
      if (g != null) expect(j, contains(g));
    }
    expect(graded, greaterThan(95));
  });

  test('every dhikr of the app: the verdict shown is the footnote text', () {
    var shown = 0;
    for (final c in chapters) {
      for (final d in c.items) {
        final t = HisnTakhrij.of(d.text);
        final i = isnadOf(
          d.text,
          d.source,
          kind: kindOf(
            d.text,
            chapter: c.title,
            source: d.source,
            quranChapter: c.quran,
          ),
          takhrij: t,
        );
        if (i.verdict != null) {
          shown++;
          expect(i.verdict, t!.verdict);
        }
        expect(i.chain, anyOf(isNull, 'موقوف'));
        if (i.chain == 'موقوف') {
          expect(t?.chain == 'موقوف' || d.source.contains('موقوف'), isTrue);
        }
      }
    }
    expect(shown, greaterThan(95));
  });
}
