part of '../features.dart';

/// T-37: «وضع السفر» — AWBAH's own layout: a route from home (mihrab) to a
/// star, then today's prayers as a rail showing each one's rak'ahs on the road
/// (4 → 2) and brackets for what may be combined, a khuff note and the dua.
class TravelerScreen extends StatelessWidget {
  const TravelerScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final t = PrayerEngine.today().times;
    final rows = [
      (Prayer.fajr, 2, 2),
      (Prayer.dhuhr, 4, 2),
      (Prayer.asr, 4, 2),
      (Prayer.maghrib, 3, 3),
      (Prayer.isha, 4, 2),
    ];
    final now = DateTime.now();
    return FeaturePage(
      title: L10n.tr('وضع السفر', 'Travel mode'),
      image: 'assets/bg/qibla.jpg',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: 92,
            // T-30: the road is walked from the home niche to the star
            child: TweenAnimationBuilder<double>(
              tween: Tween(
                begin: MediaQuery.maybeDisableAnimationsOf(context) ?? false
                    ? 1
                    : 0,
                end: 1,
              ),
              duration: const Duration(milliseconds: 1100),
              curve: Curves.easeInOutCubic,
              builder: (_, walked, child) =>
                  CustomPaint(painter: _RoutePainter(walked), child: child),
              child: Align(
                alignment: const Alignment(0, 0.95),
                child: Text(
                  L10n.tr(
                    'لما تبعد عن بلدك حوالي ٨٣ كم (عند جمهور العلماء)',
                    'Once you are about 83 km from home (per most scholars)',
                  ),
                  style: SK.t(11.5, c: SK.text3),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Glass(
            radius: 24,
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
            child: Column(
              children: [
                for (final (n, (p, home, road)) in rows.indexed) ...[
                  if (n > 0) Divider(height: 1, indent: 40, color: SK.sep),
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 9),
                    child: Row(
                      children: [
                        // combine brackets: dhuhr+asr, maghrib+isha
                        SizedBox(
                          width: 24,
                          height: 30,
                          child: CustomPaint(
                            painter: _JoinMark(switch (p) {
                              Prayer.dhuhr || Prayer.maghrib => 1,
                              Prayer.asr || Prayer.isha => 2,
                              _ => 0,
                            }),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(uiPrayerLabel(p, now), style: SK.t(15)),
                              Text(
                                fmtTime(t[p]!),
                                style: SK.t(11.5, c: SK.text3),
                              ),
                            ],
                          ),
                        ),
                        if (home != road) ...[
                          Text(
                            uiDigits(home),
                            style: SK
                                .t(15, c: SK.text3)
                                .copyWith(
                                  decoration: TextDecoration.lineThrough,
                                ),
                          ),
                          const SizedBox(width: 6),
                          Ico('back', size: 12, color: SK.text3),
                          const SizedBox(width: 6),
                        ],
                        Container(
                          width: 34,
                          height: 34,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: home != road
                                ? SK.candle.withValues(alpha: 0.16)
                                : Colors.transparent,
                            border: Border.all(
                              color: home != road ? SK.candle : SK.glassBorder,
                            ),
                          ),
                          child: Text(
                            uiDigits(road),
                            style: SK.t(
                              15,
                              c: home != road ? SK.candle : SK.text2,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            L10n.tr(
              'الرقم في الدايرة = ركعات الصلاة وانت مسافر. القوس على الشمال = تقدر تجمعهم مع بعض تقديم أو تأخير.',
              'Circled = rak’ahs while travelling. The bracket = prayers you may combine, early or late.',
            ),
            style: SK.t(11.5, c: SK.text3, h: 1.6),
          ),
          const SizedBox(height: 12),
          Glass(
            radius: 20,
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Ico('shield', size: 18, color: SK.lilac),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    L10n.tr(
                      'المسح على الخفّين: ٣ أيام بلياليها وانت مسافر، ويوم وليلة وانت مقيم.',
                      'Wiping over khuffs: 3 days and nights travelling, one day and night at home.',
                    ),
                    style: SK.t(13, c: SK.text2, h: 1.6),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          PressScale(
            scale: 0.98,
            onTap: () {
              final c = chapters.where((c) => c.title.contains('السفر'));
              if (c.isNotEmpty) openChapter(context, c.first);
            },
            child: SizedBox(
              height: 92,
              child: CustomPaint(
                painter: const MihrabPainter(rise: 26),
                child: Padding(
                  padding: const EdgeInsets.only(top: 18),
                  child: Column(
                    children: [
                      Ico('car', size: 20, color: SK.candle),
                      const SizedBox(height: 6),
                      Text(
                        L10n.tr('دعاء السفر', 'The travel du’a'),
                        style: SK.t(15.5),
                      ),
                    ],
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

/// Home mihrab (right) → dashed road → destination star (left).
class _RoutePainter extends CustomPainter {
  _RoutePainter([this.walked = 1]);

  /// 0..1 — how much of the road is walked (entrance).
  final double walked;

  @override
  void paint(Canvas c, Size s) {
    final y = s.height * 0.42;
    final a = Offset(s.width - 30, y), b = Offset(30, y);
    final road = Path()
      ..moveTo(a.dx, a.dy)
      ..quadraticBezierTo(s.width / 2, y - 34, b.dx, b.dy);
    final m = road.computeMetrics().first;
    final reach = 14 + (m.length - 28) * walked;
    for (double d = 14; d < reach; d += 9) {
      c.drawPath(
        m.extractPath(d, d + 4.5),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6
          ..strokeCap = StrokeCap.round
          ..color = SK.candle.withValues(alpha: 0.75),
      );
    }
    // home niche
    final h = Path()
      ..moveTo(a.dx - 9, a.dy + 10)
      ..lineTo(a.dx - 9, a.dy - 2)
      ..quadraticBezierTo(a.dx - 9, a.dy - 12, a.dx, a.dy - 15)
      ..quadraticBezierTo(a.dx + 9, a.dy - 12, a.dx + 9, a.dy - 2)
      ..lineTo(a.dx + 9, a.dy + 10)
      ..close();
    c.drawPath(
      h,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..color = Tone.mist,
    );
    // destination 8-point star
    final st = Path();
    for (var k = 0; k < 16; k++) {
      final r = k.isEven ? 9.0 : 4.0;
      final ang = -pi / 2 + k * pi / 8;
      final p = b + Offset(cos(ang), sin(ang)) * r;
      k == 0 ? st.moveTo(p.dx, p.dy) : st.lineTo(p.dx, p.dy);
    }
    // the star lights as the road reaches it
    final arrive = ((walked - 0.85) / 0.15).clamp(0.0, 1.0);
    c.drawPath(
      st..close(),
      Paint()..color = SK.candle.withValues(alpha: 0.25 + 0.75 * arrive),
    );
  }

  @override
  bool shouldRepaint(_RoutePainter o) => o.walked != walked;
}

/// Bracket joining two prayers that may be combined (1 = top half, 2 = bottom half).
class _JoinMark extends CustomPainter {
  _JoinMark(this.part);
  final int part;
  @override
  void paint(Canvas c, Size s) {
    final x = s.width / 2;
    final dot = Paint()..color = part == 0 ? SK.text3 : SK.lilac;
    c.drawCircle(Offset(x, s.height / 2), 3, dot);
    if (part == 0) return;
    final line = Paint()
      ..strokeWidth = 1.4
      ..color = SK.lilac.withValues(alpha: 0.7);
    // extend toward the partner row (rows are ~49px apart)
    if (part == 1) {
      c.drawLine(Offset(x, s.height / 2), Offset(x, s.height + 20), line);
    } else {
      c.drawLine(Offset(x, -20), Offset(x, s.height / 2), line);
    }
  }

  @override
  bool shouldRepaint(_JoinMark o) => o.part != part;
}
