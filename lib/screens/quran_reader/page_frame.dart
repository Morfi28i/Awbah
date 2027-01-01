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
                      Expanded(
                        child: Text(
                          rightHeader,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: SK.t(11, w: FontWeight.w500, c: pal.accent),
                        ),
                      ),
                      Text(
                        '✦',
                        style: TextStyle(
                          fontSize: 10,
                          color: pal.accent.withValues(alpha: 0.65),
                        ),
                      ),
                      Expanded(
                        child: Text(
                          leftHeader,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.end,
                          style: SK.t(11, w: FontWeight.w500, c: pal.accent),
                        ),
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
                          child: Semantics(
                            label: mushafSideLabel(pageNumber!),
                            excludeSemantics: true,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                MushafSideMark(
                                  page: pageNumber!,
                                  color: SK.candle,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  arabicDigits(pageNumber!),
                                  style: SK.t(
                                    12,
                                    w: FontWeight.w600,
                                    c: SK.candle,
                                  ),
                                ),
                              ],
                            ),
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

/// In the printed Madani Mushaf odd pages lie on the right, even on the left.
bool isRightPage(int page) => page.isOdd;

String mushafSideLabel(int page) => isRightPage(page)
    ? L10n.tr(
        'صفحة ${arabicDigits(page)}، الصفحة اليمين من المصحف',
        'Page $page, the right-hand page',
      )
    : L10n.tr(
        'صفحة ${arabicDigits(page)}، الصفحة الشمال من المصحف',
        'Page $page, the left-hand page',
      );

/// T-77: a tiny open Mushaf with the side you are on filled and written, the
/// other side only outlined.
class MushafSideMark extends StatelessWidget {
  const MushafSideMark({
    super.key,
    required this.page,
    required this.color,
    this.width = 24,
  });
  final int page;
  final Color color;
  final double width;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size(width, width * 0.66),
    painter: _MushafSidePainter(isRightPage(page), color, SK.isDark),
  );
}

class _MushafSidePainter extends CustomPainter {
  const _MushafSidePainter(this.right, this.color, this.dark);
  final bool right;
  final Color color;
  final bool dark;

  @override
  void paint(Canvas canvas, Size s) {
    final w = s.width, h = s.height, c = w / 2;
    // physical sides: never mirrored, the Mushaf opens the same everywhere
    Path leaf(int d) => Path()
      ..moveTo(c, h * 0.20)
      ..cubicTo(
        c + d * w * .12,
        h * .02,
        c + d * w * .32,
        0,
        c + d * w * .48,
        h * .08,
      )
      ..lineTo(c + d * w * .48, h * .82)
      ..cubicTo(c + d * w * .32, h * .74, c + d * w * .12, h * .78, c, h * .96)
      ..close();
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..strokeJoin = StrokeJoin.round;
    final on = right ? 1 : -1;
    canvas
      ..drawPath(leaf(-on), line..color = color.withValues(alpha: .55))
      ..drawPath(leaf(on), Paint()..color = color)
      ..drawPath(leaf(on), line..color = color);
    // three lines of writing on the open side
    final ink = Paint()
      ..color = dark ? Tone.black : Colors.white
      ..strokeWidth = .9
      ..strokeCap = StrokeCap.round;
    for (final y in const [.28, .44, .60]) {
      canvas.drawLine(
        Offset(c + on * w * .13, h * (y + .03)),
        Offset(c + on * w * .37, h * y),
        ink,
      );
    }
  }

  @override
  bool shouldRepaint(_MushafSidePainter old) =>
      old.right != right || old.color != color || old.dark != dark;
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
