import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sensors_plus/sensors_plus.dart';

import '../data/astro.dart';
import '../data/prayer.dart';
import '../data/settings.dart';
import '../theme.dart';

/// Sakina 1.0 Living Sky — Emerald Sanctuary & Warm Desert Gold edition.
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
  });

  final String image;
  final ScrollController? scroll;
  final ValueListenable<double>? scrollOffset;
  final double nearness;
  final int pulse;
  final double orbAt;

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
    if (_moon == null || _moonAt == null || now.difference(_moonAt!).inMinutes.abs() >= 1) {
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
    final key = '${Settings.I.lat.toStringAsFixed(2)},${Settings.I.lng.toStringAsFixed(2)},${now.millisecondsSinceEpoch ~/ 21600000}';
    if (key != _eclipseKey && !_eclipseBusy) {
      _eclipseBusy = true;
      _eclipseTimer = Timer(const Duration(milliseconds: 900), () {
        try {
          _eclipseCache = upcomingEclipses(now, Settings.I.lat, Settings.I.lng, limit: 2);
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
    final live = _foreground && _tickerEnabled && !_reduceMotion && Settings.I.skyStyle == 'living';
    if (live) {
      _watch.start();
      _timer ??= Timer.periodic(
        const Duration(milliseconds: 1000 ~/ _skyFps),
        (_) => _tick(),
      );
      if (_sub == null) {
        try {
          _sub = accelerometerEventStream(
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
    _t.value = (_watch.elapsedMilliseconds % _cycleMs) / _cycleMs;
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

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    // Hub option: pure OLED black — no sky painting at all (the lightest choice).
    if (Settings.I.skyStyle == 'oled') return ColoredBox(color: SK.bg, child: const SizedBox.expand());
    final timed = _SkyPhase.now(dark: dark);
    // The orb follows the REAL sky, not the theme: the Sun from sunrise to
    // Maghrib, the Moon (in its true phase) from Maghrib until sunrise.
    final now = PrayerEngine.now();
    var night = dark;
    try {
      final t = PrayerEngine.forDate(now).times;
      night = now.isBefore(t[Prayer.sunrise]!) || !now.isBefore(t[Prayer.maghrib]!);
    } catch (_) {}
    final phase = _SkyPhase(
      top: timed.top,
      mid: timed.mid,
      horizon: timed.horizon,
      hill: timed.hill,
      orbColor: night
          ? (dark ? const Color(0xFFE8EEEE) : const Color(0xFF4F6666))
          : (dark ? const Color(0xFFF2F5F5) : const Color(0xFF435B5B)),
      glowColor: timed.glowColor,
      isNight: night,
      stars: night ? (dark ? timed.stars.clamp(0.35, 1.0) : 0.28) : (dark ? timed.stars : 0),
      orbRise: timed.orbRise,
    );
    final moon = _moonNow(now);
    final eclipse = _eclipseNow(now);
    return Stack(
      children: [
        Positioned.fill(child: ColoredBox(color: SK.bg)),
        Positioned.fill(
          child: RepaintBoundary(
            child: AnimatedBuilder(
              animation: Listenable.merge([_t, _tilt, _scroll]),
              builder: (_, __) => TweenAnimationBuilder<double>(
                key: ValueKey(widget.pulse),
                tween: Tween(begin: widget.pulse == 0 ? 1.0 : 1.55, end: 1.0),
                duration: const Duration(milliseconds: 600),
                curve: Curves.easeOutCubic,
                builder: (_, pulseScale, __) => CustomPaint(
                  painter: _SkyPainter(
                    phase: phase,
                    dark: dark,
                    bg: SK.bg,
                    t: _t.value,
                    tilt: _tilt.value,
                    scroll: _scroll.value,
                    orbAt: widget.orbAt,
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
        Positioned.fill(
          child: ValueListenableBuilder<double>(
            valueListenable: _scroll,
            builder: (_, sc, __) => IgnorePointer(
              child: ColoredBox(
                color: SK.bg.withValues(
                  alpha: (sc / 500 * 0.55).clamp(0, 0.55),
                ),
              ),
            ),
          ),
        ),
        Positioned.fill(
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: const Alignment(0, -0.58),
                  colors: [
                    SK.bg.withValues(alpha: dark ? 0.55 : 0.25),
                    SK.bg.withValues(alpha: 0),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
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

  // --- Dark OLED Obsidian, Charcoal Slate & Misty Sage-Teal palettes (#000000 / #363946 / #696773 / #819595) ---
  static const _nightDark = _SkyPhase(
    top: Color(0xFF000000),
    mid: Color(0xFF1F212B),
    horizon: Color(0xFF363946),
    hill: Color(0xFF0E0F14),
    orbColor: Color(0xFFE8EEEE),
    glowColor: Color(0xFF819595),
    isNight: true,
    stars: 1.0,
    orbRise: 0.14,
  );

  static const _fajrDark = _SkyPhase(
    top: Color(0xFF000000),
    mid: Color(0xFF363946),
    horizon: Color(0xFF696773),
    hill: Color(0xFF12131A),
    orbColor: Color(0xFFE8EEEE),
    glowColor: Color(0xFF819595),
    isNight: true,
    stars: 0.55,
    orbRise: 0.04,
  );

  static const _sunriseDark = _SkyPhase(
    top: Color(0xFF0A0B0F),
    mid: Color(0xFF363946),
    horizon: Color(0xFF819595),
    hill: Color(0xFF14161D),
    orbColor: Color(0xFFF2F5F5),
    glowColor: Color(0xFF819595),
    isNight: false,
    stars: 0.10,
    orbRise: 0.18,
  );

  static const _dhuhrDark = _SkyPhase(
    top: Color(0xFF000000),
    mid: Color(0xFF282B36),
    horizon: Color(0xFF566668),
    hill: Color(0xFF101218),
    orbColor: Color(0xFFF2F5F5),
    glowColor: Color(0xFF819595),
    isNight: false,
    stars: 0.0,
    orbRise: 0.40,
  );

  static const _asrDark = _SkyPhase(
    top: Color(0xFF000000),
    mid: Color(0xFF363946),
    horizon: Color(0xFF696773),
    hill: Color(0xFF111319),
    orbColor: Color(0xFFE8EEEE),
    glowColor: Color(0xFF819595),
    isNight: false,
    stars: 0.05,
    orbRise: 0.24,
  );

  static const _maghribDark = _SkyPhase(
    top: Color(0xFF000000),
    mid: Color(0xFF363946),
    horizon: Color(0xFF696773),
    hill: Color(0xFF0D0E13),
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

  static const _nightLight = _SkyPhase(
    top: Color(0xFFCBD7D7),
    mid: Color(0xFFE1E8E8),
    horizon: Color(0xFFF0F3F3),
    hill: Color(0xFF455A5A),
    orbColor: Color(0xFF4F6666),
    glowColor: Color(0xFF819595),
    isNight: true,
    stars: 0.28,
    orbRise: 0.15,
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

      if (!dark) {
        if (now.isBefore(sunrise) || !now.isBefore(isha)) return _nightLight;
        if (now.isBefore(asr)) return _dayLight;
        return lerp(_dayLight, _eveningLight, frac(asr, isha));
      }

      if (now.isBefore(fajr)) {
        final pre = fajr.subtract(const Duration(minutes: 40));
        if (now.isAfter(pre))
          return lerp(_nightDark, _fajrDark, frac(pre, fajr));
        return _nightDark;
      }
      if (now.isBefore(sunrise))
        return lerp(_fajrDark, _sunriseDark, frac(fajr, sunrise));
      if (now.isBefore(dhuhr))
        return lerp(_sunriseDark, _dhuhrDark, frac(sunrise, dhuhr));
      if (now.isBefore(asr))
        return lerp(_dhuhrDark, _asrDark, frac(dhuhr, asr));
      if (now.isBefore(maghrib))
        return lerp(_asrDark, _maghribDark, frac(asr, maghrib));
      if (now.isBefore(isha))
        return lerp(_maghribDark, _nightDark, frac(maghrib, isha));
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
    this.moon,
    this.eclipse,
  });

  /// The Moon's real phase (drawn at night) and an eclipse happening right now.
  final MoonPhase? moon;
  final EclipseKind? eclipse;

  final _SkyPhase phase;
  final bool dark;
  final Color bg;
  final double t;
  final Offset tilt;
  final double scroll;
  final double orbAt;
  final double nearness;
  final double pulse;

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
    final skyH = (orbAt + 145).clamp(240.0, size.height * 0.65);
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

    final orbX = w * 0.5 + parallaxX * 1.4;
    final orbY = orbAt - phase.orbRise * 42 + parallaxY * 0.8;

    // 2. Delicate slowly rotating geometric celestial mandala behind the orb
    canvas.save();
    canvas.translate(orbX, orbY);
    canvas.rotate(t * math.pi * 2 * 0.15);
    final mandalaPaint = Paint()
      ..color = phase.glowColor.withValues(alpha: dark ? 0.08 : 0.14)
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
            (dark ? const Color(0xFFE8EEEE) : const Color(0xFF4F6666))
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
      dark ? 0.08 : 0.22,
    );
    _drawCloud(
      canvas,
      orbAt * 0.66 + parallaxY * 0.45,
      (w * 0.74 - cloudShift * 0.7) % (w + 220) - 110,
      195,
      30,
      dark ? 0.06 : 0.18,
    );
    _drawCloud(
      canvas,
      orbAt * 0.30 + parallaxY * 0.3,
      (w * 0.52 + cloudShift * 0.45) % (w + 160) - 80,
      125,
      20,
      dark ? 0.05 : 0.15,
    );

    // 5. Breathing golden halo around the orb
    final breath = 0.5 + 0.5 * math.sin(t * math.pi * 6);
    final glowR = (135 + 38 * nearness) * pulse;
    final glowAlpha = ((0.26 + 0.18 * nearness + 0.07 * breath) * pulse).clamp(
      0.0,
      0.58,
    );
    canvas.drawCircle(
      Offset(orbX, orbY),
      glowR,
      Paint()
        ..shader =
            RadialGradient(
              colors: [
                phase.glowColor.withValues(alpha: glowAlpha),
                phase.glowColor.withValues(alpha: 0),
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
          ..shader = RadialGradient(
            colors: [Colors.white.withValues(alpha: 0.55), Colors.white.withValues(alpha: 0)],
            stops: const [0.5, 1.0],
          ).createShader(Rect.fromCircle(center: Offset(orbX, orbY), radius: 46)),
      );
      canvas.drawCircle(Offset(orbX, orbY), 24, Paint()..color = const Color(0xFF07080C));
    } else if (phase.isNight) {
      if (eclipse == EclipseKind.lunar) {
        // lunar eclipse: the whole disc glows a soft copper
        canvas.drawCircle(Offset(orbX, orbY), 34, Paint()..color = const Color(0xFFB8734D).withValues(alpha: 0.18));
        canvas.drawCircle(Offset(orbX, orbY), 25, Paint()..color = const Color(0xFFB0684A).withValues(alpha: 0.92));
      } else if (moon != null) {
        _drawMoonPhase(canvas, Offset(orbX, orbY), 25, phase.orbColor, moon!);
      } else {
        _drawCrescent(canvas, Offset(orbX - 4, orbY - 4), 25, phase.orbColor);
      }
    } else {
      canvas.drawCircle(
        Offset(orbX, orbY),
        24,
        Paint()..color = phase.orbColor.withValues(alpha: 0.94),
      );
      canvas.drawCircle(
        Offset(orbX, orbY),
        40,
        Paint()
          ..shader =
              RadialGradient(
                colors: [
                  phase.glowColor.withValues(alpha: 0.42),
                  phase.glowColor.withValues(alpha: 0),
                ],
              ).createShader(
                Rect.fromCircle(center: Offset(orbX, orbY), radius: 40),
              ),
      );
    }

    // 7. Gentle rising golden light motes
    final motePaint = Paint();
    for (final m in _motes) {
      final prog = (t + m.$4) % 1.0;
      final mx = m.$1 * w + math.sin(prog * math.pi * 2) * 14 + parallaxX * 0.6;
      final my = (orbAt + 55) - prog * 130 + parallaxY * 0.5;
      final fade = math.sin(prog * math.pi);
      motePaint.color = phase.glowColor.withValues(
        alpha: (fade * (dark ? 0.40 : 0.25)).clamp(0.0, 1.0),
      );
      canvas.drawCircle(Offset(mx, my), m.$3, motePaint);
    }

    // 8. Distant emerald ridge + primary foreground sanctuary hill
    final hillTop = orbAt + 14 + parallaxY * 0.55;
    final backHill = Path()
      ..moveTo(-20, hillTop + 42)
      ..quadraticBezierTo(w * 0.22, hillTop - 6, w * 0.52, hillTop + 26)
      ..quadraticBezierTo(w * 0.84, hillTop + 2, w + 20, hillTop + 34)
      ..lineTo(w + 20, size.height)
      ..lineTo(-20, size.height)
      ..close();
    canvas.drawPath(
      backHill,
      Paint()..color = phase.hill.withValues(alpha: dark ? 0.55 : 0.35),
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
          colors: [phase.hill, bg],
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

  /// The Moon in its true phase: a faint earthshine disc plus the lit part,
  /// bounded by the limb and an elliptical terminator (lit on the right while
  /// waxing, on the left while waning).
  void _drawMoonPhase(Canvas canvas, Offset c, double r, Color color, MoonPhase m) {
    canvas.drawCircle(c, r * 1.18, Paint()..color = color.withValues(alpha: 0.08));
    canvas.drawCircle(c, r, Paint()..color = color.withValues(alpha: 0.10));
    final k = m.illumination.clamp(0.0, 1.0);
    if (k < 0.02) return;
    final a = r * (1 - 2 * k).abs(); // terminator half-width
    final lit = Path()
      ..moveTo(c.dx, c.dy - r)
      ..arcTo(Rect.fromCircle(center: c, radius: r), -math.pi / 2, math.pi, false)
      ..arcTo(
        Rect.fromCenter(center: c, width: 2 * a, height: 2 * r),
        math.pi / 2,
        k < 0.5 ? -math.pi : math.pi,
        false,
      )
      ..close();
    canvas.save();
    if (!m.waxing) {
      canvas.translate(c.dx * 2, 0);
      canvas.scale(-1, 1);
    }
    canvas.drawPath(lit, Paint()..color = color.withValues(alpha: 0.96));
    canvas.restore();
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
    canvas.drawPath(crescent, Paint()..color = color.withValues(alpha: 0.96));
  }

  @override
  bool shouldRepaint(covariant _SkyPainter old) =>
      old.t != t ||
      old.tilt != tilt ||
      old.scroll != scroll ||
      old.orbAt != orbAt ||
      old.nearness != nearness ||
      old.pulse != pulse ||
      old.moon?.illumination != moon?.illumination ||
      old.eclipse != eclipse ||
      old.phase.isNight != phase.isNight ||
      old.dark != dark ||
      old.phase.top != phase.top;
}
