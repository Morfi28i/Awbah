import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/services.dart' show SystemUiOverlayStyle;
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sensors_plus/sensors_plus.dart';

import '../data/days.dart';
import '../data/astro.dart';
import '../data/prayer.dart';
import '../data/settings.dart';
import '../theme.dart';

/// AWBAH Living Sky — Emerald Sanctuary & Warm Desert Gold edition.
/// Adapts automatically to BOTH the user's real city prayer-time phase AND Dark / Light / System mode,
/// featuring twinkling stars, drifting clouds, subtle rotating geometric celestial star mandala,
/// floating golden light motes, shooting stars, and parallax desert-emerald hills.
class LivingBackground extends StatefulWidget {
  const LivingBackground({
    super.key,
    required this.image,
    this.scroll,
    this.scrollOffset,
    this.nearness = 0.25,
    this.pulse = 0,
    this.orbAt = 175,
    this.orbX = 0.5,
    this.frost,
  });

  /// Optional: publishes every sky frame so a frosted [Sheet] above it can
  /// paint this sky blurred itself instead of a screen-capturing
  /// `BackdropFilter` (T-08 P1, see [SkyFrostSource]).
  final SkyFrostSource? frost;

  final String image;
  final ScrollController? scroll;
  final ValueListenable<double>? scrollOffset;
  final double nearness;
  final int pulse;
  final double orbAt;

  /// Horizontal place of the Sun / Moon (0 = left edge, 1 = right edge). Screens
  /// with their own centred focal point (the profile photo) move it aside.
  final double orbX;

  /// Pins the sky clock in tests / golden shots (sun position, moon phase).
  @visibleForTesting
  static DateTime? debugNow;

  /// Ticks once per sky frame (~20/s) while the living sky runs, and is still
  /// otherwise. Slow ornaments (the turning 8-point star) ride on it so they
  /// never ask the engine for extra frames of their own (T-08).
  static final skyFrame = ValueNotifier<int>(0);

  /// Screen y below which every sky drawn so far is a smooth, featureless
  /// gradient (front hill → floor). A live blur of a smooth gradient is the
  /// same gradient, so frosted sheets only need their live blur ABOVE this
  /// line (T-08) — pixel-identical, at a fraction of the GPU cost. It only
  /// ever grows (the most conservative line wins).
  static double frostLimitY = 0;

  /// Decoupled real-time check: true when the living sky itself is nighttime
  /// (regardless of whether Light or Dark theme is selected).
  static bool isNightNow([DateTime? at]) {
    final now = at ?? PrayerEngine.now();
    try {
      final t = PrayerEngine.forDate(now).times;
      final rise = t[Prayer.sunrise]!, set = t[Prayer.maghrib]!;
      return now.isBefore(rise) || !now.isBefore(set);
    } catch (_) {
      return _SkyPhase.now(dark: SK.isDark, at: now).isNight;
    }
  }

  /// True when the painted upper sky gradient is dark enough that overlaid header
  /// labels (such as Profile's name/greeting) need light foreground ink.
  static bool isSkyDarkNow([DateTime? at]) {
    if (Settings.I.skyStyle == 'oled') return SK.isDark;
    final now = at ?? PrayerEngine.now();
    final p = _SkyPhase.now(dark: true, at: now);
    return isNightNow(now) ||
        p.isNight ||
        p.stars > 0.25 ||
        p.mid.computeLuminance() < 0.22;
  }

  @override
  State<LivingBackground> createState() => _LivingBackgroundState();
}

class _LivingBackgroundState extends State<LivingBackground>
    with WidgetsBindingObserver {
  /// The sky drifts slowly (26 s cycle). It used to run on a vsync
  /// AnimationController, which made Flutter composite a brand-new frame at the
  /// display's full 60–120 Hz forever — and every frame re-ran each Liquid
  /// Glass `BackdropFilter` blur over the whole screen. That saturated the GPU
  /// compositor so even SystemUI (notification shade, screenshot editor)
  /// stuttered while AWBAH was open. The sky now advances on a plain timer at
  /// [_skyFps], so the engine only produces ~20 frames/s while idle.
  static const _skyFps = 20;
  static const _cycleMs = 26000;

  StreamSubscription<AccelerometerEvent>? _sub;
  final _tilt = ValueNotifier(Offset.zero);
  final _scroll = ValueNotifier(0.0);
  final _t = ValueNotifier(0.0);
  final _watch = Stopwatch();
  Timer? _timer;
  Offset _target = Offset.zero;
  bool _reduceMotion = false;
  bool _tickerEnabled = true;
  bool _foreground = true;

  // Real-sky facts, recomputed at most once a minute (moon) / hour (eclipses).
  MoonPhase? _moon;
  DateTime? _moonAt;

  MoonPhase _moonNow(DateTime now) {
    if (_moon == null ||
        _moonAt == null ||
        now.difference(_moonAt!).inSeconds.abs() >= 30) {
      _moon = MoonPhase.at(now);
      _moonAt = now;
    }
    return _moon!;
  }

  /// Eclipses visible from the user's city, shared by every sky on screen and
  /// computed off the build path (≈ a few hundred ms of trigonometry in debug),
  /// refreshed at most every 6 hours or when the city changes.
  static List<LocalEclipse> _eclipseCache = const [];
  static String _eclipseKey = '';
  static bool _eclipseBusy = false;
  Timer? _eclipseTimer;

  LocalEclipse? _eclipseNow(DateTime now) {
    final key =
        '${Settings.I.lat.toStringAsFixed(2)},${Settings.I.lng.toStringAsFixed(2)},${now.millisecondsSinceEpoch ~/ 21600000}';
    if (key != _eclipseKey && !_eclipseBusy) {
      _eclipseBusy = true;
      _eclipseTimer = Timer(const Duration(milliseconds: 900), () {
        try {
          _eclipseCache = upcomingEclipses(
            now,
            Settings.I.lat,
            Settings.I.lng,
            limit: 2,
          );
        } catch (_) {
          _eclipseCache = const [];
        }
        _eclipseKey = key;
        _eclipseBusy = false;
        if (mounted) setState(() {});
      });
    }
    for (final e in _eclipseCache) {
      if (e.activeAt(now.toUtc())) return e;
    }
    return null;
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    Settings.I.addListener(_onSettings);
    final ls = WidgetsBinding.instance.lifecycleState;
    _foreground = ls == null || ls == AppLifecycleState.resumed;
    widget.scroll?.addListener(_onScroll);
    widget.scrollOffset?.addListener(_onScrollOffset);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    // false while this sky sits on a covered route / offstage tab
    _tickerEnabled = TickerMode.valuesOf(context).enabled;
    _sync();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    _sync();
  }

  void _onSettings() {
    if (!mounted) return;
    setState(() {});
    _sync();
  }

  /// Runs the sky clock + accelerometer only while the sky is actually visible
  /// (and only for the "living" sky style chosen in the customization hub).
  void _sync() {
    final live =
        _foreground &&
        _tickerEnabled &&
        !_reduceMotion &&
        Settings.I.skyStyle == 'living';
    if (live) {
      _watch.start();
      _timer ??= Timer.periodic(
        const Duration(milliseconds: 1000 ~/ _skyFps),
        (_) => _tick(),
      );
      if (_sub == null) {
        try {
          _sub =
              accelerometerEventStream(
                samplingPeriod: SensorInterval.uiInterval,
              ).listen(
                (e) => _target = Offset(
                  (e.x / 6).clamp(-1, 1),
                  ((e.y - 6) / 6).clamp(-1, 1),
                ),
                onError: (_) {},
                cancelOnError: true,
              );
        } catch (_) {}
      }
    } else {
      _watch.stop();
      _timer?.cancel();
      _timer = null;
      _sub?.cancel();
      _sub = null;
    }
  }

  void _tick() {
    if (!mounted) return;
    final n = Offset.lerp(_tilt.value, _target, 0.35)!;
    if ((n - _tilt.value).distance > 0.004) _tilt.value = n;
    // a pinned test clock freezes the drift too, so golden shots are stable
    if (LivingBackground.debugNow != null) return;
    _t.value = (_watch.elapsedMilliseconds % _cycleMs) / _cycleMs;
    LivingBackground.skyFrame.value++;
  }

  void _onScroll() {
    final o = widget.scroll!.hasClients ? widget.scroll!.offset : 0.0;
    _scroll.value = o.clamp(0, 500);
  }

  void _onScrollOffset() {
    _scroll.value = widget.scrollOffset!.value.clamp(0, 500);
  }

  @override
  void didUpdateWidget(covariant LivingBackground old) {
    super.didUpdateWidget(old);
    if (old.frost != widget.frost) old.frost?._clear();
    if (old.scroll != widget.scroll) {
      old.scroll?.removeListener(_onScroll);
      widget.scroll?.addListener(_onScroll);
    }
    if (old.scrollOffset != widget.scrollOffset) {
      old.scrollOffset?.removeListener(_onScrollOffset);
      widget.scrollOffset?.addListener(_onScrollOffset);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    widget.frost?._clear(); // sheets fall back to the live BackdropFilter
    Settings.I.removeListener(_onSettings);
    if (_eclipseTimer?.isActive ?? false) {
      _eclipseTimer!.cancel();
      _eclipseBusy = false; // let the next sky pick it up
    }
    _sub?.cancel();
    widget.scroll?.removeListener(_onScroll);
    widget.scrollOffset?.removeListener(_onScrollOffset);
    _timer?.cancel();
    _tilt.dispose();
    _scroll.dispose();
    _t.dispose();
    super.dispose();
  }

  _SkyPainter _published(Size size, bool dark, _SkyPainter p) {
    widget.frost?._publish(p, size, SK.bg, dark, p.scroll);
    return p;
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    // Hub option: pure OLED black — no sky painting at all (the lightest choice).
    if (Settings.I.skyStyle == 'oled') {
      widget.frost?._publish(null, MediaQuery.sizeOf(context), SK.bg, dark, 0);
      return ColoredBox(color: SK.bg, child: const SizedBox.expand());
    }
    final viewSize = MediaQuery.sizeOf(context);
    // The orb and its surrounding celestial sky always render on the Dark
    // sanctuary backdrop (even in Light UI theme), while foreground cards/sheets
    // follow Light or Dark theme.
    final now = LivingBackground.debugNow ?? PrayerEngine.now();
    final timed = _SkyPhase.now(dark: true, at: now);
    var night = dark;
    var sunWarm = 0.0; // 0 = high noon sun, 1 = sun on the horizon
    var sunDay = 0.5; // 0 = sunrise, 0.5 = zenith, 1 = Maghrib
    var nightArc =
        0.0; // 0 = Maghrib/Sunrise horizon, 1 = astronomical midnight peak
    var sunPeakLift = 22.0;
    try {
      final t = PrayerEngine.forDate(now).times;
      final rise = t[Prayer.sunrise]!, set = t[Prayer.maghrib]!;
      night = now.isBefore(rise) || !now.isBefore(set);
      sunPeakLift = 16.0 + 10.0 * solarNoonSine(now, Settings.I.lat);
      if (!night) {
        final daySec = set.difference(rise).inSeconds;
        if (daySec > 0) {
          final f = now.difference(rise).inSeconds / daySec;
          sunDay = f.clamp(0.0, 1.0);
          sunWarm = math.pow(1 - math.sin(sunDay * math.pi), 1.6).toDouble();
        } else {
          sunDay = 0.5;
          sunWarm = 0.7;
        }
      } else {
        // Moon's nightly arc from Maghrib to next Sunrise (or yesterday's Maghrib to today's Sunrise).
        DateTime nightStart;
        DateTime nightEnd;
        if (now.isBefore(rise)) {
          nightEnd = rise;
          nightStart = PrayerEngine.forDate(now.plusDays(-1))
              .times[Prayer.maghrib]!;
        } else {
          nightStart = set;
          nightEnd = PrayerEngine.forDate(now.plusDays(1))
              .times[Prayer.sunrise]!;
        }
        final nightSec = nightEnd.difference(nightStart).inSeconds;
        if (nightSec > 0) {
          final nf = (now.difference(nightStart).inSeconds / nightSec).clamp(
            0.0,
            1.0,
          );
          nightArc = math.sin(nf * math.pi).clamp(0.0, 1.0);
        }
      }
    } catch (_) {}
    final moon = _moonNow(now);
    final southern = Settings.I.lat < 0;
    final phase = _SkyPhase(
      top: timed.top,
      mid: timed.mid,
      horizon: timed.horizon,
      hill: timed.hill,
      // real moonlight: warm ivory-silver on deep cosmos
      orbColor: night ? const Color(0xFFEDEAE0) : const Color(0xFFF2F5F5),
      glowColor: timed.glowColor,
      isNight: night,
      stars: night ? timed.stars.clamp(0.35, 1.0) : timed.stars,
      orbRise: timed.orbRise,
    );
    final eclipse = _eclipseNow(now);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      // the clock and battery sit on the top of this sky, which is black at
      // every hour and in both themes
      value: SK.bars(lightStatus: true),
      child: Stack(
        children: [
          Positioned.fill(child: ColoredBox(color: SK.bg)),
          Positioned.fill(
            child: RepaintBoundary(
              child: AnimatedBuilder(
                animation: Listenable.merge([_t, _tilt, _scroll]),
                builder: (_, _) => TweenAnimationBuilder<double>(
                  key: ValueKey(widget.pulse),
                  tween: Tween(begin: widget.pulse == 0 ? 1.0 : 1.55, end: 1.0),
                  duration: const Duration(milliseconds: 600),
                  curve: Curves.easeOutCubic,
                  builder: (_, pulseScale, _) => CustomPaint(
                    painter: _published(
                      viewSize,
                      dark,
                      _SkyPainter(
                        phase: phase,
                        dark: dark,
                        bg: SK.bg,
                        t: _t.value,
                        tilt: _tilt.value,
                        scroll: _scroll.value,
                        orbAt: widget.orbAt,
                        orbXFrac: widget.orbX,
                        sunWarm: sunWarm,
                        sunDay: sunDay,
                        sunPeakLift: sunPeakLift,
                        nightArc: nightArc,
                        southern: southern,
                        nearness: widget.nearness,
                        pulse: pulseScale,
                        moon: moon,
                        eclipse: eclipse?.eclipse.kind,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          Positioned.fill(
            child: ValueListenableBuilder<double>(
              valueListenable: _scroll,
              // T-08: fully transparent until the page scrolls — skip the
              // full-screen blend instead of painting alpha 0 every frame.
              builder: (_, sc, _) => sc <= 0
                  ? const SizedBox.shrink()
                  : IgnorePointer(
                      child: ColoredBox(
                        color: SK.bg.withValues(
                          alpha: (sc / 500 * 0.55).clamp(0, 0.55),
                        ),
                      ),
                    ),
            ),
          ),
          // T-08: this veil is transparent below Alignment(0, -0.58) = 21% of
          // the height, so paint only that band (same gradient, same pixels)
          // instead of filling the whole screen.
          Positioned.fill(
            child: IgnorePointer(
              child: FractionallySizedBox(
                alignment: Alignment.topCenter,
                heightFactor: 0.21,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        const Color(0xFF000000).withValues(alpha: 0.55),
                        const Color(0xFF000000).withValues(alpha: 0),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SkyPhase {
  const _SkyPhase({
    required this.top,
    required this.mid,
    required this.horizon,
    required this.hill,
    required this.orbColor,
    required this.glowColor,
    required this.isNight,
    required this.stars,
    required this.orbRise,
  });

  final Color top;
  final Color mid;
  final Color horizon;
  final Color hill;
  final Color orbColor;
  final Color glowColor;
  final bool isNight;
  final double stars;
  final double orbRise;

  static _SkyPhase lerp(_SkyPhase a, _SkyPhase b, double t) {
    final k = t.clamp(0.0, 1.0);
    return _SkyPhase(
      top: Color.lerp(a.top, b.top, k)!,
      mid: Color.lerp(a.mid, b.mid, k)!,
      horizon: Color.lerp(a.horizon, b.horizon, k)!,
      hill: Color.lerp(a.hill, b.hill, k)!,
      orbColor: Color.lerp(a.orbColor, b.orbColor, k)!,
      glowColor: Color.lerp(a.glowColor, b.glowColor, k)!,
      isNight: k < 0.5 ? a.isNight : b.isNight,
      stars: a.stars + (b.stars - a.stars) * k,
      orbRise: a.orbRise + (b.orbRise - a.orbRise) * k,
    );
  }

  // --- Deep OLED Obsidian & Misty Sage-Teal palettes ---
  static const _nightDark = _SkyPhase(
    top: Color(0xFF000000),
    mid: Color(0xFF06070B),
    horizon: Color(0xFF12151D),
    hill: Color(0xFF000000),
    orbColor: Color(0xFFE8EEEE),
    glowColor: Color(0xFF819595),
    isNight: true,
    stars: 1.0,
    orbRise: 0.14,
  );

  static const _fajrDark = _SkyPhase(
    top: Color(0xFF000000),
    mid: Color(0xFF0B0D12),
    horizon: Color(0xFF1F232E),
    hill: Color(0xFF020305),
    orbColor: Color(0xFFE8EEEE),
    glowColor: Color(0xFF819595),
    isNight: true,
    stars: 0.55,
    orbRise: 0.04,
  );

  static const _sunriseDark = _SkyPhase(
    top: Color(0xFF000000),
    mid: Color(0xFF0F1218),
    horizon: Color(0xFF2B383B),
    hill: Color(0xFF030406),
    orbColor: Color(0xFFF2F5F5),
    glowColor: Color(0xFF819595),
    isNight: false,
    stars: 0.10,
    orbRise: 0.18,
  );

  static const _dhuhrDark = _SkyPhase(
    top: Color(0xFF000000),
    mid: Color(0xFF090B0F),
    horizon: Color(0xFF1E282B),
    hill: Color(0xFF020304),
    orbColor: Color(0xFFF2F5F5),
    glowColor: Color(0xFF819595),
    isNight: false,
    stars: 0.0,
    orbRise: 0.40,
  );

  static const _asrDark = _SkyPhase(
    top: Color(0xFF000000),
    mid: Color(0xFF0C0E14),
    horizon: Color(0xFF22252F),
    hill: Color(0xFF030406),
    orbColor: Color(0xFFE8EEEE),
    glowColor: Color(0xFF819595),
    isNight: false,
    stars: 0.05,
    orbRise: 0.24,
  );

  static const _maghribDark = _SkyPhase(
    top: Color(0xFF000000),
    mid: Color(0xFF0A0C11),
    horizon: Color(0xFF1D202A),
    hill: Color(0xFF000000),
    orbColor: Color(0xFFE0E8E8),
    glowColor: Color(0xFF819595),
    isNight: false,
    stars: 0.35,
    orbRise: 0.05,
  );

  // --- Light Cohesive Mist-Sage & Slate palettes ---
  static const _dayLight = _SkyPhase(
    top: Color(0xFFD2DDDD),
    mid: Color(0xFFE4EBEB),
    horizon: Color(0xFFF3F5F5),
    hill: Color(0xFF4F6666),
    orbColor: Color(0xFFFFFFFF),
    glowColor: Color(0xFF819595),
    isNight: false,
    stars: 0.0,
    orbRise: 0.28,
  );

  static const _eveningLight = _SkyPhase(
    top: Color(0xFFC8D2D4),
    mid: Color(0xFFDFE5E6),
    horizon: Color(0xFFECEFF0),
    hill: Color(0xFF455A5A),
    orbColor: Color(0xFFF7F9F9),
    glowColor: Color(0xFF696773),
    isNight: false,
    stars: 0.15,
    orbRise: 0.12,
  );

  static _SkyPhase now({required bool dark, DateTime? at}) {
    final now = at ?? DateTime.now();
    try {
      final times = PrayerEngine.forDate(now).times;
      final fajr = times[Prayer.fajr]!;
      final sunrise = times[Prayer.sunrise]!;
      final dhuhr = times[Prayer.dhuhr]!;
      final asr = times[Prayer.asr]!;
      final maghrib = times[Prayer.maghrib]!;
      final isha = times[Prayer.isha]!;

      double frac(DateTime a, DateTime b) {
        final span = b.difference(a).inSeconds;
        if (span <= 0) return 0;
        return (now.difference(a).inSeconds / span).clamp(0.0, 1.0);
      }

      if (now.isBefore(fajr)) {
        final pre = fajr.subtract(const Duration(minutes: 40));
        if (now.isAfter(pre)) {
          return lerp(_nightDark, _fajrDark, frac(pre, fajr));
        }
        return _nightDark;
      }
      if (now.isBefore(sunrise)) {
        return lerp(
          _fajrDark,
          dark ? _sunriseDark : _dayLight,
          frac(fajr, sunrise),
        );
      }
      if (!dark) {
        if (now.isBefore(asr)) return _dayLight;
        if (now.isBefore(maghrib)) {
          return lerp(_dayLight, _eveningLight, frac(asr, maghrib));
        }
        if (now.isBefore(isha)) {
          return lerp(
            _eveningLight,
            _nightDark,
            (frac(maghrib, isha) * 1.6).clamp(0.0, 1.0),
          );
        }
        return _nightDark;
      }
      if (now.isBefore(dhuhr)) {
        return lerp(_sunriseDark, _dhuhrDark, frac(sunrise, dhuhr));
      }
      if (now.isBefore(asr)) {
        return lerp(_dhuhrDark, _asrDark, frac(dhuhr, asr));
      }
      if (now.isBefore(maghrib)) {
        return lerp(_asrDark, _maghribDark, frac(asr, maghrib));
      }
      if (now.isBefore(isha)) {
        return lerp(
          _maghribDark,
          _nightDark,
          (frac(maghrib, isha) * 1.6).clamp(0.0, 1.0),
        );
      }
      return _nightDark;
    } catch (_) {
      return dark ? _nightDark : _dayLight;
    }
  }
}

class _SkyPainter extends CustomPainter {
  const _SkyPainter({
    required this.phase,
    required this.dark,
    required this.bg,
    required this.t,
    required this.tilt,
    required this.scroll,
    required this.orbAt,
    required this.nearness,
    required this.pulse,
    this.orbXFrac = 0.5,
    this.sunWarm = 0,
    this.sunDay = 0.5,
    this.sunPeakLift = 22,
    this.nightArc = 0,
    this.southern = false,
    this.moon,
    this.eclipse,
  });

  /// The Moon's real phase (drawn at night) and an eclipse happening right now.
  final MoonPhase? moon;
  final EclipseKind? eclipse;
  final double sunPeakLift;
  final double nightArc;
  final bool southern;

  final _SkyPhase phase;
  final bool dark;
  final Color bg;
  final double t;
  final Offset tilt;
  final double scroll;
  final double orbAt;
  final double nearness;
  final double pulse;
  final double orbXFrac;

  /// 0 = high sun (white-gold), 1 = sun on the horizon (amber / honey).
  final double sunWarm;

  /// The Sun's own day: 0 = sunrise, 0.5 = zenith, 1 = Maghrib. Morning and
  /// afternoon look different (crisp pale gold vs deep amber), not mirrored.
  final double sunDay;

  /// (core, rim, glow) of the Sun through its day — five real keyframes:
  /// rose-orange sunrise, pale-gold forenoon, white zenith, amber Asr light,
  /// crimson Maghrib.
  static const _sunKeys = [
    (Color(0xFFFFE2BC), Color(0xFFEE7E45), Color(0xFFF08A58)),
    (Color(0xFFFFF7E2), Color(0xFFFFD27E), Color(0xFFFFE3A6)),
    (Color(0xFFFFFFFF), Color(0xFFFFF0BE), Color(0xFFFFF4D2)),
    (Color(0xFFFFEDC8), Color(0xFFF5AE52), Color(0xFFF6BD6E)),
    (Color(0xFFFFD2A6), Color(0xFFDC5A34), Color(0xFFE26E45)),
  ];

  (Color, Color, Color) get _sunTone {
    final x = sunDay.clamp(0.0, 1.0) * (_sunKeys.length - 1);
    final i = x.floor().clamp(0, _sunKeys.length - 2);
    final k = x - i;
    final a = _sunKeys[i], b = _sunKeys[i + 1];
    return (
      Color.lerp(a.$1, b.$1, k)!,
      Color.lerp(a.$2, b.$2, k)!,
      Color.lerp(a.$3, b.$3, k)!,
    );
  }

  static final _stars = List.generate(48, (i) {
    final rng = math.Random(1448 + i * 37);
    return (
      rng.nextDouble(),
      rng.nextDouble() * 0.9,
      0.7 + rng.nextDouble() * 1.4,
      rng.nextDouble() * math.pi * 2,
    );
  });

  static final _motes = List.generate(14, (i) {
    final rng = math.Random(900 + i * 19);
    return (
      rng.nextDouble(),
      rng.nextDouble(),
      1.2 + rng.nextDouble() * 1.8,
      rng.nextDouble(),
    );
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    // a short screen (landscape phone, small window) has height × 0.65 < 240:
    // clamp(240, less) throws on every frame, so the floor follows the screen
    final skyMax = size.height * 0.65;
    final skyH = (orbAt + 145).clamp(math.min(240.0, skyMax), skyMax);
    final parallaxY = tilt.dy * 8 - scroll * 0.28;
    final parallaxX = tilt.dx * 9;

    // 1. Sky vertical gradient
    final skyRect = Rect.fromLTWH(0, 0, w, skyH + 90);
    canvas.drawRect(
      skyRect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [phase.top, phase.mid, phase.horizon, bg],
          stops: const [0.0, 0.45, 0.78, 1.0],
        ).createShader(skyRect),
    );

    final orbX = w * orbXFrac + parallaxX * 1.4;
    // By day the Sun climbs with its seasonal noon elevation & solar altitude;
    // by night the Moon traces a smooth arc from Maghrib to dawn.
    final sunLift = phase.isNight
        ? nightArc * 26.0
        : (1 - sunWarm) * sunPeakLift - sunWarm * 8;
    final orbY = orbAt - phase.orbRise * 42 - sunLift + parallaxY * 0.8;

    // 2. Delicate slowly rotating geometric celestial mandala behind the orb
    canvas.save();
    canvas.translate(orbX, orbY);
    canvas.rotate(t * math.pi * 2 * 0.15);
    final skyDark = phase.isNight || phase.stars > 0.25;
    final mandalaPaint = Paint()
      ..color = phase.glowColor.withValues(alpha: skyDark ? 0.08 : 0.14)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;
    const mr = 76.0;
    for (var a = 0; a < 4; a++) {
      canvas.save();
      canvas.rotate(a * math.pi / 8);
      canvas.drawRect(
        Rect.fromCenter(
          center: Offset.zero,
          width: mr * 1.35,
          height: mr * 1.35,
        ),
        mandalaPaint,
      );
      canvas.restore();
    }
    canvas.drawCircle(Offset.zero, mr * 0.98, mandalaPaint);
    canvas.restore();

    // 3. Twinkling stars + occasional golden shooting star
    if (phase.stars > 0.02) {
      final starPaint = Paint();
      for (final s in _stars) {
        final tw = 0.42 + 0.58 * math.sin(t * math.pi * 4 + s.$4);
        final alpha = (phase.stars * tw * 0.78).clamp(0.0, 1.0);
        starPaint.color =
            (skyDark ? const Color(0xFFE8EEEE) : const Color(0xFF4F6666))
                .withValues(alpha: alpha);
        canvas.drawCircle(
          Offset(
            s.$1 * w + parallaxX * 0.35,
            s.$2 * (orbAt + 20) + parallaxY * 0.25,
          ),
          s.$3,
          starPaint,
        );
      }

      if (t > 0.58 && t < 0.67) {
        final p = (t - 0.58) / 0.09;
        final fade = math.sin(p * math.pi);
        final sx = w * (0.80 - 0.45 * p);
        final sy = orbAt * (0.16 + 0.50 * p);
        final tx = sx + 52;
        final ty = sy - 24;
        final shootPaint = Paint()
          ..strokeWidth = 1.8
          ..strokeCap = StrokeCap.round
          ..shader = LinearGradient(
            colors: [
              const Color(
                0xFFD6E2E2,
              ).withValues(alpha: (0.90 * fade * phase.stars).clamp(0.0, 1.0)),
              const Color(0x00819595),
            ],
          ).createShader(Rect.fromPoints(Offset(sx, sy), Offset(tx, ty)));
        canvas.drawLine(Offset(sx, sy), Offset(tx, ty), shootPaint);
      }
    }

    // 4. Layered soft drifting clouds
    final cloudShift = t * w * 0.18;
    _drawCloud(
      canvas,
      orbAt * 0.44 + parallaxY * 0.4,
      (w * 0.20 + cloudShift) % (w + 180) - 90,
      155,
      26,
      skyDark ? 0.08 : 0.22,
    );
    _drawCloud(
      canvas,
      orbAt * 0.66 + parallaxY * 0.45,
      (w * 0.74 - cloudShift * 0.7) % (w + 220) - 110,
      195,
      30,
      skyDark ? 0.06 : 0.18,
    );
    _drawCloud(
      canvas,
      orbAt * 0.30 + parallaxY * 0.3,
      (w * 0.52 + cloudShift * 0.45) % (w + 160) - 80,
      125,
      20,
      skyDark ? 0.05 : 0.15,
    );

    // 5. Breathing golden halo around the orb
    final breath = 0.5 + 0.5 * math.sin(t * math.pi * 6);
    final glowR = (135 + 38 * nearness) * pulse;
    final glowAlpha = ((0.26 + 0.18 * nearness + 0.07 * breath) * pulse).clamp(
      0.0,
      0.58,
    );
    // Sky canvas behind Sun/Moon always uses dark-cosmos ink even in Light theme.
    final canvasDark = dark || phase.top.computeLuminance() < 0.15;
    final haloColor = phase.isNight
        ? Color.lerp(phase.glowColor, const Color(0xFFC9D3D6), 0.35)!
        : Color.lerp(phase.glowColor, _sunTone.$3, canvasDark ? 0.55 : 0.7)!;
    canvas.drawCircle(
      Offset(orbX, orbY),
      glowR,
      Paint()
        ..shader =
            RadialGradient(
              colors: [
                haloColor.withValues(alpha: glowAlpha),
                haloColor.withValues(alpha: 0),
              ],
              stops: const [0.0, 0.72],
            ).createShader(
              Rect.fromCircle(center: Offset(orbX, orbY), radius: glowR),
            ),
    );

    // 6. Celestial orb (golden crescent at night, luminous warm sun during day)
    if (eclipse == EclipseKind.solar && !phase.isNight) {
      // solar eclipse: a dark disc with a glowing corona
      canvas.drawCircle(
        Offset(orbX, orbY),
        46,
        Paint()
          ..shader =
              RadialGradient(
                colors: [
                  Colors.white.withValues(alpha: 0.55),
                  Colors.white.withValues(alpha: 0),
                ],
                stops: const [0.5, 1.0],
              ).createShader(
                Rect.fromCircle(center: Offset(orbX, orbY), radius: 46),
              ),
      );
      canvas.drawCircle(
        Offset(orbX, orbY),
        24,
        Paint()..color = const Color(0xFF07080C),
      );
    } else if (phase.isNight) {
      if (eclipse == EclipseKind.lunar) {
        // lunar eclipse: the whole disc glows a soft copper
        canvas.drawCircle(
          Offset(orbX, orbY),
          34,
          Paint()..color = const Color(0xFFB8734D).withValues(alpha: 0.18),
        );
        canvas.drawCircle(
          Offset(orbX, orbY),
          25,
          Paint()..color = const Color(0xFFB0684A).withValues(alpha: 0.92),
        );
      } else if (moon != null) {
        _drawMoonPhase(canvas, Offset(orbX, orbY), 25, phase.orbColor, moon!);
      } else {
        _drawCrescent(canvas, Offset(orbX - 4, orbY - 4), 25, phase.orbColor);
      }
    } else {
      // low sun looks bigger (as the eye sees it on the horizon)
      _drawSun(canvas, Offset(orbX, orbY), 24 * (1 + 0.3 * sunWarm));
    }

    // 7. Gentle rising golden light motes
    final motePaint = Paint();
    for (final m in _motes) {
      final prog = (t + m.$4) % 1.0;
      final mx = m.$1 * w + math.sin(prog * math.pi * 2) * 14 + parallaxX * 0.6;
      final my = (orbAt + 55) - prog * 130 + parallaxY * 0.5;
      final fade = math.sin(prog * math.pi);
      motePaint.color = phase.glowColor.withValues(
        alpha: (fade * (skyDark ? 0.40 : 0.25)).clamp(0.0, 1.0),
      );
      canvas.drawCircle(Offset(mx, my), m.$3, motePaint);
    }

    // 8. Distant emerald ridge + primary foreground sanctuary hill
    final hillTop = orbAt + 14 + parallaxY * 0.55;
    // hill crest (+36) + 3σ of the sheet blur (26) + tilt / parallax margin
    final frost = orbAt + 14 + 36 + 80 + 12;
    if (frost > LivingBackground.frostLimitY) {
      LivingBackground.frostLimitY = frost;
    }
    final backHill = Path()
      ..moveTo(-20, hillTop + 42)
      ..quadraticBezierTo(w * 0.22, hillTop - 6, w * 0.52, hillTop + 26)
      ..quadraticBezierTo(w * 0.84, hillTop + 2, w + 20, hillTop + 34)
      ..lineTo(w + 20, size.height)
      ..lineTo(-20, size.height)
      ..close();
    canvas.drawPath(
      backHill,
      Paint()..color = phase.hill.withValues(alpha: skyDark ? 0.55 : 0.35),
    );

    final frontHill = Path()
      ..moveTo(-20, hillTop + 34)
      ..quadraticBezierTo(w * 0.5, hillTop - 22, w + 20, hillTop + 36)
      ..lineTo(w + 20, size.height)
      ..lineTo(-20, size.height)
      ..close();
    final hillRect = Rect.fromLTWH(
      0,
      hillTop - 22,
      w,
      size.height - hillTop + 40,
    );
    canvas.drawPath(
      frontHill,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            phase.hill,
            canvasDark && !dark ? const Color(0xFF04060A) : bg,
          ],
          stops: const [0.0, 0.36],
        ).createShader(hillRect),
    );
  }

  void _drawCloud(
    Canvas canvas,
    double y,
    double x,
    double cw,
    double ch,
    double alpha,
  ) {
    final rect = Rect.fromCenter(center: Offset(x, y), width: cw, height: ch);
    canvas.drawOval(
      rect,
      Paint()
        ..shader = RadialGradient(
          colors: [
            const Color(0xFFE8EEEE).withValues(alpha: alpha),
            const Color(0x00819595),
          ],
        ).createShader(rect),
    );
  }

  /// The Sun as it really changes through its day ([sunDay], [sunWarm]):
  /// near the horizon a big, refraction-flattened rose / crimson disc with no
  /// rays, a wide horizontal glow and faint mirage bands; climbing, its rays
  /// grow in; at the zenith a smaller white-hot disc with long slim rays.
  void _drawSun(Canvas canvas, Offset c, double r) {
    final (core, rim, glow) = _sunTone;
    final canvasDark = dark || phase.top.computeLuminance() < 0.15;
    final glowK = canvasDark ? 1.0 : 0.85;
    final low = sunWarm.clamp(0.0, 1.0); // 1 = on the horizon
    final high = 1 - low;

    // corona — wider and flatter when low (light spread along the horizon)
    final cr = r * (3.1 + 0.6 * low);
    final coronaRect = Rect.fromCenter(
      center: c,
      width: cr * 2 * (1 + 0.55 * low),
      height: cr * 2 * (1 - 0.18 * low),
    );
    canvas.drawOval(
      coronaRect,
      Paint()
        ..shader = RadialGradient(
          colors: [
            glow.withValues(alpha: (0.55 + 0.12 * low) * glowK),
            glow.withValues(alpha: (0.18 + 0.08 * low) * glowK),
            glow.withValues(alpha: 0),
          ],
          stops: const [0.30, 0.55, 1.0],
        ).createShader(coronaRect),
    );

    // rays: grow in as the Sun climbs, longest and slimmest at the zenith
    final rayA = math.pow(high, 1.4).toDouble();
    if (rayA > 0.03) {
      final rr = r * (2.2 + 1.9 * high);
      final rays = Path();
      for (var i = 0; i < 12; i++) {
        final a = i * math.pi / 6 + t * math.pi * 2 * 0.05;
        final len = i.isEven ? rr : rr * 0.72;
        final half = 0.06 - 0.025 * high;
        rays
          ..moveTo(
            c.dx + math.cos(a - half) * r * 1.05,
            c.dy + math.sin(a - half) * r * 1.05,
          )
          ..lineTo(c.dx + math.cos(a) * len, c.dy + math.sin(a) * len)
          ..lineTo(
            c.dx + math.cos(a + half) * r * 1.05,
            c.dy + math.sin(a + half) * r * 1.05,
          )
          ..close();
      }
      canvas.drawPath(
        rays,
        Paint()
          ..shader = RadialGradient(
            colors: [
              glow.withValues(alpha: 0.32 * rayA * glowK),
              glow.withValues(alpha: 0),
            ],
            stops: const [0.25, 1.0],
          ).createShader(Rect.fromCircle(center: c, radius: rr)),
      );
    }

    // disc — flattened by refraction near the horizon; core tighter at noon
    final disc = Rect.fromCenter(
      center: c,
      width: r * 2,
      height: r * 2 * (1 - 0.13 * low * low),
    );
    canvas.drawOval(
      disc,
      Paint()
        ..shader = RadialGradient(
          colors: [Colors.white, core, rim],
          stops: [0.0, 0.45 + 0.2 * high, 1.0],
        ).createShader(disc),
    );

    // faint mirage bands across the low Sun (heat haze over the horizon)
    final haze = ((low - 0.55) / 0.45).clamp(0.0, 1.0);
    if (haze > 0) {
      canvas.save();
      canvas.clipPath(Path()..addOval(disc));
      final band = Paint()
        ..color = rim.withValues(alpha: 0.32 * haze)
        ..strokeWidth = 1.0;
      for (final y in const [0.28, 0.52, 0.72]) {
        final dy = c.dy + disc.height / 2 * y;
        final sway = math.sin(t * math.pi * 2 * 0.4 + y * 9) * 2;
        canvas.drawLine(
          Offset(disc.left, dy + sway * 0.3),
          Offset(disc.right, dy - sway * 0.3),
          band,
        );
      }
      canvas.restore();
    }

    // thin soft bloom just outside the limb — stronger at the zenith
    final bloom = disc.inflate(r * 0.25);
    canvas.drawOval(
      bloom,
      Paint()
        ..shader = RadialGradient(
          colors: [
            rim.withValues(alpha: 0.0),
            rim.withValues(alpha: 0.25 + 0.2 * high),
            rim.withValues(alpha: 0),
          ],
          stops: const [0.70, 0.80, 1.0],
        ).createShader(bloom),
    );
  }

  // Soft lunar "seas" (maria) as (dx, dy, radius) in units of the Moon radius,
  // roughly where Imbrium, Serenitatis, Tranquillitatis, Crisium and Procellarum sit.
  static const _maria = [
    (-0.25, -0.28, 0.42),
    (0.20, -0.30, 0.30),
    (0.30, 0.04, 0.34),
    (0.60, -0.08, 0.18),
    (-0.42, 0.14, 0.44),
    (0.04, 0.42, 0.24),
  ];

  /// The Moon in its true phase: a faint earthshine disc plus the lit part,
  /// bounded by the limb and an elliptical terminator (lit on the right while
  /// waxing, on the left while waning). The lit part has ivory moonlight,
  /// limb shading and soft maria, so it reads as the real Moon on any sky.
  void _drawMoonPhase(
    Canvas canvas,
    Offset c,
    double r,
    Color color,
    MoonPhase m,
  ) {
    final canvasDark = dark || phase.top.computeLuminance() < 0.15;
    final k = m.illumination.clamp(0.0, 1.0);
    // silvery moonglow, stronger the fuller the Moon
    final gr = r * 2.6;
    canvas.drawCircle(
      c,
      gr,
      Paint()
        ..shader = RadialGradient(
          colors: [
            const Color(0xFFE9ECEA)
                .withValues(alpha: (0.10 + 0.22 * k) * (canvasDark ? 1 : 0.8)),
            const Color(0xFFE9ECEA).withValues(alpha: 0),
          ],
          stops: const [0.35, 1.0],
        ).createShader(Rect.fromCircle(center: c, radius: gr)),
    );
    // earthshine: the dark side stays faintly visible (even at New Moon / محاق)
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..color = (canvasDark ? color : const Color(0xFF5E7274)).withValues(
          alpha: k < 0.02
              ? (canvasDark ? 0.08 : 0.11)
              : (canvasDark ? 0.05 : 0.09),
        ),
    );
    if (k < 0.02) {
      // Subtle veiled silver silhouette ring so New Moon (محاق) stays legible.
      canvas.drawCircle(
        c,
        r,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.9
          ..color = (canvasDark ? color : const Color(0xFF4F6666)).withValues(
            alpha: canvasDark ? 0.22 : 0.26,
          ),
      );
      return;
    }
    final a = r * (1 - 2 * k).abs(); // terminator half-width
    final lit = Path()
      ..moveTo(c.dx, c.dy - r)
      ..arcTo(
        Rect.fromCircle(center: c, radius: r),
        -math.pi / 2,
        math.pi,
        false,
      )
      ..arcTo(
        Rect.fromCenter(center: c, width: 2 * a, height: 2 * r),
        math.pi / 2,
        k < 0.5 ? -math.pi : math.pi,
        false,
      )
      ..close();
    canvas.save();
    // Northern hemisphere: waxing lit on the right, waning on the left.
    // Southern hemisphere: horizontally mirrored relative to observer.
    final flipLit = southern ? m.waxing : !m.waxing;
    if (flipLit) {
      canvas.translate(c.dx * 2, 0);
      canvas.scale(-1, 1);
    }
    _paintLunarSurface(canvas, lit, c, r, color);
    canvas.restore();
  }

  /// Fills [lit] with moonlight: bright ivory centre, slightly greyer limb,
  /// then low-contrast maria clipped to the lit part.
  void _paintLunarSurface(
    Canvas canvas,
    Path lit,
    Offset c,
    double r,
    Color color,
  ) {
    final rect = Rect.fromCircle(center: c, radius: r);
    canvas.drawPath(
      lit,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(0.25, -0.2),
          colors: [
            Color.lerp(color, Colors.white, 0.55)!,
            color,
            Color.lerp(color, const Color(0xFF8E9696), 0.35)!,
          ],
          stops: const [0.0, 0.6, 1.0],
        ).createShader(rect),
    );
    canvas.save();
    canvas.clipPath(lit);
    final sea = const Color(0xFF7C8584);
    for (final (dx, dy, mr) in _maria) {
      final mc = c.translate(dx * r, dy * r);
      final rad = mr * r;
      canvas.drawCircle(
        mc,
        rad,
        Paint()
          ..shader = RadialGradient(
            colors: [
              sea.withValues(alpha: 0.16),
              sea.withValues(alpha: 0.06),
              sea.withValues(alpha: 0),
            ],
            stops: const [0.0, 0.6, 1.0],
          ).createShader(Rect.fromCircle(center: mc, radius: rad)),
      );
    }
    canvas.restore();
    if (!(dark || phase.top.computeLuminance() < 0.15)) {
      // a hairline slate rim separates the ivory Moon from a pale sky
      canvas.drawPath(
        lit,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.8
          ..color = const Color(0xFF4F6666).withValues(alpha: 0.22),
      );
    }
  }

  void _drawCrescent(Canvas canvas, Offset c, double r, Color color) {
    canvas.drawCircle(
      c,
      r * 1.18,
      Paint()..color = color.withValues(alpha: 0.08),
    );
    final outer = Path()..addOval(Rect.fromCircle(center: c, radius: r));
    final cutout = Path()
      ..addOval(
        Rect.fromCircle(
          center: c.translate(-r * 0.42, -r * 0.16),
          radius: r * 0.94,
        ),
      );
    final crescent = Path.combine(PathOperation.difference, outer, cutout);
    _paintLunarSurface(canvas, crescent, c, r, color);
  }

  @override
  bool shouldRepaint(covariant _SkyPainter old) =>
      old.t != t ||
      old.tilt != tilt ||
      old.scroll != scroll ||
      old.orbAt != orbAt ||
      old.orbXFrac != orbXFrac ||
      old.sunWarm != sunWarm ||
      old.sunDay != sunDay ||
      old.sunPeakLift != sunPeakLift ||
      old.nightArc != nightArc ||
      old.southern != southern ||
      old.nearness != nearness ||
      old.pulse != pulse ||
      old.moon?.illumination != moon?.illumination ||
      old.moon?.waxing != moon?.waxing ||
      old.eclipse != eclipse ||
      old.phase.isNight != phase.isNight ||
      old.dark != dark ||
      old.phase.top != phase.top;
}

/// T-08 P1 — «سما مصنفرة من غير لقطة شاشة».
///
/// Under a home-tab sheet there is nothing but this sky (+ its two veils), so
/// the sheet's frost is just *the sky, blurred*. A `BackdropFilter` gets that
/// by copying the whole screen every frame and breaking the GPU render pass
/// (the costliest step on tile GPUs such as Mali-G52). This draws the very
/// same sky + veils into a small offscreen image (half the logical size),
/// blurs it there with the same sigma (scaled), and the sheet just draws the
/// result — no screen capture at all. A blur of sigma 26 leaves no detail
/// that the smaller image could lose.
class SkyFrostSource extends ChangeNotifier {
  /// Resolution of the offscreen sky, relative to logical pixels.
  static const scale = 0.5;

  CustomPainter? _sky;
  Size _size = Size.zero;
  Color _bg = const Color(0xFF000000);
  bool _dark = true;
  double _scroll = 0;
  bool _live = false;
  int _version = 0;

  ui.Image? _image;
  int _imageVersion = -1;
  double _imageSigma = -1;

  /// True once a sky (or the plain OLED black) has been published.
  bool get ready => _live && !_size.isEmpty;

  /// Logical size of the sky (the whole screen).
  Size get size => _size;

  void _publish(
    CustomPainter? sky,
    Size size,
    Color bg,
    bool dark,
    double scroll,
  ) {
    _sky = sky;
    _size = size;
    _bg = bg;
    _dark = dark;
    _scroll = scroll;
    _live = true;
    _version++;
    notifyListeners();
  }

  void _clear() {
    _live = false;
    _sky = null;
    _version++;
    notifyListeners();
  }

  /// Paints exactly what [LivingBackground] paints, in its own coordinates.
  void _paintSky(Canvas c) {
    final full = Offset.zero & _size;
    c.drawRect(full, Paint()..color = _bg);
    final sky = _sky;
    if (sky == null) return; // OLED: plain black, no veils
    sky.paint(c, _size);
    if (_scroll > 0) {
      c.drawRect(
        full,
        Paint()
          ..color = _bg.withValues(
            alpha: (_scroll / 500 * 0.55).clamp(0, 0.55),
          ),
      );
    }
    final band = Rect.fromLTWH(0, 0, _size.width, _size.height * 0.21);
    final skyPainter = sky is _SkyPainter ? sky : null;
    final canvasDark =
        _dark ||
        (skyPainter != null && skyPainter.phase.top.computeLuminance() < 0.15);
    final veilColor = canvasDark ? const Color(0xFF000000) : _bg;
    c.drawRect(
      band,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            veilColor.withValues(alpha: canvasDark ? 0.55 : 0.25),
            veilColor.withValues(alpha: 0),
          ],
        ).createShader(band),
    );
  }

  /// The sky blurred by [sigma] (logical px), at [scale] × the logical size.
  /// Made at most once per published sky frame.
  ui.Image? blurred(double sigma) {
    if (!ready) return null;
    if (_image != null && _imageVersion == _version && _imageSigma == sigma) {
      return _image;
    }
    final w = (_size.width * scale).ceil(), h = (_size.height * scale).ceil();
    if (w <= 0 || h <= 0) return null;
    final r1 = ui.PictureRecorder();
    final c1 = Canvas(r1)..scale(scale);
    _paintSky(c1);
    final p1 = r1.endRecording();
    final sharp = p1.toImageSync(w, h);
    p1.dispose();
    final r2 = ui.PictureRecorder();
    Canvas(r2).drawImage(
      sharp,
      Offset.zero,
      Paint()
        ..imageFilter = ui.ImageFilter.blur(
          sigmaX: sigma * scale,
          sigmaY: sigma * scale,
          tileMode: frostTileMode,
        ),
    );
    final p2 = r2.endRecording();
    final img = p2.toImageSync(w, h);
    p2.dispose();
    sharp.dispose();
    _image?.dispose();
    _image = img;
    _imageVersion = _version;
    _imageSigma = sigma;
    return img;
  }

  /// Edge mode matching the engine's backdrop blur at the screen's borders.
  static TileMode frostTileMode = TileMode.mirror;

  @override
  void dispose() {
    _image?.dispose();
    _image = null;
    super.dispose();
  }
}

/// Hands a [SkyFrostSource] to the sheets drawn above its sky. `null` (the
/// default, and during tab transitions) keeps the live `BackdropFilter`.
class SkyFrostScope extends InheritedWidget {
  const SkyFrostScope({super.key, required this.source, required super.child});
  final SkyFrostSource? source;

  static SkyFrostSource? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<SkyFrostScope>()?.source;

  @override
  bool updateShouldNotify(SkyFrostScope old) => old.source != source;
}
