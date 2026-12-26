import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/l10n.dart';
import '../data/quran.dart' show uiDigits;
import '../data/settings.dart';
import '../screens/about.dart';
import '../theme.dart';
import '../widgets/ico.dart';
import 'notify.dart';
import 'release_notes.dart';
import 'os.dart';
import 'update_job.dart';

/// Information about a newer release published on GitHub (Morfi28i/Awbah), including direct binary links.
class UpdateInfo {
  const UpdateInfo({
    required this.version,
    required this.notes,
    required this.url,
    this.prerelease = false,
    this.mobileArm64Url,
    this.mobileUniversalUrl,
    this.watchApkUrl,
    this.iosIpaUrl,
    this.apkSha256,
    this.apkSize,
  });

  final String version;
  final String notes;
  final String url;
  final bool prerelease;
  final String? mobileArm64Url;
  final String? mobileUniversalUrl;
  final String? watchApkUrl;
  final String? iosIpaUrl;

  /// What GitHub publishes about the universal APK, to check the download.
  final String? apkSha256;
  final int? apkSize;

  /// Best direct one-tap download link for the current device platform.
  String get directDownloadUrl {
    if (OS.ios) return iosIpaUrl ?? '';
    // Universal is the only supported Android in-app update. Never send users
    // to the release page or silently substitute an architecture-specific APK.
    if (OS.android) return mobileUniversalUrl ?? '';
    return url;
  }

  bool get hasDirectDownload => directDownloadUrl.isNotEmpty;
}

/// Polls GitHub Releases (Morfi28i/Awbah) automatically on launch & app resume (every 2 hours)
/// and dispatches a local notification + in-app Liquid Glass update sheet whenever a new release drops.
class UpdateChecker {
  // Only the frozen Sakina-era `legacy` flavor passes AWBAH_LEGACY_TRACK=true (CI). Any other
  // build (local, iOS, beta) must default to the AWBAH track, or it never sees an update again.
  static const _legacyTrack = bool.fromEnvironment(
    'AWBAH_LEGACY_TRACK',
    defaultValue: false,
  );
  static const _legacyFinalVersion = '1.2.1.1';
  static const _awbahFirstVersion = '1.2.2.0';
  static const _legacyEndpoint =
      'https://api.github.com/repos/Morfi28i/Awbah/releases/tags/v1.2.1.1';
  static const _releasesEndpoint =
      'https://api.github.com/repos/Morfi28i/Awbah/releases?per_page=25';
  static const _minIntervalMs =
      2 * 60 * 60 * 1000; // check every 2 hours so users get updates promptly
  static const _notifiedKey = 'awbah.notified_update_version';

  static final latest = ValueNotifier<UpdateInfo?>(null);
  static UpdateInfo? _cached;
  static Future<UpdateInfo?>? _inFlight;
  static int _lastProcessCheckMs = 0;

  static bool get isLegacyTrack => _legacyTrack;

  /// Latest canonical package offered to legacy users only through an explicit migration flow.
  static Future<UpdateInfo?> latestAwbahMigration() async {
    try {
      final response = await http
          .get(
            Uri.parse(_releasesEndpoint),
            headers: const {
              'Accept': 'application/vnd.github+json',
              'User-Agent': 'AWBAH/$appVersion',
            },
          )
          .timeout(const Duration(seconds: 8));
      if (response.statusCode != 200) return null;
      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      if (decoded is! List) return null;
      final releases =
          decoded.whereType<Map<String, dynamic>>().where((release) {
            if (release['draft'] == true || release['prerelease'] == true) {
              return false;
            }
            final version = _cleanVersion(
              (release['tag_name'] as String? ?? '').trim(),
            );
            return version.isNotEmpty &&
                !isNewer(_awbahFirstVersion, version) &&
                _hasTrackUniversal(release, 'awbah');
          }).toList()..sort(
            (a, b) => compareVersions(
              _cleanVersion((b['tag_name'] as String? ?? '').trim()),
              _cleanVersion((a['tag_name'] as String? ?? '').trim()),
            ),
          );
      if (releases.isEmpty) return null;
      final release = releases.first;
      final universal = (release['assets'] as List)
          .whereType<Map>()
          .where((asset) => _isTrackUniversalAsset(asset, 'awbah'))
          .first;
      final (sha, size) = assetFacts(universal);
      return UpdateInfo(
        version: _cleanVersion((release['tag_name'] as String? ?? '').trim()),
        notes: (release['body'] as String? ?? '').trim(),
        url: (release['html_url'] as String? ?? '').trim(),
        mobileUniversalUrl: universal['browser_download_url'] as String,
        apkSha256: sha,
        apkSize: size,
      );
    } catch (_) {
      return null;
    }
  }

  /// The APK's address, only if it is one of AWBAH's own releases.
  static Uri checkedApkUrl(UpdateInfo update) {
    final uri = Uri.tryParse(update.mobileUniversalUrl ?? '');
    if (uri == null ||
        uri.scheme != 'https' ||
        uri.host != 'github.com' ||
        !uri.path.startsWith('/Morfi28i/Awbah/releases/download/')) {
      throw const FormatException('Unexpected universal APK download URL.');
    }
    return uri;
  }

  /// SHA-256 and size of a GitHub release asset (null where not published).
  static (String?, int?) assetFacts(Map<dynamic, dynamic> asset) {
    final d = asset['digest'] as String? ?? '';
    final size = asset['size'];
    return (
      RegExp(r'^sha256:([0-9a-fA-F]{64})$').firstMatch(d)?.group(1),
      size is int && size > 0 ? size : null,
    );
  }

  /// Deletes downloaded update APKs that are not newer than [current].
  static Future<void> dropInstalledApks(
    Directory dir, {
    String current = appVersion,
  }) async {
    final name = RegExp(r'AWBAH-(.+)-update\.apk(\.part)?$');
    await for (final e in dir.list()) {
      final v = name.firstMatch(e.path)?.group(1);
      if (e is File && v != null && !isNewer(v, current)) await e.delete();
    }
  }

  static const _watch = MethodChannel('awbah/adhan');

  /// Android: hands the update settings to the background check (UpdateWatch.kt), which asks
  /// GitHub every ~6 h even when AWBAH is closed. Returns the version that job already
  /// notified about, so the app never posts the same update twice.
  static Future<String> syncBackgroundCheck() async {
    if (!OS.android || _legacyTrack) return '';
    try {
      await dropInstalledApks(await getApplicationSupportDirectory());
    } catch (_) {}
    try {
      final s = Settings.I;
      final sp = await SharedPreferences.getInstance();
      final notified = await _watch.invokeMethod<String>('updateWatch', {
        'json': jsonEncode({
          'enabled': s.checkUpdates,
          'version': appVersion,
          'channel': s.updateChannel,
          'dismissed': s.dismissedVersion,
          'notified': sp.getString(_notifiedKey) ?? '',
          'lang': L10n.isEn ? 'en' : 'ar',
        }),
      });
      if (notified != null &&
          notified.isNotEmpty &&
          isNewer(notified, sp.getString(_notifiedKey) ?? '0')) {
        await sp.setString(_notifiedKey, notified);
      }
      return notified ?? '';
    } catch (_) {
      return '';
    }
  }

  static bool get isBetaChannel =>
      !_legacyTrack && Settings.I.updateChannel == 'beta';

  static void resetCache() {
    _cached = null;
    latest.value = null;
    _lastProcessCheckMs = 0;
  }

  /// Evaluates candidate releases from [decoded] for [channel] (`stable` or `beta`).
  static Map<String, dynamic>? pickBestRelease(
    List<dynamic> decoded, {
    required String localVersion,
    required String channel,
  }) {
    final allowBeta = channel == 'beta';
    final candidates =
        decoded.whereType<Map<String, dynamic>>().where((release) {
          if (release['draft'] == true) return false;
          if (!allowBeta && release['prerelease'] == true) return false;
          final candidate = _cleanVersion(
            (release['tag_name'] as String? ?? '').trim(),
            allowPrerelease: allowBeta,
          );
          return candidate.isNotEmpty &&
              !isNewer(_awbahFirstVersion, candidate) &&
              isNewer(candidate, localVersion) &&
              _hasTrackUniversal(release, 'awbah');
        }).toList()..sort(
          (a, b) => compareVersions(
            _cleanVersion(
              (b['tag_name'] as String? ?? '').trim(),
              allowPrerelease: allowBeta,
            ),
            _cleanVersion(
              (a['tag_name'] as String? ?? '').trim(),
              allowPrerelease: allowBeta,
            ),
          ),
        );
    return candidates.isEmpty ? null : candidates.first;
  }

  /// «What's new» for everyone who skipped versions: the notes of every
  /// release newer than [localVersion] up to [remote] (newest first), each
  /// under its own version heading, kept per language so [userNotes] still
  /// picks Arabic or English. Stable users only see stable releases (whose
  /// notes already sum up the betas); beta users see every release between.
  static String cumulativeNotes(
    List<dynamic> releases, {
    required String localVersion,
    required String remote,
    required String channel,
  }) {
    final allowBeta = channel == 'beta';
    final picked = <(String, String)>[];
    for (final r in releases.whereType<Map<String, dynamic>>()) {
      if (r['draft'] == true) continue;
      // Betas count for stable users too: a new Stable's «what's new» carries
      // every beta released between the user's version and that Stable.
      final v = _cleanVersion(
        (r['tag_name'] as String? ?? '').trim(),
        allowPrerelease: true,
      );
      if (v.isEmpty || isNewer(_awbahFirstVersion, v)) continue;
      if (!isNewer(v, localVersion) || isNewer(v, remote)) continue;
      if (!allowBeta && v.contains('-beta') && !isNewer(remote, v)) continue;
      picked.add((v, (r['body'] as String? ?? '').replaceAll('\r\n', '\n')));
    }
    picked.sort((a, b) => compareVersions(b.$1, a.$1));
    if (picked.length <= 1) return picked.isEmpty ? '' : picked.first.$2;
    String section(String body, bool ar) {
      final arTag = RegExp(r'<!--\s*LANG:AR\s*-->', caseSensitive: false);
      final enTag = RegExp(r'<!--\s*LANG:EN\s*-->', caseSensitive: false);
      final a = arTag.firstMatch(body), e = enTag.firstMatch(body);
      var text = body;
      if (a != null || e != null) {
        final pick = (ar ? a : e) ?? (ar ? e : a)!;
        final ends = [
          a,
          e,
          RegExp(r'<!--\s*DEV').firstMatch(body),
        ].where((m) => m != null && m.start > pick.start).map((m) => m!.start);
        text = body.substring(
          pick.end,
          ends.isEmpty ? body.length : ends.reduce((x, y) => x < y ? x : y),
        );
      }
      // the version heading replaces each release's own «What's new» title
      return text
          .split('\n')
          .where((l) => !l.trimLeft().startsWith('#'))
          .join('\n')
          .trim();
    }

    final b = StringBuffer();
    for (final ar in const [true, false]) {
      b.writeln(ar ? '<!-- LANG:AR -->' : '<!-- LANG:EN -->');
      for (final (v, body) in picked) {
        b
          ..writeln('### v$v')
          ..writeln(section(body, ar))
          ..writeln();
      }
    }
    return b.toString().trim();
  }

  /// Checks for a new release and sends a system push notification once per new version.
  static Future<UpdateInfo?> check({
    bool force = false,
    bool notifyUser = true,
  }) {
    final pending = _inFlight;
    if (!force && pending != null) return pending;
    late final Future<UpdateInfo?> request;
    request = _check(force: force, notifyUser: notifyUser).whenComplete(() {
      if (identical(_inFlight, request)) _inFlight = null;
    });
    _inFlight = request;
    return request;
  }

  static Future<UpdateInfo?> _check({
    required bool force,
    required bool notifyUser,
  }) async {
    final s = Settings.I;
    await syncBackgroundCheck();
    if (!force && !s.checkUpdates) return null;
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    // Throttle only inside this running process. A cold launch must always check once,
    // even when the previous process checked less than two hours ago.
    if (!force &&
        _lastProcessCheckMs > 0 &&
        nowMs - _lastProcessCheckMs < _minIntervalMs) {
      final v = _cached?.version == s.dismissedVersion ? null : _cached;
      latest.value = v;
      return v;
    }

    _lastProcessCheckMs = nowMs;
    s.lastUpdateCheck = nowMs;
    await s.save();

    try {
      if (_legacyTrack && !isNewer(_legacyFinalVersion, appVersion)) {
        latest.value = null;
        _cached = null;
        return null;
      }
      final res = await http
          .get(
            Uri.parse(_legacyTrack ? _legacyEndpoint : _releasesEndpoint),
            headers: const {
              'Accept': 'application/vnd.github+json',
              'User-Agent': 'AWBAH/$appVersion',
            },
          )
          .timeout(const Duration(seconds: 8));
      if (res.statusCode != 200) return null;
      final decoded = jsonDecode(utf8.decode(res.bodyBytes));
      Map<String, dynamic> j;
      if (_legacyTrack) {
        if (decoded is! Map<String, dynamic> ||
            decoded['draft'] == true ||
            decoded['prerelease'] == true ||
            !_hasTrackUniversal(decoded, 'legacy')) {
          return null;
        }
        j = decoded;
      } else {
        if (decoded is! List) return null;
        final best = pickBestRelease(
          decoded,
          localVersion: appVersion,
          channel: s.updateChannel,
        );
        if (best == null) return null;
        j = best;
      }
      final includeBeta = !_legacyTrack && s.updateChannel == 'beta';
      final rawTag = (j['tag_name'] as String? ?? '').trim();
      final remote = _cleanVersion(rawTag, allowPrerelease: includeBeta);
      if (remote.isEmpty || !isNewer(remote, appVersion)) return null;
      if (!force && remote == s.dismissedVersion) return null;

      final url =
          (j['html_url'] as String? ??
                  'https://github.com/Morfi28i/Awbah/releases')
              .trim();
      var body = (j['body'] as String? ?? '').trim();
      if (!_legacyTrack && decoded is List) {
        final all = cumulativeNotes(
          decoded,
          localVersion: appVersion,
          remote: remote,
          channel: s.updateChannel,
        );
        if (all.isNotEmpty) body = all;
      }

      String? arm64;
      String? universal;
      String? sha;
      int? size;
      String? watch;
      String? ipa;
      final assets = j['assets'];
      if (assets is List) {
        for (final item in assets) {
          if (item is! Map) continue;
          final name = (item['name'] as String? ?? '').toLowerCase();
          final dl = (item['browser_download_url'] as String? ?? '').trim();
          if (dl.isEmpty) continue;
          final expectedTrack = _legacyTrack ? 'legacy' : 'awbah';
          if (name.contains(expectedTrack) &&
              name.contains('arm64') &&
              name.endsWith('.apk')) {
            arm64 = dl;
          }
          if (_isTrackUniversalAsset(item, expectedTrack)) {
            if (universal == null || name.contains('universal')) {
              universal = dl;
              (sha, size) = assetFacts(item);
            }
          }
          if (_legacyTrack &&
              name.contains('legacy') &&
              name.contains('watch') &&
              name.endsWith('.apk')) {
            watch = dl;
          }
          if (!_legacyTrack &&
              name.contains('awbah') &&
              name.endsWith('.ipa')) {
            ipa = dl;
          }
        }
      }

      final info = UpdateInfo(
        version: remote,
        notes: body,
        url: url,
        prerelease: j['prerelease'] == true || remote.contains('-beta'),
        mobileArm64Url: arm64,
        mobileUniversalUrl: universal,
        watchApkUrl: watch,
        iosIpaUrl: ipa,
        apkSha256: sha,
        apkSize: size,
      );
      _cached = info;
      latest.value = info;

      if (notifyUser && s.checkUpdates) {
        final sp = await SharedPreferences.getInstance();
        if (sp.getString(_notifiedKey) != remote) {
          final posted = await Notify.notifyUpdate(remote, body);
          if (posted) await sp.setString(_notifiedKey, remote);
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
    await syncBackgroundCheck();
  }

  static String _cleanVersion(String tag, {bool allowPrerelease = false}) {
    final pattern = allowPrerelease
        ? r'^v?(\d+\.\d+\.\d+(?:\.\d+)?(?:-beta(?:\.\d+)?)?)$'
        : r'^v?(\d+\.\d+\.\d+(?:\.\d+)?)$';
    final m = RegExp(pattern).firstMatch(tag.trim());
    return m?.group(1) ?? '';
  }

  static bool _hasTrackUniversal(Map<String, dynamic> release, String track) {
    final assets = release['assets'];
    if (assets is! List) return false;
    return assets.whereType<Map>().any(
      (asset) => _isTrackUniversalAsset(asset, track),
    );
  }

  static bool _isTrackUniversalAsset(Map asset, String track) {
    final name = (asset['name'] as String? ?? '').toLowerCase();
    final rawUrl = (asset['browser_download_url'] as String? ?? '').trim();
    final uri = Uri.tryParse(rawUrl);
    final isMobileApk =
        name.contains('universal') ||
        (name.contains('phone') &&
            !name.contains('watch') &&
            !name.contains('wearos'));
    return name.contains(track) &&
        isMobileApk &&
        name.endsWith('.apk') &&
        uri != null &&
        uri.scheme == 'https' &&
        uri.host == 'github.com' &&
        uri.path.startsWith('/Morfi28i/Awbah/releases/download/');
  }

  /// True when semver [remote] is strictly greater than [local] (supports `-beta.N`).
  static bool isNewer(String remote, String local) {
    return compareVersions(remote, local) > 0;
  }

  static int compareVersions(String remote, String local) {
    (List<int>, bool, int) parse(String v) {
      final clean = _cleanVersion(v, allowPrerelease: true);
      final dash = clean.indexOf('-beta');
      final numStr = dash >= 0 ? clean.substring(0, dash) : clean;
      final nums = numStr
          .split('.')
          .where((e) => e.isNotEmpty)
          .map((e) => int.tryParse(e) ?? 0)
          .toList();
      final isBeta = dash >= 0;
      var betaNum = 0;
      if (isBeta) {
        final tail = clean.substring(dash + 5).replaceFirst('.', '');
        betaNum = int.tryParse(tail) ?? 0;
      }
      return (nums, isBeta, betaNum);
    }

    final (r, rBeta, rBetaN) = parse(remote);
    final (l, lBeta, lBetaN) = parse(local);
    final n = r.length > l.length ? r.length : l.length;
    for (var i = 0; i < n; i++) {
      final rv = i < r.length ? r[i] : 0;
      final lv = i < l.length ? l[i] : 0;
      if (rv != lv) return rv.compareTo(lv);
    }
    // Same base numeric tuple: stable > beta, and beta.N > beta.M
    if (rBeta != lBeta) return rBeta ? -1 : 1;
    return rBetaN.compareTo(lBetaN);
  }
}

/// Opens a rich Liquid Glass sheet displaying the new version changelog and direct platform download buttons.
Future<void> showUpdateSheet(
  BuildContext context,
  UpdateInfo u, {
  bool migration = false,
}) {
  Future<void> launchUrlStr(String target) async {
    try {
      await launchUrl(Uri.parse(target), mode: LaunchMode.externalApplication);
    } catch (_) {}
  }

  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) {
      final job = UpdateJob.I;
      unawaited(job.look(u));
      return ListenableBuilder(
        listenable: job,
        builder: (ctx, _) => Sheet(
          padding: EdgeInsets.fromLTRB(
            20,
            12,
            20,
            20 + MediaQuery.paddingOf(ctx).bottom,
          ),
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
                            migration
                                ? 'نسخة أوبة الجديدة · v${u.version}'
                                : u.prerelease
                                ? 'نسخة بيتا تجريبية · v${u.version}'
                                : 'تحديث جديد متاح · v${u.version}',
                            migration
                                ? 'New AWBAH app · v${u.version}'
                                : u.prerelease
                                ? 'Beta Prerelease · v${u.version}'
                                : 'New Update Available · v${u.version}',
                          ),
                          style: SK.t(17.5, w: FontWeight.w600),
                        ),
                        Text(
                          L10n.tr(
                            migration
                                ? 'سيُثبّت كتطبيق منفصل؛ بيانات النسخة القديمة لا تنتقل تلقائيًا.'
                                : 'نزّل أحدث إصدار من أَوْبَة مباشرةً بدون فقدان بياناتك',
                            migration
                                ? 'This installs as a separate app; old app data is not transferred automatically.'
                                : 'Install directly over your current app without losing data',
                          ),
                          style: SK.t(12, c: SK.text3),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if (userNotes(u.notes, ar: !L10n.isEn).isNotEmpty) ...[
                const SizedBox(height: 14),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 220),
                  child: Glass(
                    radius: 18,
                    padding: const EdgeInsets.all(14),
                    child: SingleChildScrollView(
                      child: Text(
                        userNotes(u.notes, ar: !L10n.isEn),
                        style: SK.t(13, c: SK.text2, h: 1.6),
                      ),
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 16),
              if (OS.android)
                _UpdateAction(job: job, info: u)
              else
                PearlButton(
                  OS.ios
                      ? L10n.tr(
                          'تحميل نسخة الأيفون (IPA) مباشرةً',
                          'Download iOS IPA Directly',
                        )
                      : L10n.tr('افتح صفحة الإصدار', 'Open the release page'),
                  onTap: !u.hasDirectDownload
                      ? null
                      : () {
                          Navigator.pop(ctx);
                          launchUrlStr(u.directDownloadUrl);
                        },
                ),
              const SizedBox(height: 10),
            ],
          ),
        ),
      );
    },
  );
}

/// The update sheet's one button, and what is happening under it.
class _UpdateAction extends StatelessWidget {
  const _UpdateAction({required this.job, required this.info});
  final UpdateJob job;
  final UpdateInfo info;

  @override
  Widget build(BuildContext context) {
    final mine = job.version == info.version;
    final stage = mine ? job.stage : UpdateStage.idle;
    final why = mine ? job.trouble : null;
    final busy = mine && job.busy;
    final pct = (job.progress * 100).floor();
    final mb = info.apkSize == null ? null : (info.apkSize! / 1e6).round();
    String n(int x) => L10n.isEn ? '$x' : uiDigits(x);
    final label = !info.hasDirectDownload
        ? L10n.tr('الملف لسه بيترفع', 'The file is still uploading')
        : switch (stage) {
            UpdateStage.permission => L10n.tr('ثانية…', 'One moment…'),
            UpdateStage.downloading => L10n.tr(
              'بينزّل… ${n(pct)}٪',
              'Downloading… $pct%',
            ),
            UpdateStage.checking => L10n.tr(
              'بنتأكد من الملف…',
              'Checking the file…',
            ),
            UpdateStage.installing ||
            UpdateStage.ready => L10n.tr('ثبّت التحديث', 'Install the update'),
            UpdateStage.idle when why == UpdateTrouble.network => L10n.tr(
              'كمّل التنزيل',
              'Carry on downloading',
            ),
            UpdateStage.idle => L10n.tr(
              mb == null ? 'نزّل وثبّت' : 'نزّل وثبّت (${n(mb)} ميجا)',
              mb == null
                  ? 'Download and install'
                  : 'Download and install ($mb MB)',
            ),
          };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PearlButton(
          label,
          onTap: !info.hasDirectDownload || why == UpdateTrouble.older
              ? null
              : busy
              ? () {}
              : () => job.run(info),
        ),
        if (busy) ...[
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: LinearProgressIndicator(
              value: stage == UpdateStage.downloading && job.progress > 0
                  ? job.progress
                  : null,
              minHeight: 4,
              color: SK.candle,
              backgroundColor: SK.glassBorder,
            ),
          ),
        ],
        const SizedBox(height: 8),
        Text(
          why?.message ??
              (stage == UpdateStage.ready || stage == UpdateStage.installing
                  ? L10n.tr(
                      'الملف في مجلد التنزيلات، وهيتمسح لوحده بعد التثبيت.',
                      'The file is in your Downloads folder and is removed by itself after installing.',
                    )
                  : L10n.tr(
                      'بينزل في مجلد التنزيلات ويتمسح لوحده بعد التثبيت. تقدر تقفل الشاشة دي وهو بينزّل.',
                      'It goes to your Downloads folder and is removed after installing. You can close this sheet meanwhile.',
                    )),
          textAlign: TextAlign.center,
          style: SK.t(11.5, c: why == null ? SK.text2 : SK.pearl, h: 1.5),
        ),
        if (why != null && why.canOpenFile && stage == UpdateStage.ready) ...[
          const SizedBox(height: 8),
          Center(
            child: TextButton(
              onPressed: job.openFile,
              child: Text(
                L10n.tr('افتح الملف من التنزيلات', 'Open the file'),
                style: SK.t(13, w: FontWeight.w600, c: SK.candle),
              ),
            ),
          ),
        ],
      ],
    );
  }
}
