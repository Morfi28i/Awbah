// T-54 guards: drift the one-time tech audit found and fixed.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sakina/screens/about.dart' show appVersion;

List<int> _parts(String v) => v.split('.').map(int.parse).toList();

int _cmp(List<int> a, List<int> b) {
  for (var i = 0; i < a.length && i < b.length; i++) {
    if (a[i] != b[i]) return a[i].compareTo(b[i]);
  }
  return a.length.compareTo(b.length);
}

void main() {
  test('local builds report the newest released version (no About drift)', () {
    final tags =
        Directory('docs/releases')
            .listSync()
            .map((f) => f.uri.pathSegments.last)
            .where((n) => RegExp(r'^v\d+(\.\d+)+\.md$').hasMatch(n))
            .map((n) => n.substring(1, n.length - 3))
            .toList()
          ..sort((a, b) => _cmp(_parts(a), _parts(b)));
    // CI passes the tag; without it the default must not lag behind the last release.
    if (!const bool.hasEnvironment('AWBAH_APP_VERSION')) {
      expect(appVersion, tags.last);
    }
  });

  test('web build ships Wasm with the JS fallback and keeps CSP for wasm', () {
    final ci = File('.github/workflows/build.yml').readAsStringSync();
    // T-107: one script builds the web, here and on CI
    expect(ci, contains('bash tool/build_web.sh'));
    expect(
      File('tool/build_web.sh').readAsStringSync(),
      contains('flutter build web --wasm --release'),
    );
    final headers = File('web/_headers').readAsStringSync();
    expect(headers, contains("'wasm-unsafe-eval'"));
  });

  test('web <html lang dir> follows the app language', () {
    final main = File('lib/main.dart').readAsStringSync();
    expect(main, contains('WebNotify.setDocumentLocale('));
    final web = File('lib/services/web_notify_web.dart').readAsStringSync();
    expect(web, contains("html.setAttribute('dir', rtl ? 'rtl' : 'ltr')"));
  });
}
