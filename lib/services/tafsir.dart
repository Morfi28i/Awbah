import 'dart:convert';

import 'package:http/http.dart' as http;

/// T-16: short tafsir / translation under a shared ayah, from QuranEnc.com
/// (King Fahd Complex & partners). Their terms allow re-publishing when the
/// text is unchanged, the publisher + source (QuranEnc.com) and the version
/// are named, and no inappropriate ads are shown — so the text is fetched
/// live (always the latest version), shown verbatim, and credited on the card.
class TafsirSource {
  const TafsirSource(this.key, this.nameAr, this.nameEn, {this.rtl = true});
  final String key; // QuranEnc translation key
  final String nameAr;
  final String nameEn;
  final bool rtl;
}

class Tafsir {
  static const muyassar = TafsirSource(
    'arabic_moyassar',
    'التفسير الميسر',
    'At-Tafsir Al-Muyassar',
  );
  static const english = TafsirSource(
    'english_saheeh',
    'ترجمة صحيح إنترناشونال',
    'Saheeh International',
    rtl: false,
  );

  static final _cache = <String, TafsirText>{};
  static final _versions = <String, String>{};

  /// Null when offline / unavailable (the card then simply hides it).
  static Future<TafsirText?> ayah(TafsirSource s, int sura, int aya) async {
    if (sura < 1 || sura > 114 || aya < 1 || aya > 286) return null;
    final id = '${s.key}/$sura/$aya';
    final hit = _cache[id];
    if (hit != null) return hit;
    try {
      final r = await http
          .get(
            Uri.https('quranenc.com', '/api/v1/translation/aya/$id', {
              'without_footnotes_symbols': '1',
            }),
          )
          .timeout(const Duration(seconds: 8));
      if (r.statusCode != 200 || r.bodyBytes.length > 64 * 1024) return null;
      final m = jsonDecode(utf8.decode(r.bodyBytes));
      final text = (m is Map && m['result'] is Map)
          ? m['result']['translation']
          : null;
      if (text is! String || text.trim().isEmpty) return null;
      final out = TafsirText(text.trim(), await _version(s.key));
      _cache[id] = out;
      return out;
    } catch (_) {
      return null;
    }
  }

  static Future<String?> _version(String key) async {
    if (_versions.containsKey(key)) return _versions[key];
    try {
      final r = await http
          .get(Uri.https('quranenc.com', '/api/v1/translations/list'))
          .timeout(const Duration(seconds: 8));
      final m = jsonDecode(utf8.decode(r.bodyBytes));
      for (final t in (m['translations'] as List? ?? const [])) {
        if (t is Map && t['key'] == key && t['version'] is String) {
          return _versions[key] = t['version'] as String;
        }
      }
    } catch (_) {}
    return null;
  }
}

class TafsirText {
  const TafsirText(this.text, this.version);
  final String text;
  final String? version;
}
