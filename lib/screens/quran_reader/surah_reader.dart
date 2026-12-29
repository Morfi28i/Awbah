part of '../quran_reader.dart';

class SurahReader extends StatefulWidget {
  const SurahReader({super.key, required this.n, this.ayah, this.review});
  final int n;

  /// Open at this ayah (e.g. from "continue reading"). When null, opens where you stopped in this surah.
  final int? ayah;

  /// T-79: ayat to recite from memory as soon as the surah is up.
  final ReviewGroup? review;
  @override
  State<SurahReader> createState() => _SurahReaderState();
}

class _SurahReaderState extends State<SurahReader> with _ChromeToggle {
  final _ayahTap = AyahTapTracker();
  Surah? s;
  double size = 30;
  final sc = ScrollController();
  int? selected;
  double? dl; // download progress
  bool downloaded = false;
  bool _pinching = false;
  bool _showZoomHud = false;
  Timer? _zoomHudTimer;
  SharedPreferences? _sp;
  final Map<int, TapGestureRecognizer> _tap = {};
  final Map<int, TapGestureRecognizer> _numberTap = {};
  final _para = GlobalKey();

  /// The ayah where you stopped last time (in this surah). Marked with a ribbon; fixed while reading.
  int? mark;

  /// The ayah at the top of the screen right now (saved as the new stop when you leave or pause).
  int at = 1;
  bool hint = false;
  List<int> _starts = [];

  @override
  void initState() {
    super.initState();
    QuranMeta.load().then((_) => mounted ? setState(() {}) : null);
    Recitation.I.addListener(_onRecite);
    TasmeeLive.I
      ..enter(this)
      ..addListener(_tasmee);
    TasmeeHistory.weakAyat.addListener(_tasmee);
    TasmeeHistory.load().ignore();
    if (Settings.I.autoKhushoo) {
      chrome = false;
      KhushooMode.I.enter('quran');
    }
    ReadMark.load().then((m) {
      if (!mounted) return;
      final target = widget.ayah ?? (m != null && m.s == widget.n ? m.a : null);
      if (target != null && target > 1) {
        setState(() {
          mark = target;
          hint = true;
        });
        _jumpWhenReady(target);
        Future.delayed(
          const Duration(seconds: 5),
          () => mounted ? setState(() => hint = false) : null,
        );
      }
    });
    Quran.load().then((v) {
      if (!mounted) return;
      setState(() => s = v[widget.n - 1]);
      _beginReview(widget.review, v);
      Recitation.I.viewingSurah = widget.n;
      Recitation.isDownloaded(
        Settings.I.reciter,
        widget.n,
        v[widget.n - 1].ayat.length,
      ).then((d) => mounted ? setState(() => downloaded = d) : null);
    });
    SharedPreferences.getInstance().then((sp) {
      _sp = sp;
      sp.setInt('quran.last', widget.n);
      if (mounted) {
        setState(
          () => size = (sp.getDouble('quran.size2') ?? 30).clamp(22.0, 44.0),
        );
      }
    });
  }

  @override
  void dispose() {
    _zoomHudTimer?.cancel();
    KhushooMode.I.exit();
    Recitation.I.removeListener(_onRecite);
    TasmeeLive.I.removeListener(_tasmee);
    TasmeeHistory.weakAyat.removeListener(_tasmee);
    TasmeeLive.I.leave(this); // leaving the reader leaves no summary behind
    Recitation.I.stop(); // no player is left running with no way to stop it
    for (final r in _tap.values) {
      r.dispose();
    }
    for (final r in _numberTap.values) {
      r.dispose();
    }
    sc.dispose();
    super.dispose();
  }

  TapGestureRecognizer _tapFor(int a) => _tap.putIfAbsent(
    a,
    () =>
        TapGestureRecognizer()
          ..onTap = () => setState(() => selected = selected == a ? null : a),
  );

  TapGestureRecognizer _numberTapFor(int a) => _numberTap.putIfAbsent(
    a,
    () => TapGestureRecognizer()
      ..onTap = () {
        Haptics.selectionClick();
        setState(() {
          selected = a;
          at = a;
          mark = a;
        });
        _confirmReadPosition(context, widget.n, a);
      },
  );

  int _tasmeeAyah = 0;

  /// T-51: keeps the ayah being recited from memory in view.
  void _tasmee() {
    if (!mounted) return;
    setState(() {});
    final c = TasmeeLive.I.current;
    if (c == null || c.$1 != widget.n || c.$2 == _tasmeeAyah) return;
    _tasmeeAyah = c.$2;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final rp = _rp;
      if (!mounted || rp == null || !rp.attached || !sc.hasClients) return;
      if (_starts.length < c.$2) return;
      final caret = rp.getOffsetForCaret(
        TextPosition(offset: _starts[c.$2 - 1]),
        Rect.zero,
      );
      final y = rp.localToGlobal(caret).dy;
      final h = MediaQuery.sizeOf(context).height;
      // only when the ayah leaves the comfortable band above the Tasmee bar
      if (y > _readLine && y < h - 220) return;
      sc.animateTo(
        (sc.offset + y - _readLine - 40).clamp(
          0.0,
          sc.position.maxScrollExtent,
        ),
        duration: const Duration(milliseconds: 420),
        curve: Curves.easeOutCubic,
      );
    });
  }

  /// Listening counts as reading: the ayah being recited becomes the stop.
  bool _wasPlaying = false;

  void _onRecite() {
    // «استمع» from the ayah popup: the player bar shows at once, popup or not
    final now = Recitation.I.playing;
    if (now != _wasPlaying && mounted) setState(() => _wasPlaying = now);
    final c = Recitation.I.current;
    if (c != null && c.$1 == widget.n) {
      at = c.$2;
      ReadMark.save(widget.n, c.$2);
    }
  }

  RenderParagraph? get _rp =>
      _para.currentContext?.findRenderObject() as RenderParagraph?;

  /// The y (on screen) just under the top bar: the line you are reading.
  double get _readLine =>
      MediaQuery.paddingOf(context).top + (chrome ? 78 : 24);

  /// Which ayah sits at the reading line, from the laid-out text.
  int _ayahAtReadLine() {
    final rp = _rp;
    if (rp == null || _starts.isEmpty || !rp.attached) return at;
    final local = rp.globalToLocal(
      Offset(
        rp.localToGlobal(Offset.zero).dx + rp.size.width / 2,
        _readLine + 12,
      ),
    );
    if (local.dy <= 0) return 1;
    final pos = rp.getPositionForOffset(local).offset;
    var a = 1;
    for (var i = 0; i < _starts.length; i++) {
      if (_starts[i] <= pos) a = i + 1;
    }
    return a;
  }

  bool _onScrollEnd(ScrollEndNotification n) {
    final a = _ayahAtReadLine();
    if (widget.n == 114 && a >= 4) maybeCelebrateKhatma(context);
    if (a != at || a > 1) {
      at = a;
      ReadMark.save(widget.n, a);
    }
    return false;
  }

  /// Scrolls so that ayah [a] sits at the reading line, once the text is laid out.
  void _jumpWhenReady(int a, [int tries = 0]) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final rp = _rp;
      if (!mounted) return;
      if (rp == null || _starts.length < a || !sc.hasClients || !rp.hasSize) {
        if (tries < 40) {
          Future.delayed(
            const Duration(milliseconds: 50),
            () => _jumpWhenReady(a, tries + 1),
          );
        }
        return;
      }
      final caret = rp.getOffsetForCaret(
        TextPosition(offset: _starts[a - 1]),
        Rect.zero,
      );
      final y = rp.localToGlobal(caret).dy;
      final target = (sc.offset + y - _readLine - 40).clamp(
        0.0,
        sc.position.maxScrollExtent,
      );
      sc.jumpTo(target);
      at = a;
    });
  }

  void _play(int from) {
    final surah = s!;
    Recitation.I.start(
      [for (var a = 1; a <= surah.ayat.length; a++) (surah.n, a)],
      Settings.I.reciter,
      from: from,
    );
  }

  Future<void> _setSize(double v) async {
    final clamped = v.clamp(22.0, 44.0);
    setState(() => size = clamped);
    final sp = _sp ?? await SharedPreferences.getInstance();
    _sp = sp;
    await sp.setDouble('quran.size2', clamped);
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

  Future<void> _download() async {
    final surah = s!;
    final rec = reciterById(Settings.I.reciter);
    if (!rec.has(surah.n)) {
      Recitation.I.gap.value = (rec.name, surah.n);
      return;
    }
    setState(() => dl = 0);
    final ok = await Recitation.downloadSurah(
      Settings.I.reciter,
      surah.n,
      surah.ayat.length,
      (p) {
        if (mounted) setState(() => dl = p);
      },
    );
    if (!mounted) return;
    setState(() {
      dl = null;
      downloaded = ok;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: SK.plum,
        content: Text(
          ok
              ? L10n.tr(
                  'السورة اتحمّلت، تقدر تسمعها من غير نت',
                  'Surah downloaded, you can listen offline',
                )
              : L10n.tr(
                  'التحميل وقف في النص، شوف النت وجرّب تاني',
                  'Download didn’t finish, check your connection',
                ),
          style: SK.t(13),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    final surah = s;
    final meta = QuranMeta.pages.isNotEmpty && surah != null;
    return Scaffold(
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
              Positioned.fill(
                child: LivingBackground(
                  image: 'assets/bg/quran.jpg',
                  scroll: sc,
                  orbAt: top + 110,
                ),
              ),
              NotificationListener<ScrollEndNotification>(
                onNotification: _onScrollEnd,
                child: NotificationListener<UserScrollNotification>(
                  onNotification: onScroll,
                  child: GestureDetector(
                    behavior: HitTestBehavior.translucent,
                    onTap: () => selected != null
                        ? setState(() => selected = null)
                        : (KhushooMode.I.active ? null : toggleChrome()),
                    child: _TwoFingerPinchZoom(
                      value: size,
                      min: 22.0,
                      max: 44.0,
                      onChanged: _setSize,
                      onActiveChanged: _onPinchActiveChanged,
                      child: CustomScrollView(
                        controller: sc,
                        physics: _pinching
                            ? const NeverScrollableScrollPhysics()
                            : null,
                        slivers: [
                          SliverToBoxAdapter(child: SizedBox(height: top + 86)),
                          SliverToBoxAdapter(
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(
                                14,
                                6,
                                14,
                                240,
                              ),
                              child: surah == null
                                  ? const SizedBox(height: 200)
                                  : ListenableBuilder(
                                      listenable: Listenable.merge([
                                        Recitation.I,
                                        Settings.I,
                                        TasmeeLive.I,
                                      ]),
                                      builder: (_, _) {
                                        final cur = Recitation.I.current;
                                        final starts = <int>[];
                                        var off = 0;
                                        for (
                                          var i = 0;
                                          i < surah.ayat.length;
                                          i++
                                        ) {
                                          if (mark == i + 1) off += 1;
                                          starts.add(off);
                                          off +=
                                              surah.ayat[i].length +
                                              ' ﴿${arabicDigits(i + 1)}﴾ '
                                                  .length;
                                        }
                                        _starts = starts;
                                        return Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.stretch,
                                          children: [
                                            if (mark != null && hint)
                                              Padding(
                                                padding: const EdgeInsets.only(
                                                  bottom: 10,
                                                ),
                                                child: Center(
                                                  child: StopHint(
                                                    text: L10n.tr(
                                                      'كنت واقف هنا · الآية ${arabicDigits(mark!)}',
                                                      'You stopped here · Ayah ${mark!}',
                                                    ),
                                                    onTap: () => setState(
                                                      () => hint = false,
                                                    ),
                                                  ),
                                                ),
                                              ),
                                            RoyalMushafPageFrame(
                                              rightHeader: meta
                                                  ? L10n.tr(
                                                      'الجزء ${arabicDigits(QuranMeta.juzOf(surah.n, mark ?? 1))}، الحزب ${arabicDigits(QuranMeta.hizbOf(surah.n, mark ?? 1))}',
                                                      'Juz ${QuranMeta.juzOf(surah.n, mark ?? 1)} · Hizb ${QuranMeta.hizbOf(surah.n, mark ?? 1)}',
                                                    )
                                                  : L10n.tr(
                                                      'القرآن الكريم',
                                                      'The Holy Qur’an',
                                                    ),
                                              leftHeader: L10n.tr(
                                                'سورة ${surah.name} · ${surah.meccan ? 'مكية' : 'مدنية'}',
                                                '${surah.titled} · ${surah.meccan ? 'Meccan' : 'Medinan'}',
                                              ),
                                              pageNumber: meta
                                                  ? QuranMeta.pageOf(
                                                      surah.n,
                                                      at,
                                                    )
                                                  : null,
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.stretch,
                                                children: [
                                                  SurahFrame(surah.name),
                                                  Text(
                                                    L10n.tr(
                                                      '${surah.meccan ? 'مكية' : 'مدنية'}، ${arabicDigits(surah.ayat.length)} آية · ${SK.mushafShortName()}',
                                                      '${surah.meccan ? 'Meccan' : 'Medinan'} · ${surah.ayat.length} ayahs · ${SK.mushafShortName()}',
                                                    ),
                                                    textAlign: TextAlign.center,
                                                    style: SK.t(
                                                      11.5,
                                                      c: SK.text3,
                                                    ),
                                                  ),
                                                  const SizedBox(height: 12),
                                                  if (surah.n != 1 &&
                                                      surah.n != 9)
                                                    Padding(
                                                      padding:
                                                          const EdgeInsets.only(
                                                            bottom: 10,
                                                          ),
                                                      child: Text(
                                                        bismillah,
                                                        textAlign:
                                                            TextAlign.center,
                                                        style: SK.q(
                                                          size * 0.90,
                                                          c: SK.candle,
                                                        ),
                                                      ),
                                                    ),
                                                  Text.rich(
                                                    key: _para,
                                                    TextSpan(
                                                      children: [
                                                        for (
                                                          var i = 0;
                                                          i < surah.ayat.length;
                                                          i++
                                                        ) ...[
                                                          if (mark == i + 1)
                                                            const WidgetSpan(
                                                              alignment:
                                                                  PlaceholderAlignment
                                                                      .middle,
                                                              child:
                                                                  StopRibbon(),
                                                            ),
                                                          TasmeeLive.I.spanFor(
                                                                surah.n,
                                                                i + 1,
                                                                surah.ayat[i],
                                                                recognizer:
                                                                    _tapFor(
                                                                      i + 1,
                                                                    ),
                                                              ) ??
                                                              TextSpan(
                                                                text: surah
                                                                    .ayat[i],
                                                                recognizer:
                                                                    _tapFor(
                                                                      i + 1,
                                                                    ),
                                                                style:
                                                                    (selected ==
                                                                            i +
                                                                                1 ||
                                                                        (cur !=
                                                                                null &&
                                                                            cur.$1 ==
                                                                                surah.n &&
                                                                            cur.$2 ==
                                                                                i +
                                                                                    1))
                                                                    ? TextStyle(
                                                                        backgroundColor: SK
                                                                            .lilac
                                                                            .withValues(
                                                                              alpha: 0.22,
                                                                            ),
                                                                        color: SK
                                                                            .pearl,
                                                                      )
                                                                    : mark ==
                                                                          i + 1
                                                                    ? TextStyle(
                                                                        backgroundColor: SK
                                                                            .candle
                                                                            .withValues(
                                                                              alpha: 0.12,
                                                                            ),
                                                                      )
                                                                    : (Settings
                                                                              .I
                                                                              .ayahBookmarks
                                                                              .contains('${surah.n}:${i + 1}')
                                                                          ? TextStyle(
                                                                              color: SK.lilacSoft,
                                                                            )
                                                                          : null),
                                                              ),
                                                          ayahEnd(
                                                            i + 1,
                                                            recognizer:
                                                                _numberTapFor(
                                                                  i + 1,
                                                                ),
                                                            weak:
                                                                TasmeeHistory.isWeak(
                                                                  surah.n,
                                                                  i + 1,
                                                                ),
                                                          ),
                                                        ],
                                                      ],
                                                    ),
                                                    textAlign:
                                                        TextAlign.justify,
                                                    textDirection:
                                                        TextDirection.rtl,
                                                    style: SK.q(size, h: 2.08),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ],
                                        );
                                      },
                                    ),
                            ),
                          ),
                        ],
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
                      title: surah == null ? '' : surah.titled,
                      subtitle: meta
                          ? L10n.tr(
                              'الجزء ${arabicDigits(QuranMeta.juzOf(surah.n, mark ?? 1))}، صفحة ${arabicDigits(QuranMeta.pageOf(surah.n, mark ?? 1))}',
                              'Juz ${QuranMeta.juzOf(surah.n, mark ?? 1)} · Page ${QuranMeta.pageOf(surah.n, mark ?? 1)}',
                            )
                          : '',
                      actions: [
                        if (surah != null)
                          BarIcon(
                            'mic',
                            tip: L10n.tr('التسميع', 'Tasmee'),
                            onTap: () =>
                                TasmeeLive.I.begin(surah, _ayahAtReadLine()),
                          ),
                        if (surah != null)
                          BarIcon(
                            'khushoo',
                            tip: L10n.tr('وضع الخشوع', 'Khushoo mode'),
                            onTap: () {
                              setState(() => chrome = false);
                              KhushooMode.I.enter('quran');
                            },
                          ),
                        if (surah != null)
                          BarIcon(
                            'book',
                            tip: L10n.tr('المصحف', 'Mushaf'),
                            onTap: () => Navigator.pushReplacement(
                              context,
                              MaterialPageRoute(
                                builder: (_) => MushafReader(
                                  page: QuranMeta.pageOf(surah.n, 1),
                                ),
                              ),
                            ),
                          ),
                        if (surah != null)
                          BarIcon(
                            'download',
                            tip: L10n.tr(
                              'تحميل التلاوة',
                              'Download recitation',
                            ),
                            onTap: dl != null || downloaded ? null : _download,
                            child: dl != null
                                ? SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      value: dl,
                                      strokeWidth: 2.2,
                                      color: SK.lilac,
                                    ),
                                  )
                                : Ico(
                                    downloaded ? 'check' : 'download',
                                    size: 20,
                                    color: downloaded ? SK.lilac : SK.pearl,
                                  ),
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
                            22,
                            44,
                            _setSize,
                            mushafLayout: false,
                            onLayoutSelected: (useMushaf) {
                              if (useMushaf) {
                                Navigator.pushReplacement(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => MushafReader(
                                      page: QuranMeta.pageOf(widget.n, at),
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
              if (surah != null)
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
                            (selected == null || Recitation.I.playing))
                          slide(
                            top: false,
                            keep: true,
                            child: ReaderPlayerBar(
                              label: L10n.tr(
                                'استمع للسورة',
                                'Listen to the surah',
                              ),
                              onPlay: () => _play(0),
                              place: () => (
                                surah,
                                Recitation.I.current?.$2 ?? _ayahAtReadLine(),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              if (MediaQuery.orientationOf(context) == Orientation.landscape &&
                  !TasmeeLive.I.showing &&
                  (selected == null || Recitation.I.playing))
                _LandscapeReaderPlayerDock(
                  label: L10n.tr('استمع للسورة', 'Listen to the surah'),
                  onPlay: () => _play(0),
                ),
              Positioned(
                top: top + 74,
                left: 0,
                right: 0,
                child: Center(
                  child: _ZoomHudPill(visible: _showZoomHud, size: size),
                ),
              ),
              if (surah != null)
                Positioned(
                  top: MediaQuery.paddingOf(context).top + 66,
                  left: 16,
                  right: 16,
                  child: ReciterGapBanner(
                    surahs: [surah.n],
                    nameOf: (_) => surah.name,
                  ),
                ),
              if (selected != null && surah != null)
                Positioned.fill(
                  child: AyahPopup(
                    key: ValueKey('pop$selected'),
                    anchor: _ayahTap.at,
                    child: AyahActionBar(
                      surah: surah,
                      a: selected!,
                      onPlay: () => _play(selected! - 1),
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

// ---------- mushaf (604 pages, swipe like the printed mushaf) ----------
