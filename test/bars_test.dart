import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sakina/data/settings.dart';
import 'package:sakina/theme.dart';
import 'package:sakina/widgets/living_bg.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The phone's clock and battery are read against what is behind them, and a
/// page that is open follows a change of theme.
void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await Settings.I.load();
    Settings.I.skyStyle = 'calm';
  });
  tearDown(() {
    LivingBackground.debugNow = null;
    SK.sync(Brightness.dark);
  });

  Widget page(double sheetTop) => Directionality(
    textDirection: TextDirection.rtl,
    child: MediaQuery(
      data: const MediaQueryData(size: Size(400, 800)),
      child: Stack(
        children: [
          const Positioned.fill(
            child: LivingBackground(image: 'x', orbAt: 100),
          ),
          Positioned(
            top: sheetTop,
            left: 0,
            right: 0,
            height: 900,
            child: const Sheet(child: SizedBox()),
          ),
        ],
      ),
    ),
  );

  testWidgets('light theme: white on the sky, dark on the sheet', (
    tester,
  ) async {
    tester.view.padding = const FakeViewPadding(top: 40);
    addTearDown(tester.view.reset);
    SK.sync(Brightness.light);
    LivingBackground.debugNow = DateTime(2026, 12, 29, 23);
    await tester.pumpWidget(page(200));
    await tester.pump(const Duration(seconds: 1));
    expect(SystemChrome.latestStyle?.statusBarIconBrightness, Brightness.light);
    await tester.pumpWidget(page(-60));
    await tester.pump(const Duration(seconds: 1));
    expect(SystemChrome.latestStyle?.statusBarIconBrightness, Brightness.dark);
  });

  testWidgets('an open page is built again when the theme flips', (
    tester,
  ) async {
    SK.sync(Brightness.dark);
    SK.repaintOnFlip();
    await tester.pumpWidget(const _Ink());
    expect(tester.widget<ColoredBox>(find.byType(ColoredBox)).color, SK.bg);
    final dark = SK.bg;
    SK.sync(Brightness.light);
    SK.repaintOnFlip();
    tester.binding.scheduleFrame(); // in the app this runs inside a build
    await tester.pump();
    await tester.pump();
    final now = tester.widget<ColoredBox>(find.byType(ColoredBox)).color;
    expect(now, SK.bg);
    expect(now, isNot(dark));
  });
}

class _Ink extends StatelessWidget {
  const _Ink();
  @override
  Widget build(BuildContext context) => ColoredBox(color: SK.bg);
}
