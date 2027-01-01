part of '../features.dart';

class KhatmaScreen extends StatefulWidget {
  const KhatmaScreen({super.key});
  @override
  State<KhatmaScreen> createState() => _KhatmaScreenState();
}

/// The khatma follows your reading stop by itself: niyyah, today's wird, a night sky of 30 stars
/// (one per juz) that light up as you read, a streak, and the khatmas you finished.
class _KhatmaScreenState extends State<KhatmaScreen> {
  KhatmaPlan? plan;
  int page = 1;
  bool loaded = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    await QuranMeta.load();
    final m = await ReadMark.load();
    final p = await KhatmaPlan.load();
    final pg = m == null ? 1 : QuranMeta.pageOf(m.s, m.a);
    await p?.sync(pg);
    if (mounted) {
      setState(() {
        plan = p;
        page = pg;
        loaded = true;
      });
    }
  }

  Future<void> _start(int days) async {
    final intent = await pickIntent(context, plan?.intent ?? '');
    if (intent == null) return;
    Haptics.mediumImpact();
    await KhatmaPlan.start(days, intent: intent);
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final p = plan;
    final fin = p != null && p.finished(page);
    return FeaturePage(
      title: L10n.tr('الختمة', 'Khatma'),
      image: 'assets/bg/quran.jpg',
      child: !loaded
          ? const SizedBox(height: 200)
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (p == null) ...[
                  KhatmaSky(page: 1, height: 190),
                  const SizedBox(height: 10),
                  Text(
                    L10n.tr(
                      'قوس من تلاتين خطوة، خطوة لكل جزء. كل ما تقرا القوس بينوّر لوحده، وورد يومك محسوب من مكان ما وقفت.',
                      'An arc of thirty steps, one per juz. Each one lights up as you read, and today’s wird is measured from where you stopped.',
                    ),
                    textAlign: TextAlign.center,
                    style: SK.t(13.5, c: SK.text2, h: 1.7),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    L10n.tr('اختار إيقاعك', 'Choose your pace'),
                    style: SK.t(14, c: SK.lilac),
                  ),
                  const SizedBox(height: 8),
                  _durations(null),
                ] else ...[
                  KhatmaSky(page: page, height: 200),
                  const SizedBox(height: 12),
                  KhatmaCard(
                    plan: p,
                    page: page,
                    onContinue: fin
                        ? () => _celebrate(p)
                        : () => _continue(context),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: _mini(
                          'flame',
                          p.streak == 0
                              ? L10n.tr('ابدأ سلسلتك', 'Start your streak')
                              : L10n.tr(
                                  '${arabicDigits(p.streak)} ${p.streak == 1 ? 'يوم' : 'أيام'} ورا بعض',
                                  '${p.streak} ${p.streak == 1 ? 'day' : 'days'} in a row',
                                ),
                          L10n.tr('وردك فيهم كامل', 'with your wird done'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Semantics(
                          button: true,
                          child: GestureDetector(
                            onTap: () async {
                              final v = await pickIntent(context, p.intent);
                              if (v != null) {
                                p.intent = v;
                                await p.save();
                                if (mounted) setState(() {});
                              }
                            },
                            child: _mini(
                              'heart',
                              p.intent.isEmpty
                                  ? L10n.tr('نيّة الختمة', 'Khatma intention')
                                  : p.intent,
                              p.intent.isEmpty
                                  ? L10n.tr(
                                      'اختار نيّتك',
                                      'Choose your intention',
                                    )
                                  : L10n.tr('اضغط للتعديل', 'Tap to edit'),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Text(
                    L10n.tr('ختمة جديدة', 'New khatma'),
                    style: SK.t(12, c: SK.text3),
                  ),
                  const SizedBox(height: 8),
                  _durations(fin ? null : p.days),
                  if (p.history.isNotEmpty) ...[
                    const SizedBox(height: 18),
                    Text(
                      L10n.tr(
                        'ختماتك، ${arabicDigits(p.history.length)}',
                        'Your khatmas · ${p.history.length}',
                      ),
                      style: SK.t(12, c: SK.text3),
                    ),
                    const SizedBox(height: 8),
                    for (final h in p.history)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Glass(
                          radius: 18,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          child: Row(
                            children: [
                              Ico('star', size: 16, color: SK.candle),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      (h['intent'] as String? ?? '').isEmpty
                                          ? L10n.tr('ختمة', 'Khatma')
                                          : L10n.tr(
                                              'ختمة ${h['intent']}',
                                              'Khatma · ${h['intent']}',
                                            ),
                                      style: SK.t(14.5),
                                    ),
                                    Text(
                                      L10n.tr(
                                        '${gregorianFull(DateTime.fromMillisecondsSinceEpoch(h['at'] as int))}، في ${arabicDigits(h['days'] as int)} يوم',
                                        '${uiGregorianFull(DateTime.fromMillisecondsSinceEpoch(h['at'] as int))} · in ${h['days']} days',
                                      ),
                                      style: SK.t(11.5, c: SK.text3),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ],
              ],
            ),
    );
  }

  Widget _mini(String icon, String title, String sub) => Glass(
    radius: 20,
    padding: const EdgeInsets.all(14),
    child: Row(
      children: [
        Ico(icon, size: 18, color: SK.candle),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: SK.t(14),
              ),
              Text(
                sub,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: SK.t(11, c: SK.text3),
              ),
            ],
          ),
        ),
      ],
    ),
  );

  Future<void> _celebrate(KhatmaPlan p) async {
    await p.markFinished();
    if (!mounted) return;
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => KhatmaDoneScreen(plan: p)),
    );
    _load();
  }

  void _continue(BuildContext context) {
    final m = ReadMark.notifier.value;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) =>
            MushafReader(page: m == null ? 1 : QuranMeta.pageOf(m.s, m.a)),
      ),
    ).then((_) => _load());
  }

  /// T-37: pace rail — one row per rhythm with pages and minutes a day
  /// (about two minutes a page), the chosen one marked by the niche.
  Widget _durations(int? current) {
    final opts = [
      (7, L10n.tr('في أسبوع', 'In a week'), L10n.tr('همّة عالية', 'Intense')),
      (15, L10n.tr('في نص شهر', 'In half a month'), L10n.tr('ثابت', 'Steady')),
      (
        30,
        L10n.tr('في شهر', 'In a month'),
        L10n.tr('جزء كل يوم', 'A juz a day'),
      ),
      (
        60,
        L10n.tr('في شهرين', 'In two months'),
        L10n.tr('على مهلك', 'Unhurried'),
      ),
    ];
    return Glass(
      radius: 22,
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Column(
        children: [
          for (final (i, (d, l, tone)) in opts.indexed) ...[
            if (i > 0)
              Divider(height: 1, indent: 16, endIndent: 16, color: SK.sep),
            PressScale(
              scale: 0.98,
              onTap: () => _start(d),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 11,
                ),
                child: Row(
                  children: [
                    NicheSelect(current == d),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l,
                            style: SK.t(15, w: FontWeight.w500, c: SK.pearl),
                          ),
                          Text(tone, style: SK.t(11.5, c: SK.text3)),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          L10n.tr(
                            '${arabicDigits((604 / d).ceil())} صفحة',
                            '${(604 / d).ceil()} pages',
                          ),
                          style: SK.t(
                            13,
                            c: current == d ? SK.candle : SK.lilac,
                          ),
                        ),
                        Text(
                          L10n.tr(
                            'حوالي ${arabicDigits((604 / d).ceil() * 2)} دقيقة في اليوم',
                            '~${(604 / d).ceil() * 2} min a day',
                          ),
                          style: SK.t(10.5, c: SK.text3),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Choose the niyyah of a khatma. Returns '' for none, null if dismissed.
Future<String?> pickIntent(BuildContext context, String current) {
  final c = TextEditingController(text: current);
  final presets = L10n.isEn
      ? [
          'For the soul of ',
          'For the healing of ',
          'For my parents',
          'For ease',
          'For memorization',
          'For Allah',
        ]
      : [
          'لروح ',
          'بنية الشفاء لـ',
          'لوالديّ',
          'بنية التيسير',
          'بنية الحفظ',
          'لله',
        ];
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(ctx).bottom),
      child: Sheet(
        padding: const EdgeInsets.fromLTRB(18, 10, 18, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              L10n.tr('نيّة الختمة', 'Khatma intention'),
              style: SK.t(22, w: FontWeight.w300),
            ),
            const SizedBox(height: 4),
            Text(
              L10n.tr(
                'اهدي ختمتك لحد غالي عليك، أو انوِ بيها شفاء أو برّ والديك. النيّة هتفضل قدامك لحد ما تختم.',
                'For the soul of someone you love, for healing, or for your parents. It stays visible until you finish.',
              ),
              style: SK.t(12.5, c: SK.text3, h: 1.6),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final pr in presets)
                  LiquidGlassPill(
                    label: pr.trim(),
                    selected: false,
                    accentOutline: true,
                    fontSize: 13,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 13,
                      vertical: 7,
                    ),
                    onTap: () {
                      c.text = pr;
                      c.selection = TextSelection.collapsed(offset: pr.length);
                    },
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Glass(
              radius: 14,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: TextField(
                controller: c,
                autofocus: false,
                style: SK.t(16),
                decoration: InputDecoration(
                  border: InputBorder.none,
                  hintText: L10n.tr(
                    'زي: لروح جدّي',
                    'e.g. for my grandmother’s soul',
                  ),
                  hintStyle: SK.t(15, c: SK.text3),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: GlassButton(
                    L10n.tr('ختمة بس', 'No intention'),
                    onTap: () => Navigator.pop(ctx, ''),
                    height: 48,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: PearlButton(
                    L10n.tr('ابدأ', 'Start'),
                    onTap: () => Navigator.pop(ctx, c.text.trim()),
                    height: 48,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}

/// T-37: the khatma arch — thirty stones, one per juz: candle when read, lilac where you are, outlined ahead.
class KhatmaSky extends StatelessWidget {
  const KhatmaSky({super.key, required this.page, this.height = 180});
  final int page;
  final double height;
  @override
  Widget build(BuildContext context) {
    final st = _juzState(page);
    final read = st.where((x) => x == 2).length;
    final cur = st.indexOf(1);
    final calm = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    // T-30: the arch is laid stone by stone up to where the reader is
    return SizedBox(
      height: height,
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: calm ? 1 : 0, end: 1),
        duration: Duration(milliseconds: calm ? 0 : 950),
        curve: Curves.easeOutCubic,
        builder: (_, built, child) => CustomPaint(
          painter: _SkyPainter(st, SK.isDark, built),
          child: child,
        ),
        child: Align(
          alignment: const Alignment(0, 0.8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                uiDigits(cur >= 0 ? cur + 1 : (read == 30 ? 30 : 1)),
                style: SK.t(height * 0.2, w: FontWeight.w300, c: SK.pearl),
              ),
              Text(
                read == 30
                    ? L10n.tr('اكتمل القوس', 'Complete')
                    : L10n.tr('الجزء', 'Juz'),
                style: SK.t(11.5, c: SK.text3),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static List<int> _juzState(int page) => [
    for (var j = 1; j <= 30; j++)
      () {
        if (page >= 604) return 2;
        if (QuranMeta.juzs.length < 30) return 0;
        final js = QuranMeta.pageOf(
          QuranMeta.juzs[j - 1].$1,
          QuranMeta.juzs[j - 1].$2,
        );
        final je = j == 30
            ? 604
            : QuranMeta.pageOf(QuranMeta.juzs[j].$1, QuranMeta.juzs[j].$2) - 1;
        return page > je || page >= 604 ? 2 : (page >= js ? 1 : 0);
      }(),
  ];
}

class _SkyPainter extends CustomPainter {
  _SkyPainter(this.state, this.isDark, [this.built = 1]);
  final List<int> state; // 0 ahead, 1 current, 2 read
  final bool isDark;

  /// 0..1 — how much of the reader's progress is laid so far (entrance).
  final double built;

  /// T-37: AWBAH's khatma mark — the sun's arc built of thirty
  /// segments (one per juz) laid from the right foot (juz 1) over the
  /// apex to the left foot (juz 30), as Arabic reads. Read stones are candle,
  /// the current one glows lilac, the rest are hairline outlines.
  @override
  void paint(Canvas canvas, Size s) {
    final h = s.height;
    final w = min(s.width * 0.9, (h - 14) * 2);
    final cx = s.width / 2;
    final base = h - 4;
    final outer = _arch(cx, base, w, w / 2);
    final inner = _arch(cx, base, w - 36, w / 2 - 18);
    final mo = outer.computeMetrics().first;
    final mi = inner.computeMetrics().first;
    const gap = 0.006;
    for (var i = 0; i < 30; i++) {
      // path runs left foot → right foot; juz 1 sits at the right foot
      final a = 1 - (i + 1) / 30 + gap, b = 1 - i / 30 - gap;
      Offset po(double t) => mo.getTangentForOffset(mo.length * t)!.position;
      Offset pi_(double t) => mi.getTangentForOffset(mi.length * t)!.position;
      final stone = Path()..moveTo(po(a).dx, po(a).dy);
      for (var k = 1; k <= 4; k++) {
        final t = a + (b - a) * k / 4;
        stone.lineTo(po(t).dx, po(t).dy);
      }
      for (var k = 4; k >= 0; k--) {
        final t = a + (b - a) * k / 4;
        stone.lineTo(pi_(t).dx, pi_(t).dy);
      }
      stone.close();
      // entrance: stones up to the reader's place are laid in order
      final laidUpTo = (state.lastIndexWhere((x) => x > 0) + 1) * built;
      final st = i < laidUpTo ? state[i] : 0;
      if (st == 2) {
        canvas.drawPath(
          stone,
          Paint()
            ..shader = LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [SK.candle, SK.candle.withValues(alpha: 0.72)],
            ).createShader(stone.getBounds()),
        );
      } else if (st == 1) {
        canvas.drawPath(
          stone,
          Paint()
            ..color = SK.lilac.withValues(alpha: 0.45)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
        );
        canvas.drawPath(stone, Paint()..color = SK.lilacSoft);
      } else {
        canvas.drawPath(
          stone,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1
            ..color = (isDark ? SK.pearl : SK.text2).withValues(alpha: 0.22),
        );
      }
    }
    // keystone star at the apex
    final apex = mo.getTangentForOffset(mo.length / 2)!.position;
    _star(canvas, apex.translate(0, -8), 4.5, Paint()..color = SK.candle);
  }

  Path _arch(double cx, double base, double w, double h) {
    // T-74: the sun's path from horizon to horizon (was a pointed arch)
    return Path()..addArc(
      Rect.fromLTRB(cx - w / 2, base - h, cx + w / 2, base + h),
      pi,
      pi,
    );
  }

  void _star(Canvas canvas, Offset c, double r, Paint paint) {
    final path = Path();
    for (var k = 0; k < 8; k++) {
      final ang = k * pi / 4 - pi / 2;
      final rr = k.isEven ? r : r * 0.42;
      final pt = Offset(c.dx + rr * cos(ang), c.dy + rr * sin(ang));
      k == 0 ? path.moveTo(pt.dx, pt.dy) : path.lineTo(pt.dx, pt.dy);
    }
    canvas.drawPath(path..close(), paint);
  }

  @override
  bool shouldRepaint(_SkyPainter old) =>
      old.isDark != isDark ||
      old.built != built ||
      old.state.toString() != state.toString();
}

/// The moment you finish: the dawn sky, your niyyah, the khatm duas, and something to share.
class KhatmaDoneScreen extends StatelessWidget {
  const KhatmaDoneScreen({super.key, required this.plan});
  final KhatmaPlan plan;
  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    final days = DateTime.now().difference(plan.started).inDays + 1;
    final (paceTitle, paceNote) = switch (days) {
      <= 7 => (
        L10n.tr(
          'ما شاء الله، ختمة في أسبوع!',
          'Masha’Allah, a khatma in a week!',
        ),
        L10n.tr('إنجاز عظيم بمعدل سريع', 'A great achievement at a fast pace'),
      ),
      <= 15 => (
        L10n.tr('ما شاء الله، ختمة مباركة!', 'Masha’Allah, a blessed khatma!'),
        L10n.tr(
          'أنهيت القرآن في نصف شهر تقريباً',
          'You finished the Qur’an in about half a month',
        ),
      ),
      <= 30 => (
        L10n.tr('ما شاء الله، ختمة كاملة!', 'Masha’Allah, a complete khatma!'),
        L10n.tr('أنهيت وردك بمعدل ثابت', 'You finished at a steady pace'),
      ),
      _ => (
        L10n.tr(
          'ما شاء الله، أتممت الختمة!',
          'Masha’Allah, you completed the khatma!',
        ),
        L10n.tr(
          'كل آية قرأتها خطوة مباركة',
          'Every verse you read was a blessed step',
        ),
      ),
    };
    final khatm = chapters.firstWhere((c) => c.title == 'دعاء ختم القرآن');
    return Scaffold(
      body: Stack(
        children: [
          Positioned.fill(
            child: LivingBackground(
              image: 'assets/bg/fajr.jpg',
              orbAt: top + 220,
              pulse: 1,
            ),
          ),
          if (!SK.isDark)
            Positioned.fill(
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        SK.bg.withValues(alpha: 0),
                        SK.bg.withValues(alpha: 0.88),
                        SK.bg.withValues(alpha: 0.97),
                      ],
                      stops: const [0.38, 0.62, 1.0],
                    ),
                  ),
                ),
              ),
            ),
          Positioned.fill(
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(22, 12, 22, 20),
                child: Column(
                  children: [
                    Align(
                      alignment: AlignmentDirectional.centerEnd,
                      child: HeaderChip(
                        label: L10n.tr('إغلاق', 'Close'),
                        onTap: () => Navigator.pop(context),
                        child: const Ico('close', size: 16),
                      ),
                    ),
                    const Spacer(flex: 5),
                    const KhatmaSky(page: 604, height: 120),
                    const SizedBox(height: 8),
                    Text(
                      paceTitle,
                      textAlign: TextAlign.center,
                      style: SK.q(34, h: 1.4),
                    ),
                    Text(
                      paceNote,
                      textAlign: TextAlign.center,
                      style: SK.t(13, c: SK.candle),
                    ),
                    if (plan.intent.isNotEmpty)
                      Text(
                        L10n.tr(
                          'ختمة ${plan.intent}',
                          'Khatma · ${plan.intent}',
                        ),
                        textAlign: TextAlign.center,
                        style: SK.t(15, c: SK.candle),
                      ),
                    const SizedBox(height: 6),
                    Text(
                      L10n.tr(
                        'في ${arabicDigits(days)} يوم · ختمتك رقم ${arabicDigits(plan.completed)}',
                        'In $days days · khatma no. ${plan.completed}',
                      ),
                      style: SK.t(13, c: SK.text2),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      L10n.tr(
                        '«كان أنس بن مالك إذا ختم القرآن جمع أهله وولده فدعا لهم»',
                        '“When Anas ibn Malik finished the Qur’an, he gathered his family and children and made du’a for them.”',
                      ),
                      textAlign: TextAlign.center,
                      style: SK.t(12.5, c: SK.text2, h: 1.6),
                    ),
                    Text(
                      L10n.tr('رواه الدارمي', 'Narrated by al-Darimi'),
                      style: SK.t(11, c: SK.text3),
                    ),
                    const Spacer(flex: 3),
                    SizedBox(
                      width: double.infinity,
                      child: PearlButton(
                        L10n.tr('اقرا دعاء الختم', 'Say the khatm du’a'),
                        onTap: () => openChapter(context, khatm),
                        height: 52,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: GlassButton(
                            L10n.tr('بشّر أهلك', 'Tell your family'),
                            onTap: () => SharePlus.instance.share(
                              ShareParams(
                                text: L10n.tr(
                                  'الحمد لله، ختمت القرآن${plan.intent.isEmpty ? '' : ' ${plan.intent}'} 🤍\nادعولي بالقبول\n\n— أوبة',
                                  'Alhamdulillah, I finished the Qur’an${plan.intent.isEmpty ? '' : ' (${plan.intent})'} 🤍\nPray that it is accepted\n\n— AWBAH',
                                ),
                              ),
                            ),
                            height: 48,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: GlassButton(
                            L10n.tr('ختمة جديدة', 'New khatma'),
                            onTap: () => Navigator.pop(context),
                            height: 48,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Progress ring + today's wird. Used on the Khatma page and on the More tab.
class KhatmaCard extends StatelessWidget {
  const KhatmaCard({
    super.key,
    required this.plan,
    required this.page,
    this.onContinue,
    this.onTap,
  });
  final KhatmaPlan plan;
  final int page;
  final VoidCallback? onContinue;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) {
    final prog = plan.progress(page);
    final left = plan.leftToday(page);
    final read = plan.readToday(page);
    final fin = plan.finished(page);
    return PressScale(
      onTap: onTap,
      child: LiquidShimmer(
        radius: 26,
        child: CustomPaint(
          foregroundPainter: LiquidRimPainter(
            radius: 26,
            dark: SK.isDark,
            accent: true,
          ),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(26),
              gradient: LinearGradient(
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
                colors: [
                  SK.candle.withValues(alpha: 0.14),
                  SK.isDark ? SK.lilac.withValues(alpha: 0.08) : SK.glassTint,
                ],
              ),
            ),
            child: Row(
              children: [
                SizedBox(
                  width: 78,
                  height: 78,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      GlowRing(value: prog),
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            L10n.tr(
                              '${arabicDigits((prog * 100).round())}٪',
                              '${(prog * 100).round()}%',
                            ),
                            style: SK.t(17, w: FontWeight.w500),
                          ),
                          Text(
                            L10n.tr('صفحة ${arabicDigits(page)}', 'Page $page'),
                            style: SK.t(10, c: SK.text3),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        fin
                            ? L10n.tr('ختمت القرآن', 'You finished the Qur’an')
                            : (plan.intent.isEmpty
                                  ? L10n.tr('وردك النهارده', 'Today’s wird')
                                  : L10n.tr(
                                      'ختمة ${plan.intent}',
                                      'Khatma · ${plan.intent}',
                                    )),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: SK.t(12.5, c: SK.candle),
                      ),
                      Text(
                        fin
                            ? L10n.tr(
                                'تقبّل الله منك',
                                'May Allah accept it from you',
                              )
                            : (left == 0
                                  ? L10n.tr(
                                      'وردك النهارده كامل ✓',
                                      'Wird done ✓',
                                    )
                                  : L10n.tr(
                                      'فاضلك ${pagesAr(left)}',
                                      '${left == 1 ? '1 page' : '$left pages'} left',
                                    )),
                        style: SK.t(19),
                      ),
                      Text(
                        fin
                            ? L10n.tr('اضغط واحتفل', 'Tap to celebrate')
                            : L10n.tr(
                                'قريت ${arabicDigits(read)} من ${arabicDigits(plan.dayTarget)}، فاضل ${arabicDigits(plan.daysLeft)} يوم',
                                'Read $read of ${plan.dayTarget} · ${plan.daysLeft} days left',
                              ),
                        style: SK.t(12, c: SK.text3),
                      ),
                      if (onContinue != null) ...[
                        const SizedBox(height: 8),
                        PressScale(
                          scale: 0.95,
                          onTap: onContinue,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 7,
                            ),
                            decoration: BoxDecoration(
                              color: SK.candle,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  fin
                                      ? L10n.tr(
                                          'احتفل وادعُ',
                                          'Celebrate & pray',
                                        )
                                      : L10n.tr(
                                          'كمّل وردك',
                                          'Continue your wird',
                                        ),
                                  style: SK.t(
                                    13,
                                    w: FontWeight.w600,
                                    c: SK.ink,
                                  ),
                                ),
                                const SizedBox(width: 4),
                                Ico('fwd', size: 13, color: SK.ink),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
