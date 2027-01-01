import 'dart:async' show unawaited;

import '../data/settings.dart';

import 'package:material_ui/material_ui.dart';

import '../data/l10n.dart';
import '../theme.dart';
import '../widgets/living_bg.dart';
import '../widgets/ico.dart';
import '../widgets/motion.dart';
import '../widgets/mihrab_dock.dart';
import '../widgets/awbah_transitions.dart';
import 'hisn.dart';
import 'more.dart';
import 'ask_awbah.dart';
import 'quran_screens.dart';
import 'record.dart' show showMuhasabahSheet;
import 'today.dart';
import '../services/haptics.dart';
import '../services/muhasabah.dart';
import '../services/notify.dart';
import '../services/web_fonts.dart';
import '../services/web_routes.dart';

/// Five tabs under a floating liquid-glass bar with a sliding lens.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key, this.initial});
  final int? initial;

  /// T-02: a widget / notification asks for a tab (0 Today · 1 Qur’an ·
  /// 2 Adhkar · 3 Ask AWBAH · 4 More). The Qibla widget's old `tab:3` now
  /// opens [QiblaScreen] instead (see `_route` in main.dart).
  static final tabRequest = ValueNotifier<int?>(null);

  /// T-77: the open tab was tapped again: its page glides back to the top.
  static final toTop = ValueNotifier<int>(0);

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  late int tab = widget.initial ?? WebRoutes.initialTab ?? Settings.I.startTab;
  final _scrollOffset = ValueNotifier<double>(0.0);

  /// T-08 P1: the shared sky publishes itself so the tabs' sheets draw it
  /// blurred instead of capturing the screen (see [SkyFrostSource]).
  final _frost = SkyFrostSource();
  static List<(String, String)> get tabs => [
    ('today', L10n.tr('اليوم', 'Today')),
    ('quran', L10n.tr('القرآن', 'Qur’an')),
    ('shield', L10n.tr('الأذكار', 'Adhkar')),
    ('search', L10n.tr('اسأل أوبة', 'Ask')),
    ('grid', L10n.tr('المزيد', 'More')),
  ];

  @override
  void dispose() {
    HomeShell.tabRequest.removeListener(_onTabRequest);
    Notify.resumeTick.removeListener(_askReflection);
    _scrollOffset.dispose();
    _frost.dispose();
    super.dispose();
  }

  void _onTabRequest() {
    final i = HomeShell.tabRequest.value;
    if (i == null || !mounted) return;
    HomeShell.tabRequest.value = null;
    if (i >= 0 && i < tabs.length && i != tab) go(i);
  }

  /// T-86: once a night, on opening AWBAH after Isha. Never over another page
  /// (the Mushaf, the adhan, a Khushoo session): the card on Today waits there.
  void _askReflection({bool opening = false}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || ModalRoute.of(context)?.isCurrent != true) return;
      if (opening && (Notify.launchPayload?.isNotEmpty ?? false)) return;
      if (Muhasabah.I.takeAutoOpen()) showMuhasabahSheet(context);
    });
  }

  void go(int i) {
    Haptics.selectionClick();
    _scrollOffset.value = 0.0;
    setState(() => tab = i);
    WebRoutes.tab(i);
  }

  @override
  void initState() {
    super.initState();
    HomeShell.tabRequest.addListener(_onTabRequest);
    Notify.resumeTick.addListener(_askReflection);
    // before the reflection asks: it never opens over another page
    WebRoutes.openInitialDeepLink(context);
    _askReflection(opening: true);
    unawaited(WebFonts.rest());
    WidgetsBinding.instance.addPostFrameCallback((_) => _onTabRequest());
    WebRoutes.tab(tab);
  }

  @override
  Widget build(BuildContext context) {
    // SK.isDark is a static mirror of the theme: read the Theme here so the dock
    // (and the whole shell) rebuilds when the user / system flips dark ↔ light.
    Theme.of(context);
    final pages = [
      TodayTab(onGo: go),
      const QuranTab(),
      const HisnTab(),
      const AskAwbahScreen(),
      const MoreTab(),
    ];
    final top = MediaQuery.paddingOf(context).top;
    final bottom = MediaQuery.paddingOf(context).bottom;
    return Scaffold(
      extendBody: true,
      body: Stack(
        children: [
          // One living sky shared pixel-for-pixel by every tab
          Positioned.fill(
            child: LivingBackground(
              image: 'assets/bg/isha.jpg',
              scrollOffset: _scrollOffset,
              orbAt: top + 124,
              frost: _frost,
            ),
          ),
          Positioned.fill(
            child: _SharedSkyScope(
              scrollOffset: _scrollOffset,
              tab: tab,
              child: AnimatedSwitcher(
                // T-26: tabs open through a mihrab arch rising from the dock
                duration: const Duration(milliseconds: 460),
                reverseDuration: const Duration(milliseconds: 220),
                // while a tab is coming in / going out the old page is under
                // the new sheet, so its frost must be the live capture again
                transitionBuilder: (child, a) => _FrostGate(
                  animation: a,
                  source: _frost,
                  child: mihrabTabTransition(child, a),
                ),
                child: KeyedSubtree(key: ValueKey(tab), child: pages[tab]),
              ),
            ),
          ),
          // T-77: the page dissolves before it reaches the bar, so no line of
          // text is ever cut by the orb, the labels or the phone's buttons
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: 132 + bottom,
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      SK.bg.withValues(alpha: 0),
                      SK.bg.withValues(alpha: 0.62),
                      SK.bg.withValues(alpha: 0.93),
                      SK.bg.withValues(alpha: 0.98),
                    ],
                    stops: const [0, 0.32, 0.62, 1],
                  ),
                ),
              ),
            ),
          ),
          // T-26: AWBAH's own Mihrab Dock (Today rises in the centre arch — user's choice).
          Positioned(
            left: 14,
            right: 14,
            bottom: 10 + bottom,
            child: MihrabDock(
              tabs: tabs,
              current: tab,
              centre: 0,
              labels: Settings.I.dockLabels,
              onTap: (i) {
                if (i != tab) {
                  go(i);
                } else {
                  Haptics.selectionClick();
                  HomeShell.toTop.value++;
                }
              },
            ),
          ),
        ],
      ),
    );
  }
}

class HeaderChip extends StatelessWidget {
  const HeaderChip({super.key, required this.child, this.onTap, this.label});

  /// The round «back» every pushed page starts with.
  HeaderChip.back(BuildContext context, {super.key})
    : child = const Ico('back', size: 18),
      label = L10n.tr('رجوع', 'Back'),
      onTap = (() => Navigator.pop(context));
  final Widget child;
  final VoidCallback? onTap;

  /// Spoken name, for a chip that is only an icon.
  final String? label;
  @override
  Widget build(BuildContext context) => PressScale(
    onTap: onTap,
    label: label,
    child: Glass(
      radius: 999,
      blur: 20,
      tint: SK.chipTint,
      border: SK.glassBorder,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      // 40 px at least: a thumb has to find it
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 26, minWidth: 20),
        child: Center(widthFactor: 1, heightFactor: 1, child: child),
      ),
    ),
  );
}

/// A tab page: living background + sticky header chips + sheet that scrolls up over the art.
class TabPage extends StatefulWidget {
  const TabPage({
    super.key,
    required this.image,
    required this.sheet,
    this.header,
    this.sheetTop = 200,
    this.nearness = 0.25,
    this.pulse = 0,
  });
  final String image;
  final Widget sheet;
  final Widget? header;
  final double sheetTop;
  final double nearness;
  final int pulse;
  @override
  State<TabPage> createState() => _TabPageState();
}

/// Hands the sky's [SkyFrostSource] to a tab only while it is fully settled.
class _FrostGate extends StatefulWidget {
  const _FrostGate({
    required this.animation,
    required this.source,
    required this.child,
  });
  final Animation<double> animation;
  final SkyFrostSource source;
  final Widget child;

  @override
  State<_FrostGate> createState() => _FrostGateState();
}

class _FrostGateState extends State<_FrostGate> {
  @override
  void initState() {
    super.initState();
    widget.animation.addStatusListener(_onStatus);
  }

  @override
  void didUpdateWidget(_FrostGate old) {
    super.didUpdateWidget(old);
    if (old.animation != widget.animation) {
      old.animation.removeStatusListener(_onStatus);
      widget.animation.addStatusListener(_onStatus);
    }
  }

  @override
  void dispose() {
    widget.animation.removeStatusListener(_onStatus);
    super.dispose();
  }

  void _onStatus(AnimationStatus _) => setState(() {});

  @override
  Widget build(BuildContext context) => SkyFrostScope(
    source: widget.animation.isCompleted ? widget.source : null,
    child: widget.child,
  );
}

class _SharedSkyScope extends InheritedWidget {
  const _SharedSkyScope({
    required this.scrollOffset,
    required this.tab,
    required super.child,
  });
  final ValueNotifier<double> scrollOffset;
  final int tab;

  static ValueNotifier<double>? of(BuildContext context) => context
      .dependOnInheritedWidgetOfExactType<_SharedSkyScope>()
      ?.scrollOffset;

  @override
  bool updateShouldNotify(covariant _SharedSkyScope oldWidget) =>
      scrollOffset != oldWidget.scrollOffset;
}

class _TabPageState extends State<TabPage> {
  /// Where each tab was left (this run of the app only): switching tabs and
  /// coming back finds the page where it was.
  static final _left = <int, double>{};

  /// This page's tab, or null outside the home shell.
  late final int? _tab = context
      .getInheritedWidgetOfExactType<_SharedSkyScope>()
      ?.tab;
  late final sc = ScrollController(initialScrollOffset: _left[_tab] ?? 0);
  ValueNotifier<double>? _shared;

  // T-08: while the sheet is far below the header, everything under the
  // header pills is sky only — exactly what the sheet's frost captures a
  // moment earlier. So the pills reuse that capture (one full-screen copy
  // less per frame on the GPU). Once the sheet nears them they take their
  // own capture again, so the sheet still refracts through them.
  final _sheetKey = BackdropKey(), _ownKey = BackdropKey();

  /// Used only when this page paints its own sky (not inside HomeShell).
  final _ownFrost = SkyFrostSource();
  late final _shareCapture = ValueNotifier(_farBelow(0));
  final _headerBox = GlobalKey();

  /// Sheet top (on screen) clears the header's bottom by more than the pills'
  /// blur reach (3 × sigma 22 = 66 px) plus a margin.
  bool _farBelow(double offset) {
    final headerH = _headerBox.currentContext?.size?.height ?? 64;
    return widget.sheetTop - offset > 10 + headerH + 66 + 8;
  }

  @override
  void initState() {
    super.initState();
    sc.addListener(_sync);
    if (_tab != null) HomeShell.toTop.addListener(_toTop);
    // re-check once the header has its real height
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _shareCapture.value = _farBelow(sc.hasClients ? sc.offset : 0);
        _sync();
      }
    });
  }

  void _toTop() {
    if (!sc.hasClients || sc.offset <= 0) return;
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      sc.jumpTo(0);
      return;
    }
    sc.animateTo(
      0,
      duration: const Duration(milliseconds: 520),
      curve: Curves.easeOutCubic,
    );
  }

  void _sync() {
    if (!sc.hasClients) return;
    if (_tab != null) _left[_tab] = sc.offset;
    if (_shared != null) _shared!.value = sc.offset.clamp(0.0, 500.0);
    _shareCapture.value = _farBelow(sc.offset);
  }

  @override
  void dispose() {
    HomeShell.toTop.removeListener(_toTop);
    sc.removeListener(_sync);
    sc.dispose();
    _shareCapture.dispose();
    _ownFrost.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    _shared = _SharedSkyScope.of(context);
    return Stack(
      children: [
        if (_shared == null)
          Positioned.fill(
            child: LivingBackground(
              image: widget.image,
              scroll: sc,
              nearness: widget.nearness,
              pulse: widget.pulse,
              orbAt: top + widget.sheetTop * 0.62,
              frost: _ownFrost,
            ),
          ),
        CustomScrollView(
          controller: sc,
          physics: const BouncingScrollPhysics(
            parent: AlwaysScrollableScrollPhysics(),
          ),
          scrollCacheExtent: const ScrollCacheExtent.pixels(800),
          slivers: [
            SliverToBoxAdapter(child: SizedBox(height: top + widget.sheetTop)),
            SliverToBoxAdapter(
              child: _shared == null
                  ? SkyFrostScope(
                      source: _ownFrost,
                      child: Sheet(backdropKey: _sheetKey, child: widget.sheet),
                    )
                  : Sheet(backdropKey: _sheetKey, child: widget.sheet),
            ),
            SliverFillRemaining(
              hasScrollBody: false,
              child: Container(color: SK.sheetFill),
            ),
          ],
        ),
        // Once the sheet slides up to the header, fade a sky-coloured veil in
        // behind the pills so scrolled text never shows through between them.
        // A plain gradient (no BackdropFilter): costs nothing on the GPU.
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          height: widget.header != null ? top + 10 + 64 + 22 : top + 18,
          child: IgnorePointer(
            child: AnimatedBuilder(
              animation: sc,
              builder: (_, child) {
                final o = sc.hasClients ? sc.offset : 0.0;
                final t =
                    ((o -
                                (widget.sheetTop -
                                    (widget.header != null ? 96 : 8))) /
                            48)
                        .clamp(0.0, 1.0);
                return t == 0
                    ? const SizedBox.shrink()
                    : Opacity(opacity: t, child: child);
              },
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    stops: const [0, .72, 1],
                    colors: [
                      SK.bg,
                      SK.bg.withValues(alpha: .94),
                      SK.bg.withValues(alpha: 0),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        if (widget.header != null)
          Positioned(
            top: top + 10,
            left: 16,
            right: 16,
            // T-08: the header's glass pills sit side by side (no overlap, and
            // nothing is painted under one between them), so they can share
            // ONE screen capture instead of each snapshotting the screen —
            // pixel-identical, one full-screen copy less per frame.
            child: ValueListenableBuilder<bool>(
              valueListenable: _shareCapture,
              builder: (_, share, header) => BackdropGroup(
                backdropKey: share && !SK.debugNoCaptureShare
                    ? _sheetKey
                    : _ownKey,
                child: header!,
              ),
              child: KeyedSubtree(key: _headerBox, child: widget.header!),
            ),
          ),
      ],
    );
  }
}
