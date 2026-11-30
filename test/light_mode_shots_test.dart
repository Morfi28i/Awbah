import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sakina/data/adhkar.dart';
import 'package:sakina/data/quran.dart';
import 'package:sakina/data/settings.dart';
import 'package:sakina/screens/about.dart';
import 'package:sakina/screens/adhan_voices.dart';
import 'package:sakina/screens/hisn.dart';
import 'package:sakina/screens/home.dart';
import 'package:sakina/screens/profile.dart';
import 'package:sakina/screens/quran_reader.dart';
import 'package:sakina/screens/settings_screen.dart';
import 'package:sakina/theme.dart';

Future<void> _fonts() async {
  Future<void> f(String fam, List<String> files) async {
    final l = FontLoader(fam);
    for (final p in files) {
      l.addFont(rootBundle.load('assets/fonts/$p'));
    }
    await l.load();
  }

  await f('Plex', [
    'IBMPlexSansArabic-ExtraLight.ttf',
    'IBMPlexSansArabic-Light.ttf',
    'IBMPlexSansArabic-Regular.ttf',
    'IBMPlexSansArabic-Medium.ttf',
    'IBMPlexSansArabic-SemiBold.ttf',
  ]);
  await f('Naskh', ['NotoNaskhArabic.ttf']);
  await f('AmiriQuran', ['AmiriQuran-Regular.ttf']);
  await f('Hafs', ['UthmanicHafs1Ver18.ttf']);
  await f('UthmanTN', ['UthmanTN1-Ver10.otf', 'UthmanTN1B-Ver10.otf']);
  await f('Kitab', ['Kitab-Regular.ttf', 'Kitab-Bold.ttf']);
  await f('Qalam', ['ScheherazadeNew-Regular.ttf', 'ScheherazadeNew-Bold.ttf']);
  await f('ThmanyahSans', ['ThmanyahSans-Light.otf', 'ThmanyahSans-Regular.otf', 'ThmanyahSans-Medium.otf', 'ThmanyahSans-Bold.otf']);
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
    await Settings.I.load();
    Settings.I.onboarded = true;
    Settings.I.themeMode = 'light';
    Settings.I.city = 'البدرشين';
    Settings.I.lat = 29.852;
    Settings.I.lng = 31.277;
    const ch = [
      'dev.fluttercommunity.plus/sensors/method',
      'dev.fluttercommunity.plus/sensors/accelerometer',
      'hemanthraj/flutter_compass',
      'sakina/files',
      'sakina/adhan',
      'sakina/wear',
      'xyz.luan/audioplayers',
      'xyz.luan/audioplayers.global',
      'xyz.luan/audioplayers.global/events',
      'plugins.flutter.io/path_provider',
    ];
    for (final c in ch) {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
        MethodChannel(c),
        (call) async => c == 'plugins.flutter.io/path_provider' ? '/tmp' : null,
      );
    }
  });

  tearDownAll(() {
    SK.sync(Brightness.dark);
    Settings.I.themeMode = 'system';
  });

  final screens = <String, Widget Function()>{
    'today_light': () => const HomeShell(initial: 0),
    'hisn_light': () => const HomeShell(initial: 2),
    'more_light': () => const HomeShell(initial: 4),
    'voices_light': () => const AdhanVoicesScreen(),
    'mushaf_light': () => const MushafReader(page: 3),
    'about_light': () => const AboutScreen(),
    'profile_light': () => const ProfileScreen(),
    'alerts_light': () => const AlertsSettings(),
    'khatm_light': () => AdhkarReader(chapter: chapters.firstWhere((c) => c.title == 'دعاء ختم القرآن')),
  };

  for (final s in screens.entries) {
    testWidgets(s.key, (tester) async {
      tester.view.physicalSize = const Size(412, 915) * 2;
      tester.view.devicePixelRatio = 2;
      await tester.runAsync(_fonts);
      await tester.runAsync(() async {
        await ReadMark.save(7, 24);
        if (await KhatmaPlan.load() == null) {
          final n = DateTime.now();
          final k = KhatmaPlan(
            days: 30,
            started: n.subtract(const Duration(days: 4)),
            dayKey: '${n.year}-${n.month}-${n.day}',
            dayStartPage: 147,
            dayTarget: 16,
            intent: 'لروح جدتي',
            streak: 5,
            completed: 1,
            history: [
              {'at': n.subtract(const Duration(days: 40)).millisecondsSinceEpoch, 'days': 29, 'intent': 'لوالديّ'},
            ],
          );
          await k.save();
        }
        Settings.I.ayahBookmarks.addAll({'2:255', '7:23', '18:10'});
      });
      SK.sync(Brightness.light);
      await tester.pumpWidget(MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: SK.theme(Brightness.light),
        builder: (c, w) {
          SK.sync(Brightness.light);
          return Directionality(textDirection: TextDirection.rtl, child: w!);
        },
        home: s.value(),
      ));
      for (var i = 0; i < 4; i++) {
        await tester.runAsync(() async {
          for (final e in find.byType(Image).evaluate()) {
            try {
              await precacheImage((e.widget as Image).image, e);
            } catch (_) {}
          }
          await Future<void>.delayed(const Duration(milliseconds: 150));
        });
        await tester.pump(const Duration(milliseconds: 300));
      }
      tester.takeException();
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('shots/light/${s.key}.png'));
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 2));
      tester.takeException();
    });
  }
}
