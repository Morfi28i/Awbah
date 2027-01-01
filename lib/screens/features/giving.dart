part of '../features.dart';

/// حاسبة الزكاة: 2.5% of zakatable wealth above the nisab (85 g of gold).
class ZakatScreen extends StatefulWidget {
  const ZakatScreen({super.key});
  @override
  State<ZakatScreen> createState() => _ZakatScreenState();
}

class _ZakatScreenState extends State<ZakatScreen> {
  final cash = TextEditingController(),
      gold = TextEditingController(),
      goldPrice = TextEditingController(),
      debts = TextEditingController();

  @override
  void dispose() {
    for (final c in [cash, gold, goldPrice, debts]) {
      c.dispose();
    }
    super.dispose();
  }

  double v(TextEditingController c) => typedNumber(c.text) ?? 0;

  @override
  Widget build(BuildContext context) {
    final price = v(goldPrice);
    final total = v(cash) + v(gold) * price - v(debts);
    final nisab = 85 * price;
    final due = price > 0 && total >= nisab ? total * 0.025 : 0.0;
    final ratio = nisab > 0 ? (total / nisab).clamp(0.0, 1.0) : 0.0;
    // T-37: numbered steps (diamond badge + question), AWBAH's own flow
    // T-30: the four steps come in one after another under the nisab arch
    Widget step(int n, String q, TextEditingController c, String hint) =>
        MotionReveal(
          index: n + 1,
          child: Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Glass(
              radius: 18,
              padding: const EdgeInsets.fromLTRB(12, 10, 14, 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Transform.rotate(
                      angle: pi / 4,
                      child: Container(
                        width: 24,
                        height: 24,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(5),
                          border: Border.all(
                            color: c.text.isEmpty
                                ? SK.glassBorder
                                : SK.candle.withValues(alpha: 0.8),
                          ),
                        ),
                        child: Transform.rotate(
                          angle: -pi / 4,
                          child: Center(
                            child: Text(
                              uiDigits(n),
                              style: SK.t(
                                11,
                                c: c.text.isEmpty ? SK.text3 : SK.candle,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(q, style: SK.t(13.5, c: SK.text2)),
                        TextField(
                          controller: c,
                          onChanged: (_) => setState(() {}),
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          style: SK.t(18, c: SK.pearl),
                          decoration: InputDecoration(
                            isDense: true,
                            border: InputBorder.none,
                            hintText: hint,
                            hintStyle: SK.t(15, c: SK.text3),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
    return FeaturePage(
      title: L10n.tr('زكاة مالك', 'Your zakat'),
      image: 'assets/bg/dhuhr.jpg',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // the nisab gauge: an arch that fills toward the nisab line
          SizedBox(
            height: 190,
            child: TweenAnimationBuilder<double>(
              tween: Tween(end: ratio),
              duration: const Duration(milliseconds: 600),
              curve: Curves.easeOutCubic,
              builder: (_, r, _) => CustomPaint(
                painter: _NisabArch(r, reached: price > 0 && total >= nisab),
                child: Padding(
                  padding: const EdgeInsets.only(top: 58),
                  child: Column(
                    children: [
                      Text(
                        price == 0
                            ? '—'
                            : due > 0
                            ? due.toStringAsFixed(2)
                            : L10n.tr('مفيش زكاة', 'None due'),
                        style: SK.t(
                          due > 0 ? 30 : 20,
                          w: FontWeight.w300,
                          c: due > 0 ? SK.candle : SK.pearl,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        price == 0
                            ? L10n.tr(
                                'ابدأ بسعر الدهب',
                                'Start with the gold price',
                              )
                            : L10n.tr(
                                '${arabicDigits((ratio * 100).round())}٪ من النصاب',
                                '${(ratio * 100).round()}% of the nisab',
                              ),
                        style: SK.t(11.5, c: SK.text3),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          step(
            1,
            L10n.tr(
              'جرام الدهب عيار ٢٤ بكام النهارده؟',
              'What does 1 g of 24k gold cost today?',
            ),
            goldPrice,
            L10n.tr('بعملة بلدك', 'in your currency'),
          ),
          step(
            2,
            L10n.tr('فلوسك: كاش وبنك وتجارة', 'Your money: cash, bank, trade'),
            cash,
            '0',
          ),
          step(
            3,
            L10n.tr(
              'دهبك بالجرام (محسوب عيار ٢٤)',
              'Your gold in grams (as 24k)',
            ),
            gold,
            '0',
          ),
          step(4, L10n.tr('ديون حالّة عليك', 'Debts due from you'), debts, '0'),
          const SizedBox(height: 4),
          Text(
            price == 0
                ? L10n.tr(
                    'الزكاة ٢٫٥٪ من مالك لما يعدّي النصاب (قيمة ٨٥ جرام دهب) ويكمل عليه سنة هجرية.',
                    'Zakat is 2.5% of wealth above the nisab (85 g of gold) held for a full Hijri year.',
                  )
                : L10n.tr(
                    'النصاب النهارده ${nisab.toStringAsFixed(0)} · الزكاة ٢٫٥٪ بشرط إن المال يكمل سنة هجرية فوق النصاب.',
                    'Nisab today: ${nisab.toStringAsFixed(0)} · 2.5% once the wealth stays above it for a Hijri year.',
                  ),
            style: SK.t(12, c: SK.text3, h: 1.6),
          ),
        ],
      ),
    );
  }
}

/// T-37: the nisab gauge — a mihrab outline whose inside fills with sage
/// (then candle once the nisab is reached) and a dashed nisab line at the top.
class _NisabArch extends CustomPainter {
  _NisabArch(this.r, {required this.reached});
  final double r;
  final bool reached;
  @override
  void paint(Canvas c, Size s) {
    final w = min(s.width * 0.56, 200.0), h = s.height - 6;
    final cx = s.width / 2, base = s.height - 2, top = base - h;
    final arch = Path()
      ..moveTo(cx - w / 2, base)
      ..lineTo(cx - w / 2, base - h * 0.5)
      ..cubicTo(cx - w / 2, top + h * 0.14, cx - w * 0.1, top + 4, cx, top)
      ..cubicTo(
        cx + w * 0.1,
        top + 4,
        cx + w / 2,
        top + h * 0.14,
        cx + w / 2,
        base - h * 0.5,
      )
      ..lineTo(cx + w / 2, base)
      ..close();
    c.save();
    c.clipPath(arch);
    final fillTop = base - (h - 18) * r;
    c.drawRect(
      Rect.fromLTRB(0, fillTop, s.width, base),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: reached
              ? [
                  SK.candle.withValues(alpha: 0.55),
                  SK.candle.withValues(alpha: 0.12),
                ]
              : [
                  Tone.mist.withValues(alpha: 0.35),
                  Tone.sage.withValues(alpha: 0.08),
                ],
        ).createShader(Rect.fromLTRB(0, fillTop, s.width, base)),
    );
    c.restore();
    c.drawPath(
      arch,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..color = (reached ? SK.candle : Tone.mist).withValues(alpha: 0.7),
    );
    // nisab line near the apex
    final ny = top + 18;
    for (var x = cx - w * 0.22; x < cx + w * 0.22; x += 7) {
      c.drawLine(
        Offset(x, ny),
        Offset(x + 3.5, ny),
        Paint()
          ..strokeWidth = 1
          ..color = SK.candle.withValues(alpha: 0.7),
      );
    }
  }

  @override
  bool shouldRepaint(_NisabArch o) => o.r != r || o.reached != reached;
}

/// بنك الصدقات: a private log of what you gave.
class SadaqaScreen extends StatefulWidget {
  const SadaqaScreen({super.key});
  @override
  State<SadaqaScreen> createState() => _SadaqaScreenState();
}

class _SadaqaScreenState extends State<SadaqaScreen> {
  List<Map<String, dynamic>> log = [];
  final amount = TextEditingController(), note = TextEditingController();

  @override
  void dispose() {
    amount.dispose();
    note.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    Store.get('sadaqa', []).then(
      (v) => setState(
        () => log = [for (final e in v) Map<String, dynamic>.from(e)],
      ),
    );
  }

  void _add(double a) {
    Haptics.mediumImpact();
    setState(
      () => log.insert(0, {
        'a': a,
        'n': note.text,
        'd': DateTime.now().toIso8601String().substring(0, 10),
      }),
    );
    amount.clear();
    note.clear();
    Store.put('sadaqa', log);
    DayLog.I.gave();
  }

  /// T-37: «دفتر الصدقة» — AWBAH's own layout: the total inside a mihrab
  /// with the count of gifts, a quick-amount ribbon and one compact entry
  /// row with a round candle «+», then the log as a dated thread.
  @override
  Widget build(BuildContext context) {
    final total = log.fold<double>(0, (a, e) => a + (e['a'] as num).toDouble());
    // whole amounts follow the app's digits (Arabic-Indic in Arabic)
    String num0(num v) => v == v.roundToDouble() ? uiDigits(v.round()) : '$v';
    return FeaturePage(
      title: L10n.tr('دفتر الصدقة', 'Charity journal'),
      image: 'assets/bg/maghrib.jpg',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 150),
            child: CustomPaint(
              painter: const MihrabPainter(rise: 34),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 24, 20, 14),
                child: Column(
                  children: [
                    // T-30: the total counts up (and on to the new sum)
                    TweenAnimationBuilder<double>(
                      tween: Tween(
                        begin:
                            MediaQuery.maybeDisableAnimationsOf(context) ??
                                false
                            ? total
                            : 0,
                        end: total,
                      ),
                      duration: const Duration(milliseconds: 900),
                      curve: Curves.easeOutCubic,
                      builder: (_, v, _) => Text(
                        num0(v == total ? total : v.roundToDouble()),
                        style: SK.t(34, w: FontWeight.w200, c: SK.candle),
                      ),
                    ),
                    Text(
                      log.isEmpty
                          ? L10n.tr(
                              'أول صدقة تتسجّل هنا',
                              'Your first gift lands here',
                            )
                          : L10n.tr(
                              'في ${arabicDigits(log.length)} مرة',
                              'across ${log.length} gifts',
                            ),
                      style: SK.t(11.5, c: SK.text3),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      L10n.tr(
                        '«اتّقوا النار ولو بشِقّ تمرة»، متفق عليه',
                        '“Shield yourselves from the Fire, even with half a date” · Bukhari & Muslim',
                      ),
                      textAlign: TextAlign.center,
                      style: SK.t(11.5, c: SK.text2),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final q in const [10, 20, 50, 100, 500])
                LiquidGlassPill(
                  label: L10n.tr('+ ${arabicDigits(q)}', '+ $q'),
                  selected: false,
                  fontSize: 12.5,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 7,
                  ),
                  onTap: () => _add(q.toDouble()),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Glass(
            radius: 22,
            padding: const EdgeInsetsDirectional.fromSTEB(14, 4, 6, 4),
            child: Row(
              children: [
                SizedBox(
                  width: 80,
                  child: TextField(
                    controller: amount,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    style: SK.t(16, c: SK.candle),
                    decoration: InputDecoration(
                      border: InputBorder.none,
                      hintText: L10n.tr('كام؟', 'How much?'),
                      hintStyle: SK.t(14, c: SK.text3),
                    ),
                  ),
                ),
                Container(width: 1, height: 24, color: SK.glassBorder),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: note,
                    style: SK.t(15),
                    decoration: InputDecoration(
                      border: InputBorder.none,
                      hintText: L10n.tr(
                        'لمين؟ (اختياري)',
                        'For whom? (optional)',
                      ),
                      hintStyle: SK.t(14, c: SK.text3),
                    ),
                  ),
                ),
                PressScale(
                  scale: 0.9,
                  label: L10n.tr('إضافة', 'Add'),
                  onTap: () {
                    final a = typedNumber(amount.text);
                    if (a == null || a <= 0) return;
                    _add(a);
                  },
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: SK.candle,
                    ),
                    child: Center(child: Ico('plus', size: 18, color: SK.ink)),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          for (final (k, e) in log.take(50).indexed)
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(
                    width: 22,
                    child: Column(
                      children: [
                        Container(
                          width: 1,
                          height: 12,
                          color: k == 0 ? Colors.transparent : SK.glassBorder,
                        ),
                        Transform.rotate(
                          angle: pi / 4,
                          child: Container(
                            width: 7,
                            height: 7,
                            color: SK.candle,
                          ),
                        ),
                        Expanded(
                          child: Container(
                            width: 1,
                            color: k == min(log.length, 50) - 1
                                ? Colors.transparent
                                : SK.glassBorder,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  (e['n'] as String).isEmpty
                                      ? L10n.tr('صدقة لله', 'For Allah')
                                      : e['n'],
                                  style: SK.t(14.5),
                                ),
                                Text(e['d'], style: SK.t(11, c: SK.text3)),
                              ],
                            ),
                          ),
                          Text(
                            num0(e['a'] as num),
                            style: SK.t(15, c: SK.candle),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// ١ صفحة واحدة · ٢ صفحتين · ٣–١٠ صفحات · ١١+ صفحة
String pagesAr(int n) => switch (n) {
  1 => 'صفحة واحدة',
  2 => 'صفحتين',
  <= 10 => '${arabicDigits(n)} صفحات',
  _ => '${arabicDigits(n)} صفحة',
};

/// Called by the readers when you reach the end of the mushaf: celebrates once per khatma.
Future<void> maybeCelebrateKhatma(BuildContext context) async {
  final p = await KhatmaPlan.load();
  if (p == null || p.celebrated || !context.mounted) return;
  await p.markFinished();
  if (!context.mounted) return;
  Haptics.heavyImpact();
  await Navigator.push(
    context,
    MaterialPageRoute(builder: (_) => KhatmaDoneScreen(plan: p)),
  );
}
