part of '../hisn.dart';

/// One dhikr at a time with a tap counter; tapping anywhere on the card counts, and it moves on by itself.
class AdhkarReader extends StatefulWidget {
  const AdhkarReader({super.key, required this.chapter, this.start = 0});
  final Chapter chapter;

  /// The dhikr to open on (a search hit); 0 = the first.
  final int start;
  @override
  State<AdhkarReader> createState() => _AdhkarReaderState();
}

class _AdhkarReaderState extends State<AdhkarReader>
    with SingleTickerProviderStateMixin {
  late int i = widget.start.clamp(0, widget.chapter.items.length - 1);
  late List<int> counts = List.filled(widget.chapter.items.length, 0);
  int taps = 0;

  /// A gentle side-to-side shake of the card when one dhikr ends and the next begins.
  late final AnimationController _shake = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 420),
  );

  @override
  void initState() {
    super.initState();
    // T-50: the meaning of each dhikr in the app language (not in Arabic).
    AdhkarMeanings.load().then((_) {
      if (mounted) setState(() {});
    });
    // T-52 (13): the book's takhrij (volume/page) under each dhikr.
    HisnTakhrij.load().then((_) {
      if (mounted) setState(() {});
    });
    // T-52 (14): the book's explanation, behind a «الشرح» button.
    HisnSharh.load().then((_) {
      if (mounted) setState(() {});
    });
    KhushooMode.I.addListener(_onKhushooChanged);
    if (Settings.I.autoKhushoo) {
      KhushooMode.I.enter('adhkar');
    }
  }

  void _onKhushooChanged() {
    if (mounted) setState(() {});
  }

  /// Graduated haptics: strongest at the start of a dhikr's count AND at the start
  /// of the chapter, easing down as both near completion.
  void _countHaptic(Dhikr d) {
    final n = widget.chapter.items.length;
    final inDhikr = counts[i] / d.count; // 0..1 within this dhikr
    final inChapter = (i + inDhikr) / n; // 0..1 across the chapter
    final strength = (1 - inDhikr) * 0.65 + (1 - inChapter) * 0.35;
    if (strength > 0.72) {
      Haptics.heavyImpact();
    } else if (strength > 0.48) {
      Haptics.mediumImpact();
    } else if (strength > 0.26) {
      Haptics.lightImpact();
    } else {
      Haptics.selectionClick();
    }
  }

  void tap() {
    final d = widget.chapter.items[i];
    if (counts[i] >= d.count) return;
    setState(() {
      counts[i]++;
      taps++;
    });
    if (counts[i] >= d.count) {
      // dhikr finished: a short double pulse + the card's shake, then the next one
      Haptics.done();
      _shake.forward(from: 0);
      // finishing the morning / evening adhkar silences today's reminder for them
      if (i == widget.chapter.items.length - 1) {
        final w = widget.chapter.title == 'أذكار الصباح'
            ? 'morning'
            : widget.chapter.title == 'أذكار المساء'
            ? 'evening'
            : null;
        if (w != null && !Settings.I.adhkarRead(w)) {
          Settings.I.markAdhkar(w);
          Notify.rescheduleAll().catchError((_) {});
        } else if (w == null) {
          Achievements.I
              .recordAdhkar(
                'hisn_${widget.chapter.title}',
                widget.chapter.title,
                chapterTitle(widget.chapter),
              )
              .catchError((_) {});
        }
      }
      if (i < widget.chapter.items.length - 1) {
        final from = i;
        Future.delayed(const Duration(milliseconds: 700), () {
          // «Next» tapped meanwhile: already there, never past the last one
          if (mounted && i == from) setState(() => i = from + 1);
        });
      }
    } else {
      _countHaptic(d);
    }
  }

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    final d = widget.chapter.items[i];
    // Mushaf (Uthmani) text — a Qur'an chapter, or a passage taken verbatim
    // from assets/quran/quran.json inside another chapter (T-52: Al Imran
    // 190–200 on waking) — is set in the Mushaf font
    final mushaf = widget.chapter.quran || d.text.contains('ٱ');
    final meaning = mushaf ? null : AdhkarMeanings.of(d.text);
    final takhrij = mushaf ? null : HisnTakhrij.of(d.text);
    final sharh = mushaf ? null : HisnSharh.of(d.text);

    final virtue = d.virtue ?? takhrij?.virtue;
    // a translated note already carries the virtue and the reference
    final showNote = meaning == null || meaning.note.isEmpty;
    // T-62: Qur'an, hadith, dua, dhikr and Sunnah practice each look different
    final kind = kindOf(
      d.text,
      chapter: widget.chapter.title,
      source: d.source,
      quranChapter: widget.chapter.quran,
    );
    // T-66: narrator, grading and موقوف, only in the sources' own words
    final isnad = mushaf
        ? const Isnad()
        : isnadOf(
            d.text,
            d.source,
            kind: kind,
            takhrij: takhrij,
            sharh: sharh,
            grading: HisnTakhrij.gradingOf(d.text),
          );
    final done = counts[i] >= d.count;
    final allDone = i == widget.chapter.items.length - 1 && done;
    final khushoo = KhushooMode.I.active;
    // a phone on its side: the counter stands beside the words, not under them
    final short = MediaQuery.sizeOf(context).height < 480;
    // big text on a small phone: the header keeps its icons only
    final tight =
        MediaQuery.sizeOf(context).width <
        MediaQuery.textScalerOf(context).scale(300);
    // T-26: the count is a mihrab arch that fills with light
    final counter = Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _navBtn(
          'back',
          L10n.tr('اللي فات', 'Previous'),
          i > 0 ? () => setState(() => i--) : null,
        ),
        const SizedBox(width: 22),
        Semantics(
          button: true,
          child: GestureDetector(
            onTap: tap,
            child: SizedBox(
              width: 132,
              height: 150,
              child: TweenAnimationBuilder<double>(
                tween: Tween(end: counts[i] / d.count),
                duration: const Duration(milliseconds: 380),
                curve: Curves.easeOutCubic,
                builder: (_, v, child) => CustomPaint(
                  painter: _ArchFillPainter(v, done: done, dark: SK.isDark),
                  child: child,
                ),
                child: Padding(
                  padding: const EdgeInsets.only(top: 34),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      TweenAnimationBuilder<double>(
                        key: ValueKey(taps),
                        tween: Tween(begin: 0.82, end: 1),
                        duration: const Duration(milliseconds: 320),
                        curve: Curves.easeOutBack,
                        builder: (_, v, c) =>
                            Transform.scale(scale: v, child: c),
                        child: Text(
                          counts[i] == 0
                              ? L10n.tr('ابدأ', 'Start')
                              : uiDigits(counts[i]),
                          style: SK
                              .t(counts[i] == 0 ? 24 : 44, w: FontWeight.w300)
                              .copyWith(
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                        ),
                      ),
                      Text(
                        allDone
                            ? L10n.tr('تقبّل الله', 'Accepted, insha’Allah')
                            : (done
                                  ? L10n.tr('اللي بعده…', 'Next…')
                                  : L10n.tr(
                                      'من ${uiDigits(d.count)}',
                                      'of ${d.count}',
                                    )),
                        style: SK.t(
                          11.5,
                          w: FontWeight.w600,
                          c: allDone ? SK.candle : SK.text2,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 22),
        _navBtn(
          'fwd',
          allDone ? L10n.tr('خلّصت', 'Done') : L10n.tr('اللي بعده', 'Next'),
          i < widget.chapter.items.length - 1
              ? () => setState(() => i++)
              : () => Navigator.pop(context),
        ),
      ],
    );
    return Scaffold(
      body: KhushooFocusChrome(
        child: Stack(
          children: [
            Positioned.fill(
              child: LivingBackground(
                image: 'assets/bg/adhkar.jpg',
                pulse: taps,
                orbAt: top + 95,
              ),
            ),
            AnimatedPositioned(
              duration: const Duration(milliseconds: 280),
              curve: Curves.easeOutCubic,
              top: top + (khushoo || short ? 54 : 150),
              left: 0,
              right: 0,
              bottom: 0,
              child: AnimatedBuilder(
                animation: _shake,
                // damped sine: 3 swings that settle (≈8px → 0)
                builder: (_, c) => Transform.translate(
                  offset: Offset(
                    math.sin(_shake.value * math.pi * 6) *
                        8 *
                        (1 - _shake.value),
                    0,
                  ),
                  child: c,
                ),
                child: Sheet(
                  padding: EdgeInsets.fromLTRB(
                    16,
                    10,
                    16,
                    12 + MediaQuery.paddingOf(context).bottom,
                  ),
                  child: Expanded(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      chapterTitle(widget.chapter),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: SK.t(19, w: FontWeight.w600),
                                    ),
                                  ),
                                  Text(
                                    L10n.tr(
                                      '${uiDigits(i + 1)} من ${uiDigits(widget.chapter.items.length)}',
                                      '${i + 1} of ${widget.chapter.items.length}',
                                    ),
                                    style: SK.t(12, c: SK.lilac),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              // T-26: a chain of diamond nodes, one per dhikr
                              SizedBox(
                                height: 14,
                                child: TweenAnimationBuilder<double>(
                                  tween: Tween(end: i + (done ? 1.0 : 0.0)),
                                  duration: const Duration(milliseconds: 360),
                                  curve: Curves.easeOutCubic,
                                  builder: (_, v, _) => CustomPaint(
                                    size: Size.infinite,
                                    painter: _ChainPainter(
                                      n: widget.chapter.items.length,
                                      at: v,
                                      rtl:
                                          Directionality.of(context) ==
                                          TextDirection.rtl,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 12),
                              Expanded(
                                // The whole area counts (not just the card), and the card hugs its text.
                                child: Semantics(
                                  button: true,
                                  child: GestureDetector(
                                    behavior: HitTestBehavior.opaque,
                                    onTap: tap,
                                    child: Column(
                                      children: [
                                        Flexible(
                                          child: CustomPaint(
                                            painter: MihrabPainter(rise: 34),
                                            child: Padding(
                                              padding:
                                                  const EdgeInsets.fromLTRB(
                                                    18,
                                                    20,
                                                    18,
                                                    12,
                                                  ),
                                              child: SingleChildScrollView(
                                                child: Column(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment
                                                          .stretch,
                                                  children: [
                                                    _KindBadge(kind),
                                                    const SizedBox(height: 10),
                                                    _KindFrame(
                                                      kind: kind,
                                                      child: Text(
                                                        d.text,
                                                        textAlign:
                                                            kind.isReading
                                                            ? TextAlign.start
                                                            : TextAlign.center,
                                                        textDirection:
                                                            TextDirection.rtl,
                                                        style: mushaf
                                                            ? SK.q(
                                                                Settings
                                                                        .I
                                                                        .dhikrSize *
                                                                    (d.text.length >
                                                                            160
                                                                        ? 0.95
                                                                        : 1.05),
                                                                h: 2.1,
                                                              )
                                                            : TextStyle(
                                                                fontFamily:
                                                                    Settings
                                                                        .I
                                                                        .dhikrFont,
                                                                fontFamilyFallback:
                                                                    const [
                                                                      SK.naskh,
                                                                    ],
                                                                fontSize:
                                                                    Settings
                                                                        .I
                                                                        .dhikrSize *
                                                                    (d.text.length >
                                                                            160
                                                                        ? 0.9
                                                                        : 1) *
                                                                    (kind.isReading
                                                                        ? 0.86
                                                                        : 1),
                                                                height: 2.0,
                                                                color:
                                                                    kind.isReading
                                                                    ? SK.text2
                                                                    : SK.pearl,
                                                              ),
                                                      ),
                                                    ),
                                                    if (meaning != null)
                                                      _Meaning(meaning),
                                                    if (virtue != null &&
                                                        showNote) ...[
                                                      const SizedBox(
                                                        height: 10,
                                                      ),
                                                      Text(
                                                        virtue,
                                                        // the note is Arabic text: keep
                                                        // its full stop and numbers in
                                                        // place in an LTR (non-Arabic) UI
                                                        textDirection:
                                                            TextDirection.rtl,
                                                        style: SK.t(
                                                          13,
                                                          c: SK.text2,
                                                          h: 1.7,
                                                        ),
                                                      ),
                                                    ],
                                                    if (!isnad.isEmpty) ...[
                                                      const SizedBox(height: 8),
                                                      _IsnadLine(isnad),
                                                    ],
                                                    if (takhrij != null &&
                                                        showNote) ...[
                                                      const SizedBox(height: 8),
                                                      _TakhrijLine(takhrij.ref),
                                                    ],
                                                    const SizedBox(height: 10),
                                                    Row(
                                                      children: [
                                                        // a long source wraps instead of
                                                        // pushing the buttons off the card
                                                        Flexible(
                                                          flex: 8,
                                                          child: LilacGlass(
                                                            radius: 14,
                                                            padding:
                                                                const EdgeInsets.symmetric(
                                                                  horizontal:
                                                                      10,
                                                                  vertical: 3,
                                                                ),
                                                            child: Text(
                                                              d.source,
                                                              style: SK.t(
                                                                11.5,
                                                                c: SK.lilacSoft,
                                                              ),
                                                            ),
                                                          ),
                                                        ),
                                                        const SizedBox(
                                                          width: 8,
                                                        ),
                                                        Text(
                                                          '× ${d.count}',
                                                          style: SK.t(
                                                            12,
                                                            c: SK.text3,
                                                          ),
                                                        ),
                                                        const Spacer(),
                                                        if (sharh != null)
                                                          _SharhButton(
                                                            onTap: () =>
                                                                showSharhSheet(
                                                                  context,
                                                                  d.text,
                                                                  sharh,
                                                                ),
                                                          ),
                                                        IconButton(
                                                          tooltip: L10n.tr(
                                                            'مشاركة',
                                                            'Share',
                                                          ),
                                                          visualDensity:
                                                              VisualDensity
                                                                  .compact,
                                                          onPressed: () => SharePlus
                                                              .instance
                                                              .share(
                                                                ShareParams(
                                                                  text:
                                                                      '${d.text}\n\n${meaning == null ? '' : '${meaning.text}\n\n'}${d.source}\n${L10n.tr('— من تطبيق أوبة', '— from the AWBAH app')}',
                                                                ),
                                                              ),
                                                          icon: Ico(
                                                            'share',
                                                            size: 18,
                                                            color: SK.text2,
                                                          ),
                                                        ),
                                                        IconButton(
                                                          tooltip:
                                                              Settings
                                                                  .I
                                                                  .favourites
                                                                  .contains(
                                                                    widget
                                                                        .chapter
                                                                        .title,
                                                                  )
                                                              ? L10n.tr(
                                                                  'شيل من المفضّلة',
                                                                  'Remove from favourites',
                                                                )
                                                              : L10n.tr(
                                                                  'ضيف للمفضّلة',
                                                                  'Add to favourites',
                                                                ),
                                                          visualDensity:
                                                              VisualDensity
                                                                  .compact,
                                                          onPressed: () {
                                                            final s =
                                                                    Settings.I,
                                                                t = widget
                                                                    .chapter
                                                                    .title;
                                                            s.favourites
                                                                    .contains(t)
                                                                ? s.favourites
                                                                      .remove(t)
                                                                : s.favourites
                                                                      .add(t);
                                                            s.save();
                                                            setState(() {});
                                                          },
                                                          icon: Ico(
                                                            'heart',
                                                            size: 18,
                                                            color:
                                                                Settings
                                                                    .I
                                                                    .favourites
                                                                    .contains(
                                                                      widget
                                                                          .chapter
                                                                          .title,
                                                                    )
                                                                ? SK.candle
                                                                : SK.text2,
                                                            fill:
                                                                Settings
                                                                    .I
                                                                    .favourites
                                                                    .contains(
                                                                      widget
                                                                          .chapter
                                                                          .title,
                                                                    )
                                                                ? 'x'
                                                                : 'none',
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                        const SizedBox(height: 10),
                                        if (taps == 0)
                                          Text(
                                            L10n.tr(
                                              'اضغط في أي حتة عشان تعدّ',
                                              'Tap anywhere to count',
                                            ),
                                            style: SK.t(12, c: SK.text3),
                                          ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                              if (!short) const SizedBox(height: 12),
                              if (!short) counter,
                            ],
                          ),
                        ),
                        if (short) ...[
                          const SizedBox(width: 12),
                          SizedBox(
                            width: 210,
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: counter,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
            if (!khushoo)
              Positioned(
                top: top + 10,
                left: 16,
                right: 16,
                child: Row(
                  children: [
                    HeaderChip.back(context),
                    const Spacer(),
                    HeaderChip(
                      onTap: () => KhushooMode.I.toggle('adhkar'),
                      label: L10n.tr('وضع الخشوع', 'Khushoo mode'),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Ico('khushoo', size: 16, color: SK.candle),
                          if (!tight) const SizedBox(width: 5),
                          if (!tight)
                            Text(
                              L10n.tr('خشوع', 'Khushoo'),
                              style: SK.t(
                                12.5,
                                c: SK.candle,
                                w: FontWeight.w600,
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    if (widget.chapter.audio)
                      ValueListenableBuilder<String?>(
                        valueListenable: Listen.now,
                        builder: (_, now, _) {
                          final on = now == 'hisn:${widget.chapter.title}';
                          return HeaderChip(
                            label: tight
                                ? (on
                                      ? L10n.tr('إيقاف', 'Stop')
                                      : L10n.tr('استمع', 'Listen'))
                                : null,
                            onTap: () async {
                              if (on) return Listen.stop();
                              final url = await HisnAudio.urlFor(
                                widget.chapter.title,
                              );
                              if (url != null) {
                                Listen.toggle(
                                  'hisn:${widget.chapter.title}',
                                  url,
                                );
                              } else if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    backgroundColor: SK.plum,
                                    content: Text(
                                      L10n.tr(
                                        'الصوت بيشتغل بالنت بس',
                                        'Audio needs an internet connection',
                                      ),
                                      style: SK.t(13),
                                    ),
                                  ),
                                );
                              }
                            },
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Ico(
                                  on ? 'pause' : 'headphones',
                                  size: 17,
                                  color: SK.lilac,
                                ),
                                if (!tight) const SizedBox(width: 6),
                                if (!tight)
                                  Text(
                                    on
                                        ? L10n.tr('إيقاف', 'Stop')
                                        : L10n.tr('استمع', 'Listen'),
                                    style: SK.t(13),
                                  ),
                              ],
                            ),
                          );
                        },
                      ),
                    const SizedBox(width: 8),
                    HeaderChip(
                      onTap: () => showDhikrTypeSheet(
                        context,
                        onChanged: () => setState(() {}),
                      ),
                      child: Text(
                        'Aa',
                        style: TextStyle(
                          fontFamily: Settings.I.dhikrFont,
                          fontSize: 15,
                          color: SK.pearl,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _navBtn(String ico, String label, VoidCallback? onTap) => Semantics(
    button: true,
    enabled: onTap != null,
    child: Opacity(
      opacity: onTap == null ? 0.35 : 1,
      child: GestureDetector(
        onTap: onTap == null
            ? null
            : () {
                Haptics.selectionClick();
                onTap();
              },
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Glass(
              radius: 999,
              child: SizedBox(
                width: 48,
                height: 48,
                child: Center(child: Ico(ico, size: 16, color: SK.pearl)),
              ),
            ),
            const SizedBox(height: 6),
            Text(label, style: SK.t(11, c: SK.text3)),
          ],
        ),
      ),
    ),
  );

  @override
  void dispose() {
    KhushooMode.I.removeListener(_onKhushooChanged);
    KhushooMode.I.exit();
    _shake.dispose();
    if (Listen.now.value?.startsWith('hisn:') ?? false) Listen.stop();
    super.dispose();
  }
}
