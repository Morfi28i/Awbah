import 'dart:math' as math;
import 'dart:ui';

import 'package:material_ui/material_ui.dart';

import '../theme.dart';
import 'ico.dart';
import 'motion.dart';

/// T-26: AWBAH's own navigation — a glass bar whose centre rises into a
/// mihrab arch holding [centre] (Today), with four side tabs. The active tab is
/// marked by a small 8-point star (not a sliding pill).
///
/// [tabs] are in app index order (0 today, 1 quran, 2 adhkar, 3 qibla, 4 more);
/// [centre] is the index shown inside the arch.
class MihrabDock extends StatelessWidget {
  const MihrabDock({
    super.key,
    required this.tabs,
    required this.current,
    required this.onTap,
    this.centre = 3,
    this.labels = true,
  });
  final List<(String, String)> tabs;
  final int current;
  final ValueChanged<int> onTap;
  final int centre;
  final bool labels;

  static const barH = 62.0;
  static const rise = 20.0;
  static const archW = 78.0;

  @override
  Widget build(BuildContext context) {
    final side = [
      for (var i = 0; i < tabs.length; i++)
        if (i != centre) i,
    ];
    final half = side.length ~/ 2;
    final dark = SK.isDark;
    return SizedBox(
      height: barH + rise,
      child: LayoutBuilder(
        builder: (context, box) {
          final w = box.maxWidth;
          final shape = _DockShape(w);
          return Stack(
            clipBehavior: Clip.none,
            children: [
              // shadow follows the arched silhouette
              Positioned.fill(
                child: CustomPaint(painter: _ShadowPainter(shape, dark)),
              ),
              Positioned.fill(
                child: ClipPath(
                  clipper: _DockClipper(shape),
                  child: BackdropFilter(
                    enabled: SK.blurScale > 0 && !SK.debugNoDockBlur,
                    filter: ImageFilter.compose(
                      outer: const ColorFilter.matrix(<double>[
                        1.25, -0.15, -0.1, 0, 0, //
                        -0.1, 1.25, -0.15, 0, 0, //
                        -0.15, -0.1, 1.25, 0, 0, //
                        0, 0, 0, 1, 0,
                      ]),
                      inner: ImageFilter.blur(
                        sigmaX: 22 * SK.blurScale,
                        sigmaY: 22 * SK.blurScale,
                      ),
                    ),
                    child: CustomPaint(painter: _DockPainter(shape, dark)),
                  ),
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                height: barH,
                child: Row(
                  children: [
                    for (final i in side.take(half)) Expanded(child: _side(i)),
                    const SizedBox(width: archW + 8),
                    for (final i in side.skip(half)) Expanded(child: _side(i)),
                  ],
                ),
              ),
              Positioned(
                top: 0,
                left: (w - archW) / 2,
                width: archW,
                height: barH + rise,
                child: _centre(),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _side(int i) {
    final on = i == current;
    final accent = SK.isDark ? SK.candle : SK.lilac;
    return Semantics(
      selected: on,
      button: true,
      label: tabs[i].$2,
      child: PressScale(
        onTap: () => onTap(i),
        child: SizedBox(
          height: barH,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AnimatedOpacity(
                opacity: on ? 1 : 0,
                duration: const Duration(milliseconds: 220),
                child: AnimatedScale(
                  scale: on ? 1 : 0.3,
                  duration: const Duration(milliseconds: 320),
                  curve: Curves.easeOutBack,
                  child: CustomPaint(
                    size: const Size(7, 7),
                    painter: _StarPainter(accent),
                  ),
                ),
              ),
              const SizedBox(height: 3),
              Ico(tabs[i].$1, size: 20, color: on ? accent : SK.text3),
              if (labels) ...[
                const SizedBox(height: 2),
                AnimatedDefaultTextStyle(
                  duration: const Duration(milliseconds: 200),
                  style: SK.t(
                    10.5,
                    w: on ? FontWeight.w600 : FontWeight.w400,
                    c: on
                        ? (SK.isDark
                              ? const Color(0xFFF2F5F5)
                              : const Color(0xFF1E2430))
                        : SK.text3,
                  ),
                  child: Text(tabs[i].$2),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _centre() {
    final on = current == centre;
    return Semantics(
      selected: on,
      button: true,
      label: tabs[centre].$2,
      child: PressScale(
        onTap: () => onTap(centre),
        child: Column(
          children: [
            const SizedBox(height: 4),
            AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              width: 54,
              height: 58,
              decoration: ShapeDecoration(
                shape: const _ArchBorder(),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  // a glass drop: clear when idle, sage-tinted glass when on
                  colors: on
                      ? (SK.isDark
                            ? const [
                                Color(0xCCD6E2E2),
                                Color(0x99819595),
                                Color(0xB3AEC0C0),
                              ]
                            : [
                                SK.lilacSoft,
                                SK.lilac,
                                SK.lilacDeep,
                              ])
                      : SK.isDark
                      ? const [
                          Color(0x2EF2F5F5),
                          Color(0x8A0A0C10),
                          Color(0x70000000),
                        ]
                      : const [
                          Color(0xF5FFFFFF),
                          Color(0xE8EFF5F5),
                          Color(0xF0FFFFFF),
                        ],
                ),
                shadows: [
                  BoxShadow(
                    color: const Color(0xFFAEC0C0)
                        .withValues(alpha: on ? 0.45 : 0.12),
                    blurRadius: on ? 18 : 8,
                  ),
                ],
              ),
              child: Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Ico(
                  tabs[centre].$1,
                  size: 22,
                  color: on
                      ? (SK.isDark ? const Color(0xFF0E1018) : Colors.white)
                      : (SK.isDark ? SK.pearl : SK.lilac),
                ),
              ),
            ),
            if (labels) ...[
              const SizedBox(height: 3),
              Text(
                tabs[centre].$2,
                style: SK.t(
                  10.5,
                  w: on ? FontWeight.w600 : FontWeight.w400,
                  c: on ? (SK.isDark ? SK.candle : SK.lilac) : SK.text3,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Bar silhouette: a rounded bar whose middle rises into a pointed arch.
class _DockShape {
  _DockShape(this.w);
  final double w;

  Path path() {
    const t = MihrabDock.rise, h = MihrabDock.barH + MihrabDock.rise;
    const r = MihrabDock.barH / 2;
    final c = w / 2;
    const aw = MihrabDock.archW / 2 + 10;
    return Path()
      ..moveTo(r, t)
      ..lineTo(c - aw - 10, t)
      // soft shoulder up into the arch, pointed apex, back down
      ..cubicTo(c - aw + 2, t, c - aw + 4, 2, c - 6, 0.5)
      ..quadraticBezierTo(c, -1.5, c + 6, 0.5)
      ..cubicTo(c + aw - 4, 2, c + aw - 2, t, c + aw + 10, t)
      ..lineTo(w - r, t)
      ..arcToPoint(Offset(w - r, h), radius: const Radius.circular(r))
      ..lineTo(r, h)
      ..arcToPoint(const Offset(r, t), radius: const Radius.circular(r))
      ..close();
  }
}

class _DockClipper extends CustomClipper<Path> {
  _DockClipper(this.shape);
  final _DockShape shape;
  @override
  Path getClip(Size size) => shape.path();
  @override
  bool shouldReclip(_DockClipper old) => old.shape.w != shape.w;
}

class _ShadowPainter extends CustomPainter {
  _ShadowPainter(this.shape, this.dark);
  final _DockShape shape;
  final bool dark;
  @override
  void paint(Canvas canvas, Size size) {
    final p = shape.path().shift(const Offset(0, 8));
    canvas.drawPath(
      p,
      Paint()
        ..color = Colors.black.withValues(alpha: dark ? 0.38 : 0.11)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 14),
    );
  }

  @override
  bool shouldRepaint(_ShadowPainter old) =>
      old.shape.w != shape.w || old.dark != dark;
}

/// Full liquid glass: a thin, see-through body (the sky shows through the
/// blur), a bright meniscus along the top edge, a refracted light pool on
/// the left, a caustic glow at the bottom and a diagonal specular rim.
class _DockPainter extends CustomPainter {
  _DockPainter(this.shape, this.dark);
  final _DockShape shape;
  final bool dark;
  @override
  void paint(Canvas canvas, Size size) {
    final p = shape.path();
    final rect = Offset.zero & size;
    canvas.save();
    canvas.clipPath(p);
    // 1. clear body — only a whisper of tint so the backdrop reads through
    canvas.drawPath(
      p,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: dark
              ? [
                  const Color(0xFFF2F5F5).withValues(alpha: 0.07),
                  const Color(0xFF0C0E13).withValues(alpha: 0.72),
                  const Color(0xFF000000).withValues(alpha: 0.84),
                ]
              : [
                  Colors.white.withValues(alpha: 0.92),
                  const Color(0xFFF5F9F9).withValues(alpha: 0.86),
                  const Color(0xFFEBF2F2).withValues(alpha: 0.90),
                ],
          stops: const [0, 0.45, 1],
        ).createShader(rect),
    );
    // 2. refracted light pool (top-left), like light bending through a lens
    canvas.drawCircle(
      Offset(size.width * 0.18, MihrabDock.rise + 4),
      size.width * 0.32,
      Paint()
        ..shader =
            RadialGradient(
              colors: [
                Colors.white.withValues(alpha: dark ? 0.16 : 0.45),
                Colors.white.withValues(alpha: 0),
              ],
            ).createShader(
              Rect.fromCircle(
                center: Offset(size.width * 0.18, MihrabDock.rise + 4),
                radius: size.width * 0.32,
              ),
            ),
    );
    // 3. caustic sage glow along the bottom edge
    canvas.drawRect(
      Rect.fromLTWH(0, size.height - 22, size.width, 22),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            const Color(0xFFAEC0C0).withValues(alpha: 0),
            const Color(0xFFAEC0C0).withValues(alpha: dark ? 0.14 : 0.22),
          ],
        ).createShader(Rect.fromLTWH(0, size.height - 22, size.width, 22)),
    );
    // 4. meniscus: a bright inner line just under the top edge
    canvas.drawPath(
      p.shift(const Offset(0, 1.6)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 0.8)
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.white.withValues(alpha: dark ? 0.55 : 0.9),
            Colors.white.withValues(alpha: 0),
          ],
          stops: const [0.0, 0.35],
        ).createShader(rect),
    );
    canvas.restore();
    // 5. diagonal specular rim
    canvas.drawPath(
      p,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: dark
              ? const [
                  Color(0xE6F2F5F5),
                  Color(0x33AEC0C0),
                  Color(0x1F696773),
                  Color(0x99AEC0C0),
                ]
              : const [
                  Color(0xFFFFFFFF),
                  Color(0x66AEC0C0),
                  Color(0x33696773),
                  Color(0xCCFFFFFF),
                ],
          stops: const [0, 0.4, 0.7, 1],
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(_DockPainter old) =>
      old.shape.w != shape.w || old.dark != dark;
}

/// Pointed mihrab arch for the Qibla button.
class _ArchBorder extends ShapeBorder {
  const _ArchBorder();
  @override
  EdgeInsetsGeometry get dimensions => EdgeInsets.zero;
  Path _p(Rect r) {
    final rr = 10.0, rise = r.width * 0.55;
    return Path()
      ..moveTo(r.left, r.bottom - rr)
      ..lineTo(r.left, r.top + rise)
      ..cubicTo(
        r.left,
        r.top + rise * 0.4,
        r.center.dx - r.width * 0.22,
        r.top + 4,
        r.center.dx,
        r.top,
      )
      ..cubicTo(
        r.center.dx + r.width * 0.22,
        r.top + 4,
        r.right,
        r.top + rise * 0.4,
        r.right,
        r.top + rise,
      )
      ..lineTo(r.right, r.bottom - rr)
      ..quadraticBezierTo(r.right, r.bottom, r.right - rr, r.bottom)
      ..lineTo(r.left + rr, r.bottom)
      ..quadraticBezierTo(r.left, r.bottom, r.left, r.bottom - rr)
      ..close();
  }

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) => _p(rect);
  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) => _p(rect);
  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    canvas.drawPath(
      _p(rect.deflate(0.5)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = const Color(0x99F2F5F5),
    );
  }

  @override
  ShapeBorder scale(double t) => this;
}

/// Small 8-point star (two squares, one turned 45°).
class _StarPainter extends CustomPainter {
  _StarPainter(this.color);
  final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final s = size.width / 2;
    final paint = Paint()..color = color;
    for (final a in [0.0, math.pi / 4]) {
      canvas.save();
      canvas.translate(c.dx, c.dy);
      canvas.rotate(a);
      canvas.drawRect(
        Rect.fromCenter(center: Offset.zero, width: s * 1.4, height: s * 1.4),
        paint,
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_StarPainter old) => old.color != color;
}
