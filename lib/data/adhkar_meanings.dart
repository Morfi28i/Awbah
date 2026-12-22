import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

import 'l10n.dart';

/// T-50: the meaning of each dhikr in the app language, taken verbatim from
/// the translations published by hisnmuslim.com (the book's own site): en,
/// es, id, fa, bn, sw — and, for languages it has not translated, from the
/// printed Hisn al-Muslim translations on IslamHouse: fr, de, tr, ru, ms
/// (tool/l10n/islamhouse_meanings.py). The Arabic dhikr itself never
/// changes; the meaning is shown underneath it.
///
/// `assets/adhkar/<lang>.json` maps [dhikrKey] of the Arabic text to
/// `{"t": meaning, "n": the book's note (virtue + reference), "id": dua id}`.
/// Languages hisnmuslim.com has not translated fall back to English, and the
/// card says so ([AdhkarMeaning.fallback]).
class AdhkarMeaning {
  const AdhkarMeaning(this.text, this.note, this.lang);
  final String text;
  final String note;

  /// Language of [text]: the app language, or 'en' when it fell back.
  final String lang;
  bool get fallback => lang != L10n.lang;
  bool get rtl => lang == 'ur' || lang == 'fa';
}

/// Languages that have their own Hisn al-Muslim translation (hisnmuslim.com,
/// then IslamHouse). A dhikr missing from its table falls back to English.
const adhkarMeaningLanguages = {
  'en', 'es', 'id', 'fa', 'bn', 'sw', // hisnmuslim.com
  'fr', 'de', 'tr', 'ru', 'ms', // IslamHouse
};

/// Stable short key of a dhikr's Arabic text: FNV-1a 32-bit over UTF-16 code
/// units, as 8 hex digits (tool/l10n/dump_adhkar.dart writes it for hisn_meanings.py).
/// Written with shifts so it gives the same value on the web.
String dhikrKey(String text) {
  var h = 0x811c9dc5;
  for (final c in text.codeUnits) {
    h = (h ^ c) & 0xffffffff;
    h =
        (h + (h << 1) + (h << 4) + (h << 7) + (h << 8) + (h << 24)) &
        0xffffffff;
  }
  return h.toRadixString(16).padLeft(8, '0');
}

class AdhkarMeanings {
  AdhkarMeanings._();

  static final _tables = <String, Map<String, dynamic>>{};
  static final _loading = <String, Future<void>>{};

  /// Loads the table for the app language (and English, the fallback).
  static Future<void> load() async {
    final lang = L10n.lang;
    if (lang == 'ar') return;
    await Future.wait([
      _load('en'),
      if (adhkarMeaningLanguages.contains(lang) && lang != 'en') _load(lang),
    ]);
  }

  static Future<void> _load(String code) => _loading[code] ??= () async {
    try {
      final raw = await rootBundle.loadString('assets/adhkar/$code.json');
      _tables[code] = (jsonDecode(raw) as Map).cast<String, dynamic>();
    } catch (_) {
      _tables[code] = const {};
    }
  }();

  /// Test hook.
  static void useTable(String code, Map<String, dynamic> table) =>
      _tables[code] = table;

  /// The meaning of [arabic] in the app language, or null (Arabic UI, not
  /// loaded yet, or a dhikr the book has no translation for).
  static AdhkarMeaning? of(String arabic) {
    final lang = L10n.lang;
    if (lang == 'ar') return null;
    final key = dhikrKey(arabic);
    for (final code in [
      if (adhkarMeaningLanguages.contains(lang)) lang,
      if (lang != 'en') 'en',
    ]) {
      final e = _tables[code]?[key];
      if (e is Map && (e['t'] as String? ?? '').trim().isNotEmpty) {
        return AdhkarMeaning(e['t'] as String, (e['n'] as String?) ?? '', code);
      }
    }
    return null;
  }
}
