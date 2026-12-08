import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

/// Awbah brand mark: a quiet arch, rising orb, and sage threshold line.
class AwbahMark extends StatelessWidget {
  const AwbahMark({
    super.key,
    this.size = 120,
    this.draw = 1,
    this.rise = 1,
    this.glow = 1,
    this.tile = false,
  });
  final double size;
  final double draw;
  final double rise;
  final double glow;
  final bool tile;

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: CustomPaint(
      size: Size.square(size),
      painter: MarkPainter(
        draw.clamp(0, 1),
        rise.clamp(0, 1),
        glow.clamp(0, 1),
        tile,
      ),
    ),
  );
}

class MarkPainter extends CustomPainter {
  MarkPainter(this.draw, this.rise, this.glow, this.tile);
  final double draw, rise, glow;
  final bool tile;

  static Path arch(double w) {
    Offset p(double x, double y) => Offset(x * w, y * w);
    return Path()
      ..moveTo(p(.24, .80).dx, p(.24, .80).dy)
      ..lineTo(p(.24, .48).dx, p(.24, .48).dy)
      ..cubicTo(
        p(.24, .30).dx,
        p(.24, .30).dy,
        p(.38, .22).dx,
        p(.38, .22).dy,
        p(.5, .15).dx,
        p(.5, .15).dy,
      )
      ..cubicTo(
        p(.62, .22).dx,
        p(.62, .22).dy,
        p(.76, .30).dx,
        p(.76, .30).dy,
        p(.76, .48).dx,
        p(.76, .48).dy,
      )
      ..lineTo(p(.76, .80).dx, p(.76, .80).dy);
  }

  @override
  void paint(Canvas canvas, Size s) {
    final w = s.width;
    if (tile) {
      final r = RRect.fromRectAndRadius(
        Offset.zero & s,
        Radius.circular(w * 0.24),
      );
      canvas.drawRRect(
        r,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF12141B), Color(0xFF000000)],
          ).createShader(Offset.zero & s),
      );
      canvas.drawRRect(
        r,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(1, w * 0.014)
          ..color = const Color(0x66819595),
      );
    }
    final stroke = w * 0.072;
    final cx = w / 2;
    final orbR = w * 0.125;
    final cy = w * 0.78 - (w * 0.19) * Curves.easeOutCubic.transform(rise);

    // Misty sage-teal + smoky slate halo
    if (glow > 0) {
      canvas.drawCircle(
        Offset(cx, cy),
        orbR * 3.4,
        Paint()
          ..shader =
              RadialGradient(
                colors: [
                  const Color(0xFF819595).withValues(alpha: 0.54 * glow),
                  const Color(0xFF696773).withValues(alpha: 0.22 * glow),
                  Colors.transparent,
                ],
                stops: const [0, .45, 1],
              ).createShader(
                Rect.fromCircle(center: Offset(cx, cy), radius: orbR * 3.4),
              ),
      );
    }

    // Rising luminous orb clipped inside the mihrab arch
    canvas.save();
    canvas.clipRect(
      Rect.fromLTRB(w * .24 + stroke / 2, 0, w * .76 - stroke / 2, w * .80),
    );
    canvas.drawCircle(
      Offset(cx, cy),
      orbR,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFF2F5F5), Color(0xFF819595), Color(0xFF696773)],
        ).createShader(Rect.fromCircle(center: Offset(cx, cy), radius: orbR)),
    );
    canvas.restore();

    // Pointed Andalusian arch traced smoothly from both feet to the crown
    final path = arch(w);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..shader = ui.Gradient.linear(
        Offset(0, w * .15),
        Offset(0, w * .82),
        [
          const Color(0xFFF2F5F5),
          const Color(0xFF819595),
          const Color(0xFF696773),
        ],
        [0, 0.55, 1],
      );
    if (draw >= 1) {
      canvas.drawPath(path, paint);
    } else if (draw > 0) {
      final m = path.computeMetrics().first;
      final half = m.length / 2;
      canvas.drawPath(m.extractPath(0, half * draw), paint);
      canvas.drawPath(m.extractPath(m.length - half * draw, m.length), paint);
    }

    // Sage threshold line below
    if (draw > 0.6) {
      final a = ((draw - 0.6) / 0.4).clamp(0.0, 1.0);
      canvas.drawLine(
        Offset(w * (0.5 - 0.30 * a), w * .80 + stroke * 0.9),
        Offset(w * (0.5 + 0.30 * a), w * .80 + stroke * 0.9),
        Paint()
          ..strokeWidth = math.max(1, w * 0.014)
          ..strokeCap = StrokeCap.round
          ..color = const Color(0xFF819595).withValues(alpha: 0.72 * a),
      );
    }
  }

  @override
  bool shouldRepaint(MarkPainter o) =>
      o.draw != draw || o.rise != rise || o.glow != glow || o.tile != tile;
}

/// Expressive Awbah (`أَوْبَة`) brand lockup: Andalusian mihrab arch + rising luminous orb + calligraphic Arabic wordmark.
class AwbahWordmark extends StatelessWidget {
  const AwbahWordmark({
    super.key,
    this.markSize = 68,
    this.fontSize = 38,
    this.showLatin = false,
    this.draw = 1,
    this.rise = 1,
    this.glow = 1,
  });

  final double markSize;
  final double fontSize;
  final bool showLatin;
  final double draw;
  final double rise;
  final double glow;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AwbahMark(size: markSize, draw: draw, rise: rise, glow: glow),
        const SizedBox(height: 6),
        ShaderMask(
          blendMode: BlendMode.srcIn,
          shaderCallback: (r) => const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFF2F5F5), Color(0xFFAEC0C0), Color(0xFF819595)],
          ).createShader(r),
          child: Text(
            'أَوْبَة',
            textDirection: TextDirection.rtl,
            style: TextStyle(
              fontFamily: 'ThmanyahSans',
              fontSize: fontSize,
              height: 1.35,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
        ),
        if (showLatin) ...[
          const SizedBox(height: 4),
          Text(
            'AWBAH',
            style: TextStyle(
              fontFamily: 'ThmanyahSans',
              fontSize: 11,
              fontWeight: FontWeight.w600,
              letterSpacing: 6,
              color: const Color(0xFF819595),
            ),
          ),
        ],
      ],
    );
  }
}
