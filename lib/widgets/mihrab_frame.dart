import 'package:material_ui/material_ui.dart';

import '../theme.dart';

/// T-01/T-26: AWBAH's mihrab arch (frosted obsidian body in Dark Mode, crisp
/// frosted porcelain crystal in Light Mode, with specular rim and sage hairline).
///
/// T-74: the arch is drawn only where [arch] is true (the next-prayer hero on
/// Today, AWBAH's one signature mihrab). Everywhere else this paints the same
/// glass as a plain rounded card, so the motif no longer repeats app-wide.
class MihrabPainter extends CustomPainter {
  const MihrabPainter({required this.rise, this.arch = false});
  final double rise;
  final bool arch;

  Path _arch(Size s, double inset) {
    final w = s.width, h = s.height;
    if (!arch) {
      return Path()..addRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTRB(inset, inset, w - inset, h - inset),
          Radius.circular(26 - inset * 0.6),
        ),
      );
    }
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
                  Tone.obsidian.withValues(alpha: 0.84),
                  Tone.black.withValues(alpha: 0.68),
                ]
              : [
                  Colors.white.withValues(alpha: 0.96),
                  Tone.pearl.withValues(alpha: 0.90),
                ],
        ).createShader(rect),
    );
    // specular diagonal rim
    canvas.drawPath(
      outer,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = arch ? 1.5 : 0.9
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: !arch && dark
              ? const [
                  Color(0x40F2F5F5),
                  Color(0x26AEC0C0),
                  Color(0x26696773),
                  Color(0x30AEC0C0),
                ]
              : dark
              ? const [
                  Color(0xCCF2F5F5),
                  Color(0x66AEC0C0),
                  Color(0x33696773),
                  Color(0x88AEC0C0),
                ]
              : [
                  Colors.white.withValues(alpha: 0.98),
                  SK.lilac.withValues(alpha: 0.48),
                  const Color(0x24314545),
                  SK.lilac.withValues(alpha: 0.52),
                ],
          stops: const [0, 0.35, 0.7, 1],
        ).createShader(rect),
    );
    // inner mihrab outline (the hero only)
    if (arch) {
      canvas.drawPath(
        _arch(size, 8),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..color = (dark ? Tone.sage : SK.lilac).withValues(
            alpha: dark ? 0.28 : 0.32,
          ),
      );
    }
  }

  @override
  bool shouldRepaint(MihrabPainter old) => old.rise != rise || old.arch != arch;
}

/// Selection mark. T-74: a round check at small sizes, and a soft rounded tile
/// that fills from below when it frames content (was a small mihrab arch).
class NicheMark extends CustomPainter {
  NicheMark(this.v);
  final double v;

  @override
  void paint(Canvas c, Size s) {
    final k = v.clamp(0.0, 1.0);
    final dark = SK.isDark;
    final hi = dark ? Tone.mist : SK.lilac;
    final lo = dark ? Tone.sage : SK.lilacDeep;
    final fill = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [hi, lo],
      ).createShader(Offset.zero & s);
    if (s.shortestSide > 30) {
      final tile = RRect.fromRectAndRadius(
        (Offset.zero & s).deflate(0.5),
        const Radius.circular(16),
      );
      c.drawRRect(
        tile,
        Paint()
          ..color = dark
              ? Colors.white.withValues(alpha: 0.065)
              : Colors.white.withValues(alpha: 0.9),
      );
      if (k > 0.01) {
        c.save();
        c.clipRRect(tile);
        c.drawRect(
          Rect.fromLTRB(0, s.height * (1 - k), s.width, s.height),
          fill,
        );
        c.restore();
      }
      return;
    }
    final o = s.center(Offset.zero);
    final r = s.shortestSide / 2 - 1;
    c.drawCircle(
      o,
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..color = Color.lerp(SK.text3.withValues(alpha: 0.55), hi, k)!,
    );
    if (k > 0.01) c.drawCircle(o, r * k, fill);
    if (v > 0.7 && r > 7) {
      final t = ((v - 0.7) / 0.3).clamp(0.0, 1.0);
      c.drawPath(
        Path()
          ..moveTo(o.dx - r * 0.42, o.dy + r * 0.02)
          ..lineTo(o.dx - r * 0.10, o.dy + r * 0.34)
          ..lineTo(o.dx + r * 0.44, o.dy - r * 0.30),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..color = (dark ? Tone.obsidian : Colors.white).withValues(
            alpha: t,
          ),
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
