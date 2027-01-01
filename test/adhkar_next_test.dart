// T-105: tapping «Next» in the moment after a dhikr is finished used to jump
// two adhkar ahead, and crash on the last one.
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sakina/data/adhkar.dart';
import 'package:sakina/data/l10n.dart';
import 'package:sakina/data/settings.dart';
import 'package:sakina/screens/hisn.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('«Next» right after finishing a dhikr moves one, not two', (
    t,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await Settings.I.load();
    for (final c in ['method', 'accelerometer']) {
      t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        MethodChannel('dev.fluttercommunity.plus/sensors/$c'),
        (_) async => null,
      );
    }
    L10n.sync(const Locale('en'));
    t.view.physicalSize = const Size(1200, 1800);
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    const chapter = Chapter('test', 'dua', 'g', [
      Dhikr('first dhikr', 1, 'src'),
      Dhikr('second dhikr', 1, 'src'),
    ]);
    await t.pumpWidget(const MaterialApp(home: AdhkarReader(chapter: chapter)));
    await t.pump(const Duration(seconds: 1));
    await t.tap(find.textContaining('first dhikr', findRichText: true).first);
    await t.pump(const Duration(milliseconds: 100));
    await t.tap(find.text('Next'));
    await t.pump(const Duration(milliseconds: 100));
    await t.pump(const Duration(seconds: 1));
    expect(t.takeException(), isNull);
    expect(
      find.textContaining('second dhikr', findRichText: true),
      findsWidgets,
    );
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 8));
  });
}
