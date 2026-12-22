import 'package:flutter/foundation.dart' show compute;
import 'package:flutter/services.dart' show rootBundle;

import 'l10n.dart';
import 'settings.dart';

/// T-27.1 — the world's towns for the city picker, from the open GeoNames
/// dataset (geonames.org, CC BY 4.0), built by `tool/build_places.py`:
/// every Arab country down to towns of 1,000 people, the rest of the world
/// down to 15,000. Loaded only when the picker is searched, parsed off the
/// UI thread, and kept in memory after that.
class Place {
  const Place(this.ar, this.en, this.cc, this.lat, this.lng, this.tz, this.key);
  final String ar, en, cc, tz;
  final double lat, lng;

  /// Arabic + English name folded for search ([Places.fold]).
  final String key;

  String get name => L10n.isEn || ar.isEmpty ? en : ar;

  String get country => Places.countryName(cc);

  City toCity() => City(name, lat, lng, Places.methodFor(cc), tz);
}

class Places {
  static Future<List<Place>>? _all;
  static Map<String, String> _countriesEn = const {};

  static Future<List<Place>> load() => _all ??= () async {
    final raw = await rootBundle.loadString('assets/places/places.tsv');
    final cs = await rootBundle.loadString('assets/places/countries.tsv');
    _countriesEn = {
      for (final l in cs.split('\n'))
        if (l.isNotEmpty && !l.startsWith('#'))
          l.split('\t')[0]: l.split('\t')[1],
    };
    final countriesSnapshot = Map<String, String>.from(_countriesEn);
    return compute(_parseWithCountries, (raw, countriesSnapshot));
  }();

  static List<Place> _parseWithCountries((String, Map<String, String>) arg) =>
      parse(arg.$1, countriesEn: arg.$2);

  static List<Place> parse(
    String raw, {
    Map<String, String> countriesEn = const {},
  }) {
    final out = <Place>[];
    for (final l in raw.split('\n')) {
      if (l.isEmpty || l.startsWith('#')) continue;
      final c = l.split('\t');
      if (c.length < 6) continue;
      final lat = double.tryParse(c[3]), lng = double.tryParse(c[4]);
      if (lat == null || lng == null) continue;
      final cc = c[2];
      final cAr = _countriesAr[cc] ?? '';
      final cEn = countriesEn[cc] ?? _countriesEn[cc] ?? '';
      out.add(
        Place(
          c[0],
          c[1],
          cc,
          lat,
          lng,
          c[5],
          '${fold(c[0])}|${fold(c[1])}|${fold(cAr)}|${fold(cEn)}',
        ),
      );
    }
    return out;
  }

  /// Search form: no tashkeel or tatweel, one alef, ة = ه, ى = ي, Latin
  /// letters without accents, lower case.
  static String fold(String s) {
    final b = StringBuffer();
    for (final r in s.toLowerCase().runes) {
      if ((r >= 0x064B && r <= 0x0652) || r == 0x0670 || r == 0x0640) continue;
      b.write(_fold[r] ?? String.fromCharCode(r));
    }
    return b.toString();
  }

  static final Map<int, String> _fold = {
    for (final e in const {
      'أ': 'ا',
      'إ': 'ا',
      'آ': 'ا',
      'ٱ': 'ا',
      'ة': 'ه',
      'ى': 'ي',
      'ؤ': 'و',
      'ئ': 'ي',
      'á': 'a',
      'à': 'a',
      'â': 'a',
      'ä': 'a',
      'ā': 'a',
      'ã': 'a',
      'å': 'a',
      'ç': 'c',
      'é': 'e',
      'è': 'e',
      'ê': 'e',
      'ë': 'e',
      'ē': 'e',
      'í': 'i',
      'ì': 'i',
      'î': 'i',
      'ï': 'i',
      'ī': 'i',
      'ı': 'i',
      'ñ': 'n',
      'ó': 'o',
      'ò': 'o',
      'ô': 'o',
      'ö': 'o',
      'ō': 'o',
      'õ': 'o',
      'ø': 'o',
      'ú': 'u',
      'ù': 'u',
      'û': 'u',
      'ü': 'u',
      'ū': 'u',
      'ş': 's',
      'ś': 's',
      'š': 's',
      'ţ': 't',
      'ṭ': 't',
      'ḩ': 'h',
      'ḥ': 'h',
      'ğ': 'g',
      'ž': 'z',
      'ẕ': 'z',
      'ḑ': 'd',
      'ḍ': 'd',
      'ʼ': '',
      'ʻ': '',
      '\'': '',
      '’': '',
      '-': ' ',
    }.entries)
      e.key.runes.first: e.value,
  };

  /// Up to [max] places whose name contains [q], those starting with it
  /// first; the list is already biggest-first.
  static List<Place> search(List<Place> all, String q, {int max = 60}) {
    final f = fold(q.trim());
    if (f.length < 2) return const [];
    final starts = <Place>[], inside = <Place>[];
    for (final p in all) {
      final i = p.key.indexOf(f);
      if (i < 0) continue;
      final atWord =
          i == 0 ||
          p.key[i - 1] == ' ' ||
          p.key[i - 1] == '|' ||
          (i >= 2 && p.key.startsWith('ال', i - 2));
      (atWord ? starts : inside).add(p);
      if (starts.length >= max) break;
    }
    final found = [...starts, ...inside];
    // Spelling variants (Bilbays → Bilbeis, Ismailiya → Ismailia): for Latin
    // queries, fall back to the consonant skeleton of the English name, so a
    // different transliteration still finds the town. Whole words only (so
    // «München» doesn't land on Mönchengladbach), whole names first.
    if (found.length < max && _latin.hasMatch(f)) {
      final sq = skeleton(f);
      if (sq.length >= 3) {
        final seen = found.toSet();
        final whole = <Place>[], word = <Place>[];
        for (final p in all) {
          if (seen.contains(p)) continue;
          final s = _skel[p] ??= skeleton(p.key.split('|')[1]);
          if (s == sq) {
            whole.add(p);
            continue;
          }
          final i = s.indexOf(sq);
          final end = i + sq.length;
          if (i >= 0 &&
              (i == 0 || s[i - 1] == ' ') &&
              (end == s.length || s[end] == ' ')) {
            word.add(p);
          }
        }
        found
          ..addAll(whole)
          ..addAll(word);
      }
    }
    return found.take(max).toList();
  }

  static final _latin = RegExp(r'^[a-z ]+$');
  static final _skel = Expando<String>('skeleton');

  /// Consonant skeleton of a folded Latin name: vowels (and y/h/w glides)
  /// dropped, q→k, doubled letters collapsed — «bilbays» and «bilbeis» are
  /// both «blbs».
  static String skeleton(String folded) {
    final b = StringBuffer();
    var last = '';
    for (final r in folded.runes) {
      var c = String.fromCharCode(r);
      if ('aeiouyhw'.contains(c)) continue;
      if (c == 'q') c = 'k';
      if (c == last) continue;
      b.write(c);
      last = c;
    }
    return b.toString();
  }

  /// Default calculation method for a country (only used when the user
  /// keeps «automatic method» on — see [Loc.setCity]).
  static String methodFor(String cc) => switch (cc) {
    'EG' ||
    'SD' ||
    'SS' ||
    'LY' ||
    'PS' ||
    'JO' ||
    'LB' ||
    'SY' ||
    'IQ' => 'egyptian',
    'SA' || 'YE' || 'BH' || 'OM' => 'umm_al_qura',
    'AE' => 'dubai',
    'KW' => 'kuwait',
    'QA' => 'qatar',
    'TR' || 'AZ' || 'XK' || 'BA' || 'AL' || 'MK' => 'turkey',
    'IR' => 'tehran',
    'PK' || 'IN' || 'BD' || 'AF' || 'LK' => 'karachi',
    'MY' || 'SG' || 'ID' || 'BN' || 'TH' || 'PH' => 'singapore',
    'US' || 'CA' || 'MX' => 'north_america',
    _ => 'muslim_world_league',
  };

  static String countryName(String cc) =>
      (L10n.isEn ? null : _countriesAr[cc]) ?? L10n.t(_countriesEn[cc] ?? cc);

  static const _countriesAr = {
    'EG': 'مصر',
    'SA': 'السعودية',
    'AE': 'الإمارات',
    'KW': 'الكويت',
    'QA': 'قطر',
    'BH': 'البحرين',
    'OM': 'عُمان',
    'YE': 'اليمن',
    'JO': 'الأردن',
    'PS': 'فلسطين',
    'LB': 'لبنان',
    'SY': 'سوريا',
    'IQ': 'العراق',
    'SD': 'السودان',
    'SS': 'جنوب السودان',
    'LY': 'ليبيا',
    'TN': 'تونس',
    'DZ': 'الجزائر',
    'MA': 'المغرب',
    'EH': 'الصحراء الغربية',
    'MR': 'موريتانيا',
    'SO': 'الصومال',
    'DJ': 'جيبوتي',
    'KM': 'جزر القمر',
    'TR': 'تركيا',
    'IR': 'إيران',
    'AF': 'أفغانستان',
    'PK': 'باكستان',
    'IN': 'الهند',
    'BD': 'بنغلاديش',
    'LK': 'سريلانكا',
    'MV': 'المالديف',
    'ID': 'إندونيسيا',
    'MY': 'ماليزيا',
    'SG': 'سنغافورة',
    'BN': 'بروناي',
    'PH': 'الفلبين',
    'TH': 'تايلاند',
    'CN': 'الصين',
    'JP': 'اليابان',
    'KR': 'كوريا الجنوبية',
    'RU': 'روسيا',
    'KZ': 'كازاخستان',
    'UZ': 'أوزبكستان',
    'TM': 'تركمانستان',
    'KG': 'قيرغيزستان',
    'TJ': 'طاجيكستان',
    'AZ': 'أذربيجان',
    'GE': 'جورجيا',
    'AM': 'أرمينيا',
    'CY': 'قبرص',
    'GR': 'اليونان',
    'BA': 'البوسنة والهرسك',
    'AL': 'ألبانيا',
    'XK': 'كوسوفو',
    'MK': 'مقدونيا الشمالية',
    'BG': 'بلغاريا',
    'GB': 'المملكة المتحدة',
    'IE': 'أيرلندا',
    'FR': 'فرنسا',
    'DE': 'ألمانيا',
    'NL': 'هولندا',
    'BE': 'بلجيكا',
    'CH': 'سويسرا',
    'AT': 'النمسا',
    'IT': 'إيطاليا',
    'ES': 'إسبانيا',
    'PT': 'البرتغال',
    'SE': 'السويد',
    'NO': 'النرويج',
    'DK': 'الدنمارك',
    'FI': 'فنلندا',
    'PL': 'بولندا',
    'UA': 'أوكرانيا',
    'RO': 'رومانيا',
    'HU': 'المجر',
    'CZ': 'التشيك',
    'US': 'الولايات المتحدة',
    'CA': 'كندا',
    'MX': 'المكسيك',
    'BR': 'البرازيل',
    'AR': 'الأرجنتين',
    'AU': 'أستراليا',
    'NZ': 'نيوزيلندا',
    'ZA': 'جنوب أفريقيا',
    'NG': 'نيجيريا',
    'ET': 'إثيوبيا',
    'ER': 'إريتريا',
    'KE': 'كينيا',
    'TZ': 'تنزانيا',
    'UG': 'أوغندا',
    'SN': 'السنغال',
    'ML': 'مالي',
    'NE': 'النيجر',
    'TD': 'تشاد',
    'CM': 'الكاميرون',
    'GH': 'غانا',
    'CI': 'ساحل العاج',
    'GN': 'غينيا',
    'BF': 'بوركينا فاسو',
    'GM': 'غامبيا',
  };
}
