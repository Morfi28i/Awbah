import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sakina/data/settings.dart';
import 'package:sakina/screens/showcase.dart';
import 'package:sakina/services/release_notes.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await Settings.I.load();
  });

  test(
    '1.2.3.0 shows the full tour once to new and updating users alike',
    () async {
      final s = Settings.I
        ..onboarded = true
        ..lastSeenVersion = '1.2.2.0';
      expect(showcaseFor(s, version: '1.2.3.0'), same(fullTour));
      await markShowcaseSeen(s, version: '1.2.3.0');
      expect(showcaseFor(s, version: '1.2.3.0'), isNull);

      final fresh = Settings.I
        ..onboarded = false
        ..showcaseSeen = ''
        ..lastSeenVersion = '';
      expect(showcaseFor(fresh, version: '1.2.3.0'), same(fullTour));
    },
  );

  test('later updates show only what is new, once', () async {
    final s = Settings.I
      ..onboarded = true
      ..showcaseSeen = '1.2.3.0'
      ..lastSeenVersion = '1.2.2.0';
    expect(showcaseFor(s, version: '1.2.3.0'), equals(whatsNew['1.2.3.0']));
    // skipped versions: everything between, newest first
    final jump = whatsNewSince('1.2.3.0', '1.2.6.0')!;
    expect(jump.first, whatsNew['1.2.6.0']!.first);
    expect(
      jump,
      containsAll([...whatsNew['1.2.5.1']!, ...whatsNew['1.2.4.0']!]),
    );
    expect(jump, isNot(contains(whatsNew['1.2.3.0']!.first)));
    expect(whatsNewSince('1.2.6.0', '1.2.6.0'), isNull);
    await markShowcaseSeen(s, version: '1.2.3.0');
    expect(showcaseFor(s, version: '1.2.3.0'), isNull);
    // a version without its own cards still shows the ones skipped on the way
    expect(showcaseFor(s, version: '9.9.9.9'), isNotEmpty);
    // …and with nothing skipped, nothing shows
    s.lastSeenVersion = '1.2.6.1';
    expect(showcaseFor(s, version: '1.2.6.2'), isNull);
  });

  test('cards of a version not released yet stay hidden', () {
    expect(whatsNewSince('1.2.6.5', '1.2.6.6'), whatsNew['1.2.6.6']);
    // the «Ask Qaf» card stays out while Qaf work is on hold
    expect(
      whatsNewSince('1.2.6.6', '1.2.7.0'),
      whatsNew['1.2.7.0']!.where((s) => !s.$3.contains('Qaf')).toList(),
    );
    expect(
      whatsNewSince('1.2.6.6', '1.2.7.0')!.any((s) => s.$3.contains('Qaf')),
      isFalse,
    );
  });

  test('the tour and the coming cards are translated in every language', () {
    final files = Directory('assets/l10n').listSync().whereType<File>();
    expect(files.length, greaterThanOrEqualTo(11));
    for (final f in files) {
      final table = jsonDecode(f.readAsStringSync()) as Map<String, dynamic>;
      for (final (_, _, en, _, why) in [
        ...fullTour,
        ...whatsNew['1.2.7.1']!,
        ...whatsNew['1.2.7.0']!,
      ]) {
        expect(table, contains(en), reason: f.path);
        expect(table, contains(why), reason: f.path);
      }
    }
  });

  test('older builds keep their flow', () {
    final s = Settings.I
      ..onboarded = true
      ..lastSeenVersion = '1.2.1.1';
    expect(showcaseFor(s, version: '1.2.2.0'), isNull);
  });

  test('release notes: language section, no engineering detail', () {
    const body = '''## v1.2.3.0
<!-- LANG:AR -->
### الجديد
- **أسرع** بكتير
- القمر بطوره الحقيقي
```
sha256: abc
```
| file | sha |
<!-- LANG:EN -->
### What's new
- Much **faster**
- See [the moon](https://x.y) in its true phase
- Built by CI commit 1a2b
''';
    final ar = userNotes(body, ar: true);
    expect(ar, contains('• أسرع بكتير'));
    expect(ar, isNot(contains('sha256')));
    expect(ar, isNot(contains('faster')));
    final en = userNotes(body, ar: false);
    expect(en, contains('• See the moon in its true phase'));
    expect(en, isNot(contains('commit')));
    expect(en, isNot(contains('أسرع')));
    // old releases without language tags still get cleaned text
    expect(userNotes('# Title\n- one\n- two', ar: true), 'Title\n• one\n• two');
  });
}
