import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../data/settings.dart';
import '../theme.dart';

/// T-107: Flutter's web engine downloads every font of `pubspec.yaml` before
/// it draws the first frame (14 files, 4 MB). `tool/build_web.sh` moves the
/// Mushaf and reading fonts from the engine's list to `LazyFonts.json`; they
/// load here, once a page that writes with them is about to open.
///
/// Off the web, and in a plain `flutter run`, every font is already there and
/// these calls do nothing.
abstract final class WebFonts {
  static const _split =
      kIsWeb && bool.fromEnvironment('AWBAH_LAZY_FONTS', defaultValue: false);

  static Future<Map<String, List<String>>>? _list;
  static final _families = <String, Future<bool>>{};

  /// The interface font has no Persian or Urdu letters and misses a few
  /// European signs; Plex does. Without it here the engine would ask Google's
  /// font server for a stand-in. Arabic and English never need it this early.
  static Future<void> interface(String lang) async {
    if (lang != 'ar' && lang != 'en') await _load({SK.plex});
  }

  /// The fonts Home and the Qur'an open with: awaited before leaving the
  /// welcome, so an ayah is never drawn in a stand-in font.
  static Future<void> reader() => _load({
    SK.quran,
    SK.amiri,
    SK.plex,
    Settings.I.quranFont,
    Settings.I.dhikrFont,
    Settings.I.sideFont,
  });

  /// Everything else (the other Mushaf editions and the font pickers).
  static Future<void> rest() async {
    if (!_split) return;
    await reader();
    await _load((await _manifest()).keys.toSet());
  }

  static Future<void> _load(Set<String> wanted) async {
    if (!_split) return;
    final list = await _manifest();
    await Future.wait([
      for (final f in wanted)
        if (list[f] case final files?)
          _families.putIfAbsent(f, () => _family(f, files)),
    ]);
  }

  static Future<bool> _family(String name, List<String> files) async {
    try {
      final loader = FontLoader(name);
      for (final f in files) {
        loader.addFont(rootBundle.load(f));
      }
      await loader.load();
      return true;
    } catch (_) {
      _families.remove(name); // no connection: the next page asks again
      return false;
    }
  }

  static Future<Map<String, List<String>>> _manifest() => _list ??= rootBundle
      .loadString('LazyFonts.json')
      .then(parse)
      .catchError((_) {
        _list = null;
        return <String, List<String>>{};
      });

  @visibleForTesting
  static Map<String, List<String>> parse(String json) => {
    for (final f in jsonDecode(json) as List)
      (f as Map)['family'] as String: [
        for (final a in f['fonts'] as List) (a as Map)['asset'] as String,
      ],
  };
}
