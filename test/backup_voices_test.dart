import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';
import 'package:sakina/data/settings.dart';
import 'package:sakina/services/local_backup.dart';
import 'package:sakina/services/muhasabah.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakePaths extends PathProviderPlatform with MockPlatformInterfaceMixin {
  _FakePaths(this.root);
  final String root;
  @override
  Future<String?> getApplicationSupportPath() async => root;
}

void main() {
  late Directory tmp;
  setUp(() async {
    tmp = await Directory.systemTemp.createTemp('awbah_backup_');
    PathProviderPlatform.instance = _FakePaths('${tmp.path}/new_install');
    SharedPreferences.setMockInitialValues({});
    await Settings.I.load();
  });
  tearDown(() => tmp.delete(recursive: true));

  test(
    'restore re-homes adhan voices from an old install into this one',
    () async {
      final s = Settings.I;
      final recording = List<int>.generate(4096, (i) => i % 251);
      // Paths written by the old app.sakina.app sandbox: they don't exist here.
      s.customVoices = [
        CustomVoice(
          'my_1',
          'My recording',
          '/data/user/0/app.sakina.app/files/audio/my_1.mp3',
        ),
        CustomVoice(
          'pl_068',
          'Nafees',
          '/data/user/0/app.sakina.app/files/audio/pl_068.mp3',
        ),
        CustomVoice('my_2', 'Lost recording', '/nowhere/my_2.mp3'),
      ];
      s.adhanVoice = 'my_1';
      s.fajrVoice = 'my_2';
      final fetched = <String>[];

      final missing = await LocalBackup.I.restoreVoices(
        [
          {'id': 'my_1', 'base64': base64Encode(recording)},
          // a crafted entry for a voice that isn't in the settings is ignored
          {'id': '../../evil', 'base64': base64Encode(recording)},
        ],
        fetch: (id, url) async {
          fetched.add(id);
          expect(url, endsWith('.mp3'));
          final f = File('${tmp.path}/new_install/audio/$id.mp3');
          await f.create(recursive: true);
          await f.writeAsBytes(recording);
          return f;
        },
      );

      expect(missing, 1);
      expect(fetched, ['pl_068']);
      final byId = {for (final v in s.customVoices) v.id: v};
      expect(byId.keys, unorderedEquals(['my_1', 'pl_068']));
      for (final v in byId.values) {
        expect(v.path, startsWith('${tmp.path}/new_install/audio/'));
        expect(await File(v.path).readAsBytes(), recording);
      }
      // the chosen voice keeps working; the unrecoverable one falls back to the default
      expect(s.adhanVoice, 'my_1');
      expect(s.fajrVoice, 'fajr_jazi');
      expect(File('${tmp.path}/evil.mp3').existsSync(), isFalse);
    },
  );

  test('restoreVoices rejects traversal, symlinks, and external v.path copies while keeping owned files', () async {
    final s = Settings.I;
    final recording = List<int>.generate(1024, (i) => (i * 7) % 251);
    final supportDir = Directory('${tmp.path}/new_install')
      ..createSync(recursive: true);
    final audioDir = Directory('${supportDir.path}/audio')
      ..createSync(recursive: true);
    final otherPkgAudio = Directory('${tmp.path}/data/data/com.other.app/files')
      ..createSync(recursive: true);

    final outsideMp3 = File('${otherPkgAudio.path}/steal.mp3')
      ..writeAsBytesSync(recording);
    final settingsLike = File('${supportDir.path}/sakina.settings.v1')
      ..writeAsBytesSync(recording);
    final symlinkInsideAudio = Link('${audioDir.path}/sym_escape.mp3')
      ..createSync(outsideMp3.path);
    final ownedLegacy = File('${audioDir.path}/legacy_named.mp3')
      ..writeAsBytesSync(recording);

    s.customVoices = [
      CustomVoice('my_outside', 'Outside', outsideMp3.path),
      CustomVoice(
        'my_dotdot',
        'DotDot',
        '${audioDir.path}/../../data/data/com.other.app/files/steal.mp3',
      ),
      CustomVoice('my_symlink', 'Symlink', symlinkInsideAudio.path),
      CustomVoice('my_non_audio', 'NonAudio', settingsLike.path),
      CustomVoice('my_owned', 'OwnedLegacy', ownedLegacy.path),
    ];

    final missing = await LocalBackup.I.restoreVoices(const []);
    expect(missing, 4);
    expect(s.customVoices.map((v) => v.id).toList(), ['my_owned']);
    expect(File('${audioDir.path}/my_outside.mp3').existsSync(), isFalse);
    expect(File('${audioDir.path}/my_dotdot.mp3').existsSync(), isFalse);
    expect(File('${audioDir.path}/my_symlink.mp3').existsSync(), isFalse);
    expect(File('${audioDir.path}/my_non_audio.mp3').existsSync(), isFalse);
    expect(File('${audioDir.path}/my_owned.mp3').readAsBytesSync(), recording);
  });

  test('restoreBackup ignores non-whitelisted preference keys', () async {
    await LocalBackup.I.restoreBackup({
      'app': 'AWBAH',
      'schemaVersion': 1,
      'prefs': {
        'sakina.settings.v1': jsonEncode({'city': 'Alexandria'}),
        'sakina.f.deeds': jsonEncode({'count': 3}),
        'awbah.notified_update_version': '9.9.9.9',
        'drive.linked': true,
        'sakina.inbox.native': '[{"a":"prayed","p":"fajr"}]',
        'profile.photo.path': '/etc/passwd',
      },
    });
    final sp = await SharedPreferences.getInstance();
    expect(sp.getString('sakina.f.deeds'), isNotNull);
    expect(sp.getString('awbah.notified_update_version'), isNull);
    expect(sp.getBool('drive.linked'), isNull);
    expect(sp.getString('sakina.inbox.native'), isNull);
    expect(sp.getString('profile.photo.path'), isNull);
  });

  test(
    'Tasmee history goes out in the backup and comes back checked',
    () async {
      SharedPreferences.setMockInitialValues({
        'tasmee.sessions': '[{"s":112,"f":1,"t":4}]',
        'tasmee.ayahMistakes': '{"112:2":3}',
      });
      final out = await LocalBackup.I.buildBackup();
      final prefs =
          (out['prefs'] ?? (out['payload'] as Map?)?['prefs']) as Map?;
      expect(prefs?['tasmee.sessions'], isNotNull);
      SharedPreferences.setMockInitialValues({});
      await LocalBackup.I.restoreBackup({
        'app': 'AWBAH',
        'schemaVersion': 1,
        'prefs': {
          'tasmee.sessions': '[{"s":112,"f":1,"t":4}]',
          'tasmee.ayahMistakes': 42, // wrong type: dropped
          'tasmee.last': '{not json', // broken: dropped
          'tasmee.firstWords': true,
        },
      });
      final sp = await SharedPreferences.getInstance();
      expect(sp.getString('tasmee.sessions'), isNotNull);
      expect(sp.get('tasmee.ayahMistakes'), isNull);
      expect(sp.get('tasmee.last'), isNull);
      expect(sp.getBool('tasmee.firstWords'), isTrue);
    },
  );

  test(
    'tonight\'s self-reflection is in no backup, and no backup sets it',
    () async {
      SharedPreferences.setMockInitialValues({
        Muhasabah.storeKey: '{"day":"2026-12-29","items":{"fajr":3}}',
        'sakina.f.rawatib.v1': '{}',
      });
      final out = await LocalBackup.I.buildBackup();
      expect(jsonEncode(out), isNot(contains('muhasabah')));
      expect(jsonEncode(out), contains('sakina.f.rawatib.v1'));
      SharedPreferences.setMockInitialValues({});
      await LocalBackup.I.restoreBackup({
        'app': 'AWBAH',
        'schemaVersion': 1,
        'prefs': {Muhasabah.storeKey: '{"day":"x","items":{}}'},
      });
      final sp = await SharedPreferences.getInstance();
      expect(sp.getString(Muhasabah.storeKey), isNull);
    },
  );
}
