import 'package:flutter_test/flutter_test.dart';
import 'package:sakina/services/release_notes.dart';
import 'package:sakina/services/updates.dart';

Map<String, dynamic> rel(String tag, String ar, String en, {bool pre = false}) =>
    {
      'tag_name': tag,
      'prerelease': pre,
      'draft': false,
      'body': '# AWBAH $tag\n\n<!-- LANG:AR -->\n### الجديد\n- $ar\n\n'
          '<!-- LANG:EN -->\n### What\'s new\n- $en\n\n<!-- DEV -->\n<!-- sha256 x -->',
    };

void main() {
  final releases = [
    rel('v1.2.6.0', 'المصحف أولاً', 'Mushaf first'),
    rel('v1.2.5.99-beta.11', 'عقد الاختصارات', 'String of pearls', pre: true),
    rel('v1.2.5.1', 'إصلاح الويدجتس', 'Widget fix'),
    rel('v1.2.5.0', 'قديم', 'Old'),
  ];

  test('a stable user sees every release between, betas before the new Stable included',
      () {
    final body = UpdateChecker.cumulativeNotes(releases,
        localVersion: '1.2.5.0', remote: '1.2.6.0', channel: 'stable');
    final ar = userNotes(body, ar: true);
    expect(ar, contains('v1.2.6.0'));
    expect(ar, contains('المصحف أولاً'));
    expect(ar, contains('v1.2.5.1'));
    expect(ar, contains('إصلاح الويدجتس'));
    expect(ar, contains('عقد الاختصارات')); // the betas that led up to this Stable
    expect(ar, isNot(contains('قديم'))); // the version they already have
    expect(ar, isNot(contains('Mushaf first'))); // one language only
    expect(ar.indexOf('v1.2.6.0'), lessThan(ar.indexOf('v1.2.5.1'))); // newest first
    final en = userNotes(body, ar: false);
    expect(en, contains('Mushaf first'));
    expect(en, contains('Widget fix'));
    expect(en, isNot(contains('sha256')));
  });

  test('a stable user is never offered notes of a beta newer than the Stable', () {
    final withNewerBeta = [
      rel('v1.2.6.1-beta.1', 'تجربة جديدة', 'Fresh beta', pre: true),
      ...releases,
    ];
    final body = UpdateChecker.cumulativeNotes(withNewerBeta,
        localVersion: '1.2.5.1', remote: '1.2.6.0', channel: 'stable');
    final ar = userNotes(body, ar: true);
    expect(ar, contains('عقد الاختصارات'));
    expect(ar, isNot(contains('تجربة جديدة')));
  });

  test('a beta user sees betas too', () {
    final body = UpdateChecker.cumulativeNotes(releases,
        localVersion: '1.2.5.1', remote: '1.2.6.0', channel: 'beta');
    final ar = userNotes(body, ar: true);
    expect(ar, contains('المصحف أولاً'));
    expect(ar, contains('عقد الاختصارات'));
    expect(ar, isNot(contains('إصلاح الويدجتس')));
  });

  test('one version behind keeps the original notes untouched', () {
    final body = UpdateChecker.cumulativeNotes(releases,
        localVersion: '1.2.5.99-beta.11', remote: '1.2.6.0', channel: 'beta');
    expect(body, releases.first['body']);
  });

  test('a build without AWBAH_LEGACY_TRACK stays on the AWBAH update track', () {
    // Local and iOS builds once defaulted to the frozen legacy track and never saw an update.
    expect(UpdateChecker.isLegacyTrack, isFalse);
  });
}
