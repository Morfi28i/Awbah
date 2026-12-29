// T-57: «صامت وقت الصلاة» — the settings screen, the saved settings and the native
// AdhanService must agree on the limits, or a chosen duration is silently cut.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sakina/data/adhan_stop.dart';
import 'package:sakina/data/settings.dart';

void main() {
  final kt = File('android/app/src/main/kotlin/app/sakina/app/AdhanService.kt')
      .readAsStringSync();
  int native(String name) =>
      int.parse(RegExp('const val $name = (\\d+)').firstMatch(kt)!.group(1)!);

  test('native limits equal the app limits', () {
    expect(native('QUIET_AFTER_MIN'), Settings.quietAfterMin);
    expect(native('QUIET_AFTER_MAX'), Settings.quietAfterMax);
    expect(native('QUIET_DUR_MIN'), Settings.quietDurMin);
    expect(native('QUIET_DUR_MAX'), Settings.quietDurMax);
    expect(kt, contains('coerceIn(QUIET_DUR_MIN, QUIET_DUR_MAX)'));
    expect(kt, contains('coerceIn(QUIET_AFTER_MIN, QUIET_AFTER_MAX)'));
  });

  test('the settings screen offers the same range', () {
    final ui = File('lib/screens/settings_screen/alerts.dart')
        .readAsStringSync();
    expect(ui, contains('Settings.quietDurMin,\n'));
    expect(ui, contains('Settings.quietDurMax,\n'));
    expect(ui, contains('Settings.quietAfterMax,\n'));
  });

  test('the end of silence survives a reschedule and a reboot', () {
    // the end is one persistent alarm + a saved time, re-armed by arm() (boot/update/time change)
    expect(kt, contains('QUIET_END_AT'));
    expect(kt, contains('armQuietEnd(ctx)'));
    expect(kt, contains('exitQuiet(ctx, force = true)'));
    // the old per-prayer end alarms are only cancelled, never armed again
    expect(RegExp(r'9300 \+ (n|q)').hasMatch(kt), isFalse);
  });

  test('T-58: every way to silence the adhan reaches Android', () {
    final dart = File('lib/services/notify.dart').readAsStringSync();
    for (final k in ['stopVolume', 'stopPower', 'stopFlip', 'stopShake']) {
      expect(dart, contains("'$k': Settings.I.adhanS"), reason: k);
      expect(kt, contains('cfg.optBoolean("$k"'), reason: k);
    }
    expect(adhanStopWays.length, 4);
  });

  test('T-58: the choices are saved and restored', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
    final s = Settings.I;
    await s.load();
    expect(
      [s.adhanStopVolume, s.adhanStopPower, s.adhanStopFlip, s.adhanStopShake],
      [true, true, true, false],
    );
    s
      ..adhanStopVolume = false
      ..adhanStopPower = false
      ..adhanStopFlip = false
      ..adhanStopShake = true;
    await s.save();
    s
      ..adhanStopVolume = true
      ..adhanStopShake = false;
    await s.load();
    expect(
      [s.adhanStopVolume, s.adhanStopPower, s.adhanStopFlip, s.adhanStopShake],
      [false, false, false, true],
    );
  });

  test('T-59: the adhan opens its own pop-up that closes itself, never the whole app over the lock screen', () {
    final manifest = File('android/app/src/main/AndroidManifest.xml')
        .readAsStringSync();
    final main = RegExp(r'<activity\s+android:name=".MainActivity"[^>]*>')
        .firstMatch(manifest)!
        .group(0)!;
    expect(main.contains('showWhenLocked'), isFalse);
    expect(main.contains('turnScreenOn'), isFalse);
    final alert = RegExp(r'<activity android:name=".AdhanAlertActivity"[^>]*>')
        .firstMatch(manifest)!
        .group(0)!;
    expect(alert, contains('android:exported="false"'));
    expect(alert, contains('android:excludeFromRecents="true"'));
    final svc = File(
      'android/app/src/main/kotlin/app/sakina/app/AdhanService.kt',
    ).readAsStringSync();
    expect(svc, contains('AdhanAlertActivity.close(this)'));
    expect(svc.contains('setFullScreenIntent(open'), isFalse);
    final act = File(
      'android/app/src/main/kotlin/app/sakina/app/AdhanAlertActivity.kt',
    ).readAsStringSync();
    expect(act, contains('finishAndRemoveTask()'));
    expect(act, contains('RECEIVER_NOT_EXPORTED'));
  });

  test(
    'T-99: once the adhan ends its notification has nothing left to silence',
    () {
      final svc = File(
        'android/app/src/main/kotlin/app/sakina/app/AdhanService.kt',
      ).readAsStringSync();
      expect(svc, contains('if (sounding) b.addAction('));
      expect(svc, contains('sounding = false, again = true'));
      // the update is quiet, opens no adhan screen, and never brings back one that was swiped away
      expect(svc, contains('.setOnlyAlertOnce(again)'));
      expect(svc, contains('if (!preview && !again)'));
      expect(svc, contains('activeNotifications.any { it.id == NOTE_ID }'));
    },
  );
}
