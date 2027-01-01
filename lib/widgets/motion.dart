import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme.dart';
import 'living_bg.dart';

/// Staggered spring entrance: slides up gently, fades in, and settles smoothly.
class MotionReveal extends StatefulWidget {
  const MotionReveal({
    super.key,
    required this.child,
    this.index = 0,
    this.offset = 16,
  });
  final Widget child;
  final int index;
  final double offset;

  @override
  State<MotionReveal> createState() => _MotionRevealState();
}

class _MotionRevealState extends State<MotionReveal>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 420),
  );
  late final Animation<double> _fade = CurvedAnimation(
    parent: _c,
    curve: Curves.easeOutCubic,
  );
  late final Animation<Offset> _slide = Tween(
    begin: Offset(0, widget.offset / 100),
    end: Offset.zero,
  ).animate(CurvedAnimation(parent: _c, curve: Curves.easeOutQuart));
  Timer? _timer;

  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    // reduce motion (system setting): show it in place, no slide / fade
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      _c.value = 1;
      return;
    }
    final delay = Duration(milliseconds: (widget.index.clamp(0, 10) * 32));
    if (delay == Duration.zero) {
      _c.forward();
    } else {
      _timer = Timer(delay, () {
        if (mounted) _c.forward();
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(
    opacity: _fade,
    child: SlideTransition(position: _slide, child: widget.child),
  );
}

/// Tactile spring scale feedback on press — gives every interactive card/button a fluid motion feel.
class PressScale extends StatefulWidget {
  const PressScale({
    super.key,
    required this.child,
    this.onTap,
    this.scale = 0.968,
    this.label,
  });
  final Widget child;
  final VoidCallback? onTap;
  final double scale;

  /// What a screen reader says; needed when the child is only an icon.
  final String? label;

  @override
  State<PressScale> createState() => _PressScaleState();
}

class _PressScaleState extends State<PressScale> {
  bool _down = false;

  @override
  Widget build(BuildContext context) => Semantics(
    // so a screen reader says «button» after the name; don't wrap a PressScale
    // in another Semantics(button: true): two of them split into two stops
    button: widget.onTap != null ? true : null,
    label: widget.label,
    child: _target(),
  );

  Widget _target() => GestureDetector(
    behavior: HitTestBehavior.opaque,
    onTapDown: widget.onTap == null
        ? null
        : (_) => setState(() => _down = true),
    onTapUp: widget.onTap == null ? null : (_) => setState(() => _down = false),
    onTapCancel: widget.onTap == null
        ? null
        : () => setState(() => _down = false),
    onTap: widget.onTap,
    child: AnimatedScale(
      scale: _down ? widget.scale : 1.0,
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOutCubic,
      child: widget.child,
    ),
  );
}

/// Subtle iOS 26 Liquid Glass specular highlight sweep gliding across hero cards and active pills.
class LiquidShimmer extends StatefulWidget {
  const LiquidShimmer({
    super.key,
    required this.child,
    this.radius = 24,
    this.duration = const Duration(milliseconds: 4200),
  });
  final Widget child;
  final double radius;
  final Duration duration;

  @override
  State<LiquidShimmer> createState() => _LiquidShimmerState();
}

class _LiquidShimmerState extends State<LiquidShimmer>
    with SingleTickerProviderStateMixin {
  // Only the visible part of the sweep is animated; between sweeps the ticker
  // is fully stopped so no frames are produced. (A forever-repeating vsync
  // controller here kept the dock's Liquid Glass blurs re-rendering at 120 Hz.)
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: Duration(
      milliseconds: (widget.duration.inMilliseconds * 0.42).round(),
    ),
  )..addStatusListener(_onStatus);
  Timer? _rest;

  @override
  void initState() {
    super.initState();
    _rest = Timer(const Duration(milliseconds: 600), _sweep);
  }

  void _sweep() {
    if (!mounted) return;
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) return;
    _c.forward(from: 0);
  }

  void _onStatus(AnimationStatus s) {
    if (s == AnimationStatus.completed) {
      _rest?.cancel();
      _rest = Timer(widget.duration, _sweep);
    }
  }

  @override
  void dispose() {
    _rest?.cancel();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dark = SK.isDark;
    return ClipRRect(
      borderRadius: BorderRadius.circular(widget.radius),
      child: Stack(
        children: [
          widget.child,
          Positioned.fill(
            child: IgnorePointer(
              child: AnimatedBuilder(
                animation: _c,
                builder: (_, _) {
                  // Glides smoothly across the card once per cycle, resting quietly between sweeps
                  final sweep =
                      -1.6 + Curves.easeInOutSine.transform(_c.value) * 3.2;
                  return DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment(sweep - 0.55, -1.0),
                        end: Alignment(sweep + 0.55, 1.0),
                        colors: [
                          Colors.transparent,
                          (dark ? Colors.white : SK.candle).withValues(
                            alpha: dark ? 0.08 : 0.14,
                          ),
                          Colors.white.withValues(alpha: dark ? 0.14 : 0.34),
                          (dark ? SK.candle : Colors.white).withValues(
                            alpha: dark ? 0.06 : 0.12,
                          ),
                          Colors.transparent,
                        ],
                        stops: const [0.0, 0.32, 0.50, 0.68, 1.0],
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Live animated golden audio waveform bars shown beside a playing muezzin or Qur'an reciter.
class AudioWaveBars extends StatefulWidget {
  const AudioWaveBars({super.key, this.color, this.size = 18});
  final Color? color;
  final double size;

  @override
  State<AudioWaveBars> createState() => _AudioWaveBarsState();
}

class _AudioWaveBarsState extends State<AudioWaveBars>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final col = widget.color ?? SK.candle;
    return AnimatedBuilder(
      animation: _c,
      builder: (_, _) => SizedBox(
        width: widget.size,
        height: widget.size,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            for (var i = 0; i < 4; i++)
              Container(
                width: widget.size * 0.16,
                height:
                    widget.size *
                    (0.28 +
                        0.68 *
                            (0.5 +
                                0.5 *
                                    math.sin(
                                      _c.value * math.pi * 2 + i * 1.4,
                                    ))),
                decoration: BoxDecoration(
                  color: col,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Delicate geometric Islamic 8-point star / rub-el-hizb filigree painter used in headers & share cards.
class IslamicFiligree extends StatelessWidget {
  const IslamicFiligree({
    super.key,
    this.size = 180,
    this.color,
    this.opacity = 0.09,
    this.rotate = true,
  });
  final double size;
  final Color? color;
  final double opacity;
  final bool rotate;

  @override
  Widget build(BuildContext context) => _FiligreeInner(
    size: size,
    color: (color ?? SK.candle).withValues(alpha: opacity),
    rotate: rotate,
  );
}

class _FiligreeInner extends StatefulWidget {
  const _FiligreeInner({
    required this.size,
    required this.color,
    required this.rotate,
  });
  final double size;
  final Color color;
  final bool rotate;

  @override
  State<_FiligreeInner> createState() => _FiligreeInnerState();
}

class _FiligreeInnerState extends State<_FiligreeInner> {
  // T-08: the star turns once a minute. It used to own a vsync controller that
  // made Flutter draw the WHOLE screen (and re-run every Liquid Glass blur)
  // 60–120 times a second just for ~0.1° of turn per frame. It now steps on
  // the living sky's own frames, so it adds no frames at all, and rests when
  // the sky rests (calm / OLED sky, reduced motion, app in background).
  @override
  Widget build(BuildContext context) {
    final paint = RepaintBoundary(
      child: CustomPaint(
        size: Size.square(widget.size),
        painter: _StarPainter(widget.color),
      ),
    );
    if (!widget.rotate ||
        (MediaQuery.maybeDisableAnimationsOf(context) ?? false)) {
      return paint;
    }
    return ValueListenableBuilder<int>(
      valueListenable: LivingBackground.skyFrame,
      child: paint,
      builder: (_, _, child) => Transform.rotate(
        angle:
            (DateTime.now().millisecondsSinceEpoch % 60000) /
            60000 *
            2 *
            math.pi,
        child: child,
      ),
    );
  }
}

class _StarPainter extends CustomPainter {
  const _StarPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final r = size.width * 0.44;
    final p = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;

    // Two overlapping rotated squares = Rub el Hizb 8-point star
    void drawSquare(double rot, double rad) {
      canvas.save();
      canvas.translate(c.dx, c.dy);
      canvas.rotate(rot);
      final s = rad * 1.414;
      canvas.drawRect(
        Rect.fromCenter(center: Offset.zero, width: s, height: s),
        p,
      );
      canvas.restore();
    }

    drawSquare(0, r);
    drawSquare(math.pi / 4, r);
    drawSquare(math.pi / 8, r * 0.72);
    drawSquare(math.pi * 3 / 8, r * 0.72);
    canvas.drawCircle(c, r * 0.96, p);
    canvas.drawCircle(c, r * 0.34, p);
  }

  @override
  bool shouldRepaint(covariant _StarPainter old) => old.color != color;
}
