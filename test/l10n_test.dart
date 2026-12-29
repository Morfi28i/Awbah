// T-50: every language, the runtime lookup, and the Qur'an text invariant.
import 'dart:convert';
import 'dart:io';
import 'dart:ui';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sakina/data/l10n.dart';
import 'package:sakina/data/quran.dart';
import 'package:sakina/data/settings.dart' show cities;
import 'package:sakina/services/tafsir.dart';

final _ph = RegExp(r'(?<!\{)\{(\d+)\}(?!\})');

void main() {
  test('every built-in city has a name outside Arabic', () {
    L10n.sync(const Locale('en'));
    for (final c in cities) {
      expect(L10n.city(c.name), isNot(matches(RegExp('[\u0600-\u06FF]'))));
    }
  });

  TestWidgetsFlutterBinding.ensureInitialized();
  tearDown(() => L10n.sync(const Locale('ar')));

  final keys =
      jsonDecode(File('tool/l10n/keys.json').readAsStringSync()) as Map;
  final want = <String>{
    ...(keys['keys'] as List).cast<String>(),
    ...(keys['templates'] as List).cast<String>(),
  };
  final others = [for (final l in L10n.languages) l.$1]
    ..removeWhere((c) => c == 'ar' || c == 'en');

  test('the key list matches every L10n.tr / L10n.t in the code', () async {
    final r = await Process.run('python3', [
      '-I',
      'tool/l10n/extract.py',
      '--check',
    ]);
    expect(r.exitCode, 0, reason: '${r.stdout}${r.stderr}');
  });

  for (final code in others) {
    test('$code: every string translated, placeholders intact', () {
      final f = File('assets/l10n/$code.json');
      expect(f.existsSync(), isTrue, reason: 'missing assets/l10n/$code.json');
      final tab = (jsonDecode(f.readAsStringSync()) as Map)
          .cast<String, String>();
      final missing = want.difference(tab.keys.toSet());
      expect(missing, isEmpty, reason: missing.take(5).join(' | '));
      for (final k in want) {
        final v = tab[k]!;
        expect(v.trim(), isNotEmpty, reason: '$code empty: $k');
        List<String> ph(String s) =>
            _ph.allMatches(s).map((m) => m[1]!).toList()..sort();
        expect(ph(v), ph(k), reason: '$code placeholders: $k');
      }
    });
  }

  test(
    'runtime: Arabic inline, English base, others from the table + templates',
    () {
      L10n.sync(const Locale('ar'));
      expect(L10n.tr('الفجر', 'Fajr'), 'الفجر');
      expect(L10n.direction, TextDirection.rtl);
      L10n.sync(const Locale('en'));
      expect(L10n.tr('الفجر', 'Fajr'), 'Fajr');
      L10n.sync(const Locale('fr'));
      expect(L10n.isEn, isTrue); // non-Arabic branches keep working
      expect(L10n.direction, TextDirection.ltr);
      expect(
        L10n.tr('الفجر', 'Fajr'),
        'Fajr',
      ); // table not loaded yet → English
      L10n.useTable('fr', {
        'Fajr': 'Fajr (aube)',
        'Adhan in {0} min': 'Adhan dans {0} min',
      });
      expect(L10n.tr('الفجر', 'Fajr'), 'Fajr (aube)');
      expect(L10n.t('Adhan in 12 min'), 'Adhan dans 12 min');
      expect(L10n.t('Something new'), 'Something new');
      // the most specific template wins, and {n} follows its number
      L10n.useTable('fr', {
        '{0} of {1}': 'GENERIC {1}/{0}',
        '{0} of {1} words': '{1} mots, dont {0}',
      });
      expect(L10n.t('3 of 29 words'), '29 mots, dont 3');
      expect(L10n.t('3 of 29'), 'GENERIC 29/3');
      L10n.sync(const Locale('ur'));
      expect(L10n.direction, TextDirection.rtl);
      L10n.sync(const Locale('fa'));
      expect(L10n.isRtl, isTrue);
    },
  );

  test(
    'device languages: supported ones follow the phone, unknown get English',
    () {
      expect(L10n.resolve('system', const Locale('tr')).languageCode, 'tr');
      expect(L10n.resolve('system', const Locale('en')).languageCode, 'en');
      expect(L10n.resolve('system', const Locale('ja')).languageCode, 'en');
      expect(L10n.resolve('de', const Locale('ar')).languageCode, 'de');
    },
  );

  test('Qur\'an text is byte-identical in every language', () async {
    // the whole text (every surah name and ayah), compared as one string
    String digest(List<Surah> q) =>
        q.map((s) => '${s.n}|${s.name}|${s.ayat.join('\u0001')}').join('\n');
    final base = digest(await Quran.load());
    for (final code in [for (final l in L10n.languages) l.$1]) {
      L10n.sync(Locale(code));
      expect(digest(await Quran.load()), base, reason: code);
      final q = await Quran.load();
      expect(q.first.ayat.first, startsWith('بِسۡمِ'), reason: code);
    }
  });

  test(
    'every language has a meaning-of-the-Quran source; RTL scripts flagged',
    () {
      for (final code in others) {
        final s = Tafsir.translationFor(code);
        expect(s, isNot(same(Tafsir.english)), reason: code);
        expect(s.rtl, code == 'ur' || code == 'fa', reason: code);
      }
      expect(Tafsir.translationFor('ar'), same(Tafsir.english));
      // two sources where QuranEnc has the language
      for (final code in others.where((c) => c != 'ru' && c != 'ms')) {
        expect(Tafsir.translationFor(code).fallback, isNotNull, reason: code);
      }
    },
  );

  test('Android «App language» lists exactly AWBAH\'s languages', () {
    final xml = File('android/app/src/main/res/xml/locales_config.xml')
        .readAsStringSync();
    final listed = RegExp(r'<locale android:name="([a-z]+)"')
        .allMatches(xml)
        .map((m) => m[1])
        .toList();
    expect(listed, L10n.languages.map((l) => l.$1).toList());
    final manifest = File('android/app/src/main/AndroidManifest.xml')
        .readAsStringSync();
    expect(manifest, contains('android:localeConfig="@xml/locales_config"'));
  });

  test('a sentence that only holds «in» is never half translated', () {
    const dhikr =
        'Allah is sufficient for me. There is no god but Him. '
        'I put my trust in Him, Lord of the Mighty Throne.';
    for (final code in others) {
      L10n.sync(Locale(code));
      L10n.useTable(
        code,
        (jsonDecode(File('assets/l10n/$code.json').readAsStringSync()) as Map)
            .cast<String, String>(),
      );
      expect(L10n.t(dhikr), dhikr, reason: code);
      if (code == 'de') continue; // «in» is the German word too
      expect(
        L10n.t('Fajr in 25 min'),
        isNot(contains(' in 25 ')),
        reason: code,
      );
    }
  });
}
