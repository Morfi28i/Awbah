import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/gestures.dart';
import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

import 'package:path_provider/path_provider.dart';

import '../data/settings.dart';
import '../theme.dart';

/// Smoothness harness (T-08) — compiled in ONLY when the app is built with
/// `--dart-define=AWBAH_PERF=true`; normal builds never run it.
///
/// Phones that block adb touch injection (MIUI) can still be measured: the
/// harness drags the screen from inside the app with synthetic pointer
/// events, switches Liquid Glass / sky style in memory only (never saved, and
/// restored at the end), and prints frame build / raster times to logcat:
///   adb logcat -s flutter | grep AWBAH_PERF
class PerfHarness {
  static const enabled = bool.fromEnvironment('AWBAH_PERF');

  /// Runs when built with `AWBAH_PERF`, OR — on Android — once when a flag
  /// file exists in the app's own external files folder:
  ///   adb shell touch /sdcard/Android/data/app.awbah.app/files/awbah_perf
  /// Only adb / the app itself can write there (scoped storage), the flag is
  /// deleted before the run (one run per flag), and settings are changed in
  /// memory only and restored — so a normal release can be measured on
  /// phones that need a manual approval for every install (MIUI).
  static Future<void> maybeRun() async {
    if (!enabled && !await _flagged()) return;
    await Future<void>.delayed(const Duration(seconds: 14));
    final s = Settings.I;
    final glass0 = s.glassLevel, sky0 = s.skyStyle;
    // name = '<flags>_glass<n>_<sky>_<idle|scroll>'; flags switch single
    // costs off in memory only (see SK.debugNo*), to attribute them.
    final scenarios = <(String, int, String, bool)>[
      ('glass2_living_idle', 2, 'living', false),
      ('glass2_living_scroll', 2, 'living', true),
      ('nofrost_glass2_living_scroll', 2, 'living', true),
      ('noshare_glass2_living_scroll', 2, 'living', true),
      ('noclip_glass2_living_scroll', 2, 'living', true),
      ('nodock_glass2_living_scroll', 2, 'living', true),
      ('noglass_glass2_living_scroll', 2, 'living', true),
      ('nosheet_glass2_living_scroll', 2, 'living', true),
      ('noshadow_glass2_living_scroll', 2, 'living', true),
      ('glass0_living_scroll', 0, 'living', true),
      ('glass2_oled_scroll', 2, 'oled', true),
      ('glass0_oled_scroll', 0, 'oled', true),
      ('glass2_living_scroll_again', 2, 'living', true),
    ];
    debugPrint('AWBAH_PERF start');
    for (final (name, glass, sky, scroll) in scenarios) {
      SK.debugNoShadows = name.startsWith('noshadow');
      SK.debugNoSheetClip = name.startsWith('noclip');
      SK.debugNoDockBlur = name.startsWith('nodock');
      SK.debugNoGlassBlur = name.startsWith('noglass');
      SK.debugNoSheetBlur = name.startsWith('nosheet');
      SK.debugNoCaptureShare = name.startsWith('noshare');
      SK.debugNoSkyFrost = name.startsWith('nofrost');
      s.glassLevel = glass;
      s.skyStyle = sky;
      _touch(s);
      await Future<void>.delayed(const Duration(seconds: 2));
      final timings = <FrameTiming>[];
      void cb(List<FrameTiming> t) => timings.addAll(t);
      SchedulerBinding.instance.addTimingsCallback(cb);
      final sw = Stopwatch()..start();
      var down = true;
      while (sw.elapsed < const Duration(seconds: 10)) {
        if (scroll) {
          await _drag(down);
          down = !down;
        } else {
          await Future<void>.delayed(const Duration(milliseconds: 500));
        }
      }
      SchedulerBinding.instance.removeTimingsCallback(cb);
      debugPrint('AWBAH_PERF $name ${_stats(timings, sw.elapsed)}');
    }
    s.glassLevel = glass0;
    s.skyStyle = sky0;
    _touch(s);
    SK.debugNoShadows = false;
    SK.debugNoSheetClip = false;
    SK.debugNoDockBlur = false;
    SK.debugNoGlassBlur = false;
    SK.debugNoSheetBlur = false;
    SK.debugNoCaptureShare = false;
    SK.debugNoSkyFrost = false;
    debugPrint('AWBAH_PERF done');
  }

  static Future<bool> _flagged() async {
    if (kIsWeb) return false;
    try {
      if (!Platform.isAndroid) return false;
      final dir = await getExternalStorageDirectory();
      if (dir == null) return false;
      final flag = File('${dir.path}/awbah_perf');
      if (!await flag.exists()) return false;
      await flag.delete();
      return true;
    } catch (_) {
      return false;
    }
  }

  // ignore: invalid_use_of_protected_member, invalid_use_of_visible_for_testing_member
  static void _touch(Settings s) => s.notifyListeners();

  static int _ptr = 900;

  /// One smooth finger drag through the middle of the screen (~0.5 s).
  static Future<void> _drag(bool up) async {
    final view = WidgetsBinding.instance.platformDispatcher.views.first;
    final size = view.physicalSize / view.devicePixelRatio;
    final x = size.width / 2;
    final y0 = size.height * (up ? 0.72 : 0.38);
    final y1 = size.height * (up ? 0.38 : 0.72);
    final id = ++_ptr;
    final g = GestureBinding.instance;
    g.handlePointerEvent(
      PointerDownEvent(pointer: id, position: Offset(x, y0)),
    );
    const steps = 24;
    for (var i = 1; i <= steps; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 16));
      final y = y0 + (y1 - y0) * i / steps;
      g.handlePointerEvent(
        PointerMoveEvent(
          pointer: id,
          position: Offset(x, y),
          delta: Offset(0, (y1 - y0) / steps),
        ),
      );
    }
    g.handlePointerEvent(PointerUpEvent(pointer: id, position: Offset(x, y1)));
    await Future<void>.delayed(const Duration(milliseconds: 450));
  }

  static String _stats(List<FrameTiming> t, Duration span) {
    if (t.isEmpty) return 'frames=0';
    List<double> ms(Duration Function(FrameTiming) f) =>
        t.map((e) => f(e).inMicroseconds / 1000).toList()..sort();
    final b = ms((e) => e.buildDuration), r = ms((e) => e.rasterDuration);
    double p(List<double> v, double q) => v[((v.length - 1) * q).round()];
    final slow = t
        .where(
          (e) =>
              e.buildDuration + e.rasterDuration >
              const Duration(milliseconds: 16),
        )
        .length;
    String f(double v) => v.toStringAsFixed(1);
    return 'frames=${t.length} fps=${f(t.length / span.inMilliseconds * 1000)} '
        'build p50=${f(p(b, .5))} p90=${f(p(b, .9))} '
        'raster p50=${f(p(r, .5))} p90=${f(p(r, .9))} max=${f(r.last)} '
        'over16ms=$slow';
  }
}
