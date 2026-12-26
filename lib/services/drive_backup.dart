import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../data/l10n.dart';
import '../data/quran.dart';
import '../data/settings.dart';
import 'local_backup.dart';
import 'os.dart';

/// Optional Google Drive copy of the same backup JSON the device file uses.
///
/// Privacy: AWBAH asks only for `drive.appdata` — a hidden folder that belongs
/// to AWBAH alone. The app cannot see any other file in the user's Drive, and
/// there is no AWBAH server: the phone talks to Google directly.
/// The OAuth client IDs are built in; to use others:
///   --dart-define=AWBAH_GOOGLE_WEB_CLIENT_ID=…apps.googleusercontent.com
///   --dart-define=AWBAH_GOOGLE_IOS_CLIENT_ID=…apps.googleusercontent.com
class DriveBackup extends ChangeNotifier {
  static final I = DriveBackup._();
  DriveBackup._();

  // Public OAuth *client IDs* (never the secret), baked in so every build offers
  // Google sign-in. A --dart-define overrides them only when it holds a value:
  // CI passed an empty one while its variables were unset, and that hid sign-in
  // in every published build up to 1.2.7.1.
  static const _webDefine = String.fromEnvironment(
    'AWBAH_GOOGLE_WEB_CLIENT_ID',
  );
  static const _iosDefine = String.fromEnvironment(
    'AWBAH_GOOGLE_IOS_CLIENT_ID',
  );
  static const webClientId = _webDefine != ''
      ? _webDefine
      : '103200137243-03tlce8iu5rvt9bhjqdo8atamtmge77q.apps.googleusercontent.com';
  // matches Info.plist GIDClientID + reversed URL scheme
  static const iosClientId = _iosDefine != ''
      ? _iosDefine
      : '103200137243-vqrstjiclpqlld9eahst7p9vsg58rlv3.apps.googleusercontent.com';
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

  /// T-45: save to Drive by itself a little after anything changes.
  bool autoSync = true;

  /// When the Drive copy found by the last lookup was saved.
  DateTime? remoteModified;
  Timer? _autoTimer;
  bool _listening = false;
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
      autoSync = sp.getBool('drive.auto') ?? true;
      _listen();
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
    if (files.isEmpty) {
      remoteModified = null;
      return null;
    }
    final f = files.first as Map;
    remoteModified = DateTime.tryParse('${f['modifiedTime'] ?? ''}')?.toLocal();
    return f['id'] as String?;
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
        // Sakina-style: we call you by your first name.
        Settings.I.name = accountName!.trim().split(RegExp(r'\s+')).first;
        await Settings.I.save();
      }
      await _syncGoogleAvatar(acct.photoUrl);
    }
  }

  /// The profile takes the Google account's own name and picture.
  Future<void> useGoogleIdentity() async {
    final name = (accountName ?? '').trim();
    if (name.isNotEmpty) {
      Settings.I.name = name;
      await Settings.I.save();
    }
    await _syncGoogleAvatar(accountPhotoUrl, replace: true);
    notifyListeners();
  }

  Future<void> _syncGoogleAvatar(String? url, {bool replace = false}) async {
    if (kIsWeb || url == null || url.trim().isEmpty) return;
    if (!replace && (LocalBackup.I.profilePhoto ?? '').isNotEmpty) return;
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
    final payload = withoutPlace(await LocalBackup.I.buildBackup());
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
  ///
  /// T-45: when a Drive copy exists, [confirmRestore] is asked first (with the
  /// copy's date). Saying no keeps this phone's data and saves it to Drive.
  Future<bool> signIn({
    bool restoreIfPresent = true,
    bool backupIfMissing = true,
    Future<bool> Function(DateTime? savedAt)? confirmRestore,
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
      var restore = restoreIfPresent && id != null;
      if (restore && confirmRestore != null) {
        restore = await confirmRestore(remoteModified);
      }
      if (restore) {
        final r = await http
            .get(Uri.parse('$_api/drive/v3/files/$id?alt=media'), headers: h)
            .timeout(const Duration(seconds: 60));
        _check(r);
        final decoded = jsonDecode(utf8.decode(r.bodyBytes));
        if (decoded is Map<String, dynamic> && decoded['app'] == 'AWBAH') {
          await LocalBackup.I.restoreBackup(
            await withPlaceOfThisPhone(decoded),
          );
          lastRestoreFoundBackup = true;
          synced = true;
        }
      } else if (backupIfMissing || id != null) {
        await _uploadBackupWithHeaders(h);
        synced = true;
      }
      await _mark(syncNow: synced);
    } on _NeedsConsent {
      if (!signedIn) rethrow;
    } on GoogleSignInException catch (e) {
      debugPrint(
        'DriveBackup (optional Drive scope): ${e.code} ${e.description}',
      );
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
    await LocalBackup.I.restoreBackup(await withPlaceOfThisPhone(decoded));
    lastRestoreFoundBackup = true;
    await _mark();
    return true;
  });

  /// T-45: deletes AWBAH's copy from the user's Drive, then signs out here.
  /// The data on this phone stays. (Google Play asks for in-app deletion.)
  Future<bool> deleteCloudCopy() async {
    final ok = await _run(() async {
      await init();
      final h = await _headers(interactive: true);
      final id = await _findFile(h);
      if (id != null) {
        final r = await http
            .delete(Uri.parse('$_api/drive/v3/files/$id'), headers: h)
            .timeout(const Duration(seconds: 20));
        if (r.statusCode != 404) _check(r);
      }
      return true;
    });
    if (ok) await unlink();
    return ok;
  }

  Future<void> setAutoSync(bool on) async {
    autoSync = on;
    final sp = await SharedPreferences.getInstance();
    await sp.setBool('drive.auto', on);
    if (!on) _autoTimer?.cancel();
    notifyListeners();
  }

  void _listen() {
    if (_listening) return;
    _listening = true;
    Settings.I.addListener(_soon);
    ReadMark.notifier.addListener(_soon);
    KhatmaPlan.notifier.addListener(_soon);
  }

  /// Waits for the user to settle (2 min) so one upload covers many changes.
  void _soon() {
    if (!linked || !autoSync) return;
    _autoTimer?.cancel();
    _autoTimer = Timer(const Duration(minutes: 2), _autoBackup);
  }

  Future<void> _autoBackup() async {
    if (!linked || !autoSync || busy) return;
    try {
      // Never pops a consent screen on its own: without a token it waits for
      // the next manual sync.
      final h = await _headers(interactive: false);
      busy = true;
      notifyListeners();
      await _uploadBackupWithHeaders(h);
      await _mark();
      error = null;
    } catch (e) {
      debugPrint('DriveBackup auto: $e');
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  /// Settings keys that describe where the phone is. They never leave it:
  /// the Drive copy goes without them and a restore keeps this phone's place.
  static const placeKeys = ['city', 'lat', 'lng', 'manual', 'timeZoneId'];
  static const _settingsKey = 'sakina.settings.v1';

  static Map<String, dynamic> withoutPlace(Map<String, dynamic> backup) {
    final out = Map<String, dynamic>.from(backup);
    final prefs = out['prefs'];
    if (prefs is! Map) return out;
    final p = Map<String, dynamic>.from(prefs);
    final raw = p[_settingsKey];
    if (raw is String) {
      try {
        final j = jsonDecode(raw) as Map<String, dynamic>;
        for (final k in placeKeys) {
          j.remove(k);
        }
        p[_settingsKey] = jsonEncode(j);
      } catch (_) {}
    }
    out['prefs'] = p;
    return out;
  }

  /// The Drive copy with this phone's own place put back in (older copies
  /// that still carry a place lose it).
  static Future<Map<String, dynamic>> withPlaceOfThisPhone(
    Map<String, dynamic> backup,
  ) async {
    final sp = await SharedPreferences.getInstance();
    return mergePlace(backup, sp.getString(_settingsKey));
  }

  static Map<String, dynamic> mergePlace(
    Map<String, dynamic> backup,
    String? localSettings,
  ) {
    final out = withoutPlace(backup);
    final prefs = out['prefs'];
    if (prefs is! Map || localSettings == null) return out;
    final raw = prefs[_settingsKey];
    if (raw is! String) return out;
    try {
      final j = jsonDecode(raw) as Map<String, dynamic>;
      final l = jsonDecode(localSettings) as Map<String, dynamic>;
      for (final k in placeKeys) {
        if (l.containsKey(k)) j[k] = l[k];
      }
      final p = Map<String, dynamic>.from(prefs);
      p[_settingsKey] = jsonEncode(j);
      out['prefs'] = p;
    } catch (_) {}
    return out;
  }

  /// Forgets the Google link on this device (the Drive copy stays until the
  /// user removes AWBAH from their Google account's connected apps).
  Future<void> unlink() async {
    _autoTimer?.cancel();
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
