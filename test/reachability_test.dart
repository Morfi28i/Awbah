import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sakina/screens/record.dart';
import 'package:sakina/screens/sunnah_hub.dart';
import 'package:sakina/services/web_routes.dart';

// T-72 (5): after the reorganisation every screen still has a way in, and
// every web address the app writes opens the same screen again.
void main() {
  final files = Directory('lib')
      .listSync(recursive: true)
      .whereType<File>()
      .where((f) => f.path.endsWith('.dart'))
      .toList();
  final src = {for (final f in files) f.path: f.readAsStringSync()};

  test('every screen is opened from somewhere', () {
    final decl = RegExp(
      r'^class (_?[A-Z]\w*(?:Screen|Settings|Reader|Hub|Flow))\b extends State(?:ful|less)Widget',
      multiLine: true,
    );
    final screens = <String>{};
    for (final s in src.values) {
      for (final m in decl.allMatches(s)) {
        screens.add(m.group(1)!);
      }
    }
    expect(screens.length, greaterThanOrEqualTo(45));
    final orphans = <String>[];
    for (final name in screens) {
      // a construction that is not the class's own constructor declaration
      final use = RegExp(r'(?<![\w.])' + RegExp.escape(name) + r'\s*\((?!\{)');
      final opened = src.values.any(
        (s) => use.allMatches(s).any((m) {
          final line = s.substring(m.start, s.indexOf('\n', m.start));
          return !line.contains("=> '/");
        }),
      );
      if (!opened) orphans.add(name);
    }
    expect(orphans, isEmpty, reason: 'screens nothing opens');
  });

  test('every address the app writes opens the same screen again', () {
    final paths = [
      '/mushaf/25', '/quran/2', '/adhkar/1', '/tasbih', '/dua', '/khatma', //
      '/saved',
      '/hifz',
      '/hifz/quiz',
      '/hifz/words',
      '/surah-virtues',
      '/radio',
      '/ruqyah',
      '/calm',
      '/asma',
      '/occasion-duas', '/deeds', '/record/achievements', '/record/reflection',
      '/qada', '/sunnah', '/monthly', '/traveler', '/zakat', '/sadaqa',
      '/inheritance', '/umrah', '/guides', '/widgets', '/watch-faces',
      '/customize', '/settings', '/settings/alerts', '/settings/calculation',
      '/settings/location', '/qibla', '/about', '/profile', '/adhan-voices',
    ];
    for (final p in paths) {
      final page = WebRoutes.pageFor(p);
      expect(page, isNotNull, reason: p);
      expect(WebRoutes.pathFor(page!), p, reason: p);
    }
    // every address pathFor knows is in that list (a new one must open too)
    final written = RegExp(r"=> '(/[a-z\-/]+)'")
        .allMatches(src['lib/services/web_routes.dart']!)
        .map((m) => m.group(1)!);
    for (final w in written) {
      if (WebRoutes.tabPaths.contains(w)) continue;
      expect(WebRoutes.pageFor(w), isNotNull, reason: w);
    }
  });

  test('old addresses keep working, unknown ones open nothing', () {
    expect(WebRoutes.pageFor('/deeds'), isA<RecordScreen>());
    expect(
      (WebRoutes.pageFor('/record/reflection') as RecordScreen).initial,
      2,
    );
    expect(
      (WebRoutes.pageFor('/calm') as RuqyahAndCalmScreen).calmMode,
      isTrue,
    );
    for (final bad in [
      '/',
      '/quran',
      '/quran/999',
      '/adhkar/0',
      '/xyz',
      '/settings/nope',
      '/mushaf/abc',
    ]) {
      final p = WebRoutes.pageFor(bad);
      if (bad == '/mushaf/abc') {
        expect(p, isNotNull); // falls back to page 1
      } else {
        expect(p, isNull, reason: bad);
      }
    }
  });
}
