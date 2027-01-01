part of '../hisn.dart';

/// Free tasbih with presets and rounds of 33.
class TasbihScreen extends StatefulWidget {
  const TasbihScreen({super.key});
  @override
  State<TasbihScreen> createState() => _TasbihScreenState();
}

class _TasbihScreenState extends State<TasbihScreen> {
  static const _basePresets = [
    'سُبْحَانَ اللهِ',
    'الْحَمْدُ لِلَّهِ',
    'اللهُ أَكْبَرُ',
    'لَا إِلَهَ إِلَّا اللهُ',
    'أَسْتَغْفِرُ اللهَ',
    'اللَّهُمَّ صَلِّ عَلَى مُحَمَّدٍ',
  ];
  List<String> get presets => [..._basePresets, ...Settings.I.customTasbih];
  int p = 0, n = 0, target = 33;

  Future<void> _addCustomPhrase() async {
    final ctl = TextEditingController();
    final added = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: SK.plum,
        title: Text(L10n.tr('إضافة ذكر للتسبيح', 'Add custom dhikr')),
        content: TextField(
          controller: ctl,
          autofocus: true,
          style: SK.t(15),
          decoration: InputDecoration(
            hintText: L10n.tr('اكتب الذكر هنا…', 'Type dhikr here…'),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(L10n.tr('إلغاء', 'Cancel')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, ctl.text.trim()),
            child: Text(L10n.tr('إضافة', 'Add')),
          ),
        ],
      ),
    );
    ctl.dispose();
    if (added == null || added.isEmpty || !mounted) return;
    setState(() {
      Settings.I.customTasbih.add(added);
      p = presets.length - 1;
      n = 0;
    });
    Settings.I.save();
  }

  @override
  void initState() {
    super.initState();
    KhushooMode.I.addListener(_onKhushooChanged);
    if (Settings.I.autoKhushoo) {
      KhushooMode.I.enter('tasbih');
    }
  }

  void _onKhushooChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    KhushooMode.I.removeListener(_onKhushooChanged);
    KhushooMode.I.exit();
    // the last few taps, once the tree is free to hear about them
    if (n % 10 != 0) Future.microtask(Settings.I.save);
    super.dispose();
  }

  void tap() {
    setState(() => n++);
    Settings.I.countTasbih(1, phrase: presets[p]);
    if (n % target == 0) {
      Haptics.heavyImpact();
    } else {
      Haptics.selectionClick();
    }
    if (n % 10 == 0) Settings.I.save();
    Achievements.I
        .recordTasbih(Settings.I.tasbihTotal, phraseAr: presets[p])
        .catchError((_) {});
  }

  void _pick(int i) {
    Haptics.selectionClick();
    setState(() {
      p = (i + presets.length) % presets.length;
      n = 0;
    });
  }

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    final inRound = n == 0 ? 0 : ((n - 1) % target) + 1;
    final round = n == 0 ? 1 : ((n - 1) ~/ target) + 1;
    final khushoo = KhushooMode.I.active;
    return Scaffold(
      body: KhushooFocusChrome(
        child: Stack(
          children: [
            Positioned.fill(
              child: LivingBackground(
                image: 'assets/bg/adhkar.jpg',
                pulse: n,
                orbAt: top + 95,
              ),
            ),
            AnimatedPositioned(
              duration: const Duration(milliseconds: 280),
              curve: Curves.easeOutCubic,
              top: top + (khushoo ? 54 : 150),
              left: 0,
              right: 0,
              bottom: 0,
              child: Sheet(
                padding: EdgeInsets.fromLTRB(
                  16,
                  10,
                  16,
                  16 + MediaQuery.paddingOf(context).bottom,
                ),
                child: Expanded(
                  child: Column(
                    children: [
                      if (!khushoo) ...[
                        // T-26: title + today's total, actions in one glass capsule
                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    L10n.tr('المِسْبَحة', 'Misbaha'),
                                    style: SK.t(22, w: FontWeight.w600),
                                  ),
                                  Text(
                                    L10n.tr(
                                      '${uiDigits(Settings.I.saidToday())} تسبيحة النهارده',
                                      '${Settings.I.saidToday()} today',
                                    ),
                                    style: SK.t(11.5, c: SK.text3),
                                  ),
                                ],
                              ),
                            ),
                            Glass(
                              radius: 999,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 4,
                                vertical: 2,
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  _capAction(
                                    Ico('khushoo', size: 17, color: SK.candle),
                                    L10n.tr('وضع الخشوع', 'Khushoo mode'),
                                    () => KhushooMode.I.toggle('tasbih'),
                                  ),
                                  Container(
                                    width: 1,
                                    height: 18,
                                    color: SK.glassBorder,
                                  ),
                                  _capAction(
                                    Ico('plus', size: 17, color: SK.candle),
                                    L10n.tr('إضافة ذكر', 'Add dhikr'),
                                    _addCustomPhrase,
                                  ),
                                  Container(
                                    width: 1,
                                    height: 18,
                                    color: SK.glassBorder,
                                  ),
                                  _capAction(
                                    Text(
                                      uiDigits(target),
                                      style: SK.t(
                                        13,
                                        w: FontWeight.w700,
                                        c: SK.lilac,
                                      ),
                                    ),
                                    L10n.tr('الهدف', 'Goal'),
                                    () => setState(
                                      () => target = target == 33
                                          ? 99
                                          : (target == 99 ? 100 : 33),
                                    ),
                                  ),
                                  Container(
                                    width: 1,
                                    height: 18,
                                    color: SK.glassBorder,
                                  ),
                                  _capAction(
                                    const Ico('loop', size: 17),
                                    L10n.tr('صفّر', 'Reset'),
                                    () => setState(() => n = 0),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                      ] else
                        const SizedBox(height: 8),
                      // the dhikr itself: swipe or use the arrows, stars mark the set
                      GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onHorizontalDragEnd: (d) {
                          final v = d.primaryVelocity ?? 0;
                          if (v.abs() < 80) return;
                          _pick(p + (v < 0 ? 1 : -1));
                        },
                        child: Row(
                          children: [
                            _arrow(
                              'back',
                              L10n.tr('الذكر اللي قبله', 'Previous dhikr'),
                              () => _pick(p - 1),
                            ),
                            Expanded(
                              child: AnimatedSwitcher(
                                duration: const Duration(milliseconds: 280),
                                transitionBuilder: (c, a) => FadeTransition(
                                  opacity: a,
                                  child: SlideTransition(
                                    position: Tween(
                                      begin: const Offset(0, 0.35),
                                      end: Offset.zero,
                                    ).animate(a),
                                    child: c,
                                  ),
                                ),
                                child: Text(
                                  presets[p],
                                  key: ValueKey(p),
                                  textAlign: TextAlign.center,
                                  maxLines: 1,
                                  style: TextStyle(
                                    fontFamily: Settings.I.dhikrFont,
                                    fontFamilyFallback: const [SK.naskh],
                                    fontSize: 24,
                                    height: 1.6,
                                    color: SK.pearl,
                                  ),
                                ),
                              ),
                            ),
                            _arrow(
                              'fwd',
                              L10n.tr('الذكر اللي بعده', 'Next dhikr'),
                              () => _pick(p + 1),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          for (var i = 0; i < presets.length; i++)
                            AnimatedContainer(
                              duration: const Duration(milliseconds: 240),
                              margin: const EdgeInsets.symmetric(horizontal: 5),
                              width: i == p ? 7 : 4.5,
                              height: i == p ? 7 : 4.5,
                              transform: Matrix4.rotationZ(0.785398),
                              transformAlignment: Alignment.center,
                              color: i == p ? SK.candle : SK.text3,
                            ),
                        ],
                      ),
                      Expanded(
                        child: Semantics(
                          button: true,
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: tap,
                            child: Center(
                              child: AspectRatio(
                                aspectRatio: 0.82,
                                child: TweenAnimationBuilder<double>(
                                  tween: Tween(end: inRound / target),
                                  duration: const Duration(milliseconds: 320),
                                  curve: Curves.easeOutCubic,
                                  builder: (_, v, child) => CustomPaint(
                                    painter: _MisbahaPainter(
                                      progress: v,
                                      beads: 33,
                                      dark: SK.isDark,
                                    ),
                                    child: child,
                                  ),
                                  child: Padding(
                                    padding: const EdgeInsets.only(top: 40),
                                    child: Column(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        TweenAnimationBuilder<double>(
                                          key: ValueKey(n),
                                          tween: Tween(begin: 0.8, end: 1),
                                          duration: const Duration(
                                            milliseconds: 320,
                                          ),
                                          curve: Curves.easeOutBack,
                                          builder: (_, v, c) => Transform.scale(
                                            scale: v,
                                            child: c,
                                          ),
                                          child: Text(
                                            uiDigits(inRound),
                                            style: SK.t(66, w: FontWeight.w200),
                                          ),
                                        ),
                                        Text(
                                          L10n.tr(
                                            'من ${uiDigits(target)}، الدورة ${uiDigits(round)}',
                                            'of $target · round $round',
                                          ),
                                          style: SK.t(12, c: SK.text3),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      Text(
                        L10n.tr(
                          'دوس على المسبحة · اسحب الذكر لغيره',
                          'Tap the beads · swipe the dhikr to change it',
                        ),
                        style: SK.t(11.5, c: SK.text3),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            if (!khushoo)
              PositionedDirectional(
                top: top + 10,
                start: 16,
                child: HeaderChip.back(context),
              ),
          ],
        ),
      ),
    );
  }

  Widget _capAction(Widget icon, String label, VoidCallback onTap) => Semantics(
    button: true,
    label: label,
    child: InkWell(
      borderRadius: BorderRadius.circular(99),
      onTap: () {
        Haptics.selectionClick();
        onTap();
      },
      child: SizedBox(width: 44, height: 40, child: Center(child: icon)),
    ),
  );

  Widget _arrow(String ico, String label, VoidCallback onTap) => Semantics(
    button: true,
    label: label,
    child: InkWell(
      borderRadius: BorderRadius.circular(99),
      onTap: onTap,
      child: SizedBox(
        width: 40,
        height: 48,
        child: Center(child: Ico(ico, size: 16, color: SK.text3)),
      ),
    ),
  );
}

/// 33 beads strung on a round thread, with an imam bead and a
/// tassel at the bottom; beads light up in order as the round progresses.
class _MisbahaPainter extends CustomPainter {
  _MisbahaPainter({
    required this.progress,
    required this.beads,
    required this.dark,
  });
  final double progress;
  final int beads;
  final bool dark;

  Path _arch(Size s) {
    final w = s.width, h = s.height;
    final top = h * 0.04, bottom = h * 0.86;
    final d = math.min(w * 0.9, bottom - top);
    // starts at the bottom centre (the imam bead) and runs to the right first
    return Path()..addArc(
      Rect.fromCenter(
        center: Offset(w / 2, bottom - d / 2),
        width: d,
        height: d,
      ),
      math.pi / 2,
      -math.pi * 1.99999,
    );
  }

  @override
  void paint(Canvas c, Size s) {
    final path = _arch(s);
    final m = path.computeMetrics().first;
    final len = m.length;
    final sage = Tone.mist;
    final candle = SK.candle;
    // thread
    c.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = (dark ? Colors.white : Colors.black).withValues(alpha: 0.14),
    );
    // inner niche glow
    final inner = Rect.fromLTWH(
      s.width * 0.2,
      s.height * 0.2,
      s.width * 0.6,
      s.height * 0.55,
    );
    c.drawOval(
      inner,
      Paint()
        ..shader = RadialGradient(
          colors: [
            sage.withValues(alpha: 0.10 + 0.12 * progress),
            sage.withValues(alpha: 0),
          ],
        ).createShader(inner),
    );
    final lit = (progress * beads).round();
    final gap = len * 0.06; // room around the imam bead
    final r = math.min(s.width, s.height) * 0.032;
    for (var i = 0; i < beads; i++) {
      final d = gap + (len - 2 * gap) * i / (beads - 1);
      final t = m.getTangentForOffset(d)!;
      final on = i < lit;
      final current = on && i == lit - 1;
      final rr = current ? r * 1.35 : r;
      if (on) {
        c.drawCircle(
          t.position,
          rr * 2.2,
          Paint()
            ..color = (current ? candle : sage).withValues(
              alpha: current ? 0.35 : 0.18,
            )
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
        );
      }
      final rect = Rect.fromCircle(center: t.position, radius: rr);
      c.drawCircle(
        t.position,
        rr,
        Paint()
          ..shader = RadialGradient(
            center: const Alignment(-0.35, -0.4),
            colors: on
                ? [
                    Colors.white,
                    current ? candle : sage,
                    (current ? candle : sage).withValues(alpha: 0.7),
                  ]
                : [
                    (dark ? Colors.white : Colors.black).withValues(
                      alpha: 0.30,
                    ),
                    (dark ? Tone.coal : Tone.mist),
                    (dark ? Tone.night : Tone.sage),
                  ],
            stops: const [0, 0.45, 1],
          ).createShader(rect),
      );
    }
    // imam bead + tassel
    final base = m.getTangentForOffset(0)!.position;
    final imam = Rect.fromCenter(center: base, width: r * 2.2, height: r * 3.2);
    c.drawRRect(
      RRect.fromRectAndRadius(imam, Radius.circular(r)),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: progress >= 0.999
              ? [Colors.white, candle]
              : [sage, Tone.obsidian],
        ).createShader(imam),
    );
    final tassel = Paint()
      ..color = sage.withValues(alpha: 0.55)
      ..strokeWidth = 1.1
      ..strokeCap = StrokeCap.round;
    for (var k = -3; k <= 3; k++) {
      c.drawLine(
        base + Offset(0, r * 1.6),
        base + Offset(k * r * 0.35, r * 1.6 + s.height * 0.08),
        tassel,
      );
    }
  }

  @override
  bool shouldRepaint(_MisbahaPainter o) =>
      o.progress != progress || o.dark != dark;
}

/// Adhkar fonts the user can pick (id, Arabic name, English name).
const dhikrFonts = <(String, String, String)>[
  ('ThmanyahSans', 'ثمانية · هادئ وعصري', 'Thmanyah · calm, modern'),
  ('Naskh', 'نسخ · واضح للقراءة', 'Naskh · clear'),
  ('AmiriQuran', 'أميري · كلاسيكي', 'Amiri · classic'),
  ('UthmanTN', 'عثماني ميسّر', 'Uthmani · easy'),
  ('Kitab', 'كتاب · تشكيل متقن', 'Kitab · precise marks'),
  ('Qalam', 'قلم · نسخ زخرفي', 'Qalam · ornamental'),
  ('Hafs', 'حفص · رسم المصحف', 'Hafs · Mushaf script'),
];

/// «Aa» sheet: pick the adhkar font and size, with a live preview.
Future<void> showDhikrTypeSheet(
  BuildContext context, {
  required VoidCallback onChanged,
}) => showModalBottomSheet(
  context: context,
  backgroundColor: Colors.transparent,
  isScrollControlled: true,
  builder: (_) => ConstrainedBox(
    constraints: BoxConstraints(
      maxHeight: MediaQuery.sizeOf(context).height * 0.82,
    ),
    child: Sheet(
      padding: const EdgeInsets.fromLTRB(18, 10, 18, 28),
      child: StatefulBuilder(
        builder: (context, set) {
          final s = Settings.I;
          void apply(VoidCallback f) {
            set(f);
            s.save();
            onChanged();
          }

          return SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  L10n.tr('خط الأذكار وحجمها', 'Adhkar font & size'),
                  textAlign: TextAlign.center,
                  style: SK.t(16, w: FontWeight.w600),
                ),
                const SizedBox(height: 12),
                // live preview inside a small mihrab niche
                SizedBox(
                  height: 150,
                  child: CustomPaint(
                    painter: MihrabPainter(rise: 30),
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(18, 10, 18, 10),
                        child: AnimatedDefaultTextStyle(
                          duration: const Duration(milliseconds: 220),
                          curve: Curves.easeOutCubic,
                          style: TextStyle(
                            fontFamily: s.dhikrFont,
                            fontFamilyFallback: const [SK.naskh],
                            fontSize: s.dhikrSize,
                            height: 1.9,
                            color: SK.pearl,
                          ),
                          child: const Text(
                            'سُبْحَانَ اللَّهِ وَبِحَمْدِهِ',
                            textAlign: TextAlign.center,
                            maxLines: 2,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Text(L10n.tr('أ', 'A'), style: SK.t(13, c: SK.text3)),
                    Expanded(
                      child: Slider(
                        value: s.dhikrSize.clamp(16, 40),
                        min: 16,
                        max: 40,
                        divisions: 12,
                        activeColor: SK.lilac,
                        inactiveColor: SK.glassBorder,
                        label: uiDigits(s.dhikrSize.round()),
                        onChanged: (x) {
                          Haptics.selectionClick();
                          apply(() => s.dhikrSize = x);
                        },
                      ),
                    ),
                    Text(L10n.tr('أ', 'A'), style: SK.t(22, c: SK.text3)),
                  ],
                ),
                const SizedBox(height: 6),
                for (final (id, ar, en) in dhikrFonts)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 3),
                    child: Semantics(
                      button: true,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(16),
                        onTap: () {
                          Haptics.selectionClick();
                          apply(() => s.dhikrFont = id);
                        },
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          curve: Curves.easeOutCubic,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(16),
                            color: s.dhikrFont == id
                                ? SK.lilac.withValues(alpha: 0.16)
                                : Colors.transparent,
                            border: Border.all(
                              color: s.dhikrFont == id
                                  ? SK.lilac.withValues(alpha: 0.85)
                                  : SK.glassBorder,
                            ),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  L10n.tr(ar, en),
                                  style: SK.t(12.5, c: SK.text2),
                                ),
                              ),
                              Text(
                                'ذِكْرُ اللَّه',
                                style: TextStyle(
                                  fontFamily: id,
                                  fontSize: 20,
                                  height: 1.5,
                                  color: SK.pearl,
                                ),
                              ),
                              const SizedBox(width: 10),
                              AnimatedScale(
                                scale: s.dhikrFont == id ? 1 : 0,
                                duration: const Duration(milliseconds: 220),
                                curve: Curves.easeOutBack,
                                child: Ico('check', size: 16, color: SK.lilac),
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
        },
      ),
    ),
  ),
);

/// Reader progress: a thread with one diamond node per dhikr.
class _ChainPainter extends CustomPainter {
  _ChainPainter({required this.n, required this.at, required this.rtl});
  final int n;
  final double at; // dhikrs done (fractional while animating)
  final bool rtl;

  @override
  void paint(Canvas c, Size s) {
    final y = s.height / 2;
    final pad = 6.0;
    double x(double k) {
      final f = n == 1 ? 0.5 : k / (n - 1);
      final px = pad + (s.width - 2 * pad) * f;
      return rtl ? s.width - px : px;
    }

    final sage = Tone.mist;
    c.drawLine(
      Offset(pad, y),
      Offset(s.width - pad, y),
      Paint()
        ..color = sage.withValues(alpha: 0.18)
        ..strokeWidth = 1.2,
    );
    final reach = n == 1
        ? (at >= 1 ? 1.0 : 0.0)
        : (at / (n - 1)).clamp(0.0, 1.0);
    final end = x(0) + (x(n - 1.0) - x(0)) * reach;
    c.drawLine(
      Offset(x(0), y),
      Offset(end, y),
      Paint()
        ..color = sage.withValues(alpha: 0.8)
        ..strokeWidth = 1.6,
    );
    final big = n <= 16;
    for (var k = 0; k < n; k++) {
      final current = k == at.floor().clamp(0, n - 1) && at < n;
      final done = k < at - 0.001 && !current;
      final r = current ? 5.0 : (big ? 3.4 : 2.4);
      final path = Path()
        ..moveTo(x(k.toDouble()), y - r)
        ..lineTo(x(k.toDouble()) + r, y)
        ..lineTo(x(k.toDouble()), y + r)
        ..lineTo(x(k.toDouble()) - r, y)
        ..close();
      if (current) {
        c.drawCircle(
          Offset(x(k.toDouble()), y),
          9,
          Paint()
            ..color = SK.candle.withValues(alpha: 0.35)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
        );
      }
      c.drawPath(
        path,
        Paint()
          ..color = current
              ? SK.candle
              : done
              ? sage
              : Tone.obsidian,
      );
      if (!done && !current) {
        c.drawPath(
          path,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1
            ..color = sage.withValues(alpha: 0.5),
        );
      }
    }
  }

  @override
  bool shouldRepaint(_ChainPainter o) => o.at != at || o.n != n;
}

/// The reader's counter: a glass tile whose light rises with each count.
class _ArchFillPainter extends CustomPainter {
  _ArchFillPainter(this.v, {required this.done, required this.dark});
  final double v;
  final bool done, dark;

  Path _arch(Size s) {
    return Path()..addRRect(
      RRect.fromRectAndRadius(Offset.zero & s, const Radius.circular(30)),
    );
  }

  @override
  void paint(Canvas c, Size s) {
    final arch = _arch(s);
    final rect = Offset.zero & s;
    final sage = Tone.mist;
    c.drawPath(
      arch,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: dark
              ? [
                  const Color(0x33F2F5F5),
                  const Color(0x660E1015),
                  const Color(0x66000000),
                ]
              : [
                  const Color(0x99FFFFFF),
                  const Color(0x55DFE9E9),
                  const Color(0x33819595),
                ],
        ).createShader(rect),
    );
    // rising light
    if (v > 0) {
      c.save();
      c.clipPath(arch);
      final top = s.height * (1 - v);
      final wave = Path()..moveTo(0, top);
      for (var x = 0.0; x <= s.width; x += 4) {
        wave.lineTo(
          x,
          top + math.sin(x / s.width * math.pi * 2 + v * 9) * 3 * (1 - v),
        );
      }
      wave
        ..lineTo(s.width, s.height)
        ..lineTo(0, s.height)
        ..close();
      c.drawPath(
        wave,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: done
                ? [
                    SK.candle.withValues(alpha: 0.55),
                    sage.withValues(alpha: 0.35),
                  ]
                : [sage.withValues(alpha: 0.55), sage.withValues(alpha: 0.18)],
          ).createShader(rect),
      );
      c.restore();
    }
    // rim + specular
    c.drawPath(
      arch,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.white.withValues(alpha: 0.75),
            sage.withValues(alpha: 0.35),
            Colors.white.withValues(alpha: 0.25),
          ],
        ).createShader(rect),
    );
    // star at the apex
    final cx = s.width / 2;
    final star = Path();
    for (var k = 0; k < 16; k++) {
      final r = k.isEven ? 5.5 : 2.4;
      final a = -math.pi / 2 + k * math.pi / 8;
      final p = Offset(cx + r * math.cos(a), 18 + r * math.sin(a));
      k == 0 ? star.moveTo(p.dx, p.dy) : star.lineTo(p.dx, p.dy);
    }
    c.drawPath(star..close(), Paint()..color = done ? SK.candle : sage);
  }

  @override
  bool shouldRepaint(_ArchFillPainter o) =>
      o.v != v || o.done != done || o.dark != dark;
}
