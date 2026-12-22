import 'dart:convert';
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';
import 'package:sakina/data/quran.dart';
import 'package:sakina/data/settings.dart';
import 'package:sakina/screens/widgets_gallery.dart';
import 'package:sakina/services/local_backup.dart';
import 'package:sakina/services/achievements.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Paths extends PathProviderPlatform with MockPlatformInterfaceMixin {
  _Paths(this.root);
  final String root;
  @override
  Future<String?> getApplicationSupportPath() async => root;
}

/// A damaged save or a hand-edited backup must never cost the user the
/// good part of their data, nor stop the app from opening.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory tmp;
  final s = Settings.I;
  setUp(() async {
    tmp = await Directory.systemTemp.createTemp('awbah_corrupt_');
    PathProviderPlatform.instance = _Paths(tmp.path);
  });
  tearDown(() => tmp.delete(recursive: true));

  Future<void> boot(Object raw) async {
    s.favourites = {};
    s.tasbihTotal = 0;
    SharedPreferences.setMockInitialValues({
      'sakina.settings.v1': raw is String ? raw : jsonEncode(raw),
    });
    await s.load();
  }

  final good = <String, dynamic>{
    'onboarded': true,
    'name': 'نور 🌙',
    'tasbih': 1234,
    'favs': ['morning_1'],
    'ayahBm': ['2:255'],
    'qada': [1, 2, 3, 4, 5],
  };

  for (final bad in <String, dynamic>{
    'streak': 'seven',
    'offsets': {'fajr': 'x'},
    'alerts': {'fajr': 5},
    'adhanVol': 'loud',
    'customVoices': ['nope'],
    'uiScale': 'big',
    'method': 3.5,
    'todayOrder': 9,
    'prayed': {'fajr': 'yes'},
    'adhkarDone': [1],
    'hijriAdj': '1',
  }.entries) {
    test('one damaged field (${bad.key}) does not wipe the rest', () async {
      await boot({...good, bad.key: bad.value});
      expect(s.tasbihTotal, 1234);
      expect(s.favourites, {'morning_1'});
      expect(s.ayahBookmarks, contains('2:255'));
      expect(s.qada, [1, 2, 3, 4, 5]);
    });
  }

  test('impossible values are not trusted', () async {
    await boot({
      ...good,
      'lat': 9999,
      'lng': -9999,
      'qada': [1],
      'offsets': {'fajr': 999999},
      'dst': 5000,
    });
    expect(s.lat.abs() <= 90 && s.lng.abs() <= 180, isTrue);
    expect(s.qada.length, 5);
  });

  for (final raw in ['', '{', 'null', '[]', '"x"', '{"a":']) {
    test('unreadable save «$raw» still opens', () async => boot(raw));
  }

  test(
    'a backup with wrong value types does not break the next launch',
    () async {
      SharedPreferences.setMockInitialValues({});
      await s.load();
      try {
        await LocalBackup.I.restoreBackup({
          'prefs': {
            'sakina.settings.v1': jsonEncode(good),
            'read.mark': 5,
            'khatma.plan': true,
            'quran.last': 'x',
            'quran.size2': 'big',
            'mushaf.size2': 26,
            'mushaf.last': '9',
            'sakina.f.activity.v1': 7,
            'sakina.f.milestones.v1': 7,
          },
        });
      } catch (_) {}
      final sp = await SharedPreferences.getInstance();
      await ReadMark.load();
      await KhatmaPlan.load();
      await Achievements.I.reload();
      sp.getInt('quran.last');
      sp.getInt('mushaf.last');
      sp.getDouble('quran.size2');
      sp.getDouble('mushaf.size2');
      expect(s.tasbihTotal, 1234);
    },
  );

  testWidgets('every home-screen widget preview ships inside the app', (
    t,
  ) async {
    expect(Directory('assets/widgets').listSync().length, 13);
    await t.pumpWidget(const MaterialApp(home: WidgetsGalleryScreen()));
    final images = t
        .widgetList<Image>(find.byType(Image))
        .where((i) => '${i.image}'.contains('widgets/'));
    expect(images, isNotEmpty);
    expect(images.every((i) => i.image is AssetImage), isTrue);
  });
}
