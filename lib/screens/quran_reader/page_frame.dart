part of '../quran_reader.dart';

/// Royal double-hairline Mushaf page frame with corner arabesque medallions and authentic Mushaf marginalia.
class RoyalMushafPageFrame extends StatelessWidget {
  const RoyalMushafPageFrame({
    super.key,
    required this.rightHeader,
    required this.leftHeader,
    this.pageNumber,
    required this.child,
  });

  final String rightHeader;
  final String leftHeader;
  final int? pageNumber;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final dark = SK.isDark;
    final pal = _mushafPalette(Settings.I.quranPaperTheme);
    final custom = Settings.I.quranPaperTheme != 'auto';
    return Container(
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        color: pal.paper,
        border: Border.all(
          color: pal.accent.withValues(alpha: dark ? 0.44 : 0.46),
          width: 1.25,
        ),
        boxShadow: [
          BoxShadow(
            color: (dark && !custom ? Colors.black : Tone.charcoal).withValues(
              alpha: dark ? 0.65 : 0.08,
            ),
            blurRadius: 26,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: CustomPaint(
        foregroundPainter: _MushafCornersPainter(
          pal.accent.withValues(alpha: dark ? 0.55 : 0.48),
        ),
        child: Container(
          padding: const EdgeInsets.fromLTRB(18, 14, 18, 16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(21),
            border: Border.all(
              color: pal.accent.withValues(alpha: dark ? 0.20 : 0.25),
              width: 0.85,
            ),
          ),
          // T-26: header pinned top, page number pinned bottom, text centred —
          // so every page keeps the same frame size (see _RenderFitPage).
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Authentic Mushaf Marginalia Header (حاشية المصحف العلوية)
                  Row(
                    children: [
                      Text(
                        rightHeader,
                        style: SK.t(11, w: FontWeight.w500, c: pal.accent),
                      ),
                      const Spacer(),
                      Text(
                        '✦',
                        style: TextStyle(
                          fontSize: 10,
                          color: pal.accent.withValues(alpha: 0.65),
                        ),
                      ),
                      const Spacer(),
                      Text(
                        leftHeader,
                        style: SK.t(11, w: FontWeight.w500, c: pal.accent),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Container(
                    height: 0.8,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          SK.candle.withValues(alpha: 0.05),
                          SK.candle.withValues(alpha: 0.42),
                          SK.candle.withValues(alpha: 0.05),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                ],
              ),
              child,
              if (pageNumber != null)
                Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 16),
                    Container(
                      height: 0.7,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            SK.candle.withValues(alpha: 0.04),
                            SK.candle.withValues(alpha: 0.30),
                            SK.candle.withValues(alpha: 0.04),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 26,
                          height: 0.8,
                          color: SK.candle.withValues(alpha: 0.36),
                        ),
                        const SizedBox(width: 10),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(999),
                            color: SK.candle.withValues(
                              alpha: dark ? 0.10 : 0.08,
                            ),
                            border: Border.all(
                              color: SK.candle.withValues(alpha: 0.34),
                              width: 0.8,
                            ),
                          ),
                          child: Text(
                            arabicDigits(pageNumber!),
                            style: SK.t(12, w: FontWeight.w600, c: SK.candle),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Container(
                          width: 26,
                          height: 0.8,
                          color: SK.candle.withValues(alpha: 0.36),
                        ),
                      ],
                    ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MushafCornersPainter extends CustomPainter {
  const _MushafCornersPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size s) {
    final p = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1;
    final fill = Paint()..color = color.withValues(alpha: 0.25);
    void ornament(Offset c) {
      final path = Path()
        ..moveTo(c.dx, c.dy - 4.2)
        ..lineTo(c.dx + 4.2, c.dy)
        ..lineTo(c.dx, c.dy + 4.2)
        ..lineTo(c.dx - 4.2, c.dy)
        ..close();
      canvas.drawPath(path, fill);
      canvas.drawPath(path, p);
    }

    const inset = 14.0;
    ornament(const Offset(inset, inset));
    ornament(Offset(s.width - inset, inset));
    ornament(Offset(inset, s.height - inset));
    ornament(Offset(s.width - inset, s.height - inset));
  }

  @override
  bool shouldRepaint(covariant _MushafCornersPainter old) => old.color != color;
}
