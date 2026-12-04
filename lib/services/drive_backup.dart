import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../data/l10n.dart';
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

  static const webClientId = String.fromEnvironment(
    'AWBAH_GOOGLE_WEB_CLIENT_ID',
  );
  static const iosClientId = String.fromEnvironment(
    'AWBAH_GOOGLE_IOS_CLIENT_ID',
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
  DateTime? lastSync;
  String? error;
  bool _ready = false;

  Future<void> init() async {
    if (!available || _ready) return;
    try {
      await GoogleSignIn.instance.initialize(
        clientId: OS.ios ? iosClientId : (kIsWeb ? webClientId : null),
        serverClientId: OS.android ? webClientId : null,
      );
      _ready = true;
      final sp = await SharedPreferences.getInstance();
      linked = sp.getBool('drive.linked') ?? false;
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

  /// Uploads the current backup, replacing the previous Drive copy.
  Future<bool> backup() => _run(() async {
    final h = await _headers(interactive: true);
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
    await _mark();
    return true;
  });

  /// Downloads the Drive copy and applies it. Returns false when none exists.
  Future<bool> restore() => _run(() async {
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
    linked = false;
    lastSync = null;
    error = null;
    notifyListeners();
  }

  Future<void> _mark() async {
    final sp = await SharedPreferences.getInstance();
    linked = true;
    lastSync = DateTime.now();
    await sp.setBool('drive.linked', true);
    await sp.setString('drive.last', lastSync!.toIso8601String());
  }

  Future<bool> _run(Future<bool> Function() job) async {
    if (busy) return false;
    busy = true;
    error = null;
    notifyListeners();
    try {
      return await job();
    } on _NeedsConsent {
      error = L10n.tr(
        'محتاج توافق على الوصول لـ Drive الأول.',
        'Please allow Drive access first.',
      );
      return false;
    } on GoogleSignInException catch (e) {
      debugPrint('DriveBackup: ${e.code} ${e.description}');
      error =
          const {
                GoogleSignInExceptionCode.canceled,
                GoogleSignInExceptionCode.interrupted,
              }.contains(e.code) ||
              (e.description ?? '').toLowerCase().contains('cancel')
          ? L10n.tr('اتلغى تسجيل الدخول.', 'Sign-in was cancelled.')
          : L10n.tr(
              'تعذّر الاتصال بحساب Google.',
              'Could not reach your Google account.',
            );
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
    if (r.statusCode == 401 || r.statusCode == 403) throw const _NeedsConsent();
    if (r.statusCode < 200 || r.statusCode >= 300) {
      throw http.ClientException('Drive ${r.statusCode}');
    }
  }
}

class _NeedsConsent implements Exception {
  const _NeedsConsent();
}
