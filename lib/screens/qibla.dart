import 'dart:math' as math;

import 'dart:async';

import 'package:flutter_compass/flutter_compass.dart';
import 'package:material_ui/material_ui.dart';

import '../data/l10n.dart';
import '../data/prayer.dart';
import '../theme.dart';
import '../widgets/ico.dart';
import 'home.dart';
import '../services/haptics.dart';

/// T-72: Qibla left the bar; it opens as its own page (More › Prayer, the
/// Today capsule, `/qibla`, and the Qibla home-screen widget).
class QiblaScreen extends StatelessWidget {
  const QiblaScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    return Scaffold(
      body: Stack(
        children: [
          const QiblaTab(),
          PositionedDirectional(
            top: top + 10,
            start: 16,
            child: HeaderChip(
              onTap: () => Navigator.pop(context),
              child: const Ico('back', size: 18),
            ),
          ),
        ],
      ),
    );
  }
}

class QiblaTab extends StatefulWidget {
  const QiblaTab({super.key});
  @override
  State<QiblaTab> createState() => _QiblaTabState();
}

class _QiblaTabState extends State<QiblaTab> {
  StreamSubscription<CompassEvent>? sub;
  double? heading;
  double? accuracy;
  bool wasAligned = false;

  @override
  void initState() {
    super.initState();
    sub = FlutterCompass.events?.listen((e) {
      if (!mounted || e.heading == null) return;
      setState(() {
        heading = e.heading;
        accuracy = e.accuracy;
      });
    });
  }

  @override
  void dispose() {
    sub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final qibla = PrayerEngine.qibla();
    final h = heading ?? 0;
    final diff = ((qibla - h) % 360 + 540) % 360 - 180;
    final aligned = heading != null && diff.abs() <= 4;
    if (aligned && !wasAligned) Haptics.heavyImpact();
    wasAligned = aligned;
    final km = PrayerEngine.distanceToMakkah().round();

    return TabPage(
      image: 'assets/bg/qibla.jpg',
      sheetTop: 150,
      nearness: aligned ? 1 : 0.25,
      // T-26: «mihrab sight» — a fixed arch you aim, over a sliding heading
      // tape carrying the Kaaba (not a round compass dial with a needle).
      sheet: Column(
        children: [
          Row(
            children: [
              Text(
                L10n.tr('القبلة', 'Qibla'),
                style: SK.t(26, w: FontWeight.w600),
              ),
              const Spacer(),
              _stat('${qibla.round()}°', L10n.tr('اتجاهها', 'bearing')),
              Container(
                width: 1,
                height: 26,
                margin: const EdgeInsets.symmetric(horizontal: 12),
                color: SK.sep,
              ),
              _stat(L10n.tr('$km كم', '$km km'), L10n.tr('لمكة', 'to Makkah')),
            ],
          ),
          const SizedBox(height: 18),
          SizedBox(
            width: 236,
            height: 236,
            child: Stack(
              alignment: Alignment.center,
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 400),
                  decoration: BoxDecoration(
                    boxShadow: [
                      if (aligned)
                        BoxShadow(
                          color: SK.candle.withValues(alpha: 0.35),
                          blurRadius: 50,
                          spreadRadius: -10,
                        ),
                    ],
                  ),
                  child: const SizedBox.expand(
                    child: CustomPaint(painter: _DialPainter()),
                  ),
                ),
                AnimatedOpacity(
                  duration: const Duration(milliseconds: 300),
                  opacity: aligned ? 1 : 0,
                  child: SizedBox.expand(
                    child: ClipOval(
                      child: Container(
                        color: SK.candle.withValues(alpha: 0.16),
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: EdgeInsets.zero,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      AnimatedScale(
                        scale: aligned ? 1.15 : 1,
                        duration: const Duration(milliseconds: 300),
                        child: CustomPaint(
                          size: const Size(34, 34),
                          painter: _Kaaba(aligned ? SK.candle : SK.lilacSoft),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        heading == null ? '—' : '${diff.abs().round()}°',
                        style: SK.t(
                          46,
                          w: FontWeight.w200,
                          c: aligned ? SK.candle : SK.pearl,
                        ),
                      ),
                      Text(
                        heading == null
                            ? L10n.tr('البوصلة مش متاحة', 'No compass')
                            : aligned
                            ? L10n.tr(
                                'كده إنت على القبلة',
                                'You’re facing the Qibla',
                              )
                            : L10n.tr('فاضل على القبلة', 'off the Qibla'),
                        style: SK.t(12.5, c: aligned ? SK.candle : SK.text2),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Glass(
            radius: 18,
            padding: EdgeInsets.zero,
            child: SizedBox(
              width: double.infinity,
              height: 70,
              child: CustomPaint(painter: _Tape(h, qibla, aligned, SK.isDark)),
            ),
          ),
          const SizedBox(height: 12),
          if (heading != null && !aligned)
            // arrows in screen space: the one on the right means «turn right»
            Row(
              textDirection: TextDirection.ltr,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (diff < 0) ...[
                  const _Nudge(left: true),
                  const SizedBox(width: 8),
                ],
                Text(
                  diff > 0
                      ? L10n.tr(
                          'حرّك الموبايل يمين شوية',
                          'Turn a little to the right',
                        )
                      : L10n.tr(
                          'حرّك الموبايل شمال شوية',
                          'Turn a little to the left',
                        ),
                  style: SK.t(14, w: FontWeight.w500),
                ),
                if (diff > 0) ...[
                  const SizedBox(width: 8),
                  const _Nudge(left: false),
                ],
              ],
            ),
          const SizedBox(height: 10),
          if ((accuracy ?? 0) > 30)
            Text(
              L10n.tr(
                'حرّك الموبايل على شكل 8 عشان البوصلة تتظبط',
                'Move your phone in a figure 8 to calibrate',
              ),
              style: SK.t(12, c: SK.candle),
            ),
          Text(
            L10n.tr(
              'خلّي الموبايل مفرود وبعيد عن أي حديد أو مغناطيس',
              'Hold it flat, away from metal and magnets',
            ),
            style: SK.t(11.5, c: SK.text3),
          ),
        ],
      ),
    );
  }

  Widget _stat(String v, String l) => Column(
    crossAxisAlignment: CrossAxisAlignment.end,
    children: [
      Text(
        v,
        style: SK.t(15, w: FontWeight.w600, c: SK.lilacSoft),
      ),
      Text(l, style: SK.t(10.5, c: SK.text3)),
    ],
  );
}

/// T-74: a round compass face — glass disc, ring and degree ticks.
class _DialPainter extends CustomPainter {
  const _DialPainter();

  @override
  void paint(Canvas canvas, Size s) {
    final c = s.center(Offset.zero);
    final r = s.shortestSide / 2 - 1;
    final dark = SK.isDark;
    canvas.drawCircle(
      c,
      r,
      Paint()..color = Colors.white.withValues(alpha: dark ? 0.05 : 0.92),
    );
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = SK.lilac.withValues(alpha: 0.35),
    );
    for (var i = 0; i < 72; i++) {
      final a = i * math.pi / 36 - math.pi / 2;
      final major = i % 18 == 0, mid = i % 6 == 0;
      final dir = Offset(math.cos(a), math.sin(a));
      canvas.drawLine(
        c + dir * (r - 8),
        c +
            dir *
                (r -
                    (major
                        ? 20
                        : mid
                        ? 15
                        : 12)),
        Paint()
          ..strokeCap = StrokeCap.round
          ..strokeWidth = major ? 2 : 1
          ..color = (major ? SK.pearl : SK.text3).withValues(
            alpha: major ? 0.9 : 0.45,
          ),
      );
    }
  }

  @override
  bool shouldRepaint(_DialPainter old) => false;
}

/// Simple Kaaba glyph: a cube with the kiswa band.
class _Kaaba extends CustomPainter {
  _Kaaba(this.color);
  final Color color;
  @override
  void paint(Canvas canvas, Size s) {
    final w = s.width;
    final body = Rect.fromLTWH(w * 0.14, w * 0.18, w * 0.72, w * 0.68);
    canvas.drawRRect(
      RRect.fromRectAndRadius(body, const Radius.circular(3)),
      Paint()..color = color.withValues(alpha: 0.18),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(body, const Radius.circular(3)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..color = color,
    );
    canvas.drawRect(
      Rect.fromLTWH(
        body.left,
        body.top + body.height * 0.24,
        body.width,
        body.height * 0.12,
      ),
      Paint()..color = color,
    );
    canvas.drawRect(
      Rect.fromLTWH(
        w * 0.44,
        body.bottom - body.height * 0.34,
        w * 0.12,
        body.height * 0.34,
      ),
      Paint()..color = color.withValues(alpha: 0.7),
    );
  }

  @override
  bool shouldRepaint(_Kaaba o) => o.color != color;
}

/// Heading tape: degrees slide past a fixed centre mark; the Kaaba rides on it.
class _Tape extends CustomPainter {
  _Tape(this.heading, this.qibla, this.aligned, this.isDark);
  final double heading, qibla;
  final bool aligned, isDark;

  @override
  void paint(Canvas canvas, Size s) {
    final cx = s.width / 2;
    const span = 90.0; // degrees visible across the tape
    final ppd = s.width / span;
    double rel(double d) => ((d - heading) % 360 + 540) % 360 - 180;
    final tick = Paint()..strokeWidth = 1;
    for (var d = 0; d < 360; d += 5) {
      final x = cx + rel(d.toDouble()) * ppd;
      if (x < -4 || x > s.width + 4) continue;
      final big = d % 30 == 0;
      final edge = 1 - ((x - cx).abs() / cx).clamp(0.0, 1.0);
      tick.color = SK.pearl.withValues(
        alpha: (big ? 0.75 : 0.3) * (0.25 + 0.75 * edge),
      );
      canvas.drawLine(
        Offset(x, s.height - 8),
        Offset(x, s.height - (big ? 22 : 14)),
        tick,
      );
      if (big) {
        final tp = TextPainter(
          text: TextSpan(
            text: L10n.isEn ? '$d' : arabicNum(d),
            style: SK.t(10, c: SK.text3.withValues(alpha: 0.4 + 0.6 * edge)),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        tp.paint(canvas, Offset(x - tp.width / 2, s.height - 38));
      }
    }
    // the Kaaba on the tape (pinned to the edge when it's out of view)
    final q = rel(qibla);
    final qx = (cx + q * ppd).clamp(14.0, s.width - 14);
    canvas.drawCircle(
      Offset(qx, 16),
      11,
      Paint()..color = SK.candle.withValues(alpha: aligned ? 1 : 0.85),
    );
    canvas.drawRect(
      Rect.fromCenter(center: Offset(qx, 16), width: 9, height: 9),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..color = SK.ink,
    );
    // fixed centre mark: a small pointed arch
    final m = Path()
      ..moveTo(cx - 6, s.height)
      ..lineTo(cx - 6, s.height - 30)
      ..quadraticBezierTo(cx - 6, s.height - 40, cx, s.height - 44)
      ..quadraticBezierTo(cx + 6, s.height - 40, cx + 6, s.height - 30)
      ..lineTo(cx + 6, s.height)
      ..close();
    canvas.drawPath(
      m,
      Paint()..color = (aligned ? SK.candle : SK.lilac).withValues(alpha: 0.22),
    );
    canvas.drawPath(
      m,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = aligned ? SK.candle : SK.lilac,
    );
  }

  @override
  bool shouldRepaint(_Tape o) =>
      o.heading != heading || o.aligned != aligned || o.isDark != isDark;
}

String arabicNum(int n) =>
    n.toString().split('').map((c) => '٠١٢٣٤٥٦٧٨٩'[int.parse(c)]).join();

/// Three chevrons that ripple in the direction to turn.
class _Nudge extends StatefulWidget {
  const _Nudge({required this.left});
  final bool left;
  @override
  State<_Nudge> createState() => _NudgeState();
}

class _NudgeState extends State<_Nudge> with SingleTickerProviderStateMixin {
  late final c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  )..repeat();
  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: c,
    builder: (_, _) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < 3; i++)
          Opacity(
            opacity:
                (1 - ((c.value * 3 - (widget.left ? 2 - i : i)) % 3) / 3 * 0.8)
                    .clamp(0.0, 1.0),
            child: CustomPaint(
              size: const Size(9, 16),
              painter: _Chev(widget.left),
            ),
          ),
      ],
    ),
  );
}

class _Chev extends CustomPainter {
  _Chev(this.left);
  final bool left;
  @override
  void paint(Canvas canvas, Size s) {
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round
      ..color = SK.candle;
    final a = left ? s.width - 2 : 2.0, b = left ? 2.0 : s.width - 2;
    canvas.drawPath(
      Path()
        ..moveTo(a, 2)
        ..lineTo(b, s.height / 2)
        ..lineTo(a, s.height - 2),
      p,
    );
  }

  @override
  bool shouldRepaint(_Chev o) => o.left != left;
}
