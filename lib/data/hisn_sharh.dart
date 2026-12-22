import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

import 'adhkar_meanings.dart' show dhikrKey;

/// T-52 (14): a short explanation of each dhikr — the meaning of its words
/// («قوله: …») and what it teaches — from «شرح حصن المسلم من أذكار الكتاب
/// والسنة» by Majdi bin Abdulwahhab al-Ahmad, corrected and annotated by
/// the author of «حصن المسلم» himself, Dr. Sa'id al-Qahtani.
///
/// Built by `tool/l10n/hisn_sharh.py`; `assets/adhkar/sharh.json` maps
/// [dhikrKey] to `{n: book number, p: printed page, s: [paragraphs],
/// r?: narrator}`.
/// Loaded on first use only (it is the biggest adhkar table).
class Sharh {
  const Sharh(this.number, this.page, this.paragraphs, {this.narrator});
  final int number;

  /// T-63: «صحابي الحديث هو …» — the Companion who narrated it.
  final String? narrator;
  final int page;
  final List<String> paragraphs;
}

class HisnSharh {
  HisnSharh._();

  static const book = 'شرح حصن المسلم من أذكار الكتاب والسنة';
  static const author = 'مجدي بن عبد الوهاب الأحمد';
  static const reviewer = 'صحّحه وعلّق عليه د. سعيد بن علي بن وهف القحطاني';

  static Map<String, dynamic>? _table;
  static Future<void>? _loading;

  static Future<void> load() => _loading ??= () async {
    try {
      final raw = await rootBundle.loadString('assets/adhkar/sharh.json');
      _table = (jsonDecode(raw) as Map).cast<String, dynamic>();
    } catch (_) {
      _table = const {};
    }
  }();

  /// Test hook.
  static void useTable(Map<String, dynamic> t) => _table = t;

  static Sharh? of(String arabic) {
    final e = _table?[dhikrKey(arabic)];
    if (e is! Map) return null;
    final s = [
      for (final p in (e['s'] as List? ?? const []))
        if ((p as String).trim().isNotEmpty) p.trim(),
    ];
    if (s.isEmpty && e['r'] == null) return null;
    return Sharh(
      (e['n'] as num?)?.toInt() ?? 0,
      (e['p'] as num?)?.toInt() ?? 0,
      s,
      narrator: e['r'] as String?,
    );
  }
}
