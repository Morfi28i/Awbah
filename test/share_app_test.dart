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
}
