import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:sakina/data/days.dart';
import 'package:sakina/data/settings.dart';
import 'package:sakina/services/auto_backup.dart';
import 'package:sakina/services/drive_backup.dart';
import 'package:sakina/services/muhasabah.dart';
import 'package:sakina/services/notify.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Paths extends PathProviderPlatform {
  _Paths(this.dir);
  final Directory dir;
  @override
  Future<String?> getTemporaryPath() async => dir.path;
  @override
  Future<String?> getApplicationSupportPath() async => dir.path;
  @override
  Future<String?> getApplicationDocumentsPath() async => dir.path;
}

/// T-103: a backup file every week.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final b = AutoBackup.I;
  const ch = MethodChannel('awbah/files');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  late Directory dir;
  late List<MethodCall> calls;
  var answer = 'ok';
  Map<String, String>? picked;
  Map<String, dynamic>? written;

  setUp(() async {
    dir = Directory.systemTemp.createTempSync('awbah-auto');
    PathProviderPlatform.instance = _Paths(dir);
    SharedPreferences.setMockInitialValues({
      Muhasabah.storeKey: '{"day":"2026-12-29","items":{"envy":1}}',
      'sakina.f.deeds': '{"2026-12-29":["الضحى"]}',
    });
    await Settings.I.load();
    Settings.I
      ..onboarded = true
      ..lat = 30.0444
      ..city = 'القاهرة';
    await Settings.I.save();
    answer = 'ok';
    picked = {'uri': 'content://tree/a', 'name': 'نسخ أوبة'};
    calls = [];
    written = null;
    messenger.setMockMethodCallHandler(ch, (c) async {
      calls.add(c);
      if (c.method == 'pickBackupFolder') return picked;
      if (c.method != 'writeBackup') return null;
      final f = File((c.arguments as Map)['path'] as String);
      written = jsonDecode(f.readAsStringSync()) as Map<String, dynamic>;
      return answer;
    });
    await b.load();
  });
  tearDown(() {
    messenger.setMockMethodCallHandler(ch, null);
    debugDefaultTargetPlatformOverride = null;
    dir.deleteSync(recursive: true);
  });

  Future<void> onAndroid(Future<void> Function() body) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    try {
      await body();
    } finally {
      debugDefaultTargetPlatformOverride = null;
    }
  }

  test('off by default, and nothing is written', () async {
    await onAndroid(b.maybeRun);
    expect(b.on, isFalse);
    expect(calls, isEmpty);
  });

  test('turning it on picks a folder and writes at once', () async {
    await onAndroid(() async {
      expect(await b.enable(), isTrue);
      expect(calls.map((c) => c.method), ['pickBackupFolder', 'writeBackup']);
      final a = calls.last.arguments as Map;
      expect(AutoBackup.fileName.hasMatch('${a['name']}'), isTrue);
      expect((a['uri'], a['keep']), ('content://tree/a', 4));
      expect(b.last, isNotNull);
      // nothing more until a week has passed, also after a restart
      await b.load();
      expect((b.on, b.folder), (true, 'نسخ أوبة'));
      await b.maybeRun();
      expect(calls.length, 2);
    });
    // the passing file is not left behind
    expect(dir.listSync().whereType<File>(), isEmpty);
  });

  test('changing one’s mind in the picker leaves it off', () async {
    picked = null;
    await onAndroid(() async => expect(await b.enable(), isFalse));
    expect(b.on, isFalse);
  });

  test('no place and no private answers in the file', () async {
    await onAndroid(b.enable);
    final text = jsonEncode(written);
    expect(written!['app'], 'AWBAH');
    expect(written!['place'], isFalse);
    expect(text, contains('الضحى'));
    expect(text.contains('envy') || text.contains(Muhasabah.storeKey), isFalse);
    final settings =
        jsonDecode(written!['prefs']['sakina.settings.v1'] as String) as Map;
    for (final k in DriveBackup.placeKeys) {
      expect(settings.containsKey(k), isFalse, reason: k);
    }
    // brought back, this phone keeps its own place
    final back = await DriveBackup.withPlaceOfThisPhone(written!);
    final s = jsonDecode(back['prefs']['sakina.settings.v1'] as String) as Map;
    expect(s['lat'], 30.0444);
  });

  test('due by calendar days, and when the clock went back', () async {
    await onAndroid(b.enable);
    final l = b.last!;
    expect(b.due(l.plusDays(6)), isFalse);
    expect(b.due(l.plusDays(7)), isTrue);
    expect(b.due(l.plusDays(-1)), isTrue);
  });

  test('nothing changed: says so; something did: writes', () async {
    await onAndroid(() async {
      await b.enable();
      await b.run();
      expect((calls.last.arguments as Map)['unchanged'], isTrue);
      final sp = await SharedPreferences.getInstance();
      await sp.setString('sakina.f.deeds', '{}');
      await b.run();
      expect((calls.last.arguments as Map)['unchanged'], isFalse);
    });
  });

  test(
    'a lost folder stops it and asks on Today, once fixed goes on',
    () async {
      await onAndroid(() async {
        await b.enable();
        answer = 'lost';
        await b.run();
        expect(b.lost, isTrue);
        await b.load(); // still known after a restart
        expect(b.lost, isTrue);
        final n = calls.length;
        await b.maybeRun();
        expect(calls.length, n);
        answer = 'ok';
        picked = {'uri': 'content://tree/b', 'name': 'جديد'};
        await Notify.fixDeliveryIssue(DeliveryIssueKind.backup);
        expect((b.lost, b.folder), (false, 'جديد'));
        expect((calls.last.arguments as Map)['uri'], 'content://tree/b');
      });
    },
  );

  test('a write that failed is said, and tried again', () async {
    await onAndroid(() async {
      answer = 'failed';
      await b.enable();
      expect((b.failed, b.last), (true, null));
      answer = 'ok';
      await b.maybeRun();
      expect((b.failed, b.last != null), (false, true));
    });
  });

  test(
    'iOS: whole files, four of them, and only its own are deleted',
    () async {
      for (var i = 1; i <= 6; i++) {
        expect(
          await AutoBackup.writeInto(
            dir,
            'AWBAH-Auto-2026-12-0$i.json',
            '{"$i":1}',
          ),
          'ok',
        );
      }
      File('${dir.path}/AWBAH-Backup-2026-01-01.json')
          .writeAsStringSync('mine');
      File('${dir.path}/photo.jpg').writeAsStringSync('mine');
      await AutoBackup.writeInto(dir, 'AWBAH-Auto-2026-12-06.json', '{"n":2}');
      final names = [for (final f in dir.listSync()) f.uri.pathSegments.last]
        ..sort();
      expect(names, [
        'AWBAH-Auto-2026-12-03.json',
        'AWBAH-Auto-2026-12-04.json',
        'AWBAH-Auto-2026-12-05.json',
        'AWBAH-Auto-2026-12-06.json',
        'AWBAH-Backup-2026-01-01.json',
        'photo.jpg',
      ]);
      expect(
        File('${dir.path}/AWBAH-Auto-2026-12-06.json').readAsStringSync(),
        '{"n":2}',
      );
    },
  );

  test('damaged memory of it means off', () async {
    SharedPreferences.setMockInitialValues({AutoBackup.key: '[1'});
    await b.load();
    expect(b.on, isFalse);
  });
}
