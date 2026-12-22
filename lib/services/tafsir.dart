import 'dart:convert';

import 'package:http/http.dart' as http;

/// T-16: short tafsir / translation under a shared ayah, from QuranEnc.com
/// (King Fahd Complex & partners). Their terms allow re-publishing when the
/// text is unchanged, the publisher + source (QuranEnc.com) and the version
/// are named, and no inappropriate ads are shown — so the text is fetched
/// live (always the latest version), shown verbatim, and credited on the card.
class TafsirSource {
  const TafsirSource(
    this.key,
    this.nameAr,
    this.nameEn, {
    this.rtl = true,
    this.fallback,
  });
  final String key; // QuranEnc translation key, or `fawaz:<edition>`
  final String nameAr;
  final String nameEn;
  final bool rtl;

  /// T-50 second source: tried when this one is offline / missing the ayah.
  final TafsirSource? fallback;

  bool get _fawaz => key.startsWith('fawaz:');

  /// Credit line host (licence terms of both sources ask for it).
  String get site => _fawaz ? 'fawazahmed0/quran-api' : 'QuranEnc.com';
}

const _f = 'fawaz:';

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
    fallback: TafsirSource(
      '${_f}eng-ummmuhammad',
      'ترجمة صحيح إنترناشونال',
      'Saheeh International',
      rtl: false,
    ),
  );

  /// T-50: the meaning of the Qur'an in the app language (the Arabic text itself
  /// never changes). QuranEnc first, fawazahmed0/quran-api as the second source;
  /// Russian and Malay are not on QuranEnc, so the second source leads there.
  static const _byLang = <String, TafsirSource>{
    'fr': TafsirSource(
      'french_rashid',
      'ترجمة فرنسية · رشيد معاش',
      'Rachid Maach',
      rtl: false,
      fallback: TafsirSource(
        '${_f}fra-rashidmaash',
        'ترجمة فرنسية · رشيد معاش',
        'Rachid Maach',
        rtl: false,
      ),
    ),
    'es': TafsirSource(
      'spanish_garcia',
      'ترجمة إسبانية · عيسى غارسيا',
      'Isa Garcia',
      rtl: false,
      fallback: TafsirSource(
        '${_f}spa-muhammadisagarc',
        'ترجمة إسبانية · عيسى غارسيا',
        'Isa Garcia',
        rtl: false,
      ),
    ),
    'de': TafsirSource(
      'german_bubenheim',
      'ترجمة ألمانية · بوبنهايم',
      'Frank Bubenheim',
      rtl: false,
      fallback: TafsirSource(
        '${_f}deu-frankbubenheima',
        'ترجمة ألمانية · بوبنهايم',
        'Frank Bubenheim',
        rtl: false,
      ),
    ),
    'tr': TafsirSource(
      'turkish_rwwad',
      'ترجمة تركية · رواد',
      'Rowwad',
      rtl: false,
      fallback: TafsirSource(
        '${_f}tur-diyanetisleri',
        'ترجمة تركية · الديانة',
        'Diyanet İşleri',
        rtl: false,
      ),
    ),
    'ru': TafsirSource(
      '${_f}rus-elmirkuliev',
      'ترجمة روسية · كولييف',
      'Elmir Kuliev',
      rtl: false,
    ),
    'id': TafsirSource(
      'indonesian_affairs',
      'ترجمة إندونيسية · وزارة الشؤون الدينية',
      'Kemenag RI',
      rtl: false,
      fallback: TafsirSource(
        '${_f}ind-indonesianislam',
        'ترجمة إندونيسية',
        'Indonesian Islamic Affairs',
        rtl: false,
      ),
    ),
    'ms': TafsirSource(
      '${_f}msa-abdullahmuhamma',
      'ترجمة ملايوية · بسميه',
      'Abdullah Basmeih',
      rtl: false,
    ),
    'ur': TafsirSource(
      'urdu_junagarhi',
      'ترجمة أردية · جوناكري',
      'Muhammad Junagarhi',
      fallback: TafsirSource(
        '${_f}urd-muhammadjunagar',
        'ترجمة أردية · جوناكري',
        'Muhammad Junagarhi',
      ),
    ),
    'fa': TafsirSource(
      'persian_ih',
      'ترجمة فارسية · رواد',
      'Rowwad',
      fallback: TafsirSource(
        '${_f}fas-islamhousecompe',
        'ترجمة فارسية',
        'IslamHouse',
      ),
    ),
    'bn': TafsirSource(
      'bengali_rwwad',
      'ترجمة بنغالية · رواد',
      'Rowwad',
      rtl: false,
      fallback: TafsirSource(
        '${_f}ben-abubakrzakaria',
        'ترجمة بنغالية · زكريا',
        'Abu Bakr Zakaria',
        rtl: false,
      ),
    ),
    'sw': TafsirSource(
      'swahili_barawani',
      'ترجمة سواحيلية · البرواني',
      'Ali Muhsin Al-Barwani',
      rtl: false,
      fallback: TafsirSource(
        '${_f}swa-alimuhsinalbarw',
        'ترجمة سواحيلية · البرواني',
        'Ali Muhsin Al-Barwani',
        rtl: false,
      ),
    ),
  };

  /// The translation shown next to the Arabic tafsir: the app language's own,
  /// English when the app is in Arabic or English.
  static TafsirSource translationFor(String lang) => _byLang[lang] ?? english;

  /// Every language that has its own translation (tests / audits).
  static Iterable<MapEntry<String, TafsirSource>> get sources =>
      _byLang.entries;

  static final _cache = <String, TafsirText>{};
  static final _versions = <String, String>{};

  /// Null when offline / unavailable (the card then simply hides it).
  static Future<TafsirText?> ayah(TafsirSource s, int sura, int aya) async {
    final t = await _one(s, sura, aya);
    if (t != null || s.fallback == null) return t;
    return _one(s.fallback!, sura, aya);
  }

  static Future<TafsirText?> _one(TafsirSource s, int sura, int aya) async {
    if (sura < 1 || sura > 114 || aya < 1 || aya > 286) return null;
    final id = '${s.key}/$sura/$aya';
    final hit = _cache[id];
    if (hit != null) return hit;
    try {
      final r = await http
          .get(
            s._fawaz
                ? Uri.https(
                    'cdn.jsdelivr.net',
                    '/gh/fawazahmed0/quran-api@1/editions/${s.key.substring(_f.length)}/$sura/$aya.json',
                  )
                : Uri.https('quranenc.com', '/api/v1/translation/aya/$id', {
                    'without_footnotes_symbols': '1',
                  }),
          )
          .timeout(const Duration(seconds: 8));
      if (r.statusCode != 200 || r.bodyBytes.length > 64 * 1024) return null;
      final m = jsonDecode(utf8.decode(r.bodyBytes));
      final text = s._fawaz
          ? (m is Map ? m['text'] : null)
          : (m is Map && m['result'] is Map)
          ? m['result']['translation']
          : null;
      if (text is! String || text.trim().isEmpty) return null;
      final out = TafsirText(
        text.trim(),
        s._fawaz ? null : await _version(s.key),
        site: s.site,
      );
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
  const TafsirText(this.text, this.version, {this.site = 'QuranEnc.com'});
  final String text;
  final String? version;

  /// Which source actually answered (credit line).
  final String site;
}
