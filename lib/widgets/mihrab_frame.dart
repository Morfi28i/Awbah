import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme.dart';

/// T-01/T-26: AWBAH's mihrab arch (frosted obsidian body in Dark Mode, crisp
/// frosted porcelain crystal in Light Mode, with specular rim and sage hairline).
class MihrabPainter extends CustomPainter {
  const MihrabPainter({required this.rise});
  final double rise;

  Path _arch(Size s, double inset) {
    final w = s.width, h = s.height;
    final l = inset, r = w - inset, t = inset * 1.4, b = h - inset;
    final rr = 22.0 - inset * 0.6;
    final top = t + rise;
    return Path()
      ..moveTo(l, b - rr)
      ..lineTo(l, top)
      // pointed (two-centred) arch rising to the apex
      ..cubicTo(
        l,
        top - rise * 0.55,
        w / 2 - (w / 2 - l) * 0.45,
        t + rise * 0.12,
        w / 2,
        t,
      )
      ..cubicTo(
        w / 2 + (r - w / 2) * 0.45,
        t + rise * 0.12,
        r,
        top - rise * 0.55,
        r,
        top,
      )
      ..lineTo(r, b - rr)
      ..quadraticBezierTo(r, b, r - rr, b)
      ..lineTo(l + rr, b)
      ..quadraticBezierTo(l, b, l, b - rr)
      ..close();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final dark = SK.isDark;
    final outer = _arch(size, 0.75);
    final rect = Offset.zero & size;
    // Adaptive crystal fill: deep obsidian in Dark Mode, pure porcelain glass in Light Mode.
    canvas.drawPath(
      outer,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: dark
              ? [
                  const Color(0xFF0E1016).withValues(alpha: 0.84),
                  const Color(0xFF000000).withValues(alpha: 0.68),
                ]
              : [
                  Colors.white.withValues(alpha: 0.96),
                  const Color(0xFFF2F7F7).withValues(alpha: 0.90),
                ],
        ).createShader(rect),
    );
    // specular diagonal rim
    canvas.drawPath(
      outer,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: dark
              ? const [
                  Color(0xCCF2F5F5),
                  Color(0x66AEC0C0),
                  Color(0x33696773),
                  Color(0x88AEC0C0),
                ]
              : [
                  Colors.white.withValues(alpha: 0.98),
                  SK.lilac.withValues(alpha: 0.48),
                  const Color(0x24354646),
                  SK.lilac.withValues(alpha: 0.52),
                ],
          stops: const [0, 0.35, 0.7, 1],
        ).createShader(rect),
    );
    // inner mihrab outline
    canvas.drawPath(
      _arch(size, 8),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = (dark ? const Color(0xFF819595) : SK.lilac).withValues(
          alpha: dark ? 0.28 : 0.32,
        ),
    );
  }

  @override
  bool shouldRepaint(MihrabPainter old) => old.rise != rise;
}

/// Selection mark (replaces radio circles app-wide): a small arch that fills with sage light and
/// shows a star when chosen (AWBAH's own, not a radio circle).
class NicheMark extends CustomPainter {
  NicheMark(this.v);
  final double v;

  @override
  void paint(Canvas c, Size s) {
    final w = s.width, h = s.height, cx = w / 2;
    final arch = Path()
      ..moveTo(1, h - 1)
      ..lineTo(1, w * 0.55)
      ..cubicTo(1, w * 0.2, cx - 3, 2, cx, 0.5)
      ..cubicTo(cx + 3, 2, w - 1, w * 0.2, w - 1, w * 0.55)
      ..lineTo(w - 1, h - 1)
      ..close();
    final dark = SK.isDark;
    final hi = dark ? const Color(0xFFAEC0C0) : SK.lilac;
    final lo = dark ? const Color(0xFF819595) : SK.lilacDeep;
    if (v > 0.01) {
      c.save();
      c.clipPath(arch);
      c.drawRect(
        Rect.fromLTRB(0, h * (1 - v.clamp(0.0, 1.0)), w, h),
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [hi, lo],
          ).createShader(Offset.zero & s),
      );
      c.restore();
    }
    c.drawPath(
      arch,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.3
        ..color = Color.lerp(
          hi.withValues(alpha: dark ? 0.45 : 0.55),
          hi,
          v.clamp(0.0, 1.0),
        )!,
    );
    if (v > 0.5) {
      final r = 3.6 * ((v - 0.5) * 2).clamp(0.0, 1.2);
      final star = Path();
      for (var k = 0; k < 16; k++) {
        final rr = k.isEven ? r : r * 0.45;
        final a = -math.pi / 2 + k * math.pi / 8;
        final p = Offset(cx + rr * math.cos(a), h * 0.62 + rr * math.sin(a));
        k == 0 ? star.moveTo(p.dx, p.dy) : star.lineTo(p.dx, p.dy);
      }
      c.drawPath(
        star..close(),
        Paint()..color = dark ? const Color(0xFF0B0D12) : Colors.white,
      );
    }
  }

  @override
  bool shouldRepaint(NicheMark o) => o.v != v;
}

/// Animated [NicheMark] (22×28) for a selected / unselected option.
class NicheSelect extends StatelessWidget {
  const NicheSelect(this.selected, {super.key});
  final bool selected;
  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(end: selected ? 1 : 0),
    duration: const Duration(milliseconds: 320),
    curve: Curves.easeOutBack,
    builder: (_, v, _) =>
        CustomPaint(size: const Size(22, 28), painter: NicheMark(v)),
  );
}
