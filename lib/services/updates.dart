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
    if (Platform.isAndroid) return mobileUniversalUrl ?? mobileArm64Url ?? url;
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
  static Future<UpdateInfo?>? _inFlight;
  static int _lastProcessCheckMs = 0;
  static const _files = MethodChannel('sakina/files');

  /// Downloads an Android APK into the app's private storage so GitHub and the browser stay closed.
  static Future<File> downloadAndroidUpdate(
    UpdateInfo update, {
    void Function(double)? onProgress,
  }) async {
    if (!Platform.isAndroid)
      throw UnsupportedError('APK updates require Android.');
    final dir = await getApplicationSupportDirectory();
    final file = File('${dir.path}/AWBAH-${update.version}-update.apk');
    if (await file.exists() && await file.length() > 10 * 1024 * 1024) {
      onProgress?.call(1);
      return file;
    }

    final partial = File('${file.path}.part');
    final client = http.Client();
    try {
      final request = http.Request('GET', Uri.parse(update.directDownloadUrl))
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
      final res = await http
          .get(
            Uri.parse(_endpoint),
            headers: const {
              'Accept': 'application/vnd.github+json',
              'User-Agent': 'AWBAH/$appVersion',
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
            if (ctx.mounted)
              setSheetState(
                () => downloadStatus = L10n.tr(
                  'تعذر بدء التثبيت. حاول تثبيت الملف الذي تم تنزيله.',
                  'Could not start the installer. Try opening the downloaded APK again.',
                ),
              );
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
            downloadStatus = 'اكتمل التنزيل. جاري فتح مثبت أندرويد.';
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
                      child: Text(
                        u.notes,
                        style: SK.t(13, c: SK.text2, h: 1.6),
                      ),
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
                        downloadedApk == null
                            ? 'تنزيل Universal وتثبيتها من داخل أوبة'
                            : 'تثبيت التحديث الآن',
                        downloadedApk == null
                            ? 'Download Universal APK in AWBAH'
                            : 'Install Update Now',
                      ),
                onTap: downloading
                    ? () {}
                    : Platform.isAndroid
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
    },
  );
}
