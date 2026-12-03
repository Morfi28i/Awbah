import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';
import 'package:sakina/data/settings.dart';
import 'package:sakina/services/local_backup.dart';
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

  test('restore re-homes adhan voices from an old install into this one',
      () async {
    final s = Settings.I;
    final recording = List<int>.generate(4096, (i) => i % 251);
    // Paths written by the old app.sakina.app sandbox: they don't exist here.
    s.customVoices = [
      CustomVoice('my_1', 'My recording', '/data/user/0/app.sakina.app/files/audio/my_1.mp3'),
      CustomVoice('pl_068', 'Nafees', '/data/user/0/app.sakina.app/files/audio/pl_068.mp3'),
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
  });
}
