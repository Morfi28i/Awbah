import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart' hide Settings;
import 'package:file_picker/file_picker.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/quran.dart';
import '../data/settings.dart';
import 'notify.dart';

class AccountUser {
  const AccountUser({
    required this.email,
    this.displayName = '',
    this.photoUrl,
  });
  final String email;
  final String displayName;
  final String? photoUrl;
}

/// Google OAuth identity + portable backups. Firestore sync is enabled only when Firebase is configured.
class Account extends ChangeNotifier {
  static final I = Account._();
  Account._();

  static const _webClientId =
      '48659574723-g3gscdjnu4biuk7r3b1lc2m4dpfc88tn.apps.googleusercontent.com';
  static const _keys = [
    'sakina.settings.v1',
    'read.mark',
    'khatma.plan',
    'quran.size2',
    'mushaf.size2',
    'mushaf.last',
    'quran.last',
  ];

  bool ready = true;
  bool firebaseReady = false;
  bool _gsiReady = false;
  bool busy = false;
  DateTime? lastSync;
  String? error;
  Timer? _debounce;

  String? _localEmail;
  String? _localName;
  String? _localPhoto;

  User? get _fbUser => firebaseReady ? FirebaseAuth.instance.currentUser : null;

  AccountUser? get user {
    final fb = _fbUser;
    if (fb != null && (fb.email ?? '').isNotEmpty) {
      return AccountUser(
        email: fb.email!,
        displayName: fb.displayName ?? _localName ?? '',
        photoUrl: _localPhoto ?? fb.photoURL,
      );
    }
    if (_localEmail != null && _localEmail!.isNotEmpty) {
      return AccountUser(
        email: _localEmail!,
        displayName: _localName ?? '',
        photoUrl: _localPhoto,
      );
    }
    return null;
  }

  String? get profilePhoto => _localPhoto ?? _fbUser?.photoURL;

  bool get signedIn => user != null;

  Future<void> init() async {
    ready = true;
    final sp = await SharedPreferences.getInstance();
    final oauthVerified = sp.getBool('account.google.oauth_verified') ?? false;
    _localEmail = oauthVerified ? sp.getString('account.google.email') : null;
    _localName = sp.getString('account.google.name');
    _localPhoto =
        sp.getString('profile.photo.path') ??
        sp.getString('account.google.photo');
    final t = sp.getInt('account.lastSync');
    if (t != null) lastSync = DateTime.fromMillisecondsSinceEpoch(t);

    try {
      await Firebase.initializeApp();
      firebaseReady = true;
    } catch (_) {
      firebaseReady = false;
    }

    try {
      await GoogleSignIn.instance.initialize(serverClientId: _webClientId);
      _gsiReady = true;
    } catch (_) {
      _gsiReady = false;
    }

    Settings.I.addListener(_soon);
    ReadMark.notifier.addListener(_soon);
    KhatmaPlan.notifier.addListener(_soon);
    notifyListeners();
  }

  void _soon() {
    if (!signedIn || busy) return;
    _debounce?.cancel();
    _debounce = Timer(const Duration(seconds: 8), () => backup());
  }

  DocumentReference<Map<String, dynamic>> get _doc =>
      FirebaseFirestore.instance.collection('users').doc(_fbUser!.uid);

  Future<void> _persistLocalIdentity(
    String email,
    String name,
    String? photo,
  ) async {
    _localEmail = email;
    _localName = name;
    _localPhoto = photo;
    final sp = await SharedPreferences.getInstance();
    await sp.setString('account.google.email', email);
    await sp.setString('account.google.name', name);
    await sp.setBool('account.google.oauth_verified', true);
    if (photo != null && photo.isNotEmpty) {
      await sp.setString('account.google.photo', photo);
    }
    final s = Settings.I;
    s.guest = false;
    s.accountPitched = true;
    if (s.name.isEmpty && name.isNotEmpty) {
      s.name = name.split(' ').first;
    }
    await s.save();
  }

  /// Stores a user-selected avatar privately in the app's support directory.
  Future<void> setProfilePhoto(
    Uint8List bytes, {
    String extension = 'jpg',
  }) async {
    if (bytes.isEmpty) return;
    final dir = await getApplicationSupportDirectory();
    final safeExt = extension.toLowerCase().replaceAll(
      RegExp(r'[^a-z0-9]'),
      '',
    );
    final file = File(
      '${dir.path}/profile-${DateTime.now().millisecondsSinceEpoch}.${safeExt.isEmpty ? 'jpg' : safeExt}',
    );
    await file.writeAsBytes(bytes, flush: true);
    _localPhoto = file.path;
    final sp = await SharedPreferences.getInstance();
    await sp.setString('profile.photo.path', file.path);
    notifyListeners();
  }

  /// Signs in with Google. Returns true if a cloud backup exists, false if new, or null if canceled/fallback needed.
  Future<bool?> signInWithGoogle() async {
    busy = true;
    error = null;
    notifyListeners();
    try {
      if (!_gsiReady) {
        try {
          await GoogleSignIn.instance.initialize(serverClientId: _webClientId);
          _gsiReady = true;
        } catch (_) {}
      }
      final acc = await GoogleSignIn.instance.authenticate();
      if (acc.email.trim().isEmpty) {
        error = 'Google ما رجّعش بريد الحساب، جرّب حسابًا آخر.';
        return null;
      }
      await _persistLocalIdentity(
        acc.email,
        acc.displayName ?? '',
        acc.photoUrl,
      );

      if (firebaseReady && acc.authentication.idToken != null) {
        final cred = GoogleAuthProvider.credential(
          idToken: acc.authentication.idToken,
        );
        await FirebaseAuth.instance.signInWithCredential(cred);
        final snap = await _doc.get();
        return snap.exists && snap.data()?['prefs'] != null;
      }
      await backup();
      return false;
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) {
        return null;
      }
      error = 'تعذر تسجيل الدخول بحساب Google. راجع إعداد OAuth وبصمة التطبيق ثم حاول مجددًا.';
      return null;
    } catch (_) {
      error = 'تعذر تسجيل الدخول بحساب Google. تأكد من اتصال الإنترنت وإعداد Firebase/OAuth.';
      return null;
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Future<Map<String, dynamic>> _collectPayload() async {
    final sp = await SharedPreferences.getInstance();
    final prefs = <String, dynamic>{};
    for (final k in sp.getKeys()) {
      if (!_keys.contains(k) && !k.startsWith('sakina.f.')) continue;
      prefs[k] = sp.get(k);
    }
    return {
      'app': 'AWBAH',
      'version': '1.2.0',
      'email': user?.email ?? '',
      'exportedAt': DateTime.now().toIso8601String(),
      'prefs': prefs,
    };
  }

  Future<void> backup() async {
    if (!signedIn) return;
    busy = true;
    notifyListeners();
    try {
      final sp = await SharedPreferences.getInstance();
      final payload = await _collectPayload();
      final rawPrefs = jsonEncode(payload['prefs']);
      await sp.setString('account.local_snapshot', jsonEncode(payload));
      if (firebaseReady && _fbUser != null) {
        await _doc.set({
          'prefs': rawPrefs,
          'updatedAt': FieldValue.serverTimestamp(),
          'app': '1.2.0',
        });
      }
      lastSync = DateTime.now();
      await sp.setInt('account.lastSync', lastSync!.millisecondsSinceEpoch);
      error = null;
    } catch (_) {
      error = 'الحفظ على الحساب ماكملش';
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  /// Exports a portable .json backup directly to Google Drive, iCloud Drive, or local Files.
  Future<bool> exportBackupFile() async {
    try {
      final payload = await _collectPayload();
      final dir = await getTemporaryDirectory();
      final stamp = DateTime.now().toIso8601String().split('T').first;
      final file = File('${dir.path}/AWBAH-Backup-$stamp.json');
      await file.writeAsString(
        const JsonEncoder.withIndent('  ').convert(payload),
      );
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path)],
          text: 'نسخة احتياطية لسجلّك في تطبيق أَوْبَة · AWBAH ($stamp)',
        ),
      );
      lastSync = DateTime.now();
      final sp = await SharedPreferences.getInstance();
      await sp.setInt('account.lastSync', lastSync!.millisecondsSinceEpoch);
      notifyListeners();
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Imports and restores a portable backup file from Google Drive or device storage.
  Future<bool> importBackupFile() async {
    busy = true;
    error = null;
    notifyListeners();
    try {
      final picked = await FilePicker.pickFiles(type: FileType.any);
      if (picked.isEmpty || picked.first.path == null) return false;
      final raw = await File(picked.first.path!).readAsString();
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      final prefs = (decoded['prefs'] is String)
          ? jsonDecode(decoded['prefs'] as String) as Map<String, dynamic>
          : Map<String, dynamic>.from(decoded['prefs'] as Map? ?? decoded);
      await _applyPrefs(prefs);
      lastSync = DateTime.now();
      final sp = await SharedPreferences.getInstance();
      await sp.setInt('account.lastSync', lastSync!.millisecondsSinceEpoch);
      return true;
    } catch (_) {
      error = 'ملف النسخة الاحتياطية مش صالح';
      return false;
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Future<void> _applyPrefs(Map<String, dynamic> prefs) async {
    final sp = await SharedPreferences.getInstance();
    for (final e in prefs.entries) {
      final v = e.value;
      if (v is String) await sp.setString(e.key, v);
      if (v is int) await sp.setInt(e.key, v);
      if (v is double) await sp.setDouble(e.key, v);
      if (v is bool) await sp.setBool(e.key, v);
      if (v is List)
        await sp.setStringList(e.key, v.map((x) => x.toString()).toList());
    }
    await Settings.I.load();
    Settings.I.guest = false;
    await Settings.I.save();
    await ReadMark.load();
    await KhatmaPlan.load();
    try {
      await Notify.rescheduleAll();
    } catch (_) {}
  }

  Future<bool> restore() async {
    if (!signedIn) return false;
    busy = true;
    notifyListeners();
    try {
      if (firebaseReady && _fbUser != null) {
        final snap = await _doc.get();
        final raw = snap.data()?['prefs'] as String?;
        if (raw != null) {
          await _applyPrefs(jsonDecode(raw) as Map<String, dynamic>);
          lastSync = DateTime.now();
          return true;
        }
      }
      final sp = await SharedPreferences.getInstance();
      final localSnap = sp.getString('account.local_snapshot');
      if (localSnap != null) {
        final decoded = jsonDecode(localSnap) as Map<String, dynamic>;
        final prefs = Map<String, dynamic>.from(decoded['prefs'] as Map? ?? {});
        if (prefs.isNotEmpty) {
          await _applyPrefs(prefs);
          lastSync = DateTime.now();
          return true;
        }
      }
      return false;
    } catch (_) {
      error = 'ماقدرناش نرجّع السجل';
      return false;
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Future<void> signOut() async {
    _debounce?.cancel();
    try {
      await GoogleSignIn.instance.signOut();
    } catch (_) {}
    if (firebaseReady) {
      try {
        await FirebaseAuth.instance.signOut();
      } catch (_) {}
    }
    _localEmail = null;
    _localName = null;
    final sp = await SharedPreferences.getInstance();
    _localPhoto = sp.getString('profile.photo.path');
    await sp.remove('account.google.email');
    await sp.remove('account.google.name');
    await sp.remove('account.google.photo');
    await sp.remove('account.google.oauth_verified');
    Settings.I.guest = true;
    await Settings.I.save();
    notifyListeners();
  }

  Future<bool> deleteAccount() async {
    if (!signedIn) return false;
    busy = true;
    notifyListeners();
    try {
      if (firebaseReady && _fbUser != null) {
        await _doc.delete();
        try {
          await _fbUser!.delete();
        } on FirebaseAuthException catch (e) {
          if (e.code != 'requires-recent-login') rethrow;
          final acc = await GoogleSignIn.instance.authenticate();
          await _fbUser!.reauthenticateWithCredential(
            GoogleAuthProvider.credential(idToken: acc.authentication.idToken),
          );
          await _fbUser!.delete();
        }
      }
      final sp = await SharedPreferences.getInstance();
      await sp.remove('account.local_snapshot');
      await signOut();
      return true;
    } catch (_) {
      error = 'ماقدرناش نمسح الحساب، جرّب تاني';
      return false;
    } finally {
      busy = false;
      notifyListeners();
    }
  }
}
