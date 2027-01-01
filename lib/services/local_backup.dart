import 'tasmee/tasmee_history.dart';
import 'tasmee/tasmee_review.dart';

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/quran.dart';
import '../data/l10n.dart';
import '../data/settings.dart';
import 'achievements.dart';
import 'audio.dart';
import 'day_log.dart';
import 'drive_backup.dart';
import 'muhasabah.dart';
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

  /// Tonight's self-reflection is private and gone by the next night, and the
  /// app says it stays on this device: it is in no copy, and no copy sets it.
  static const _neverInBackup = {Muhasabah.storeKey};

  static bool _isBackupKey(String key) =>
      !_neverInBackup.contains(key) &&
      (_keys.contains(key) || key.startsWith('sakina.f.'));

  /// Embedded adhan recordings are capped so a backup stays a sane size.
  static const _maxVoiceBytes = 8 * 1024 * 1024;
  static const _maxVoicesBytes = 40 * 1024 * 1024;
  // Embedded voices are base64 (+33%), plus settings and photo.
  static const _maxImportBytes = 64 * 1024 * 1024;

  /// How many chosen adhan voices could not be brought back by the last restore
  /// (no copy in the backup and the catalog download failed). They fall back to
  /// the default adhan so the alarm is never silent.
  int voicesMissingAfterRestore = 0;

  /// Extra line for the restore snackbar when some adhan voices fell back.
  String get voicesNote => voicesMissingAfterRestore == 0
      ? ''
      : L10n.tr(
          '\n$voicesMissingAfterRestore من أصوات الأذان محتاجة تتحمّل تاني (اشتغل الأذان الافتراضي مكانها).',
          '\n$voicesMissingAfterRestore adhan voice(s) need re-downloading (the default adhan is used meanwhile).',
        );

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
      if (!_isBackupKey(key) && !TasmeeHistory.backupKeys.containsKey(key)) {
        continue;
      }
      prefs[key] = sp.get(key);
    }
    final payload = <String, dynamic>{
      'app': 'AWBAH',
      'schemaVersion': 1,
      'exportedAt': DateTime.now().toIso8601String(),
      'prefs': prefs,
    };
    final photo = profilePhoto;
    // T-20: the browser has no file system — the web backup carries settings only.
    if (!kIsWeb && photo != null && photo.startsWith('/')) {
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

  /// Recordings the user picked from their phone cannot be fetched again, so
  /// they travel inside the export. Catalog voices are re-downloaded on restore.
  Future<List<Map<String, dynamic>>> _collectVoices() async {
    final out = <Map<String, dynamic>>[];
    if (kIsWeb) return out;
    var total = 0;
    for (final v in Settings.I.customVoices) {
      if (_catalogUrl(v.id) != null) continue;
      final f = File(v.path);
      if (!await f.exists()) continue;
      final len = await f.length();
      if (len < 256 || len > _maxVoiceBytes || total + len > _maxVoicesBytes) {
        continue;
      }
      total += len;
      out.add({'id': v.id, 'base64': base64Encode(await f.readAsBytes())});
    }
    return out;
  }

  static String? _catalogUrl(String id) => remoteAdhanById(id)?.url;

  /// Re-homes every custom adhan voice into this install's `audio/` folder:
  /// writes embedded recordings, re-downloads catalog ones, rewrites stale paths
  /// (e.g. from the old `app.sakina.app` sandbox), and drops voices that can't
  /// be recovered so prayers fall back to an adhan that actually plays.
  @visibleForTesting
  Future<int> restoreVoices(
    dynamic embedded, {
    Future<File?> Function(String id, String url)? fetch,
  }) async {
    final blobs = <String, String>{};
    if (embedded is List) {
      for (final e in embedded) {
        if (e is Map && e['id'] is String && e['base64'] is String) {
          blobs[e['id'] as String] = e['base64'] as String;
        }
      }
    }
    final s = Settings.I;
    final kept = <CustomVoice>[];
    var missing = 0;
    for (final v in s.customVoices) {
      // Never trust a path from the backup file: always derive it from the id.
      final dest = await localFile(v.id);
      var ok = await dest.exists() && await dest.length() >= 256;
      final blob = blobs[v.id];
      if (!ok && blob != null) {
        try {
          final bytes = base64Decode(blob);
          if (bytes.length >= 256 && bytes.length <= _maxVoiceBytes) {
            await dest.writeAsBytes(bytes, flush: true);
            ok = true;
          }
        } catch (_) {}
      }
      if (!ok) {
        ok = await _copyOwnedLegacyVoice(v.path, dest);
      }
      final url = _catalogUrl(v.id);
      if (!ok && url != null) {
        final f = await (fetch ?? _fetch)(v.id, url);
        ok = f != null && await f.exists();
      }
      if (ok) {
        kept.add(CustomVoice(v.id, v.title, dest.path, fajr: v.fajr));
      } else {
        missing++;
      }
    }
    final dropped = s.customVoices
        .where((v) => !kept.any((k) => k.id == v.id))
        .map((v) => v.id)
        .toList();
    s.customVoices = kept;
    for (final id in dropped) {
      s.forgetVoice(id);
    }
    await s.save();
    return missing;
  }

  static final _voiceExt = RegExp(
    r'\.(mp3|m4a|aac|ogg|wav|opus)$',
    caseSensitive: false,
  );
  static final _dotDotSegment = RegExp(r'(^|[\\/])\.\.([\\/]|$)');

  /// Copies a legacy voice file only if it is a real, non-symlink audio file
  /// inside this app's own support directory (blocking `..` traversal,
  /// symlink escapes, and cross-package `/data/data/<other>` reads).
  static Future<bool> _copyOwnedLegacyVoice(String rawPath, File dest) async {
    if (rawPath.isEmpty ||
        rawPath == dest.path ||
        _dotDotSegment.hasMatch(rawPath)) {
      return false;
    }
    try {
      if (FileSystemEntity.typeSync(rawPath, followLinks: false) !=
          FileSystemEntityType.file) {
        return false;
      }
      final resolved = await File(rawPath).resolveSymbolicLinks();
      final supportRoot =
          '${await dest.parent.parent.resolveSymbolicLinks()}${Platform.pathSeparator}';
      if (!resolved.startsWith(supportRoot) ||
          !_voiceExt.hasMatch(resolved) ||
          _dotDotSegment.hasMatch(resolved)) {
        return false;
      }
      final len = await File(resolved).length();
      if (len < 256 || len > _maxVoiceBytes) return false;
      await File(resolved).copy(dest.path);
      return true;
    } catch (_) {
      return false;
    }
  }

  static Future<File?> _fetch(String id, String url) =>
      AudioCache.ensureCached(id, url);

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
      error = L10n.tr(
        'تعذر حفظ النسخة المحلية على هذا الجهاز.',
        'Could not save the local backup on this device.',
      );
    }
    notifyListeners();
  }

  /// The full backup (settings, profile photo, the user's own adhan recordings)
  /// — the same JSON for the device file and for the optional Google Drive copy.
  Future<Map<String, dynamic>> buildBackup() async {
    await savePrivateSnapshot();
    final payload = await _collectPayload();
    final voices = await _collectVoices();
    if (voices.isNotEmpty) payload['voices'] = voices;
    return payload;
  }

  /// Applies a backup produced by [buildBackup]. Throws [FormatException] on a
  /// payload that is not an AWBAH backup.
  Future<void> restoreBackup(Map<String, dynamic> decoded) async {
    final rawPrefs = decoded['prefs'];
    final prefs = rawPrefs is String
        ? jsonDecode(rawPrefs) as Map<String, dynamic>
        : Map<String, dynamic>.from(rawPrefs as Map? ?? const {});
    if (prefs.isEmpty) throw const FormatException('Backup has no app data');
    await _applyPrefs(prefs);
    if (!kIsWeb) {
      await _restoreProfilePhoto(decoded['profilePhoto']);
      voicesMissingAfterRestore = await restoreVoices(decoded['voices']);
    }
    try {
      await Notify.rescheduleAll();
    } catch (_) {}
    await savePrivateSnapshot();
  }

  /// Opens Android's Save As sheet so users can keep a portable copy in Downloads or Files.
  Future<bool> exportToDevice() async {
    busy = true;
    error = null;
    notifyListeners();
    try {
      final payload = await buildBackup();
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
      error = L10n.tr(
        'تعذر حفظ ملف النسخة. اختر مجلدًا متاحًا وحاول مرة أخرى.',
        'Could not save the backup file. Choose an available folder and try again.',
      );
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
      // T-09: refuse oversized files before reading them into memory.
      final size = await result.first.length();
      if (size != null && size > _maxImportBytes) {
        throw const FormatException('Backup file too large');
      }
      final bytes = await result.first.readAsBytes();
      if (bytes.length > _maxImportBytes) {
        throw const FormatException('Backup file too large');
      }
      final decoded = jsonDecode(utf8.decode(bytes)) as Map<String, dynamic>;
      // T-103: a weekly file has no place in it: this phone keeps its own
      await restoreBackup(
        decoded['place'] == false
            ? await DriveBackup.withPlaceOfThisPhone(decoded)
            : decoded,
      );
      return error == null;
    } catch (_) {
      error = L10n.tr(
        'ملف النسخة غير صالح أو تعذر استرجاعه.',
        'The backup file is invalid or could not be restored.',
      );
      return false;
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Future<void> _restoreProfilePhoto(dynamic value) async {
    if (value is! Map || value['base64'] is! String) return;
    final rawExtension = (value['extension'] as String? ?? 'jpg').toLowerCase();
    var extension = rawExtension.replaceAll(RegExp(r'[^a-z0-9]'), '');
    if (extension.length > 5) extension = 'jpg';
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

  /// Takes the picture off the profile. Kept as an empty path, so the Google
  /// picture does not come back in its place by itself.
  Future<void> removeProfilePhoto() async {
    final old = profilePhoto;
    profilePhoto = '';
    await (await SharedPreferences.getInstance()).setString(
      'profile.photo.path',
      '',
    );
    if (!kIsWeb && old != null && old.startsWith('/')) {
      try {
        await File(old).delete();
      } catch (_) {}
    }
    notifyListeners();
    unawaited(savePrivateSnapshot());
  }

  Future<void> _applyPrefs(Map<String, dynamic> prefs) async {
    final sp = await SharedPreferences.getInstance();
    for (final entry in prefs.entries) {
      // Only AWBAH's own backup keys may be restored: a crafted backup must not
      // be able to plant arbitrary preferences (update URLs, flags, paths…).
      final value = entry.value;
      // T-51: Tasmee history comes back too, but only well-formed values.
      if (TasmeeHistory.backupKeys.containsKey(entry.key)) {
        if (!TasmeeHistory.restorable(entry.key, value)) continue;
      } else if (!_isBackupKey(entry.key)) {
        continue;
      }
      // Each key is read back as one type; another type would throw on every
      // launch. JSON from the web build writes 26.0 as 26, hence the double.
      switch (entry.key) {
        case 'quran.size2' || 'mushaf.size2':
          if (value is num) await sp.setDouble(entry.key, value.toDouble());
          continue;
        case 'quran.last' || 'mushaf.last':
          if (value is! int) continue;
        case 'sakina.f.milestones.v1':
          if (value is! List) continue;
        case final k when _keys.contains(k) || k.startsWith('sakina.f.'):
          if (value is! String) continue;
      }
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
    await DayLog.I.load();
    await Achievements.I.reload();
    try {
      await TasmeeReview.load();
      await TasmeeHistory.load();
    } catch (_) {}
    try {
      await Notify.rescheduleAll();
    } catch (_) {}
  }
}
