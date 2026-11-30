import 'dart:convert';

import 'package:http/http.dart' as http;

import '../data/settings.dart';
import '../screens/about.dart';

/// Information about a newer release published on GitHub.
class UpdateInfo {
  const UpdateInfo({required this.version, required this.notes, required this.url});
  final String version;
  final String notes;
  final String url;
}

/// Asks GitHub for the latest Awbah release at most twice a day, sending no user data.
class UpdateChecker {
  static const _endpoint = 'https://api.github.com/repos/Morfi28i/Awbah/releases/latest';
  static const _minIntervalMs = 12 * 60 * 60 * 1000; // at most twice a day

  static UpdateInfo? _cached;

  /// Returns an [UpdateInfo] if a newer release is available, or null otherwise.
  static Future<UpdateInfo?> check({bool force = false}) async {
    final s = Settings.I;
    if (!force && !s.checkUpdates) return null;
    if (!force && _cached != null) {
      return _cached!.version == s.dismissedVersion ? null : _cached;
    }
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    if (!force && nowMs - s.lastUpdateCheck < _minIntervalMs) return null;

    s.lastUpdateCheck = nowMs;
    await s.save();

    try {
      final res = await http.get(
        Uri.parse(_endpoint),
        headers: const {'Accept': 'application/vnd.github+json', 'User-Agent': 'Awbah/$appVersion'},
      ).timeout(const Duration(seconds: 8));
      if (res.statusCode != 200) return null;
      final j = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
      final rawTag = (j['tag_name'] as String? ?? '').trim();
      final remote = _cleanVersion(rawTag);
      if (remote.isEmpty || !isNewer(remote, appVersion)) return null;
      if (!force && remote == s.dismissedVersion) return null;
      final url = (j['html_url'] as String? ?? 'https://github.com/Morfi28i/Awbah/releases').trim();
      final body = (j['body'] as String? ?? '').trim();
      _cached = UpdateInfo(version: remote, notes: body, url: url);
      return _cached;
    } catch (_) {
      return null;
    }
  }

  static Future<void> dismiss(String version) async {
    Settings.I.dismissedVersion = version;
    _cached = null;
    await Settings.I.save();
  }

  static String _cleanVersion(String tag) {
    final m = RegExp(r'(\d+\.\d+(?:\.\d+)?)').firstMatch(tag);
    return m?.group(1) ?? '';
  }

  /// True when semver [remote] is strictly greater than [local].
  static bool isNewer(String remote, String local) {
    List<int> parts(String v) => _cleanVersion(v).split('.').where((e) => e.isNotEmpty).map((e) => int.tryParse(e) ?? 0).toList();
    final r = parts(remote);
    final l = parts(local);
    final n = r.length > l.length ? r.length : l.length;
    for (var i = 0; i < n; i++) {
      final rv = i < r.length ? r[i] : 0;
      final lv = i < l.length ? l[i] : 0;
      if (rv != lv) return rv > lv;
    }
    return false;
  }
}
