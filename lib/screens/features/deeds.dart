part of '../features.dart';

class DeedsScreen extends StatefulWidget {
  const DeedsScreen({super.key, this.embedded = false});

  /// T-72: shown as a tab of «سجلّي» (body only).
  final bool embedded;
  @override
  State<DeedsScreen> createState() => _DeedsScreenState();
}

class _DeedsScreenState extends State<DeedsScreen> {
  static const items = [
    ('sun', 'سنة الفجر'),
    ('sun', 'الضحى'),
    ('star', 'السنن الرواتب'),
    ('moon', 'قيام الليل / الوتر'),
    ('quran', 'وِرد القرآن'),
    ('shield', 'أذكار الصباح'),
    ('moon', 'أذكار المساء'),
    ('beads', '100 تسبيحة'),
    ('heart', 'صدقة اليوم'),
    ('cal', 'صيام (الاثنين والخميس / الأيام البيض)'),
  ];
  // English labels; the Arabic label stays the stored key.
  static const _deedsEn = {
    'سنة الفجر': 'Fajr sunnah',
    'الضحى': 'Duha',
    'السنن الرواتب': 'Regular sunnah prayers',
    'قيام الليل / الوتر': 'Night prayer / Witr',
    'وِرد القرآن': 'Qur’an wird',
    'أذكار الصباح': 'Morning adhkar',
    'أذكار المساء': 'Evening adhkar',
    '100 تسبيحة': '100 tasbih',
    'صدقة اليوم': 'Today’s sadaqah',
    'صيام (الاثنين والخميس / الأيام البيض)': 'Fasting (Mon & Thu / White Days)',
  };
  Map<String, dynamic> data = {};
  String get today => DateTime.now().toIso8601String().substring(0, 10);

  @override
  void initState() {
    super.initState();
    Store.get(
      'deeds',
      {},
    ).then((v) => setState(() => data = Map<String, dynamic>.from(v)));
  }

  @override
  Widget build(BuildContext context) {
    final day = Set<String>.from(data[today] ?? []);
    var streak = 0;
    for (var i = 1; i < 60; i++) {
      final d = DateTime.now()
          .subtract(Duration(days: i))
          .toIso8601String()
          .substring(0, 10);
      if ((data[d] as List?)?.isNotEmpty ?? false) {
        streak++;
      } else {
        break;
      }
    }
    // T-37: grouped by the time of day (stored keys unchanged)
    final groups = [
      (L10n.tr('مع الفجر', 'At dawn'), ['سنة الفجر', 'أذكار الصباح']),
      (
        L10n.tr('في النهار', 'Through the day'),
        [
          'الضحى',
          'السنن الرواتب',
          'صدقة اليوم',
          'صيام (الاثنين والخميس / الأيام البيض)',
        ],
      ),
      (L10n.tr('بالليل', 'At night'), ['أذكار المساء', 'قيام الليل / الوتر']),
      (L10n.tr('طول اليوم', 'All day'), ['وِرد القرآن', '100 تسبيحة']),
    ];
    final icons = {for (final it in items) it.$2: it.$1};
    String label(String k) => L10n.isEn
        ? L10n.t(_deedsEn[k] ?? k)
        : k.replaceAll('100', arabicDigits(100));
    void toggle(String k) {
      Haptics.selectionClick();
      day.contains(k) ? day.remove(k) : day.add(k);
      setState(() => data[today] = day.toList());
      Store.put('deeds', data);
    }

    return featureOrBody(
      widget.embedded,
      title: L10n.tr('دفتر طاعات اليوم', 'Today’s deeds journal'),
      image: 'assets/bg/dhuhr.jpg',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: SizedBox(
              width: 190,
              height: 190,
              // T-30: on opening, the beads light up one by one up to today's
              // count (later taps animate from where it is)
              child: TweenAnimationBuilder<double>(
                tween: Tween(
                  begin: MediaQuery.maybeDisableAnimationsOf(context) ?? false
                      ? day.length.toDouble()
                      : 0,
                  end: day.length.toDouble(),
                ),
                duration: Duration(
                  milliseconds: 500 + 70 * day.length.clamp(0, 10),
                ),
                curve: Curves.easeOutCubic,
                builder: (_, v, _) => CustomPaint(
                  painter: _BeadRing(v, items.length, SK.isDark),
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          L10n.tr(
                            '${arabicDigits(day.length)} من ${arabicDigits(items.length)}',
                            '${day.length} of ${items.length}',
                          ),
                          style: SK.t(26, w: FontWeight.w300, c: SK.pearl),
                        ),
                        Text(
                          L10n.tr('النهارده', 'today'),
                          style: SK.t(11.5, c: SK.text3),
                        ),
                        const SizedBox(height: 6),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Ico('flame', size: 13, color: SK.candle),
                            const SizedBox(width: 4),
                            Text(
                              L10n.tr(
                                streak == 0
                                    ? 'ابدأ سلسلتك'
                                    : '${arabicDigits(streak)} يوم ورا بعض',
                                streak == 0
                                    ? 'Start a streak'
                                    : '$streak-day streak',
                              ),
                              style: SK.t(11.5, c: SK.candle),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          for (final (title, keys) in groups) ...[
            ProLabel(
              title,
              trailing: Text(
                L10n.tr(
                  '${arabicDigits(keys.where(day.contains).length)} من ${arabicDigits(keys.length)}',
                  '${keys.where(day.contains).length} of ${keys.length}',
                ),
                style: SK.t(11.5, c: SK.text3),
              ),
            ),
            ProGroup(
              inset: 0,
              children: [
                for (final k in keys)
                  PressScale(
                    scale: 0.98,
                    onTap: () => toggle(k),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: Row(
                        children: [
                          NicheSelect(day.contains(k)),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              label(k),
                              style: SK.t(
                                14.5,
                                c: day.contains(k) ? SK.pearl : SK.text2,
                              ),
                            ),
                          ),
                          Ico(
                            icons[k] ?? 'star',
                            size: 17,
                            color: day.contains(k) ? SK.candle : SK.text3,
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// T-37: ten beads on a ring, one per deed, lit candle as they're done.
class _BeadRing extends CustomPainter {
  _BeadRing(this.done, this.n, this.dark);
  final double done;
  final int n;
  final bool dark;
  @override
  void paint(Canvas c, Size s) {
    final ctr = s.center(Offset.zero);
    final r = s.shortestSide / 2 - 22;
    c.drawCircle(
      ctr,
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = (dark ? SK.pearl : SK.text2).withValues(alpha: 0.18),
    );
    for (var i = 0; i < n; i++) {
      final a = -pi / 2 + i * 2 * pi / n;
      final p = ctr + Offset(cos(a), sin(a)) * r;
      final lit = (done - i).clamp(0.0, 1.0);
      if (lit > 0) {
        c.drawCircle(
          p,
          13,
          Paint()
            ..color = SK.candle.withValues(alpha: 0.22 * lit)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7),
        );
      }
      c.drawCircle(
        p,
        9,
        Paint()
          ..shader = RadialGradient(
            center: const Alignment(-0.35, -0.4),
            colors: [
              Color.lerp(Tone.charcoal, const Color(0xFFF6E2B3), lit)!,
              Color.lerp(Tone.coal, SK.candle, lit)!,
            ],
          ).createShader(Rect.fromCircle(center: p, radius: 9)),
      );
    }
    // imam bead at the top joins the ring
    final top = ctr + Offset(0, -r - 15);
    c.drawPath(
      Path()
        ..moveTo(top.dx, top.dy - 6)
        ..lineTo(top.dx + 5, top.dy)
        ..lineTo(top.dx, top.dy + 6)
        ..lineTo(top.dx - 5, top.dy)
        ..close(),
      Paint()..color = SK.candle.withValues(alpha: 0.8),
    );
  }

  @override
  bool shouldRepaint(_BeadRing o) => o.done != done || o.dark != dark;
}
