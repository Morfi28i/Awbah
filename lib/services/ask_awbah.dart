import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../data/l10n.dart';

/// T-71 «اسأل أوبة»: asks AWBAH's own Worker (`worker/ask/`), which searches
/// Qaf's books and has a model answer from those passages only. No key lives
/// in the app; the question is never stored on the server.
///
/// Build with `--dart-define=AWBAH_ASK_URL=https://…/ask`. Without it the
/// screen says the assistant is not switched on yet and offers Qaf's site.
abstract final class AskAwbah {
  static const _url = String.fromEnvironment('AWBAH_ASK_URL');

  @visibleForTesting
  static String? urlOverride;

  @visibleForTesting
  static http.Client? clientOverride;

  /// ON HOLD (owner's decision, 2026-12-21): «اسأل أوبة» stays «تحت الإنشاء»
  /// until the owner says to continue, after the talk with Qaf about
  /// permission and limits. Do NOT set this to false or deploy the Worker
  /// without asking the owner first. See T-71 in PROJECT_STATUS.md.
  static bool onHold = true;

  static String get url => urlOverride ?? _url;
  static bool get available =>
      !onHold && (url.startsWith('https://') || _isLocal(url));
  static bool _isLocal(String u) =>
      u.startsWith('http://127.0.0.1') || u.startsWith('http://localhost');

  static const maxQuestion = 500;
  static const minQuestion = 3;
  static const _deviceKey = 'awbah.ask.device';
  static const consentKey = 'awbah.ask.consent.v1';
  static const historyKey = 'awbah.ask.history.v1';
  static const historyMax = 20;

  /// A random id for this install, only for the daily question limit.
  static Future<String> deviceId() async {
    final sp = await SharedPreferences.getInstance();
    final had = sp.getString(_deviceKey);
    if (had != null && RegExp(r'^[a-f0-9]{32}$').hasMatch(had)) return had;
    final r = Random.secure();
    final id = List.generate(
      16,
      (_) => r.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ).join();
    await sp.setString(_deviceKey, id);
    return id;
  }

  static Future<bool> hasConsent() async =>
      (await SharedPreferences.getInstance()).getBool(consentKey) ?? false;

  static Future<void> setConsent(bool v) async =>
      (await SharedPreferences.getInstance()).setBool(consentKey, v);

  static Future<AskReply> ask(String question) async {
    final q = question.trim();
    if (q.length < minQuestion) return const AskReply.error(AskError.short);
    if (q.length > maxQuestion) return const AskReply.error(AskError.long);
    if (!available) return const AskReply.error(AskError.off);
    final client = clientOverride ?? http.Client();
    try {
      final res = await client
          .post(
            Uri.parse(url),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'q': q,
              'lang': L10n.lang,
              'device': await deviceId(),
            }),
          )
          .timeout(const Duration(seconds: 45));
      return parse(res.statusCode, res.body);
    } on TimeoutException {
      return const AskReply.error(AskError.offline);
    } catch (_) {
      return const AskReply.error(AskError.offline);
    } finally {
      if (clientOverride == null) client.close();
    }
  }

  /// Reads the Worker's reply defensively: anything odd is an error, links
  /// must be https on qaf.ai / turath.io, and citations must be real sources.
  @visibleForTesting
  static AskReply parse(int code, String body) {
    Object? j;
    try {
      j = jsonDecode(body);
    } catch (_) {
      return const AskReply.error(AskError.server);
    }
    if (j is! Map) return const AskReply.error(AskError.server);
    final status = j['status'];
    if (status == 'limited') {
      return AskReply.error(
        j['code'] == 'busy' || j['code'] == 'all_day'
            ? AskError.busy
            : AskError.limit,
      );
    }
    if (status == 'notFound') return const AskReply.notFound();
    if (status != 'ok' || code != 200) {
      return const AskReply.error(AskError.server);
    }
    final answer = j['answer'];
    final raw = j['sources'];
    if (answer is! String || answer.trim().isEmpty || raw is! List) {
      return const AskReply.error(AskError.server);
    }
    final sources = <AskSource>[
      for (final s in raw)
        if (s is Map && s['n'] is int) AskSource.fromJson(s),
    ];
    if (sources.isEmpty) return const AskReply.notFound();
    return AskReply.ok(answer.trim(), sources);
  }

  static Future<List<AskTurn>> history() async {
    final sp = await SharedPreferences.getInstance();
    try {
      final list = jsonDecode(sp.getString(historyKey) ?? '[]');
      if (list is! List) return [];
      return [
        for (final t in list)
          if (t is Map) ?AskTurn.tryJson(t),
      ];
    } catch (_) {
      return [];
    }
  }

  static Future<void> remember(AskTurn t) async {
    final sp = await SharedPreferences.getInstance();
    final all = [t, ...await history()].take(historyMax).toList();
    await sp.setString(
      historyKey,
      jsonEncode([for (final x in all) x.toJson()]),
    );
  }

  static Future<void> forget() async =>
      (await SharedPreferences.getInstance()).remove(historyKey);
}

enum AskError { short, long, off, offline, limit, busy, server }

class AskReply {
  const AskReply.ok(this.answer, this.sources) : error = null, found = true;
  const AskReply.notFound()
    : answer = '',
      sources = const [],
      error = null,
      found = false;
  const AskReply.error(this.error)
    : answer = '',
      sources = const [],
      found = false;

  final String answer;
  final List<AskSource> sources;
  final AskError? error;
  final bool found;
}

class AskSource {
  const AskSource({
    required this.n,
    required this.title,
    required this.book,
    required this.author,
    required this.where,
    required this.url,
    required this.turathUrl,
    required this.text,
  });

  final int n;
  final String title, book, author, where, text;
  final Uri? url, turathUrl;

  static Uri? _safe(Object? u, String host) {
    if (u is! String) return null;
    final x = Uri.tryParse(u);
    if (x == null || x.scheme != 'https') return null;
    if (x.host != host && !x.host.endsWith('.$host')) return null;
    return x;
  }

  static String _str(Object? v, [int max = 400]) {
    final s = v is String ? v.trim() : '';
    return s.length > max ? '${s.substring(0, max)} …' : s;
  }

  factory AskSource.fromJson(Map j) {
    final pages = j['pages'] is List ? j['pages'] as List : const [];
    final where = [
      for (final p in pages)
        if (p is Map)
          [
            if ('${p['vol'] ?? ''}'.isNotEmpty) '${p['vol']}',
            if (p['page'] != null) '${p['page']}',
          ].join('/'),
    ].where((e) => e.isNotEmpty).join('، ');
    return AskSource(
      n: j['n'] as int,
      title: _str(j['title'], 200),
      book: _str(j['book'], 120),
      author: _str(j['author'], 120),
      where: where,
      url: _safe(j['url'], 'qaf.ai'),
      turathUrl: _safe(j['turathUrl'], 'turath.io'),
      text: _str(j['text'], 900),
    );
  }

  Map<String, Object?> toJson() => {
    'n': n,
    'title': title,
    'book': book,
    'author': author,
    'where': where,
    'url': url?.toString(),
    'turathUrl': turathUrl?.toString(),
    'text': text,
  };

  static AskSource fromSaved(Map j) {
    final s = AskSource.fromJson(j);
    final w = j['where'];
    return w is String && w.isNotEmpty
        ? AskSource(
            n: s.n,
            title: s.title,
            book: s.book,
            author: s.author,
            where: w,
            url: s.url,
            turathUrl: s.turathUrl,
            text: s.text,
          )
        : s;
  }
}

/// One question and its answer, kept on this device only.
class AskTurn {
  const AskTurn(this.question, this.answer, this.sources, this.at);
  final String question, answer;
  final List<AskSource> sources;
  final DateTime at;

  Map<String, Object?> toJson() => {
    'q': question,
    'a': answer,
    's': [for (final s in sources) s.toJson()],
    't': at.millisecondsSinceEpoch,
  };

  static AskTurn? tryJson(Map j) {
    final q = j['q'], a = j['a'], s = j['s'], t = j['t'];
    if (q is! String || a is! String || s is! List || t is! int) return null;
    return AskTurn(
      q,
      a,
      [
        for (final x in s)
          if (x is Map && x['n'] is int) AskSource.fromSaved(x),
      ],
      DateTime.fromMillisecondsSinceEpoch(t),
    );
  }
}
