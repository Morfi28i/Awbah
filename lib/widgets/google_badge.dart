import 'package:material_ui/material_ui.dart';

/// Shared multi-arc vector Google "G" mark used in onboarding and profile sign-in cards.
class GoogleBadge extends StatelessWidget {
  const GoogleBadge({super.key, this.size = 20});
  final double size;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: size,
    height: size,
    child: const CustomPaint(painter: _GoogleBadgePainter()),
  );
}

class _GoogleBadgePainter extends CustomPainter {
  const _GoogleBadgePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final r = size.shortestSide * 0.42;
    final sw = size.shortestSide * 0.19;
    Paint arcPaint(Color col) => Paint()
      ..color = col
      ..style = PaintingStyle.stroke
      ..strokeWidth = sw
      ..strokeCap = StrokeCap.butt;

    final rect = Rect.fromCircle(center: c, radius: r);
    canvas.drawArc(
      rect,
      -0.58,
      -1.85,
      false,
      arcPaint(const Color(0xFFEA4335)),
    );
    canvas.drawArc(
      rect,
      -2.43,
      -1.45,
      false,
      arcPaint(const Color(0xFFFBBC05)),
    );
    canvas.drawArc(rect, 2.40, -1.55, false, arcPaint(const Color(0xFF34A853)));
    canvas.drawArc(rect, 0.85, -0.95, false, arcPaint(const Color(0xFF4285F4)));
    canvas.drawLine(
      Offset(c.dx, c.dy),
      Offset(c.dx + r + sw * 0.35, c.dy),
      Paint()
        ..color = const Color(0xFF4285F4)
        ..strokeWidth = sw
        ..strokeCap = StrokeCap.square,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
