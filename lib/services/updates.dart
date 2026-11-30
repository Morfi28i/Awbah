import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/l10n.dart';
import '../data/settings.dart';
import '../screens/about.dart';
import '../theme.dart';
import '../widgets/ico.dart';
import 'notify.dart';

/// Information about a newer release published on GitHub (Morfi28i/Awbah), including direct binary links.
class UpdateInfo {
  const UpdateInfo({
    required this.version,
    required this.notes,
    required this.url,
    this.mobileArm64Url,
    this.mobileUniversalUrl,
    this.watchApkUrl,
    this.iosIpaUrl,
  });

  final String version;
  final String notes;
  final String url;
  final String? mobileArm64Url;
  final String? mobileUniversalUrl;
  final String? watchApkUrl;
  final String? iosIpaUrl;

  /// Best direct one-tap download link for the current device platform.
  String get directDownloadUrl {
    if (Platform.isIOS) return iosIpaUrl ?? url;
    if (Platform.isAndroid) return mobileArm64Url ?? mobileUniversalUrl ?? url;
    return url;
  }
}

/// Polls GitHub Releases (Morfi28i/Awbah) automatically on launch & app resume (every 2 hours)
/// and dispatches a local notification + in-app Liquid Glass update sheet whenever a new release drops.
class UpdateChecker {
  static const _endpoint =
      'https://api.github.com/repos/Morfi28i/Awbah/releases/latest';
  static const _minIntervalMs =
      2 * 60 * 60 * 1000; // check every 2 hours so users get updates promptly
  static const _notifiedKey = 'awbah.notified_update_version';

  static final latest = ValueNotifier<UpdateInfo?>(null);
  static UpdateInfo? _cached;

  /// Checks for a new release and sends a system push notification once per new version.
  static Future<UpdateInfo?> check({
    bool force = false,
    bool notifyUser = true,
  }) async {
    final s = Settings.I;
    if (!force && !s.checkUpdates) return null;
    if (!force && _cached != null) {
      final v = _cached!.version == s.dismissedVersion ? null : _cached;
      latest.value = v;
      return v;
    }
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    if (!force && nowMs - s.lastUpdateCheck < _minIntervalMs) return _cached;

    s.lastUpdateCheck = nowMs;
    await s.save();

    try {
      final res = await http
          .get(
            Uri.parse(_endpoint),
            headers: const {
              'Accept': 'application/vnd.github+json',
              'User-Agent': 'Awbah/$appVersion',
            },
          )
          .timeout(const Duration(seconds: 8));
      if (res.statusCode != 200) return null;
      final j = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
      final rawTag = (j['tag_name'] as String? ?? '').trim();
      final remote = _cleanVersion(rawTag);
      if (remote.isEmpty || !isNewer(remote, appVersion)) return null;
      if (!force && remote == s.dismissedVersion) return null;

      final url =
          (j['html_url'] as String? ??
                  'https://github.com/Morfi28i/Awbah/releases')
              .trim();
      final body = (j['body'] as String? ?? '').trim();

      String? arm64;
      String? universal;
      String? watch;
      String? ipa;
      final assets = j['assets'];
      if (assets is List) {
        for (final item in assets) {
          if (item is! Map) continue;
          final name = (item['name'] as String? ?? '').toLowerCase();
          final dl = (item['browser_download_url'] as String? ?? '').trim();
          if (dl.isEmpty) continue;
          if (name.contains('arm64') && name.endsWith('.apk')) arm64 = dl;
          if (name.contains('universal') && name.endsWith('.apk'))
            universal = dl;
          if (name.contains('watch') && name.endsWith('.apk')) watch = dl;
          if (name.endsWith('.ipa')) ipa = dl;
        }
      }

      final info = UpdateInfo(
        version: remote,
        notes: body,
        url: url,
        mobileArm64Url: arm64,
        mobileUniversalUrl: universal,
        watchApkUrl: watch,
        iosIpaUrl: ipa,
      );
      _cached = info;
      latest.value = info;

      if (notifyUser && s.checkUpdates) {
        final sp = await SharedPreferences.getInstance();
        if (sp.getString(_notifiedKey) != remote) {
          await sp.setString(_notifiedKey, remote);
          await Notify.notifyUpdate(remote, body);
        }
      }
      return info;
    } catch (_) {
      return null;
    }
  }

  static Future<void> dismiss(String version) async {
    Settings.I.dismissedVersion = version;
    _cached = null;
    latest.value = null;
    await Settings.I.save();
  }

  static String _cleanVersion(String tag) {
    final m = RegExp(r'(\d+\.\d+(?:\.\d+)?)').firstMatch(tag);
    return m?.group(1) ?? '';
  }

  /// True when semver [remote] is strictly greater than [local].
  static bool isNewer(String remote, String local) {
    List<int> parts(String v) =>
        _cleanVersion(v)
            .split('.')
            .where((e) => e.isNotEmpty)
            .map((e) => int.tryParse(e) ?? 0)
            .toList();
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

/// Opens a rich Liquid Glass sheet displaying the new version changelog and direct platform download buttons.
Future<void> showUpdateSheet(BuildContext context, UpdateInfo u) {
  Future<void> launchUrlStr(String target) async {
    try {
      await launchUrl(Uri.parse(target), mode: LaunchMode.externalApplication);
    } catch (_) {}
  }

  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => Sheet(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              LilacGlass(
                radius: 14,
                padding: const EdgeInsets.all(10),
                child: Ico('download', size: 20, color: SK.candle),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      L10n.tr(
                        'تحديث جديد متاح · v${u.version}',
                        'New Update Available · v${u.version}',
                      ),
                      style: SK.t(17.5, w: FontWeight.w600),
                    ),
                    Text(
                      L10n.tr(
                        'نزّل أحدث إصدار من أَوْبَة مباشرةً بدون فقدان بياناتك',
                        'Install directly over your current app without losing data',
                      ),
                      style: SK.t(12, c: SK.text3),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (u.notes.isNotEmpty) ...[
            const SizedBox(height: 14),
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 220),
              child: Glass(
                radius: 18,
                padding: const EdgeInsets.all(14),
                child: SingleChildScrollView(
                  child: Text(u.notes, style: SK.t(13, c: SK.text2, h: 1.6)),
                ),
              ),
            ),
          ],
          const SizedBox(height: 16),
          PearlButton(
            Platform.isIOS
                ? L10n.tr(
                    'تحميل نسخة الأيفون (IPA) مباشرةً',
                    'Download iOS IPA Directly',
                  )
                : L10n.tr(
                    'تحميل التحديث للموبايل (APK) مباشرةً',
                    'Download Android APK Directly',
                  ),
            onTap: () {
              Navigator.pop(ctx);
              launchUrlStr(u.directDownloadUrl);
            },
          ),
          const SizedBox(height: 10),
          GlassButton(
            L10n.tr(
              'فتح صفحة الإصدار الكاملة (الموبايل والساعة والأيفون)',
              'View All Platform Downloads on GitHub',
            ),
            onTap: () {
              Navigator.pop(ctx);
              launchUrlStr(u.url);
            },
          ),
        ],
      ),
    ),
  );
}
