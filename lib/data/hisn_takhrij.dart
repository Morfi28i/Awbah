import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

import '../services/qaf.dart' show Qaf;
import 'adhkar_meanings.dart' show dhikrKey;

/// T-52 (13): where each dhikr is found in the books of hadith (volume/page,
/// as Sa'id al-Qahtani's «حصن المسلم» gives it in its footnotes), plus a
/// few virtues/contexts the footnotes add that the app did not have.
///
/// Built by `tool/l10n/hisn_takhrij.py` from the book's footnotes, keeping
/// only entries whose books agree with the dhikr's own source line.
/// `assets/adhkar/takhrij.json` maps [dhikrKey] to
/// `{r: ref, v?: virtue, j?: grading in the footnote's words, g?: its short
/// part, m?: موقوف}`.
class Takhrij {
  const Takhrij(this.ref, this.virtue, {this.verdict, this.grade, this.chain});
  final String ref;
  final String? virtue;

  /// T-66: the footnote's own words on the grading («حسنه الألباني في صحيح أبي
  /// داود 1/354», «انظر صحيح الترمذي 3/142»), and its short part («حسنه
  /// الألباني») when it names a grading.
  final String? verdict;
  final String? grade;

  /// «موقوف» when the footnote says so.
  final String? chain;
}

/// T-69: a grading found outside the book's footnotes, for a dhikr whose
/// footnote has none (or only points to another book). [words] are the
/// grader's own, read on that page and checked to follow this very hadith.
/// `assets/adhkar/gradings.json` maps [dhikrKey] to
/// `{v: words, by: grader, b: book, p: volume/page, u: the page on Qaf}`.
class Grading {
  const Grading(this.words, this.grader, this.book, this.page);
  final String words;
  final String grader;
  final String book;
  final String page;

  /// «حسن (الألباني)», for tight places.
  String get brief => '$words ($grader)';
}

class HisnTakhrij {
  HisnTakhrij._();

  static Map<String, dynamic>? _table;
  static Map<String, dynamic>? _gradings;
  static Future<void>? _loading;

  static Future<void> load() => _loading ??= () async {
    try {
      final raw = await rootBundle.loadString('assets/adhkar/takhrij.json');
      _table = (jsonDecode(raw) as Map).cast<String, dynamic>();
    } catch (_) {
      _table = const {};
    }
    try {
      final raw = await rootBundle.loadString('assets/adhkar/gradings.json');
      _gradings = (jsonDecode(raw) as Map).cast<String, dynamic>();
    } catch (_) {
      _gradings = const {};
    }
  }();

  static Grading? gradingOf(String arabic) {
    // found through Qaf (T-69): hidden while Qaf work is on hold
    if (Qaf.onHold) return null;
    final e = _gradings?[dhikrKey(arabic)];
    if (e is! Map) return null;
    return Grading(
      e['v'] as String,
      e['by'] as String,
      e['b'] as String,
      e['p'] as String,
    );
  }

  /// Test hook.
  static void useTable(Map<String, dynamic> t) => _table = t;
  static void useGradings(Map<String, dynamic> t) => _gradings = t;

  static Takhrij? of(String arabic) {
    final e = _table?[dhikrKey(arabic)];
    if (e is! Map) return null;
    final r = (e['r'] as String? ?? '').trim();
    if (r.isEmpty) return null;
    return Takhrij(
      r,
      e['v'] as String?,
      verdict: e['j'] as String?,
      grade: e['g'] as String?,
      chain: e['m'] as String?,
    );
  }
}
