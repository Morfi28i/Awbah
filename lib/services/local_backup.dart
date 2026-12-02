import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/quran.dart';
import '../data/settings.dart';
import 'notify.dart';

/// Device-only profile, autosave and portable backup/restore. No account or cloud auth.
class LocalBackup extends ChangeNotifier {
  static final I = LocalBackup._();
  LocalBackup._();

  static const _keys = [
    'sakina.settings.v1',
    'read.mark',
    'khatma.plan',
    'quran.size2',
    'mushaf.size2',
    'mushaf.last',
    'quran.last',
  ];

  bool busy = false;
  bool hasLocalSnapshot = false;
  String? profilePhoto;
  DateTime? lastBackup;
  String? error;
  Timer? _debounce;

  Future<void> init() async {
    final sp = await SharedPreferences.getInstance();
    profilePhoto = sp.getString('profile.photo.path');

    // Migrate the earlier local-only snapshot shape without carrying its Google
    // identity metadata into the no-account release.
    final oldSnapshot = sp.getString('account.local_snapshot');
    if (oldSnapshot != null && !sp.containsKey('awbah.local_snapshot')) {
      try {
        final decoded = jsonDecode(oldSnapshot) as Map<String, dynamic>;
        final rawPrefs = decoded['prefs'];
        final oldPrefs = rawPrefs is String
            ? jsonDecode(rawPrefs) as Map<String, dynamic>
            : Map<String, dynamic>.from(rawPrefs as Map? ?? const {});
        final portable = <String, dynamic>{
          'app': 'AWBAH',
          'schemaVersion': 1,
          'exportedAt':
              decoded['exportedAt'] ?? DateTime.now().toIso8601String(),
          'prefs': oldPrefs,
        };
        await sp.setString('awbah.local_snapshot', jsonEncode(portable));
      } catch (_) {}
    }
    for (final key in [
      'account.google.email',
      'account.google.name',
      'account.google.photo',
      'account.google.oauth_verified',
      'account.lastCloudSync',
      'account.lastCloudSync.email',
      'account.local_snapshot',
      'account.lastSync',
    ]) {
      await sp.remove(key);
    }
    hasLocalSnapshot = sp.containsKey('awbah.local_snapshot');
    final savedAt = sp.getInt('awbah.local_snapshot.at');
    if (savedAt != null) {
      lastBackup = DateTime.fromMillisecondsSinceEpoch(savedAt);
    }
    Settings.I.addListener(_scheduleLocalSnapshot);
    ReadMark.notifier.addListener(_scheduleLocalSnapshot);
    KhatmaPlan.notifier.addListener(_scheduleLocalSnapshot);
    notifyListeners();
  }

  void _scheduleLocalSnapshot() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(seconds: 8), savePrivateSnapshot);
  }

  Future<Map<String, dynamic>> _collectPayload() async {
    final sp = await SharedPreferences.getInstance();
    final prefs = <String, dynamic>{};
    for (final key in sp.getKeys()) {
      if (!_keys.contains(key) && !key.startsWith('sakina.f.')) continue;
      prefs[key] = sp.get(key);
    }
    final payload = <String, dynamic>{
      'app': 'AWBAH',
      'schemaVersion': 1,
      'exportedAt': DateTime.now().toIso8601String(),
      'prefs': prefs,
    };
    final photo = profilePhoto;
    if (photo != null && photo.startsWith('/')) {
      final file = File(photo);
      if (await file.exists() && await file.length() <= 2 * 1024 * 1024) {
        final ext = file.uri.pathSegments.last.split('.').last;
        payload['profilePhoto'] = {
          'extension': ext,
          'base64': base64Encode(await file.readAsBytes()),
        };
      }
    }
    return payload;
  }

  Future<void> savePrivateSnapshot() async {
    try {
      final payload = await _collectPayload();
      final sp = await SharedPreferences.getInstance();
      await sp.setString('awbah.local_snapshot', jsonEncode(payload));
      lastBackup = DateTime.now();
      hasLocalSnapshot = true;
      await sp.setInt(
        'awbah.local_snapshot.at',
        lastBackup!.millisecondsSinceEpoch,
      );
      error = null;
    } catch (_) {
      error = 'تعذر حفظ النسخة المحلية على هذا الجهاز.';
    }
    notifyListeners();
  }

  /// Opens Android's Save As sheet so users can keep a portable copy in Downloads or Files.
  Future<bool> exportToDevice() async {
    busy = true;
    error = null;
    notifyListeners();
    try {
      await savePrivateSnapshot();
      final payload = await _collectPayload();
      final stamp = DateTime.now().toIso8601String().split('T').first;
      final uri = await FilePicker.saveFile(
        fileName: 'AWBAH-Backup-$stamp.json',
        bytes: Uint8List.fromList(
          utf8.encode(const JsonEncoder.withIndent('  ').convert(payload)),
        ),
        mimeType: 'application/json',
        dialogTitle: 'Save AWBAH backup on this device',
      );
      if (uri == null) return false;
      lastBackup = DateTime.now();
      error = null;
      return true;
    } catch (_) {
      error = 'تعذر حفظ ملف النسخة. اختر مجلدًا متاحًا وحاول مرة أخرى.';
      return false;
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Future<bool> importFromDevice() async {
    busy = true;
    error = null;
    notifyListeners();
    try {
      final result = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: const ['json'],
      );
      if (result.isEmpty) return false;
      final bytes = await result.first.readAsBytes();
      final decoded = jsonDecode(utf8.decode(bytes)) as Map<String, dynamic>;
      final rawPrefs = decoded['prefs'];
      final prefs = rawPrefs is String
          ? jsonDecode(rawPrefs) as Map<String, dynamic>
          : Map<String, dynamic>.from(rawPrefs as Map? ?? const {});
      if (prefs.isEmpty) throw const FormatException('Backup has no app data');
      await _applyPrefs(prefs);
      await _restoreProfilePhoto(decoded['profilePhoto']);
      await savePrivateSnapshot();
      return error == null;
    } catch (_) {
      error = 'ملف النسخة غير صالح أو تعذر استرجاعه.';
      return false;
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Future<void> _restoreProfilePhoto(dynamic value) async {
    if (value is! Map || value['base64'] is! String) return;
    final rawExtension = (value['extension'] as String? ?? 'jpg').toLowerCase();
    final extension = rawExtension.replaceAll(RegExp(r'[^a-z0-9]'), '');
    final bytes = base64Decode(value['base64'] as String);
    if (bytes.isEmpty || bytes.length > 2 * 1024 * 1024) return;
    final dir = await getApplicationSupportDirectory();
    final file = File(
      '${dir.path}/profile-restored.${extension.isEmpty ? 'jpg' : extension}',
    );
    await file.writeAsBytes(bytes, flush: true);
    profilePhoto = file.path;
    await (await SharedPreferences.getInstance()).setString(
      'profile.photo.path',
      file.path,
    );
  }

  Future<void> setProfilePhoto(
    Uint8List bytes, {
    String extension = 'jpg',
  }) async {
    if (bytes.isEmpty) return;
    final dir = await getApplicationSupportDirectory();
    final safeExtension = extension.toLowerCase().replaceAll(
      RegExp(r'[^a-z0-9]'),
      '',
    );
    final file = File(
      '${dir.path}/profile-${DateTime.now().millisecondsSinceEpoch}.${safeExtension.isEmpty ? 'jpg' : safeExtension}',
    );
    await file.writeAsBytes(bytes, flush: true);
    profilePhoto = file.path;
    await (await SharedPreferences.getInstance()).setString(
      'profile.photo.path',
      file.path,
    );
    notifyListeners();
    unawaited(savePrivateSnapshot());
  }

  Future<void> _applyPrefs(Map<String, dynamic> prefs) async {
    final sp = await SharedPreferences.getInstance();
    for (final entry in prefs.entries) {
      final value = entry.value;
      if (value is String) await sp.setString(entry.key, value);
      if (value is int) await sp.setInt(entry.key, value);
      if (value is double) await sp.setDouble(entry.key, value);
      if (value is bool) await sp.setBool(entry.key, value);
      if (value is List) {
        await sp.setStringList(
          entry.key,
          value.map((item) => item.toString()).toList(),
        );
      }
    }
    await Settings.I.load();
    await ReadMark.load();
    await KhatmaPlan.load();
    try {
      await Notify.rescheduleAll();
    } catch (_) {}
  }
}
