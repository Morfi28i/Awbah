part of '../quran_reader.dart';

class MushafReader extends StatefulWidget {
  const MushafReader({
    super.key,
    this.page = 1,
    this.highlightSurah,
    this.highlightAyah,
    this.review,
    this.tasmee = false,
  });
  final int page;
  final int? highlightSurah;
  final int? highlightAyah;

  /// T-79: ayat to recite from memory as soon as the page is up.
  final ReviewGroup? review;

  /// T-79: opens ready to recite the page from memory; the microphone waits
  /// for the reader's own tap.
  final bool tasmee;
  @override
  State<MushafReader> createState() => _MushafReaderState();
}

class _MushafReaderState extends State<MushafReader> with _ChromeToggle {
  final _ayahTap = AyahTapTracker();
  List<Surah> all = [];
  late final PageController pc = PageController(initialPage: widget.page - 1);
  int page = 1;
  double size = 26;

  /// Fullscreen reading: the recitation bar stays hidden behind a small
  /// headphones button until the reader asks for it (or audio is playing).
  bool _player = false;
  bool get _showPlayer => _player || Recitation.I.playing;
  bool _pinching = false;
  bool _showZoomHud = false;
  Timer? _zoomHudTimer;
  SharedPreferences? _sp;
  (int, int)? selected;

  /// Where you stopped, marked with the «وقفت هنا» ribbon. Nothing else
  /// opens with the Mushaf: no popup, no glow, bars hidden until a tap.
  (int, int)? mark;

  /// The ribbon shows only when it helps: for a few seconds as the Mushaf
  /// opens or right after you mark a place, and while the bars are out —
  /// never over Tasmee or a recitation.
  bool _markFlash = false;
  Timer? _markTimer;
  bool get _markShown =>
      (_markFlash || chrome) && !TasmeeLive.I.showing && !Recitation.I.playing;

  void _flashMark(Duration d) {
    _markTimer?.cancel();
    if (mounted) setState(() => _markFlash = true);
    _markTimer = Timer(d, () {
      if (mounted) setState(() => _markFlash = false);
    });
  }

  final _tap = <String, TapGestureRecognizer>{};
  final _numberTap = <String, TapGestureRecognizer>{};

  @override
  void initState() {
    super.initState();
    page = widget.page;
    // The Mushaf opens as the bare page: the bars are all there, hidden until
    // the reader taps the page (and the ayah popup until they tap an ayah).
    chrome = false;
    Future.wait([Quran.load(), QuranMeta.load()]).then((v) {
      if (!mounted) return;
      setState(() => all = v[0] as List<Surah>);
      _beginReview(widget.review, all);
      if (widget.tasmee) _recitePage(listen: false);
    });
    // «وقفت هنا» stays: the saved reading position is always marked.
    ReadMark.load().then((m) {
      if (m == null || !mounted) return;
      setState(() => mark = (m.s, m.a));
      _flashMark(const Duration(seconds: 6));
    });
    Recitation.I.addListener(_follow);
    TasmeeLive.I
      ..enter(this)
      ..addListener(_tasmee);
    TasmeeHistory.weakAyat.addListener(_tasmee);
    TasmeeHistory.load().ignore();
    SharedPreferences.getInstance().then((sp) {
      _sp = sp;
      if (mounted) {
        setState(
          () => size = (sp.getDouble('mushaf.size2') ?? 26).clamp(20.0, 38.0),
        );
      }
    });
  }

  /// Turn the page by itself when the recitation reaches the next page.
  bool _wasPlaying = false;

  void _follow() {
    // «استمع» from the ayah popup: the player bar shows at once, popup or not
    final now = Recitation.I.playing;
    if (now != _wasPlaying && mounted) {
      setState(() {
        _wasPlaying = now;
        // once listening starts the bar stays, even after the audio stops,
        // until its × or a tap on the page puts it away
        if (now) _player = true;
      });
    }
    final c = Recitation.I.current;
    if (c == null || QuranMeta.pages.isEmpty || !pc.hasClients) return;
    final p = QuranMeta.pageOf(c.$1, c.$2);
    if (p != page) {
      pc.animateToPage(
        p - 1,
        duration: const Duration(milliseconds: 380),
        curve: Curves.easeOutCubic,
      );
    }
  }

  /// Tasmee from the page's first ayah on to the end of its surah; the pages
  /// turn by themselves.
  void _recitePage({bool listen = true}) {
    final on = QuranMeta.ayatOn(page, all);
    if (on.isEmpty) return;
    final (s, a) = on.first;
    TasmeeLive.I.begin(all[s - 1], a, listen: listen);
  }

  /// T-51: Tasmee turns the page by itself when it reaches the next one.
  void _tasmee() {
    if (!mounted) return;
    setState(() {});
    final c = TasmeeLive.I.current;
    if (c == null || QuranMeta.pages.isEmpty || !pc.hasClients) return;
    final p = QuranMeta.pageOf(c.$1, c.$2);
    if (p != page) {
      pc.animateToPage(
        p - 1,
        duration: const Duration(milliseconds: 380),
        curve: Curves.easeOutCubic,
      );
    }
  }

  @override
  void dispose() {
    _zoomHudTimer?.cancel();
    _markTimer?.cancel();
    KhushooMode.I.exit();
    TasmeeLive.I.removeListener(_tasmee);
    TasmeeHistory.weakAyat.removeListener(_tasmee);
    TasmeeLive.I.leave(this); // leaving the reader leaves no summary behind
    Recitation.I.removeListener(_follow);
    Recitation.I.stop();
    for (final r in _tap.values) {
      r.dispose();
    }
    for (final r in _numberTap.values) {
      r.dispose();
    }
    pc.dispose();
    super.dispose();
  }

  TapGestureRecognizer _tapFor(int s, int a) => _tap.putIfAbsent(
    '$s:$a',
    () =>
        TapGestureRecognizer()
          ..onTap = () =>
              setState(() => selected = selected == (s, a) ? null : (s, a)),
  );

  TapGestureRecognizer _numberTapFor(int s, int a) => _numberTap.putIfAbsent(
    '$s:$a',
    () => TapGestureRecognizer()
      ..onTap = () {
        Haptics.selectionClick();
        setState(() {
          selected = (s, a);
          mark = (s, a);
        });
        _flashMark(const Duration(seconds: 4));
        _confirmReadPosition(context, s, a);
      },
  );

  void _play(int s, int a) {
    final surah = all[s - 1];
    Recitation.I.start([
      for (var k = a; k <= surah.ayat.length; k++) (s, k),
    ], Settings.I.reciter);
  }

  Future<void> _setSize(double v) async {
    final clamped = v.clamp(20.0, 38.0);
    setState(() => size = clamped);
    final sp = _sp ?? await SharedPreferences.getInstance();
    _sp = sp;
    await sp.setDouble('mushaf.size2', clamped);
  }

  void _onPinchActiveChanged(bool active) {
    _zoomHudTimer?.cancel();
    if (active) {
      setState(() {
        _pinching = true;
        _showZoomHud = true;
      });
    } else {
      setState(() => _pinching = false);
      _zoomHudTimer = Timer(const Duration(milliseconds: 650), () {
        if (mounted) setState(() => _showZoomHud = false);
      });
    }
  }

  Widget _page(int p) {
    final ayat = QuranMeta.ayatOn(p, all);
    if (ayat.isEmpty) return const SizedBox();
    if (Settings.I.quranFont == 'Shamarly' &&
        ShamarlyFonts.isAvailable(p) &&
        !ShamarlyFonts.isLoaded(p)) {
      unawaited(
        ShamarlyFonts.loadPage(p).then((loaded) {
          if (loaded && mounted) setState(() {});
        }),
      );
    }
    return ListenableBuilder(
      listenable: Listenable.merge([Recitation.I, Settings.I, TasmeeLive.I]),
      builder: (_, _) {
        final cur = Recitation.I.current;
        final selectedFont = Settings.I.quranFont;
        final pal = _mushafPalette(Settings.I.quranPaperTheme);
        final pageFont = selectedFont == 'Shamarly'
            ? (ShamarlyFonts.isLoaded(p) ? ShamarlyFonts.family(p) : SK.quran)
            : selectedFont;
        final blocks = <Widget>[];
        var spans = <InlineSpan>[];
        void flush() {
          if (spans.isEmpty) return;
          blocks.add(
            Text.rich(
              TextSpan(children: spans),
              textAlign: TextAlign.justify,
              textDirection: TextDirection.rtl,
              style: SK.q(
                size,
                c: pal.ink,
                h: Settings.I.quranLineHeight,
                font: pageFont,
              ),
            ),
          );
          spans = [];
        }

        for (final (s, a) in ayat) {
          if (a == 1) {
            flush();
            blocks.add(SurahFrame(all[s - 1].name));
            if (s != 1 && s != 9) {
              blocks.add(
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                    bismillah,
                    textAlign: TextAlign.center,
                    style: SK.q(size * 0.90, c: SK.candle),
                  ),
                ),
              );
            }
          }
          final on =
              (cur != null && cur.$1 == s && cur.$2 == a) || selected == (s, a);
          if (mark == (s, a)) {
            // Takes no room in the line: a zero-width anchor at the ayah's
            // start, with the ribbon floating just above it. So there is no
            // empty gap while it's hidden, and no line moves when it shows
            // (only at the chosen moments — see [_markShown]).
            spans.add(
              WidgetSpan(
                alignment: PlaceholderAlignment.middle,
                child: SizedBox(
                  width: 0,
                  height: 0,
                  child: OverflowBox(
                    maxWidth: double.infinity,
                    maxHeight: double.infinity,
                    alignment: Alignment.centerRight,
                    child: Transform.translate(
                      offset: Offset(0, -size * 1.05),
                      child: IgnorePointer(
                        child: AnimatedOpacity(
                          opacity: _markShown ? 1 : 0,
                          duration: const Duration(milliseconds: 320),
                          child: const StopRibbon(),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
          }
          spans.add(
            TasmeeLive.I.spanFor(
                  s,
                  a,
                  all[s - 1].ayat[a - 1],
                  recognizer: _tapFor(s, a),
                  ink: pal.ink,
                ) ??
                TextSpan(
                  text: all[s - 1].ayat[a - 1],
                  recognizer: _tapFor(s, a),
                  style: on
                      ? TextStyle(
                          backgroundColor: SK.lilac.withValues(alpha: 0.22),
                          color: SK.pearl,
                        )
                      : (Settings.I.ayahBookmarks.contains('$s:$a')
                            ? TextStyle(color: SK.lilacSoft)
                            : null),
                ),
          );
          spans.add(
            ayahEnd(
              a,
              recognizer: _numberTapFor(s, a),
              weak: TasmeeHistory.isWeak(s, a),
            ),
          );
        }
        flush();
        final firstAyah = ayat.first;
        // Reading mode (bars hidden): the page takes the whole screen edge to
        // edge, like a printed Mushaf; with the bars shown it clears them.
        final full = !chrome;
        final padTop = MediaQuery.paddingOf(context).top + (full ? 14 : 92);
        final side = full ? 12.0 : 14.0;
        final padBottom = _showPlayer
            ? 210.0
            : (full ? 14 : 24) + MediaQuery.paddingOf(context).bottom;
        final pad = EdgeInsets.fromLTRB(side, padTop, side, padBottom);
        final frame = RoyalMushafPageFrame(
          rightHeader:
              'الجزء ${arabicDigits(QuranMeta.juzOf(firstAyah.$1, firstAyah.$2))}، الحزب ${arabicDigits(QuranMeta.hizbOf(firstAyah.$1, firstAyah.$2))}',
          leftHeader: 'سورة ${all[firstAyah.$1 - 1].name}',
          pageNumber: p,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: blocks,
          ),
        );
        // Fit the page to the screen with a calm margin (never edge to edge):
        // up to the default size the text reflows a little smaller until the
        // whole page fits; zoomed-in sizes keep their size and scroll.
        return LayoutBuilder(
          builder: (context, box) => SingleChildScrollView(
            physics: _pinching ? const NeverScrollableScrollPhysics() : null,
            child: AnimatedPadding(
              duration: const Duration(milliseconds: 260),
              curve: Curves.easeOutCubic,
              padding: pad,
              child: _FitPage(
                maxHeight: math.max(0, box.maxHeight - pad.vertical),
                minScale: size <= 28 ? 0.72 : 1.0,
                child: frame,
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final first = all.isEmpty || QuranMeta.pages.isEmpty
        ? null
        : QuranMeta.ayatOn(page, all).first;
    final sel = selected;
    return Scaffold(
      backgroundColor: SK.bg,
      body: KhushooFocusChrome(
        onExit: () {
          if (mounted) setState(() => chrome = true);
        },
        child: Listener(
          behavior: HitTestBehavior.translucent,
          onPointerDown: _ayahTap.down,
          onPointerMove: (e) {
            if (selected != null && _ayahTap.moved(e)) {
              setState(() => selected = null);
            }
          },
          child: Stack(
            children: [
              Positioned.fill(child: ColoredBox(color: SK.bg)),
              Positioned.fill(
                child: all.isEmpty || QuranMeta.pages.isEmpty
                    ? Center(child: CircularProgressIndicator(color: SK.lilac))
                    : NotificationListener<UserScrollNotification>(
                        onNotification: (n) => n.metrics.axis == Axis.vertical
                            ? onScroll(n)
                            : false,
                        child: GestureDetector(
                          behavior: HitTestBehavior.translucent,
                          onTap: () => selected != null
                              ? setState(() => selected = null)
                              // a tap on the page puts a stopped player away
                              : _player && !Recitation.I.playing
                              ? setState(() => _player = false)
                              : (KhushooMode.I.active ? null : toggleChrome()),
                          child: _TwoFingerPinchZoom(
                            value: size,
                            min: 20.0,
                            max: 38.0,
                            onChanged: _setSize,
                            onActiveChanged: _onPinchActiveChanged,
                            child: PageView.builder(
                              controller: pc,
                              // T-22: turn pages like a printed Mushaf (next page
                              // sits on the left) whatever the interface language.
                              reverse:
                                  Directionality.of(context) ==
                                  TextDirection.ltr,
                              physics: _pinching
                                  ? const NeverScrollableScrollPhysics()
                                  : null,
                              itemCount: 604,
                              onPageChanged: (p) {
                                setState(() {
                                  page = p + 1;
                                  selected = null;
                                });
                                WebRoutes.mushafPage(p + 1);
                                SharedPreferences.getInstance().then(
                                  (sp) => sp.setInt('mushaf.last', p + 1),
                                );
                                final first = QuranMeta.ayatOn(
                                  p + 1,
                                  all,
                                ).first;
                                Recitation.I.viewingSurah = first.$1;
                                ReadMark.save(first.$1, first.$2);
                                if (p + 1 == 604) maybeCelebrateKhatma(context);
                              },
                              itemBuilder: (_, i) => _page(i + 1),
                            ),
                          ),
                        ),
                      ),
              ),
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: slide(
                  top: true,
                  child: ListenableBuilder(
                    listenable: Settings.I,
                    builder: (_, _) => ReaderTopBar(
                      title: first == null ? '' : all[first.$1 - 1].titled,
                      subtitle: first == null
                          ? ''
                          : L10n.tr(
                              'الجزء ${arabicDigits(QuranMeta.juzOf(first.$1, first.$2))}، صفحة ${arabicDigits(page)}',
                              'Juz ${QuranMeta.juzOf(first.$1, first.$2)} · Page $page',
                            ),
                      actions: [
                        if (first != null)
                          BarIcon(
                            'mic',
                            tip: L10n.tr('التسميع', 'Tasmee'),
                            onTap: _recitePage,
                          ),
                        BarIcon(
                          'khushoo',
                          tip: L10n.tr('وضع الخشوع', 'Khushoo mode'),
                          onTap: () {
                            setState(() => chrome = false);
                            KhushooMode.I.enter('mushaf');
                          },
                        ),
                        BarIcon(
                          _showPlayer && !Recitation.I.playing
                              ? 'close'
                              : 'headphones',
                          tip: _showPlayer
                              ? L10n.tr('إخفاء المشغّل', 'Hide player')
                              : L10n.tr('استمع للصفحة', 'Listen to the page'),
                          onTap: () {
                            Haptics.selectionClick();
                            if (Recitation.I.playing) {
                              Recitation.I.stop();
                              setState(() => _player = false);
                            } else {
                              setState(() => _player = !_player);
                            }
                          },
                        ),
                        BarIcon(
                          'share',
                          tip: L10n.tr('مشاركة الصفحة', 'Share page'),
                          onTap: () {
                            if (all.isEmpty || first == null) return;
                            final pageAyat = QuranMeta.ayatOn(page, all);
                            final buf = StringBuffer();
                            for (final (sNum, aNum) in pageAyat) {
                              buf.write(
                                '${all[sNum - 1].ayat[aNum - 1]} ﴿${arabicDigits(aNum)}﴾ ',
                              );
                            }
                            showQuranShareSheet(
                              context,
                              title: 'سورة ${all[first.$1 - 1].name}',
                              subtitle:
                                  'صفحة ${arabicDigits(page)}، الجزء ${arabicDigits(QuranMeta.juzOf(first.$1, first.$2))}',
                              text: buf.toString().trim(),
                              isFullPage: true,
                            );
                          },
                        ),
                        LiquidGlassPill(
                          label: L10n.tr('خصصها', 'Customize'),
                          selected: false,
                          accentOutline: true,
                          fontSize: 11,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 7,
                          ),
                          onTap: () => showSizeSheet(
                            context,
                            size,
                            20,
                            38,
                            _setSize,
                            mushafLayout: true,
                            onLayoutSelected: (useMushaf) {
                              if (!useMushaf) {
                                final firstAyah = QuranMeta.ayatOn(
                                  page,
                                  all,
                                ).first;
                                Navigator.pushReplacement(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => SurahReader(
                                      n: firstAyah.$1,
                                      ayah: firstAyah.$2,
                                    ),
                                  ),
                                );
                              }
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        SK.bg.withValues(alpha: 0.0),
                        SK.bg.withValues(alpha: SK.isDark ? 0.28 : 0.20),
                      ],
                      stops: const [0.0, 1.0],
                    ),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const TasmeeDock(),
                      if (MediaQuery.orientationOf(context) !=
                              Orientation.landscape &&
                          !TasmeeLive.I.showing &&
                          _showPlayer &&
                          (sel == null || Recitation.I.playing))
                        slide(
                          top: false,
                          keep: true,
                          child: ReaderPlayerBar(
                            onClose: () => setState(() => _player = false),
                            place: () {
                              if (all.isEmpty) return null;
                              final at =
                                  Recitation.I.current ??
                                  QuranMeta.ayatOn(page, all).first;
                              return (all[at.$1 - 1], at.$2);
                            },
                            label: L10n.tr(
                              'استمع للصفحة',
                              'Listen to the page',
                            ),
                            onPlay: () {
                              if (all.isEmpty) return;
                              Recitation.I.start(
                                QuranMeta.ayatOn(page, all),
                                Settings.I.reciter,
                              );
                            },
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              if (MediaQuery.orientationOf(context) == Orientation.landscape &&
                  !TasmeeLive.I.showing &&
                  _showPlayer &&
                  (sel == null || Recitation.I.playing))
                _LandscapeReaderPlayerDock(
                  label: L10n.tr('استمع للصفحة', 'Listen to the page'),
                  onPlay: () {
                    if (all.isEmpty) return;
                    Recitation.I.start(
                      QuranMeta.ayatOn(page, all),
                      Settings.I.reciter,
                    );
                  },
                ),
              Positioned(
                top: MediaQuery.paddingOf(context).top + 74,
                left: 0,
                right: 0,
                child: Center(
                  child: _ZoomHudPill(visible: _showZoomHud, size: size),
                ),
              ),
              if (all.isNotEmpty && QuranMeta.pages.isNotEmpty)
                Positioned(
                  top: MediaQuery.paddingOf(context).top + 66,
                  left: 16,
                  right: 16,
                  child: ReciterGapBanner(
                    surahs: QuranMeta.ayatOn(page, all).map((e) => e.$1),
                    nameOf: (n) => all[n - 1].name,
                  ),
                ),
              if (sel != null && all.isNotEmpty)
                Positioned.fill(
                  child: AyahPopup(
                    key: ValueKey('pop$sel'),
                    anchor: _ayahTap.at,
                    child: AyahActionBar(
                      surah: all[sel.$1 - 1],
                      a: sel.$2,
                      onPlay: () => _play(sel.$1, sel.$2),
                      onChanged: () => setState(() {}),
                      onClose: () => setState(() => selected = null),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Opens the mushaf at the last page read.
Future<void> openMushaf(BuildContext context, {bool tasmee = false}) async {
  final sp = await SharedPreferences.getInstance();
  if (!context.mounted) return;
  Navigator.push(
    context,
    MaterialPageRoute(
      builder: (_) =>
          MushafReader(page: sp.getInt('mushaf.last') ?? 1, tasmee: tasmee),
    ),
  );
}

/// Sleep timer for recitation: the voice fades out gently, or stops when the surah ends.
/// «قبل ما تنام» — the recitation sleep timer (T-37).
///
/// The minutes are four moon phases (a thin crescent for 15 up to a full moon
/// for 60), not a list; «until the end of the surah» and «cancel» are quiet
/// underlined lines beneath them.
Future<void> showSleepSheet(BuildContext context) => showModalBottomSheet(
  context: context,
  backgroundColor: Colors.transparent,
  builder: (ctx) {
    final r = Recitation.I;
    void pick(VoidCallback f) {
      Haptics.selectionClick();
      f();
      Navigator.pop(ctx);
    }

    Widget phase(int m, double lit) => Expanded(
      child: Semantics(
        button: true,
        label: L10n.tr('${arabicDigits(m)} دقيقة', '$m minutes'),
        child: PressScale(
          scale: 0.92,
          onTap: () => pick(() => r.setSleep(Duration(minutes: m))),
          child: Column(
            children: [
              SizedBox(
                width: 54,
                height: 54,
                child: CustomPaint(painter: _MoonPhasePainter(lit)),
              ),
              const SizedBox(height: 8),
              Text(
                L10n.tr(arabicDigits(m), '$m'),
                style: SK.t(18, w: FontWeight.w300),
              ),
              Text(L10n.tr('دقيقة', 'min'), style: SK.t(11, c: SK.text3)),
            ],
          ),
        ),
      ),
    );

    Widget line(String label, VoidCallback onTap, {bool on = false}) => InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: () => pick(onTap),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (on) ...[
              Ico('check', size: 15, color: SK.candle),
              const SizedBox(width: 6),
            ],
            Text(
              label,
              style: SK
                  .t(14, c: on ? SK.candle : SK.lilacSoft)
                  .copyWith(
                    decoration: TextDecoration.underline,
                    decorationColor: SK.lilac.withValues(alpha: 0.45),
                  ),
            ),
          ],
        ),
      ),
    );

    return Sheet(
      padding: EdgeInsets.fromLTRB(
        16,
        8,
        16,
        18 + MediaQuery.paddingOf(ctx).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            L10n.tr('قبل ما تنام', 'Before you sleep'),
            textAlign: TextAlign.center,
            style: SK.t(22, w: FontWeight.w300),
          ),
          const SizedBox(height: 2),
          Text(
            L10n.tr(
              'التلاوة تخفت شوية بشوية وتسكت لوحدها',
              'The recitation softens little by little, then rests',
            ),
            textAlign: TextAlign.center,
            style: SK.t(12, c: SK.text3),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              phase(15, 0.25),
              phase(30, 0.5),
              phase(45, 0.75),
              phase(60, 1),
            ],
          ),
          const SizedBox(height: 14),
          Container(height: 0.7, color: SK.lilac.withValues(alpha: 0.2)),
          // T-48: any duration, not only the four moons
          InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: () async {
              Navigator.pop(ctx);
              final m = await pickDuration(
                context,
                titleAr: 'التلاوة تسكت بعد',
                titleEn: 'Stop reciting after',
                initial: 20,
                min: 1,
                max: 8 * 60,
              );
              if (m != null) r.setSleep(Duration(minutes: m));
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Text(
                L10n.tr('مدة مخصصة…', 'Custom time…'),
                textAlign: TextAlign.center,
                style: SK
                    .t(14, c: SK.lilacSoft)
                    .copyWith(
                      decoration: TextDecoration.underline,
                      decorationColor: SK.lilac.withValues(alpha: 0.45),
                    ),
              ),
            ),
          ),
          line(
            L10n.tr('لحد ما السورة تخلص', 'Until the surah ends'),
            () => r.setSleep(null, endOfSurah: true),
            on: r.sleepEndOfSurah,
          ),
          if (r.sleepOn)
            line(
              L10n.tr('سيب التلاوة شغّالة', 'Keep reciting'),
              () => r.setSleep(null),
            ),
        ],
      ),
    );
  },
);

/// A moon at [lit] (0..1) of its phase: sage outline, candle-lit portion.
class _MoonPhasePainter extends CustomPainter {
  const _MoonPhasePainter(this.lit);
  final double lit;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final rad = size.shortestSide / 2 - 3;
    final disc = Rect.fromCircle(center: c, radius: rad);
    // soft halo grows with the phase
    canvas.drawCircle(
      c,
      rad + 2,
      Paint()
        ..color = SK.candle.withValues(alpha: 0.10 * lit)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
    );
    canvas.drawCircle(c, rad, Paint()..color = Tone.charcoal);
    // lit part: right half + an ellipse that grows/shrinks the terminator
    final lightP = Paint()..color = SK.candle.withValues(alpha: 0.9);
    final half = Path()..addArc(disc, -math.pi / 2, math.pi);
    final k = (1 - 2 * lit).abs();
    final term = Rect.fromCenter(
      center: c,
      width: rad * 2 * k,
      height: rad * 2,
    );
    canvas.save();
    canvas.clipPath(Path()..addOval(disc));
    if (lit >= 1) {
      canvas.drawCircle(c, rad, lightP);
    } else if (lit <= 0.5) {
      final p = Path.combine(
        PathOperation.difference,
        half..close(),
        Path()..addOval(term),
      );
      canvas.drawPath(p, lightP);
    } else {
      canvas.drawPath(half..close(), lightP);
      canvas.drawOval(term, lightP);
    }
    canvas.restore();
    canvas.drawCircle(
      c,
      rad,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = Tone.mist.withValues(alpha: 0.55),
    );
  }

  @override
  bool shouldRepaint(_MoonPhasePainter o) => o.lit != lit;
}

/// Lays the Mushaf page out a little wider and scales it back down so the
/// text *reflows* into fewer lines: the page keeps the full screen width (no
/// narrow pillar) and fits the height whenever [minScale] allows it.
class _FitPage extends SingleChildRenderObjectWidget {
  const _FitPage({
    required this.maxHeight,
    required this.minScale,
    required super.child,
  });
  final double maxHeight;
  final double minScale;

  @override
  _RenderFitPage createRenderObject(BuildContext context) =>
      _RenderFitPage(maxHeight, minScale);

  @override
  void updateRenderObject(BuildContext context, _RenderFitPage r) => r
    ..maxH = maxHeight
    ..minScale = minScale;
}

class _RenderFitPage extends RenderProxyBox {
  _RenderFitPage(this._maxH, this._minScale);
  double _maxH, _minScale, _s = 1;
  set maxH(double v) {
    if (v == _maxH) return;
    _maxH = v;
    markNeedsLayout();
  }

  set minScale(double v) {
    if (v == _minScale) return;
    _minScale = v;
    markNeedsLayout();
  }

  @override
  void performLayout() {
    final c = child;
    final w = constraints.maxWidth;
    if (c == null) {
      size = constraints.smallest;
      return;
    }
    var s = 1.0;
    while (true) {
      c.layout(BoxConstraints.tightFor(width: w / s), parentUsesSize: true);
      if (c.size.height * s <= _maxH || s <= _minScale) break;
      s = math.max(_minScale, s - 0.03);
    }
    // T-26: every page gets the same frame size — a short page (Al-Fatiha,
    // the start of Al-Baqarah) is stretched to the full height instead of
    // shrinking the frame.
    if (_maxH.isFinite && _maxH > 0 && c.size.height * s < _maxH) {
      c.layout(
        BoxConstraints(minWidth: w / s, maxWidth: w / s, minHeight: _maxH / s),
        parentUsesSize: true,
      );
    }
    _s = s;
    size = constraints.constrain(Size(w, c.size.height * s));
  }

  Matrix4 get _m => Matrix4.diagonal3Values(_s, _s, 1);

  @override
  void paint(PaintingContext context, Offset offset) {
    final c = child;
    if (c == null) return;
    if (_s == 1) return context.paintChild(c, offset);
    layer = context.pushTransform(
      needsCompositing,
      offset,
      _m,
      (ctx, o) => ctx.paintChild(c, o),
      oldLayer: layer is TransformLayer ? layer as TransformLayer : null,
    );
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) {
    final c = child;
    if (c == null) return false;
    return result.addWithPaintTransform(
      transform: _m,
      position: position,
      hitTest: (r, p) => c.hitTest(r, position: p),
    );
  }

  @override
  void applyPaintTransform(RenderBox child, Matrix4 transform) =>
      transform.scaleByDouble(_s, _s, 1, 1);
}
