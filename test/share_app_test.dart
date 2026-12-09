import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sakina/screens/features.dart';

void main() {
  test('Share AWBAH carries an intro and always-latest download links', () {
    final t = shareAppText();
    expect(t, contains('releases/latest/download/AWBAH-Android.apk'));
    expect(t, contains('releases/latest/download/AWBAH-iPhone.ipa'));
    expect(t, contains('https://awbah.pages.dev'));
    expect(t, isNot(contains(RegExp(r'v\d+\.\d+\.\d+')))); // never a pinned version
  });

  test('the share card ships in both languages', () {
    for (final l in ['ar', 'en']) {
      final f = File('assets/share/awbah_share_$l.jpg');
      expect(f.existsSync(), isTrue, reason: l);
      expect(f.lengthSync(), lessThan(300 * 1024)); // keeps the APK light
    }
  });
}
