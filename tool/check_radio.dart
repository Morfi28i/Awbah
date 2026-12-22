// Opens every radio stream in `lib/data/quran_radio.dart` and reads a few
// seconds of it. Run by hand (it needs the network):
//   flutter test tool/check_radio.dart
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sakina/data/quran_radio.dart';

void main() {
  test('every station is on air', () async {
    HttpOverrides.global = null;
    final dead = <String>[];
    for (final s in radioStations) {
      for (final url in s.urls) {
        final c = HttpClient()..connectionTimeout = const Duration(seconds: 15);
        try {
          var at = Uri.parse(url);
          late HttpClientResponse r;
          for (var hop = 0; hop < 5; hop++) {
            final q = await c.getUrl(at)
              ..followRedirects = false;
            r = await q.close().timeout(const Duration(seconds: 15));
            final to = r.headers.value('location');
            if (r.statusCode < 300 || r.statusCode > 399 || to == null) break;
            at = at.resolve(to).replace(scheme: 'https');
          }
          var bytes = 0;
          await for (final b in r.timeout(const Duration(seconds: 15))) {
            bytes += b.length;
            if (bytes > 24000) break;
          }
          // a playlist (HLS) is a small text file; a stream never ends
          final ok =
              r.statusCode == 200 &&
              (bytes > 24000 || url.contains('.m3u8') && bytes > 40);
          // ignore: avoid_print
          print(
            '${ok ? 'OK  ' : 'DEAD'} ${s.id}  ${r.statusCode}  ${r.headers.contentType}  $url',
          );
          if (!ok) dead.add(url);
        } catch (e) {
          // ignore: avoid_print
          print('DEAD ${s.id}  $e  $url');
          dead.add(url);
        } finally {
          c.close(force: true);
        }
      }
    }
    expect(dead, isEmpty);
  }, timeout: const Timeout(Duration(minutes: 6)));
}
