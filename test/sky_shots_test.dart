// T-25 visual check: the living sky (Sun / Moon / colours) through a whole day,
// dark and light. Run with --update-goldens to refresh test/shots/sky/*.png.
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sakina/data/settings.dart';
import 'package:sakina/theme.dart';
import 'package:sakina/widgets/living_bg.dart';

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
    await Settings.I.load();
    for (final c in ['dev.fluttercommunity.plus/sensors/method', 'dev.fluttercommunity.plus/sensors/accelerometer']) {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(MethodChannel(c), (_) async => null);
    }
  });
  tearDownAll(() {
    LivingBackground.debugNow = null;
    SK.sync(Brightness.dark);
  });

  // Cairo, 2026-12-04: sunrise 6:36, Dhuhr 11:45, Asr 2:36, Maghrib 4:55.
  // 2026-12-24 adds a near-full Moon.
  final times = <String, DateTime>{
    '1_fajr': DateTime(2026, 12, 4, 5, 40),
    '2_sunrise': DateTime(2026, 12, 4, 7, 0),
    '2b_forenoon': DateTime(2026, 12, 4, 9, 15),
    '3_noon': DateTime(2026, 12, 4, 11, 45),
    '4_asr': DateTime(2026, 12, 4, 15, 0),
    '5_maghrib': DateTime(2026, 12, 4, 16, 45),
    '6_night': DateTime(2026, 12, 4, 21, 0),
    '7_fullmoon': DateTime(2026, 12, 24, 21, 0),
  };
  for (final b in Brightness.values) {
    for (final e in times.entries) {
      testWidgets('${b.name}_${e.key}', (tester) async {
        tester.view.physicalSize = const Size(412, 420) * 2;
        tester.view.devicePixelRatio = 2;
        LivingBackground.debugNow = e.value;
        SK.sync(b);
        await tester.pumpWidget(MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: SK.theme(b),
          home: const LivingBackground(image: 'assets/bg/isha.jpg', orbAt: 175),
        ));
        await tester.pump(const Duration(milliseconds: 700));
        await expectLater(find.byType(LivingBackground), matchesGoldenFile('shots/sky/${b.name}_${e.key}.png'));
        await tester.pumpWidget(const SizedBox());
        await tester.pump(const Duration(seconds: 1));
      });
    }
  }
}
