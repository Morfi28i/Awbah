import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../data/l10n.dart';
import '../data/settings.dart';
import 'local_backup.dart';
import 'os.dart';

/// Optional Google Drive copy of the same backup JSON the device file uses.
///
/// Privacy: AWBAH asks only for `drive.appdata` — a hidden folder that belongs
/// to AWBAH alone. The app cannot see any other file in the user's Drive, and
/// there is no AWBAH server: the phone talks to Google directly.
/// The whole feature is hidden until the OAuth client IDs are compiled in:
///   --dart-define=AWBAH_GOOGLE_WEB_CLIENT_ID=…apps.googleusercontent.com
///   --dart-define=AWBAH_GOOGLE_IOS_CLIENT_ID=…apps.googleusercontent.com
class DriveBackup extends ChangeNotifier {
  static final I = DriveBackup._();
  DriveBackup._();

  // A public OAuth *client ID* (never the secret): baked in so every build
  // (local, CI, web) offers Google sign-in; a --dart-define still overrides it.
  static const webClientId = String.fromEnvironment(
    'AWBAH_GOOGLE_WEB_CLIENT_ID',
    defaultValue:
        '103200137243-03tlce8iu5rvt9bhjqdo8atamtmge77q.apps.googleusercontent.com',
  );
  static const iosClientId = String.fromEnvironment(
    'AWBAH_GOOGLE_IOS_CLIENT_ID',
    // public iOS client of the AWBAH Cloud project (matches Info.plist
    // GIDClientID + reversed URL scheme) — not a secret
    defaultValue:
        '103200137243-vqrstjiclpqlld9eahst7p9vsg58rlv3.apps.googleusercontent.com',
  );
  static const _scopes = ['https://www.googleapis.com/auth/drive.appdata'];
  static const _fileName = 'awbah-backup.json';
  static const _api = 'https://www.googleapis.com';

  /// Drive is offered only on a build that carries the OAuth client for this platform.
  static bool get available =>
      webClientId.isNotEmpty &&
      (!OS.ios || iosClientId.isNotEmpty) &&
      (kIsWeb || OS.android || OS.ios);

  bool busy = false;
  bool linked = false;
  bool lastRestoreFoundBackup = false;
  String? accountEmail;
  String? accountName;
  String? accountPhotoUrl;
  DateTime? lastSync;
  String? error;
  bool _ready = false;
  Future<void>? _initing;

  String get displayAccount =>
      (accountName?.trim().isNotEmpty == true ? accountName! : accountEmail) ??
      '';

  /// Safe to call from many places at once: GoogleSignIn.initialize() must
  /// run exactly once, so concurrent callers share the same in-flight Future.
  Future<void> init() {
    if (!available || _ready) return Future.value();
    return _initing ??= _init().whenComplete(() {
      if (!_ready) _initing = null; // allow a retry after a failure
    });
  }

  Future<void> _init() async {
    try {
      await GoogleSignIn.instance.initialize(
        clientId: OS.ios ? iosClientId : (kIsWeb ? webClientId : null),
        serverClientId: OS.android ? webClientId : null,
      );
      _ready = true;
      final sp = await SharedPreferences.getInstance();
      linked = sp.getBool('drive.linked') ?? false;
      accountEmail = sp.getString('drive.email');
      accountName = sp.getString('drive.name');
      accountPhotoUrl = sp.getString('drive.photo');
      final t = sp.getString('drive.last');
      lastSync = t == null ? null : DateTime.tryParse(t);
      notifyListeners();
    } catch (e) {
      debugPrint('DriveBackup.init: $e');
    }
  }

  Future<Map<String, String>> _headers({required bool interactive}) async {
    await init();
    final client = GoogleSignIn.instance.authorizationClient;
    final h = await client.authorizationHeaders(
      _scopes,
      promptIfNecessary: interactive,
    );
    if (h == null) throw const _NeedsConsent();
    return h;
  }

  Future<String?> _findFile(Map<String, String> h) async {
    final uri = Uri.parse('$_api/drive/v3/files').replace(
      queryParameters: {
        'spaces': 'appDataFolder',
        'q': "name = '$_fileName' and trashed = false",
        'fields': 'files(id, modifiedTime)',
        'pageSize': '1',
      },
    );
    final r = await http
        .get(uri, headers: h)
        .timeout(const Duration(seconds: 20));
    _check(r);
    final files =
        (jsonDecode(r.body) as Map<String, dynamic>)['files'] as List? ??
        const [];
    return files.isEmpty ? null : (files.first as Map)['id'] as String?;
  }

  Future<void> _authenticateAccount({bool includeDriveHint = false}) async {
    GoogleSignInAccount? acct;
    if (GoogleSignIn.instance.supportsAuthenticate()) {
      acct = await GoogleSignIn.instance.authenticate(
        scopeHint: includeDriveHint ? _scopes : const <String>[],
      );
    } else {
      final attempt = GoogleSignIn.instance.attemptLightweightAuthentication();
      if (attempt != null) {
        try {
          acct = await attempt;
        } catch (_) {}
      }
    }
    if (acct != null) {
      await _saveIdentity(
        email: acct.email,
        name: acct.displayName,
        photoUrl: acct.photoUrl,
      );
      if (Settings.I.name.trim().isEmpty &&
          (accountName ?? '').trim().isNotEmpty) {
        Settings.I.name = accountName!.trim();
        await Settings.I.save();
      }
      await _syncGoogleAvatar(acct.photoUrl);
    }
  }

  Future<void> _syncGoogleAvatar(String? url) async {
    if (kIsWeb || url == null || url.trim().isEmpty) return;
    if ((LocalBackup.I.profilePhoto ?? '').isNotEmpty) return;
    try {
      final res = await http
          .get(Uri.parse(url.trim()))
          .timeout(const Duration(seconds: 12));
      if (res.statusCode == 200 &&
          res.bodyBytes.isNotEmpty &&
          res.bodyBytes.length <= 2 * 1024 * 1024) {
        await LocalBackup.I.setProfilePhoto(res.bodyBytes, extension: 'jpg');
      }
    } catch (_) {}
  }

  Future<void> _uploadBackupWithHeaders(Map<String, String> h) async {
    final payload = await LocalBackup.I.buildBackup();
    final id = await _findFile(h);
    const boundary = 'awbah-backup-boundary';
    final meta = id == null
        ? {
            'name': _fileName,
            'parents': ['appDataFolder'],
          }
        : {'name': _fileName};
    final body =
        '--$boundary\r\n'
        'Content-Type: application/json; charset=UTF-8\r\n\r\n'
        '${jsonEncode(meta)}\r\n'
        '--$boundary\r\n'
        'Content-Type: application/json\r\n\r\n'
        '${jsonEncode(payload)}\r\n'
        '--$boundary--';
    final uri = Uri.parse(
      id == null
          ? '$_api/upload/drive/v3/files?uploadType=multipart'
          : '$_api/upload/drive/v3/files/$id?uploadType=multipart',
    );
    final headers = {
      ...h,
      'Content-Type': 'multipart/related; boundary=$boundary',
    };
    final r =
        await (id == null
                ? http.post(uri, headers: headers, body: utf8.encode(body))
                : http.patch(uri, headers: headers, body: utf8.encode(body)))
            .timeout(const Duration(seconds: 60));
    _check(r);
  }

  /// Uploads the current backup, replacing the previous Drive copy.
  Future<bool> backup() => _run(() async {
    await init();
    if (!linked || (accountEmail ?? '').trim().isEmpty) {
      await _authenticateAccount();
    }
    final h = await _headers(interactive: true);
    await _uploadBackupWithHeaders(h);
    await _mark();
    return true;
  });

  /// One-tap Google Sign-In: authenticates Google account, syncs profile name & photo,
  /// and automatically restores an existing Drive backup or uploads the current local data.
  Future<bool> signIn({
    bool restoreIfPresent = true,
    bool backupIfMissing = true,
  }) => _run(() async {
    await init();
    lastRestoreFoundBackup = false;
    await _authenticateAccount(includeDriveHint: restoreIfPresent);
    final signedIn =
        (accountEmail ?? '').trim().isNotEmpty ||
        (accountName ?? '').trim().isNotEmpty;
    if (signedIn) {
      await _mark(syncNow: false);
    }

    try {
      final h = await _headers(interactive: restoreIfPresent);
      final id = await _findFile(h);
      var synced = false;
      if (restoreIfPresent && id != null) {
        final r = await http
            .get(Uri.parse('$_api/drive/v3/files/$id?alt=media'), headers: h)
            .timeout(const Duration(seconds: 60));
        _check(r);
        final decoded = jsonDecode(utf8.decode(r.bodyBytes));
        if (decoded is Map<String, dynamic> && decoded['app'] == 'AWBAH') {
          await LocalBackup.I.restoreBackup(decoded);
          lastRestoreFoundBackup = true;
          synced = true;
        }
      } else if (backupIfMissing) {
        await _uploadBackupWithHeaders(h);
        synced = true;
      }
      await _mark(syncNow: synced);
    } on _NeedsConsent {
      if (!signedIn) rethrow;
    } on GoogleSignInException catch (e) {
      debugPrint('DriveBackup (optional Drive scope): ${e.code} ${e.description}');
      if (!signedIn) rethrow;
    } catch (e) {
      debugPrint('DriveBackup (optional Drive sync): $e');
      if (!signedIn) rethrow;
    }
    return true;
  });

  /// Downloads the Drive copy and applies it. Returns false when none exists.
  Future<bool> restore() => _run(() async {
    await init();
    if (!linked || (accountEmail ?? '').trim().isEmpty) {
      await _authenticateAccount();
    }
    final h = await _headers(interactive: true);
    final id = await _findFile(h);
    if (id == null) {
      error = L10n.tr('مفيش نسخة على Drive لسه.', 'No backup on Drive yet.');
      return false;
    }
    final r = await http
        .get(Uri.parse('$_api/drive/v3/files/$id?alt=media'), headers: h)
        .timeout(const Duration(seconds: 60));
    _check(r);
    final decoded = jsonDecode(utf8.decode(r.bodyBytes));
    if (decoded is! Map<String, dynamic> || decoded['app'] != 'AWBAH') {
      throw const FormatException('Not an AWBAH backup');
    }
    await LocalBackup.I.restoreBackup(decoded);
    lastRestoreFoundBackup = true;
    await _mark();
    return true;
  });

  /// Forgets the Google link on this device (the Drive copy stays until the
  /// user removes AWBAH from their Google account's connected apps).
  Future<void> unlink() async {
    try {
      await init();
      await GoogleSignIn.instance.disconnect();
    } catch (_) {}
    final sp = await SharedPreferences.getInstance();
    await sp.remove('drive.linked');
    await sp.remove('drive.last');
    await sp.remove('drive.email');
    await sp.remove('drive.name');
    await sp.remove('drive.photo');
    linked = false;
    lastRestoreFoundBackup = false;
    accountEmail = null;
    accountName = null;
    accountPhotoUrl = null;
    lastSync = null;
    error = null;
    notifyListeners();
  }

  Future<void> _saveIdentity({
    String? email,
    String? name,
    String? photoUrl,
  }) async {
    final sp = await SharedPreferences.getInstance();
    if (email != null && email.trim().isNotEmpty) {
      accountEmail = email.trim();
      await sp.setString('drive.email', accountEmail!);
    }
    if (name != null && name.trim().isNotEmpty) {
      accountName = name.trim();
      await sp.setString('drive.name', accountName!);
    }
    if (photoUrl != null && photoUrl.trim().isNotEmpty) {
      accountPhotoUrl = photoUrl.trim();
      await sp.setString('drive.photo', accountPhotoUrl!);
    }
  }

  Future<void> _mark({bool syncNow = true}) async {
    final sp = await SharedPreferences.getInstance();
    linked = true;
    await sp.setBool('drive.linked', true);
    if (syncNow) {
      lastSync = DateTime.now();
      await sp.setString('drive.last', lastSync!.toIso8601String());
    }
  }

  Future<bool> _run(Future<bool> Function() job) async {
    if (busy) return false;
    busy = true;
    error = null;
    notifyListeners();
    try {
      return await job();
    } on _DriveDisabled {
      error = L10n.tr(
        'خدمة Drive لسه بتتفعّل لأوبة، جرّب كمان شوية.',
        'Drive is still being switched on for AWBAH. Try again shortly.',
      );
      return false;
    } on _NeedsConsent {
      error = L10n.tr(
        'محتاج توافق على الوصول لـ Drive الأول.',
        'Please allow Drive access first.',
      );
      return false;
    } on GoogleSignInException catch (e) {
      debugPrint('DriveBackup: ${e.code} ${e.description}');
      final desc = (e.description ?? '').toLowerCase();
      if (e.code == GoogleSignInExceptionCode.clientConfigurationError ||
          e.code == GoogleSignInExceptionCode.providerConfigurationError ||
          desc.contains('access_denied') ||
          desc.contains('verified') ||
          desc.contains('developer')) {
        error = L10n.tr(
          'تسجيل Google متوقف مؤقتًا لحين اعتماد شاشة الموافقة في Google Cloud.',
          'Google Sign-In is waiting for OAuth consent publishing in Google Cloud.',
        );
      } else {
        error =
            const {
                  GoogleSignInExceptionCode.canceled,
                  GoogleSignInExceptionCode.interrupted,
                }.contains(e.code) ||
                desc.contains('cancel')
            ? L10n.tr('اتلغى تسجيل الدخول.', 'Sign-in was cancelled.')
            : L10n.tr(
                'تعذّر الاتصال بحساب Google.',
                'Could not reach your Google account.',
              );
      }
      return false;
    } on FormatException {
      error = L10n.tr(
        'النسخة اللي على Drive مش سليمة.',
        'The Drive backup is not valid.',
      );
      return false;
    } catch (e) {
      debugPrint('DriveBackup: $e');
      error = L10n.tr(
        'تعذّر الاتصال بـ Drive. اتأكد من الإنترنت وجرّب تاني.',
        'Could not reach Drive. Check your connection and try again.',
      );
      return false;
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  static void _check(http.Response r) {
    if (r.statusCode == 403 &&
        (r.body.contains('accessNotConfigured') ||
            r.body.contains('SERVICE_DISABLED'))) {
      throw const _DriveDisabled();
    }
    if (r.statusCode == 401 || r.statusCode == 403) throw const _NeedsConsent();
    if (r.statusCode < 200 || r.statusCode >= 300) {
      throw http.ClientException('Drive ${r.statusCode}');
    }
  }
}

class _NeedsConsent implements Exception {
  const _NeedsConsent();
}

/// Drive API switched off for the Cloud project (403 accessNotConfigured):
/// the user can't fix this by granting access, so say what is really wrong.
class _DriveDisabled implements Exception {
  const _DriveDisabled();
}
