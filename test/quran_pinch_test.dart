import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sakina/data/quran.dart';
import 'package:sakina/data/settings.dart';
import 'package:sakina/screens/quran_reader.dart';
import 'package:sakina/theme.dart';

Future<void> _loadFonts() async {
  Future<void> f(String fam, List<String> files) async {
    final l = FontLoader(fam);
    for (final p in files) {
      l.addFont(rootBundle.load('assets/fonts/$p'));
    }
    await l.load();
  }
  await f('ThmanyahSans', [
    'ThmanyahSans-Light.otf',
    'ThmanyahSans-Regular.otf',
    'ThmanyahSans-Medium.otf',
    'ThmanyahSans-Bold.otf',
  ]);
  await f('Hafs', ['UthmanicHafs1Ver18.ttf']);
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await _loadFonts();
    const channels = [
      'sakina/files',
      'sakina/adhan',
      'sakina/wear',
      'xyz.luan/audioplayers',
      'xyz.luan/audioplayers.global',
      'xyz.luan/audioplayers.global/events',
      'plugins.flutter.io/path_provider',
    ];
    for (final c in channels) {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
        MethodChannel(c),
        (call) async => c == 'plugins.flutter.io/path_provider' ? '/tmp' : null,
      );
    }
    await Quran.load();
  });

  testWidgets(
    'two-finger pinch-to-zoom scales MushafReader and SurahReader without breaking PageView swipe',
    (tester) async {
      SharedPreferences.setMockInitialValues({
        'mushaf.size2': 24.0,
        'quran.size2': 26.0,
      });
      await Settings.I.load();
      SK.sync(Brightness.dark);
      await tester.binding.setSurfaceSize(const Size(450, 915));

      await tester.pumpWidget(
        MaterialApp(
          theme: SK.theme(Brightness.dark),
          home: const Directionality(
            textDirection: TextDirection.rtl,
            child: MushafReader(page: 1),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 500));

      // Two-finger pinch out around center of MushafReader.
      final p1 = TestPointer(1, PointerDeviceKind.touch);
      final p2 = TestPointer(2, PointerDeviceKind.touch);
      await tester.sendEventToBinding(p1.down(const Offset(225, 400)));
      await tester.sendEventToBinding(p2.down(const Offset(225, 500)));
      await tester.pump();
      await tester.sendEventToBinding(p1.move(const Offset(225, 330)));
      await tester.sendEventToBinding(p2.move(const Offset(225, 570)));
      await tester.pump(const Duration(milliseconds: 50));

      expect(find.textContaining('حجم الخط'), findsOneWidget);

      await tester.sendEventToBinding(p1.up());
      await tester.sendEventToBinding(p2.up());
      await tester.pump(const Duration(seconds: 2));

      final prefs = await SharedPreferences.getInstance();
      final zoomedMushaf = prefs.getDouble('mushaf.size2') ?? 0;
      expect(zoomedMushaf, greaterThan(28.0));

      // 1-finger swipe in RTL advances Mushaf from page 1 to page 2.
      await tester.drag(find.byType(PageView), const Offset(300, 0));
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.textContaining('صفحة ٢'), findsOneWidget);

      // Verify SurahReader two-finger pinch-to-zoom.
      await tester.pumpWidget(
        MaterialApp(
          theme: SK.theme(Brightness.dark),
          home: const Directionality(
            textDirection: TextDirection.rtl,
            child: SurahReader(n: 1),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 500));

      final q1 = TestPointer(3, PointerDeviceKind.touch);
      final q2 = TestPointer(4, PointerDeviceKind.touch);
      await tester.sendEventToBinding(q1.down(const Offset(225, 380)));
      await tester.sendEventToBinding(q2.down(const Offset(225, 480)));
      await tester.pump();
      await tester.sendEventToBinding(q1.move(const Offset(225, 310)));
      await tester.sendEventToBinding(q2.move(const Offset(225, 550)));
      await tester.pump(const Duration(milliseconds: 50));

      expect(find.textContaining('حجم الخط'), findsOneWidget);

      await tester.sendEventToBinding(q1.up());
      await tester.sendEventToBinding(q2.up());
      await tester.pump(const Duration(seconds: 2));
      final zoomedQuran = prefs.getDouble('quran.size2') ?? 0;
      expect(zoomedQuran, greaterThan(30.0));

      await tester.binding.setSurfaceSize(null);
    },
  );
}
