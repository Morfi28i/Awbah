import 'package:flutter/painting.dart';
import 'dart:ui' show Brightness;
import 'package:flutter_test/flutter_test.dart';
import 'package:sakina/data/settings.dart';
import 'package:sakina/theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await Settings.I.load();
  });

  test('customization hub choices survive a reload (and so the JSON backup)', () async {
    final s = Settings.I
      ..accent = 'emerald'
      ..skyStyle = 'oled'
      ..glassLevel = 0
      ..uiScale = 1.2
      ..startTab = 2
      ..dockLabels = false
      ..reduceMotion = true;
    await s.save();
    await s.load();
    expect(s.accent, 'emerald');
    expect(s.skyStyle, 'oled');
    expect(s.glassLevel, 0);
    expect(s.uiScale, 1.2);
    expect(s.startTab, 2);
    expect(s.dockLabels, isFalse);
    expect(s.reduceMotion, isTrue);
  });

  test('accent presets and glass level drive the theme tokens', () {
    SK.sync(Brightness.dark);
    Settings.I.accent = 'sage';
    expect(SK.lilac, const Color(0xFF819595));
    Settings.I.accent = 'sky';
    expect(SK.lilac, const Color(0xFF7FA6C9));
    Settings.I.glassLevel = 0;
    expect(SK.blurScale, 0);
    Settings.I.glassLevel = 2;
    expect(SK.blurScale, 1);
    Settings.I.accent = 'sage';
  });

  test('a corrupted or crafted hub value falls back to safe defaults', () async {
    SharedPreferences.setMockInitialValues({
      'sakina.settings.v1': '{"accent":"<script>","sky":"../../x","glass":99,"uiScale":9,"startTab":-4}',
    });
    await Settings.I.load();
    expect(Settings.I.accent, 'sage');
    expect(Settings.I.skyStyle, 'living');
    expect(Settings.I.glassLevel, 2);
    expect(Settings.I.uiScale, 1.25);
    expect(Settings.I.startTab, 0);
  });
}
