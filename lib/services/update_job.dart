// T-77: one update, from the download to Android's installer.
//
// It belongs to the app, not to the sheet: closing the sheet does not stop
// the download, and opening it again shows where it got to. The download
// carries on from where the internet dropped, is checked against the SHA-256
// GitHub publishes, then waits in the phone's Download folder; Android
// removes nothing by itself, so UpdateInstall.kt deletes the file as soon as
// the new version is in. Every failure says what really happened.

import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart' show AppLifecycleListener;
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';

import '../data/l10n.dart';
import '../screens/about.dart' show appVersion;
import 'os.dart';
import 'updates.dart';

enum UpdateStage { idle, permission, downloading, checking, installing, ready }

/// Why an update stopped. The first three belong to the download.
enum UpdateTrouble {
  network,
  storage,
  corrupt,
  untrusted,
  otherKey,
  older,
  notAllowed,
  blocked,
  cancelled,
  failed;

  static UpdateTrouble of(String word) => switch (word) {
    'storage' => storage,
    'corrupt' || 'missing' => corrupt,
    'untrusted' => untrusted,
    'otherKey' => otherKey,
    'older' => older,
    'blocked' => blocked,
    'cancelled' => cancelled,
    _ => failed,
  };

  /// Trying the file as an ordinary download may get past the phone's maker.
  /// «Cancelled» too: Xiaomi says so when nobody cancelled anything.
  bool get canOpenFile =>
      this == blocked || this == failed || this == cancelled;

  String get message => switch (this) {
    network => L10n.tr(
      'النت قطع في النص. اللي نزل محفوظ، دوس وهيكمّل من مكانه.',
      'The internet dropped. What arrived is kept: tap to carry on from there.',
    ),
    storage => L10n.tr(
      'مفيش مساحة كفاية على التليفون. فضّي حوالي ٣٠٠ ميجا وجرّب تاني.',
      'Not enough storage. Free about 300 MB and try again.',
    ),
    corrupt => L10n.tr(
      'الملف نزل ناقص أو متغيّر، فاتمسح. دوس وهينزل من جديد.',
      'The file arrived damaged, so it was removed. Tap to download it again.',
    ),
    untrusted => L10n.tr(
      'الملف ده مش نسخة أوبة الأصلية، فاتمسح لأمانك.',
      'This file is not a genuine AWBAH build, so it was removed for your safety.',
    ),
    otherKey => L10n.tr(
      'النسخة اللي عندك متوقّعة بمفتاح مختلف، وأندرويد بيمنع التحديث فوقها. اعمل نسخة احتياطية من «البروفايل»، امسح أوبة، ونزّلها من جديد. مرة واحدة بس.',
      'Your copy was signed with a different key, so Android refuses to update it. Make a backup from Profile, remove AWBAH and install it again. Only this once.',
    ),
    older => L10n.tr(
      'النسخة اللي عندك أحدث من دي، فمش محتاج تنزّلها.',
      'Your copy is newer than this one, so there is nothing to install.',
    ),
    notAllowed => L10n.tr(
      'أندرويد محتاج إذنك إن أوبة تثبّت التحديث. دوس تاني وفعّل «السماح من هذا المصدر».',
      'Android needs your permission for AWBAH to install the update. Tap again and turn on “Allow from this source”.',
    ),
    blocked => L10n.tr(
      'التليفون منع التثبيت من جوه أوبة. افتح الملف من التنزيلات وثبّته.',
      'The phone blocked installing from inside AWBAH. Open the file from Downloads instead.',
    ),
    cancelled => L10n.tr(
      'التثبيت اتلغى. الملف محفوظ في التنزيلات، ثبّته وقت ما تحب.',
      'Installation cancelled. The file is kept in Downloads for whenever you like.',
    ),
    failed => L10n.tr(
      'أندرويد ماقدرش يكمّل التثبيت. الملف سليم ومحفوظ في التنزيلات.',
      'Android could not finish installing. The file is fine and kept in Downloads.',
    ),
  };
}

class UpdateStopped implements Exception {
  const UpdateStopped(this.why);
  final UpdateTrouble why;
  @override
  String toString() => 'UpdateStopped($why)';
}

/// Fetches [url] into [part], carrying on from what is already there. A
/// dropped connection is taken up again up to [tries] times in a row (any
/// progress starts the count over).
Future<void> fetchUpdate(
  Uri url,
  File part, {
  int? size,
  int tries = 5,
  Duration stall = const Duration(seconds: 45),
  Duration Function(int failed)? wait,
  void Function(double)? onProgress,
}) async {
  final client = http.Client();
  var failed = 0;
  try {
    while (true) {
      var have = part.existsSync() ? part.lengthSync() : 0;
      if (size != null && have > size) {
        part.deleteSync();
        have = 0;
      }
      if (size != null && have == size) return;
      final before = have;
      try {
        final req = http.Request('GET', url)
          ..headers['User-Agent'] = 'AWBAH/$appVersion';
        if (have > 0) req.headers['Range'] = 'bytes=$have-';
        final res = await client.send(req).timeout(stall);
        if (res.statusCode == 416) {
          // what is there does not match what is published: start over
          part.deleteSync();
          throw const HttpException('range');
        }
        if (res.statusCode != 200 && res.statusCode != 206) {
          throw HttpException('HTTP ${res.statusCode}');
        }
        final resumed = res.statusCode == 206;
        if (!resumed) have = 0;
        final total =
            size ??
            (res.contentLength == null ? null : have + res.contentLength!);
        final out = part.openWrite(
          mode: resumed ? FileMode.append : FileMode.write,
        );
        try {
          await for (final chunk in res.stream.timeout(stall)) {
            out.add(chunk);
            have += chunk.length;
            if (total != null && total > 0) {
              onProgress?.call((have / total).clamp(0.0, 1.0));
            }
          }
        } finally {
          await out.close();
        }
        if (total == null || have >= total) return;
        throw const HttpException('short');
      } on FileSystemException {
        throw const UpdateStopped(UpdateTrouble.storage);
      } catch (_) {
        if (have > before) failed = 0;
        if (++failed >= tries) {
          throw const UpdateStopped(UpdateTrouble.network);
        }
        await Future<void>.delayed(
          wait?.call(failed) ?? Duration(seconds: 1 << failed),
        );
      }
    }
  } finally {
    client.close();
  }
}

class UpdateJob extends ChangeNotifier {
  UpdateJob._() {
    // T-112: back in AWBAH after the connection dropped: carry on by itself
    AppLifecycleListener(
      onResume: () {
        final u = _last;
        if (u != null &&
            stage == UpdateStage.idle &&
            trouble == UpdateTrouble.network) {
          unawaited(run(u));
        }
      },
    );
  }
  static final I = UpdateJob._();

  static const _ch = MethodChannel('awbah/files');

  UpdateStage stage = UpdateStage.idle;
  double progress = 0;
  UpdateTrouble? trouble;
  String version = '';
  UpdateInfo? _last;

  bool get busy =>
      stage == UpdateStage.permission ||
      stage == UpdateStage.downloading ||
      stage == UpdateStage.checking;

  void _set(UpdateStage s, {UpdateTrouble? why}) {
    stage = s;
    trouble = why;
    notifyListeners();
  }

  /// Opening the sheet: is this version waiting in Downloads already?
  Future<void> look(UpdateInfo u) async {
    if (busy || stage == UpdateStage.installing || !OS.android) return;
    if (version != u.version) {
      version = u.version;
      progress = 0;
      stage = UpdateStage.idle;
      trouble = null;
    }
    final saved = await _saved();
    if (busy) return;
    _set(saved ? UpdateStage.ready : UpdateStage.idle, why: trouble);
  }

  Future<bool> _saved() async {
    try {
      return await _ch.invokeMethod<String>('savedUpdate', {
            'version': version,
          }) !=
          null;
    } catch (_) {
      return false;
    }
  }

  /// The one button: permission, download, check, install, whatever is left.
  Future<void> run(UpdateInfo u) async {
    if (busy) return;
    version = u.version;
    _last = u;
    _ch.setMethodCallHandler(_heard);
    try {
      // asked before the download: some phones close the app when it is given
      _set(UpdateStage.permission);
      if (await _ch.invokeMethod<bool>('askInstall') != true) {
        _set(
          await _saved() ? UpdateStage.ready : UpdateStage.idle,
          why: UpdateTrouble.notAllowed,
        );
        return;
      }
      if (!await _saved()) await _fetch(u);
      _set(UpdateStage.installing);
      await _ch.invokeMethod<bool>('installUpdate', {'version': version});
    } on UpdateStopped catch (e) {
      await _note({});
      _set(UpdateStage.idle, why: e.why);
    } catch (_) {
      await _note({});
      _set(
        await _saved() ? UpdateStage.ready : UpdateStage.idle,
        why: UpdateTrouble.failed,
      );
    }
  }

  /// The download's own notification, which also keeps Android from freezing
  /// AWBAH once the user leaves it. Empty: take it away.
  Future<void> _note(Map<String, Object> what) async {
    try {
      await _ch.invokeMethod<bool>('updateNote', what);
    } catch (_) {}
  }

  Future<void> _fetch(UpdateInfo u) async {
    final uri = UpdateChecker.checkedApkUrl(u);
    // Android 8 and 9 want a permission to write to Downloads; newer ones
    // don't, and don't ask. Refused: the update installs all the same.
    await Permission.storage.request().catchError(
      (_) => PermissionStatus.denied,
    );
    final dir = await getApplicationSupportDirectory();
    final name = version.replaceAll(RegExp(r'[^0-9A-Za-z._-]'), '');
    final part = File('${dir.path}/AWBAH-$name-update.apk.part');
    progress = 0;
    _set(UpdateStage.downloading);
    var shown = -1;
    final apk = File('${dir.path}/AWBAH-$name-update.apk');
    // T-112: arrived whole last time, but the phone stopped before keeping it
    final whole =
        u.apkSize != null && apk.existsSync() && apk.lengthSync() == u.apkSize;
    if (!whole) {
      await _note({
        'title': L10n.tr('بينزّل تحديث أوبة', 'Downloading the AWBAH update'),
        'ready': L10n.tr('تحديث أوبة جاهز', 'The AWBAH update is ready'),
        'tap': L10n.tr('دوس عشان تثبّته.', 'Tap to install it.'),
        'channel': L10n.tr('تنزيل التحديث', 'Update download'),
      });
      await fetchUpdate(
        uri,
        part,
        size: u.apkSize,
        onProgress: (p) {
          progress = p;
          final pct = (p * 100).floor();
          if (pct == shown) return;
          shown = pct;
          unawaited(_note({'pct': pct}));
          notifyListeners();
        },
      );
      await part.rename(apk.path);
    }
    _set(UpdateStage.checking);
    final why =
        await _ch.invokeMethod<String>('keepUpdate', {
          'path': apk.path,
          'version': version,
          'sha256': u.apkSha256,
        }) ??
        'failed';
    if (why != 'ok') throw UpdateStopped(UpdateTrouble.of(why));
  }

  Future<void> _heard(MethodCall c) async {
    if (c.method != 'updateStatus') return;
    final w = c.arguments as String? ?? '';
    if (w == 'asking') return; // Android's own question is on screen
    if (w == 'ok') return _set(UpdateStage.idle);
    _set(
      await _saved() ? UpdateStage.ready : UpdateStage.idle,
      why: UpdateTrouble.of(w),
    );
  }

  /// The APK opened like any file, where installing from inside is blocked.
  Future<void> openFile() async {
    try {
      await _ch.invokeMethod<bool>('openUpdateFile', {'version': version});
    } catch (_) {
      _set(stage, why: UpdateTrouble.failed);
    }
  }
}
