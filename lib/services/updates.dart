import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/l10n.dart';
import '../data/settings.dart';
import '../screens/about.dart';
import '../theme.dart';
import '../widgets/ico.dart';
import 'notify.dart';
import 'release_notes.dart';
import 'os.dart';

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
  });

  final String version;
  final String notes;
  final String url;
  final bool prerelease;
  final String? mobileArm64Url;
  final String? mobileUniversalUrl;
  final String? watchApkUrl;
  final String? iosIpaUrl;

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
  static const _files = MethodChannel('awbah/files');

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
          .map((asset) => asset['browser_download_url'] as String)
          .first;
      return UpdateInfo(
        version: _cleanVersion((release['tag_name'] as String? ?? '').trim()),
        notes: (release['body'] as String? ?? '').trim(),
        url: (release['html_url'] as String? ?? '').trim(),
        mobileUniversalUrl: universal,
      );
    } catch (_) {
      return null;
    }
  }

  /// Downloads an Android APK into the app's private storage so GitHub and the browser stay closed.
  static Future<File> downloadAndroidUpdate(
    UpdateInfo update, {
    void Function(double)? onProgress,
  }) async {
    if (!OS.android) throw UnsupportedError('APK updates require Android.');
    final downloadUrl = update.mobileUniversalUrl;
    if (downloadUrl == null || downloadUrl.isEmpty) {
      throw StateError(
        'No universal Android APK is available for this release.',
      );
    }
    final uri = Uri.tryParse(downloadUrl);
    if (uri == null ||
        uri.scheme != 'https' ||
        uri.host != 'github.com' ||
        !uri.path.startsWith('/Morfi28i/Awbah/releases/download/')) {
      throw const FormatException('Unexpected universal APK download URL.');
    }
    final dir = await getApplicationSupportDirectory();
    final safeVer = update.version.replaceAll(RegExp(r'[^0-9A-Za-z._-]'), '');
    final file = File('${dir.path}/AWBAH-$safeVer-update.apk');
    if (await file.exists() && await file.length() > 10 * 1024 * 1024) {
      onProgress?.call(1);
      return file;
    }

    final partial = File('${file.path}.part');
    final client = http.Client();
    try {
      final request = http.Request('GET', uri)
        ..headers['User-Agent'] = 'AWBAH/$appVersion';
      final response = await client
          .send(request)
          .timeout(const Duration(seconds: 30));
      if (response.statusCode != 200) {
        throw HttpException(
          'APK download returned HTTP ${response.statusCode}.',
        );
      }
      final sink = partial.openWrite();
      var received = 0;
      try {
        await for (final chunk in response.stream.timeout(
          const Duration(seconds: 45),
        )) {
          sink.add(chunk);
          received += chunk.length;
          final total = response.contentLength;
          if (total != null && total > 0) onProgress?.call(received / total);
        }
        await sink.flush();
        await sink.close();
      } catch (_) {
        await sink.close();
        rethrow;
      }
      if (await partial.length() < 10 * 1024 * 1024) {
        throw const FormatException(
          'Downloaded update is too small to be a valid APK.',
        );
      }
      if (await file.exists()) await file.delete();
      return await partial.rename(file.path);
    } catch (_) {
      if (await partial.exists()) await partial.delete();
      rethrow;
    } finally {
      client.close();
    }
  }

  /// Starts Android's package installer for the downloaded APK; the OS displays its required confirmation.
  static Future<bool> installDownloadedAndroidUpdate(File file) async =>
      await _files.invokeMethod<bool>('installApk', {'path': file.path}) ??
      false;

  static const _watch = MethodChannel('awbah/adhan');

  /// Android: hands the update settings to the background check (UpdateWatch.kt), which asks
  /// GitHub every ~6 h even when AWBAH is closed. Returns the version that job already
  /// notified about, so the app never posts the same update twice.
  static Future<String> syncBackgroundCheck() async {
    if (!OS.android || _legacyTrack) return '';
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
      var downloading = false;
      double? downloadProgress;
      File? downloadedApk;
      String? downloadStatus;

      Future<void> downloadOrInstall(StateSetter setSheetState) async {
        if (downloadedApk != null) {
          try {
            final started = await UpdateChecker.installDownloadedAndroidUpdate(
              downloadedApk!,
            );
            if (!started && ctx.mounted) {
              setSheetState(
                () => downloadStatus = L10n.tr(
                  'تم تنزيل التحديث. اسمح لأوبة بالتثبيت من هذا المصدر ثم اضغط تثبيت مرة أخرى.',
                  'The update is downloaded. Allow AWBAH to install apps from this source, then tap Install again.',
                ),
              );
            }
          } catch (_) {
            if (ctx.mounted) {
              setSheetState(
                () => downloadStatus = L10n.tr(
                  'تعذر بدء التثبيت. حاول تثبيت الملف الذي تم تنزيله.',
                  'Could not start the installer. Try opening the downloaded APK again.',
                ),
              );
            }
          }
          return;
        }
        setSheetState(() {
          downloading = true;
          downloadProgress = 0;
          downloadStatus = null;
        });
        try {
          final file = await UpdateChecker.downloadAndroidUpdate(
            u,
            onProgress: (value) {
              if (ctx.mounted) setSheetState(() => downloadProgress = value);
            },
          );
          if (!ctx.mounted) return;
          setSheetState(() {
            downloadedApk = file;
            downloading = false;
            downloadProgress = 1;
            downloadStatus = L10n.tr(
              'اكتمل التنزيل. جاري فتح مثبت أندرويد.',
              'Download complete. Opening the Android installer.',
            );
          });
          final started = await UpdateChecker.installDownloadedAndroidUpdate(
            file,
          );
          if (!started && ctx.mounted) {
            setSheetState(
              () => downloadStatus = L10n.tr(
                'تم تنزيل التحديث. اسمح لأوبة بالتثبيت من هذا المصدر ثم اضغط تثبيت مرة أخرى.',
                'The update is downloaded. Allow AWBAH to install apps from this source, then tap Install again.',
              ),
            );
          }
        } catch (_) {
          if (ctx.mounted) {
            setSheetState(() {
              downloading = false;
              downloadStatus = L10n.tr(
                'تعذر تنزيل التحديث. تحقق من اتصال الإنترنت وحاول مرة أخرى.',
                'Could not download the update. Check your connection and try again.',
              );
            });
          }
        }
      }

      return StatefulBuilder(
        builder: (ctx, setSheetState) => Sheet(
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
              PearlButton(
                OS.ios
                    ? L10n.tr(
                        'تحميل نسخة الأيفون (IPA) مباشرةً',
                        'Download iOS IPA Directly',
                      )
                    : L10n.tr(
                        downloadedApk == null && u.hasDirectDownload
                            ? 'تنزيل Universal وتثبيتها من داخل أوبة'
                            : downloadedApk == null
                            ? 'نسخة Universal غير متاحة حاليًا'
                            : 'تثبيت التحديث الآن',
                        downloadedApk == null && u.hasDirectDownload
                            ? 'Download Universal APK in AWBAH'
                            : downloadedApk == null
                            ? 'Universal APK is not available yet'
                            : 'Install Update Now',
                      ),
                onTap: !u.hasDirectDownload
                    ? null
                    : downloading
                    ? () {}
                    : OS.android
                    ? () => downloadOrInstall(setSheetState)
                    : () {
                        Navigator.pop(ctx);
                        launchUrlStr(u.directDownloadUrl);
                      },
              ),
              if (downloading) ...[
                const SizedBox(height: 10),
                LinearProgressIndicator(
                  value: downloadProgress,
                  color: SK.candle,
                  backgroundColor: SK.glassBorder,
                ),
                const SizedBox(height: 5),
                Text(
                  downloadProgress == null || downloadProgress == 0
                      ? L10n.tr(
                          'جارٍ تنزيل التحديث داخل أوبة…',
                          'Downloading the update in AWBAH…',
                        )
                      : L10n.tr(
                          'جارٍ تنزيل التحديث · ${(downloadProgress! * 100).round()}٪',
                          'Downloading update · ${(downloadProgress! * 100).round()}%',
                        ),
                  textAlign: TextAlign.center,
                  style: SK.t(11.5, c: SK.text2),
                ),
              ],
              if (downloadStatus != null) ...[
                const SizedBox(height: 8),
                Text(
                  downloadStatus!,
                  textAlign: TextAlign.center,
                  style: SK.t(11.5, c: SK.text2, h: 1.5),
                ),
              ],
              const SizedBox(height: 10),
            ],
          ),
        ),
      );
    },
  );
}
