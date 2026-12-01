import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

/// Page-specific fonts from the Shamerly digitization project.
/// The upstream currently publishes 238 of the 604 Madinah pages.
abstract final class ShamarlyFonts {
  static const _base =
      'https://raw.githubusercontent.com/quran8vs/fonts/main/ttf/';
  static const _ranges = <(int, int)>[
    (1, 2),
    (235, 281),
    (293, 304),
    (342, 354),
    (356, 357),
    (359, 359),
    (367, 410),
    (418, 427),
    (434, 445),
    (489, 495),
    (516, 578),
    (580, 604),
  ];

  static final Set<int> _loaded = {};
  static final Map<int, Future<bool>> _pending = {};

  static bool isAvailable(int page) =>
      _ranges.any((range) => page >= range.$1 && page <= range.$2);

  static String family(int page) =>
      'ShamarlyPage${page.toString().padLeft(3, '0')}';

  static bool isLoaded(int page) => _loaded.contains(page);

  /// Loads a page's original TTF once and caches it locally for offline use.
  static Future<bool> loadPage(int page) {
    if (!isAvailable(page)) return Future.value(false);
    if (_loaded.contains(page)) return Future.value(true);
    return _pending.putIfAbsent(page, () async {
      try {
        final name = page.toString().padLeft(3, '0');
        final dir = Directory(
          '${(await getApplicationSupportDirectory()).path}/shamarly_fonts',
        );
        await dir.create(recursive: true);
        final file = File('${dir.path}/$name.ttf');
        Uint8List bytes;
        if (await file.exists() && await file.length() > 1024) {
          bytes = await file.readAsBytes();
        } else {
          final response = await http
              .get(Uri.parse('$_base$name.ttf'))
              .timeout(const Duration(seconds: 15));
          if (response.statusCode != 200 || response.bodyBytes.length < 1024) {
            return false;
          }
          bytes = response.bodyBytes;
          await file.writeAsBytes(bytes, flush: true);
        }
        final loader = FontLoader(family(page))
          ..addFont(Future.value(ByteData.sublistView(bytes)));
        await loader.load();
        _loaded.add(page);
        return true;
      } catch (_) {
        return false;
      } finally {
        _pending.remove(page);
      }
    });
  }
}
