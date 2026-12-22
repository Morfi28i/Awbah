import 'package:flutter/foundation.dart' show kIsWeb, visibleForTesting;
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/l10n.dart';

/// T-70: the door to Qaf (qaf.ai), an independent AI assistant over the
/// Shamela library. AWBAH never talks to Qaf itself: the question goes to the
/// clipboard and the person pastes it on Qaf's own page. Why not more:
/// * Qaf's API and MCP search books only (no assistant) and need a key or an
///   account; a key must never ship inside an app.
/// * Its `?query=` link opens a blank page (checked 2026-12-20).
abstract final class Qaf {
  /// ON HOLD (owner's decision, 2026-12-21): everything AWBAH built on Qaf
  /// stays «تحت الإنشاء» until the owner says to continue, after the talk with
  /// Qaf (draft in docs/qaf-email.md): the «اسأل أوبة» tab shows only «تحت
  /// الإنشاء», the Qaf door/credits/privacy note are hidden, and the T-69
  /// gradings found through Qaf are not shown. The code and data stay. Do NOT
  /// set this to false without asking the owner. See AGENTS.md §15.
  static bool onHold = true;

  /// The languages Qaf's site answers in; any other falls back to English.
  static const _paths = {
    'ar', 'tr', 'ur', 'ms', 'fr', 'es', 'ru', 'fa', 'bn', //
  };

  /// Qaf's limit for one query.
  static const maxQuestion = 2000;

  /// Qaf's page in the app's language. Never carries the question.
  static Uri home([String? lang]) {
    final l = lang ?? L10n.lang;
    return Uri.parse(
      _paths.contains(l) ? 'https://qaf.ai/$l' : 'https://qaf.ai/',
    );
  }

  /// Whose it is: shown on the screen and in «Sources & thanks». AWBAH uses the
  /// name only to say where the link goes, never Qaf's logo, fonts or colours.
  static String get rights => L10n.tr(
    'قاف: الاسم والخدمة والحقوق كلها لشركة Qaf LLC (qaf.ai). كتبه من المكتبة الشاملة عن طريق Turath.io.',
    'Qaf: the name, the service and all rights belong to Qaf LLC (qaf.ai). Its books come from the Shamela library through Turath.io.',
  );

  /// The people Qaf itself names on qaf.ai/about (read 2026-12-20), each with
  /// one line taken from that page. Nothing personal beyond their work.
  static List<(String name, String work)> get team {
    final arabic = const {'ar', 'ur', 'fa'}.contains(L10n.lang);
    return [
      (
        arabic ? 'عبد اللطيف عبد الفتاح' : 'Abdellatif Abdelfattah',
        L10n.tr(
          'شارك في تأسيس ترتيل، وكان رئيس الهندسة في Quran.com',
          'Co-founded Tarteel, former head of engineering at Quran.com',
        ),
      ),
      (
        arabic ? 'أحمد رياض' : 'Ahmed Riad',
        L10n.tr(
          'بنى أصول، وكان مهندس في Quran.com',
          'Built Usul, former engineer at Quran.com',
        ),
      ),
      (
        arabic ? 'يوسف العيشي' : 'Youssef Eleshy',
        L10n.tr('مصمم التطبيق', 'Designer of the app'),
      ),
      (
        arabic ? 'سايمون والجرين' : 'Simon Wallgren',
        L10n.tr(
          'النمو والشراكات مع صناع المحتوى',
          'Growth and creator partnerships',
        ),
      ),
      (
        arabic ? 'أسامة الحكمي' : 'Osama Al-Hakami',
        L10n.tr('باحث إسلامي وكاتب', 'Islamic researcher and author'),
      ),
    ];
  }

  /// Qaf's own team page, the reference when the team changes.
  static Uri get about => Uri.parse(
    _paths.contains(L10n.lang)
        ? 'https://qaf.ai/${L10n.lang}/about'
        : 'https://qaf.ai/about',
  );

  static final terms = Uri.parse('https://qaf.ai/terms');
  static final privacy = Uri.parse('https://qaf.ai/privacy');

  /// Replaced in tests.
  @visibleForTesting
  static Future<bool> Function(Uri, LaunchMode) launcher = (u, m) =>
      launchUrl(u, mode: m);

  /// Opens [uri] over AWBAH (Custom Tab / Safari view), else in the browser.
  static Future<bool> open(Uri uri) async {
    if (!kIsWeb) {
      try {
        if (await launcher(uri, LaunchMode.inAppBrowserView)) return true;
      } catch (_) {}
    }
    try {
      return await launcher(uri, LaunchMode.externalApplication);
    } catch (_) {
      return false;
    }
  }

  /// Copies [question] (when there is one) and opens Qaf.
  /// The copy starts first but is not awaited before opening: a browser only
  /// allows a new tab while the tap is still being handled.
  static Future<({bool opened, bool copied})> ask(String question) async {
    final q = question.trim();
    final copy = q.isEmpty
        ? Future.value(false)
        : Clipboard.setData(ClipboardData(text: q))
              .then((_) => true, onError: (_) => false);
    // on a phone the copy must land before AWBAH goes to the background
    if (!kIsWeb) await copy;
    final opened = await open(home());
    return (opened: opened, copied: await copy);
  }
}
