// T-103: a backup file once a week, where the user keeps it.
//
// Android writes into a folder the user picked (no storage permission: only
// that folder is opened to AWBAH). iOS writes into AWBAH's own folder in Files.
// A browser may not write by itself, so the web asks once a week instead.
// Off until the user turns it on; written when the app is opened or left, since
// nothing in it changes while the app is closed.

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/days.dart';
import '../data/settings.dart';
import 'drive_backup.dart';
import 'local_backup.dart';
import 'os.dart';

class AutoBackup extends ChangeNotifier {
  AutoBackup._();
  static final I = AutoBackup._();

  /// Not a backup key: where files go belongs to this phone.
  static const key = 'awbah.autobackup.v1';
  static const everyDays = 7;
  static const keep = 4;
  static const _ch = MethodChannel('awbah/files');

  /// The only names ever written, and the only ones ever deleted.
  static final fileName = RegExp(r'^AWBAH-Auto-\d{4}-\d{2}-\d{2}\.json$');

  bool on = false;
  bool busy = false;

  /// When a copy was last known to be there and up to date.
  DateTime? last;

  /// The picked folder's name, to show it (Android).
  String? folder;
  String _uri = '';
  String _sum = '';

  /// The folder is gone, or no longer open to AWBAH: a new one is needed.
  bool lost = false;

  /// The last try did not work (no room left, for one).
  bool failed = false;

  static bool get supported => kIsWeb || OS.android || OS.ios;

  Future<void> load() async {
    final sp = await SharedPreferences.getInstance();
    try {
      final j = jsonDecode(sp.getString(key) ?? '{}') as Map;
      on = j['on'] == true;
      final at = j['last'];
      last = at is int ? DateTime.fromMillisecondsSinceEpoch(at) : null;
      folder = j['folder'] is String ? j['folder'] as String : null;
      _uri = j['uri'] is String ? j['uri'] as String : '';
      _sum = j['sum'] is String ? j['sum'] as String : '';
      lost = j['lost'] == true;
    } catch (_) {
      on = false;
    }
    notifyListeners();
  }

  Future<void> _save() async {
    notifyListeners();
    final sp = await SharedPreferences.getInstance();
    await sp.setString(
      key,
      jsonEncode({
        'on': on,
        'last': last?.millisecondsSinceEpoch,
        'folder': folder,
        'uri': _uri,
        'sum': _sum,
        'lost': lost,
      }),
    );
  }

  /// A week has passed (or the phone's clock went back before the last one).
  bool due([DateTime? now]) {
    if (!on) return false;
    final l = last, n = now ?? DateTime.now();
    if (l == null) return true;
    final d = daysBetween(l, n);
    return d >= everyDays || d < 0;
  }

  /// Turns it on; on Android the user picks the folder first. False when they
  /// changed their mind.
  Future<bool> enable() async {
    if (OS.android && !await pickFolder()) return false;
    on = true;
    lost = false;
    await _save();
    // the browser asks on Today; a click here is not a download they chose
    if (!kIsWeb) await run();
    return true;
  }

  Future<void> disable() async {
    on = false;
    lost = failed = false;
    await _save(); // the files already written stay: they are the user's
  }

  /// Android's own folder picker.
  Future<bool> pickFolder() async {
    try {
      final r = await _ch.invokeMapMethod<String, dynamic>('pickBackupFolder', {
        'old': _uri,
      });
      if (r == null) return false;
      _uri = '${r['uri']}';
      folder = '${r['name']}';
      _sum = ''; // the new folder has no copy yet
      last = null;
      lost = failed = false;
      await _save();
      return true;
    } catch (_) {
      return false;
    }
  }

  /// The folder was replaced from the notice on Today.
  Future<void> fixFolder() async {
    if (await pickFolder()) await run();
  }

  /// On opening and leaving the app.
  Future<void> maybeRun() async {
    if (kIsWeb || !Settings.I.onboarded || lost || !due()) return;
    await run();
  }

  /// Writes today's file, unless nothing changed since the one that is there.
  Future<void> run() async {
    if (busy || !on) return;
    busy = true;
    failed = false;
    notifyListeners();
    try {
      final data = await payload();
      final sum = checksum(data);
      final text = jsonEncode(data);
      final name = 'AWBAH-Auto-${Settings.dayKey()}.json';
      final how = OS.android
          ? await _writeAndroid(name, text, unchanged: sum == _sum)
          : await writeInto(
              await getApplicationDocumentsDirectory(),
              name,
              text,
              unchanged: sum == _sum,
            );
      switch (how) {
        case 'ok':
          _sum = sum;
          last = DateTime.now();
        case 'lost':
          lost = true;
        default:
          failed = true;
      }
    } catch (_) {
      failed = true;
    } finally {
      busy = false;
    }
    await _save();
  }

  /// The user saved a copy themselves from the weekly notice (web).
  Future<void> saved() async {
    last = DateTime.now();
    await _save();
  }

  /// The same backup as «حفظ نسخة على الجهاز», without this phone's place: a
  /// file made by itself should not carry where the user lives.
  @visibleForTesting
  Future<Map<String, dynamic>> payload() async =>
      DriveBackup.withoutPlace(await LocalBackup.I.buildBackup())
        ..['place'] = false;

  /// Of everything but the time it was made.
  @visibleForTesting
  static String checksum(Map<String, dynamic> data) {
    final prefs = data['prefs'];
    final same = {
      ...data,
      if (prefs is Map)
        'prefs': {
          for (final k in [...prefs.keys]..sort()) k: prefs[k],
        },
    }..remove('exportedAt');
    return sha256.convert(utf8.encode(jsonEncode(same))).toString();
  }

  Future<String> _writeAndroid(
    String name,
    String text, {
    required bool unchanged,
  }) async {
    // through a file: a backup with recordings is too big for a message
    final tmp = File(
      '${(await getTemporaryDirectory()).path}/awbah-auto-backup.json',
    );
    try {
      await tmp.writeAsString(text, flush: true);
      return await _ch.invokeMethod<String>('writeBackup', {
            'uri': _uri,
            'path': tmp.path,
            'name': name,
            'keep': keep,
            'unchanged': unchanged,
          }) ??
          'failed';
    } finally {
      try {
        await tmp.delete();
      } catch (_) {}
    }
  }

  /// Written beside the old file and then put in its place, so a copy is never
  /// half a file. Then only the newest [keep] stay.
  @visibleForTesting
  static Future<String> writeInto(
    Directory dir,
    String name,
    String text, {
    bool unchanged = false,
  }) async {
    await dir.create(recursive: true);
    List<File> ours() => [
      for (final f in dir.listSync(followLinks: false).whereType<File>())
        if (fileName.hasMatch(f.uri.pathSegments.last)) f,
    ]..sort((a, b) => b.path.compareTo(a.path));
    if (unchanged && ours().isNotEmpty) return 'ok';
    final part = File('${dir.path}/$name.part');
    await part.writeAsString(text, flush: true);
    await part.rename('${dir.path}/$name');
    for (final f in ours().skip(keep)) {
      try {
        await f.delete();
      } catch (_) {}
    }
    return 'ok';
  }
}
