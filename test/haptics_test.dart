import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sakina/data/settings.dart';
import 'package:sakina/services/haptics.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final calls = <MethodCall>[];
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await Settings.I.load();
    calls.clear();
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(const MethodChannel('awbah/adhan'), (c) async {
          calls.add(c);
          return true;
        });
  });
  tearDown(() => debugDefaultTargetPlatformOverride = null);

  test('T-24: Android pulses go to the motor with bounded timings and amplitudes', () async {
    Settings.I.haptics = true;
    await Haptics.heavyImpact();
    await Haptics.done();
    await Haptics.selectionClick();
    expect(calls.map((c) => c.method), everyElement('buzz'));
    expect(calls, hasLength(3));
    for (final c in calls) {
      final t = (c.arguments['t'] as List).cast<int>();
      final a = (c.arguments['a'] as List).cast<int>();
      expect(t.length, a.length);
      expect(t.fold<int>(0, (s, x) => s + x), lessThanOrEqualTo(400));
      expect(a.every((x) => x >= 0 && x <= 255), isTrue);
    }
  });

  test('T-24: the Haptics switch off means no vibration at all', () async {
    Settings.I.haptics = false;
    await Haptics.heavyImpact();
    await Haptics.done();
    expect(calls, isEmpty);
  });
}
