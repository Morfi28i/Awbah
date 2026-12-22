// T-67: Khushoo mode for the whole phone.
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sakina/data/settings.dart';
import 'package:sakina/services/khushoo.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const ch = MethodChannel('awbah/adhan');
  final calls = <MethodCall>[];
  var reschedules = 0;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await Settings.I.load();
    // the singleton keeps values between tests: back to the defaults
    Settings.I
      ..khushooRinger = 0
      ..khushooDnd = false
      ..khushooCalls = true
      ..khushooMinutes = 0
      ..khushooHold = true;
    calls.clear();
    reschedules = 0;
    KhushooMode.I.resetForTest();
    KhushooMode.onChange = () async => reschedules++;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(ch, (c) async {
          calls.add(c);
          if (c.method == 'khushooOn') {
            return {'ringer': 1, 'dnd': true, 'granted': true};
          }
          return true;
        });
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (_) async => null);
  });

  tearDown(() {
    debugDefaultTargetPlatformOverride = null;
    KhushooMode.I.resetForTest();
    KhushooMode.onChange = null;
  });

  Future<void> settle() => Future<void>.delayed(Duration.zero);

  test(
    'new fields: defaults change nothing, and bad values are clamped',
    () async {
      final s = Settings.I;
      expect(s.khushooRinger, 0);
      expect(s.khushooDnd, isFalse);
      expect(s.khushooCalls, isTrue);
      expect(s.khushooMinutes, 0);
      expect(s.khushooHold, isTrue);
      Future<void> loadWith(Map<String, Object?> j) async {
        SharedPreferences.setMockInitialValues({
          'sakina.settings.v1': jsonEncode(j),
        });
        await s.load();
      }

      await loadWith({
        'khushooRinger': 9,
        'khushooMinutes': 1000,
        'khushooDnd': true,
        'khushooCalls': false,
      });
      expect(s.khushooRinger, 2);
      expect(s.khushooMinutes, Settings.khushooMax);
      expect(s.khushooDnd, isTrue);
      expect(s.khushooCalls, isFalse);
      await loadWith({'khushooMinutes': -4, 'khushooRinger': 'x'});
      expect(s.khushooMinutes, 0);
      expect(s.khushooRinger, 0);
      // and it is saved with the rest (so backups carry it)
      s
        ..khushooRinger = 1
        ..khushooMinutes = 30;
      await s.save();
      final p = await SharedPreferences.getInstance();
      final saved = jsonDecode(p.getString('sakina.settings.v1')!) as Map;
      expect(saved['khushooRinger'], 1);
      expect(saved['khushooMinutes'], 30);
    },
  );

  test(
    'Android: the chosen options reach the phone, and leaving undoes them',
    () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      Settings.I
        ..khushooRinger = 2
        ..khushooDnd = true
        ..khushooCalls = false
        ..khushooMinutes = 20;
      final before = DateTime.now();
      await KhushooMode.I.enter('quran');
      await settle();
      final on = calls.firstWhere((c) => c.method == 'khushooOn');
      final a = on.arguments as Map;
      expect(a['ringer'], 2);
      expect(a['dnd'], isTrue);
      expect(a['calls'], isFalse);
      expect(a['hold'], isTrue);
      final end = DateTime.fromMillisecondsSinceEpoch(a['endAt'] as int);
      expect(end.difference(before).inMinutes, inInclusiveRange(19, 20));
      expect(calls.any((c) => c.method == 'keepScreen'), isTrue);
      expect(KhushooMode.I.holdUntil, isNotNull);
      expect(reschedules, 1, reason: 'reminders inside the session wait');

      // switching screens inside the session does not start it again
      await KhushooMode.I.enter('adhkar');
      await settle();
      expect(calls.where((c) => c.method == 'khushooOn').length, 1);

      await KhushooMode.I.exit();
      await settle();
      expect(calls.any((c) => c.method == 'khushooOff'), isTrue);
      expect(KhushooMode.I.holdUntil, isNull);
      expect(reschedules, 2, reason: 'held reminders come back');
    },
  );

  test('«until I leave» still gives the phone a safety end', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    Settings.I.khushooRinger = 1;
    final before = DateTime.now();
    await KhushooMode.I.enter();
    await settle();
    final a = calls.firstWhere((c) => c.method == 'khushooOn').arguments as Map;
    final end = DateTime.fromMillisecondsSinceEpoch(a['endAt'] as int);
    expect(
      end.difference(before).inMinutes,
      inInclusiveRange(Settings.khushooSafety - 1, Settings.khushooSafety),
    );
    expect(KhushooMode.I.endsAt, isNull);
  });

  testWidgets('a timed session ends by itself', (t) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    Settings.I.khushooMinutes = 10;
    await KhushooMode.I.enter();
    expect(KhushooMode.I.active, isTrue);
    await t.pump(const Duration(minutes: 9));
    expect(KhushooMode.I.active, isTrue);
    await t.pump(const Duration(minutes: 1, seconds: 1));
    expect(KhushooMode.I.active, isFalse);
    debugDefaultTargetPlatformOverride = null;
  });

  test(
    'nothing for the phone when nothing was picked except the hold',
    () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      Settings.I.khushooHold = false; // all off: screen only, as before T-67
      await KhushooMode.I.enter();
      await settle();
      expect(calls.any((c) => c.method == 'khushooOn'), isFalse);
      expect(KhushooMode.I.holdUntil, isNull);
      expect(reschedules, 0);
    },
  );

  test('iPhone: no device call, AWBAH’s own reminders still wait', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    Settings.I
      ..khushooRinger = 2
      ..khushooDnd = true;
    await KhushooMode.I.enter();
    await settle();
    expect(calls.any((c) => c.method.startsWith('khushoo')), isFalse);
    expect(KhushooMode.I.holdUntil, isNotNull);
    expect(reschedules, 1);
  });

  test('launch gives back a session the app lost', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    await KhushooMode.recover();
    expect(calls.single.method, 'khushooOff');
  });
}
