import '../data/settings.dart';
import 'dart:ui';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../data/l10n.dart';
import '../theme.dart';
import '../widgets/ico.dart';
import '../widgets/living_bg.dart';
import '../widgets/motion.dart';
import 'hisn.dart';
import 'more.dart';
import 'qibla.dart';
import 'quran_screens.dart';
import 'today.dart';
import '../services/haptics.dart';
import '../services/web_routes.dart';

/// Five tabs under a floating liquid-glass bar with a sliding lens.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key, this.initial});
  final int? initial;
  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  late int tab = widget.initial ?? WebRoutes.initialTab ?? Settings.I.startTab;
  double? _dockDrag;
  bool _dockDragging = false;
  final _scrollOffset = ValueNotifier<double>(0.0);
  static List<(String, String)> get tabs => [
        ('today', L10n.tr('اليوم', 'Today')),
        ('quran', L10n.tr('القرآن', 'Qur’an')),
        ('shield', L10n.tr('الأذكار', 'Adhkar')),
        ('qibla', L10n.tr('القبلة', 'Qibla')),
        ('grid', L10n.tr('المزيد', 'More')),
      ];

  @override
  void dispose() {
    _scrollOffset.dispose();
    super.dispose();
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
    WebRoutes.tab(tab);
    WebRoutes.openInitialDeepLink(context);
  }

  @override
  Widget build(BuildContext context) {
    // SK.isDark is a static mirror of the theme: read the Theme here so the dock
    // (and the whole shell) rebuilds when the user / system flips dark ↔ light.
    Theme.of(context);
    final pages = [TodayTab(onGo: go), const QuranTab(), const HisnTab(), const QiblaTab(), const MoreTab()];
    final top = MediaQuery.paddingOf(context).top;
    final bottom = MediaQuery.paddingOf(context).bottom;
    return Scaffold(
      extendBody: true,
      body: Stack(children: [
        // One living sky shared pixel-for-pixel by every tab
        Positioned.fill(
          child: LivingBackground(
            image: 'assets/bg/isha.jpg',
            scrollOffset: _scrollOffset,
            orbAt: top + 124,
          ),
        ),
        Positioned.fill(
          child: _SharedSkyScope(
            scrollOffset: _scrollOffset,
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              switchInCurve: Curves.easeOutCubic,
              transitionBuilder: (c, a) => FadeTransition(opacity: a, child: c),
              child: KeyedSubtree(key: ValueKey(tab), child: pages[tab]),
            ),
          ),
        ),
        // soft scroll-edge fade under the floating bar (kept translucent so sky/content refracts through dock)
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          height: 98 + bottom,
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    SK.bg.withValues(alpha: 0),
                    SK.bg.withValues(alpha: SK.isDark ? 0.36 : 0.28),
                  ],
                  stops: const [0, 0.85],
                ),
              ),
            ),
          ),
        ),
        Positioned(
          left: 14,
          right: 14,
          bottom: 14 + bottom,
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(999),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: SK.isDark ? 0.38 : 0.11),
                  blurRadius: 28,
                  offset: const Offset(0, 10),
                ),
                BoxShadow(
                  color: const Color(0xFF819595).withValues(alpha: SK.isDark ? 0.12 : 0.08),
                  blurRadius: 18,
                  offset: const Offset(0, 2),
                ),
                if (!SK.isDark)
                  BoxShadow(
                    color: Colors.white.withValues(alpha: 0.72),
                    blurRadius: 4,
                    offset: const Offset(0, -1),
                  ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: BackdropFilter(
                enabled: SK.blurScale > 0,
                filter: ImageFilter.blur(sigmaX: 28 * SK.blurScale, sigmaY: 28 * SK.blurScale),
                child: CustomPaint(
                  foregroundPainter: LiquidRimPainter(radius: 999, dark: SK.isDark, accent: true),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 280),
                    height: 58,
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(999),
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        // #navSeg --dock: pearl sheen → slate → near-black (dark) / white → mist (light)
                        colors: SK.isDark
                            ? [
                                const Color(0xFFF2F5F5).withValues(alpha: 0.20),
                                const Color(0xFF485262).withValues(alpha: 0.44),
                                const Color(0xFF0E1018).withValues(alpha: 0.58),
                              ]
                            : [
                                Colors.white.withValues(alpha: 0.72),
                                const Color(0xFFF0F6F6).withValues(alpha: 0.64),
                                const Color(0xFFE8F2F2).withValues(alpha: 0.56),
                              ],
                        stops: const [0.0, 0.48, 1.0],
                      ),
                    ),
                    child: LayoutBuilder(builder: (context, cons) {
                      final w = cons.maxWidth / tabs.length;
                      final maxStart = (cons.maxWidth - w).clamp(0.0, cons.maxWidth);
                      final isRtl = Directionality.of(context) == TextDirection.rtl;
                      final pos = _dockDrag ?? (w * tab);
                      final previewTab = (pos / w).round().clamp(0, tabs.length - 1);

                      void finishDockDrag() {
                        if (!_dockDragging) return;
                        final target = ((_dockDrag ?? w * tab) / w).round().clamp(0, tabs.length - 1);
                        setState(() {
                          _dockDragging = false;
                          _dockDrag = null;
                        });
                        if (target != tab) go(target);
                      }

                      return GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onHorizontalDragStart: (d) {
                          final raw = isRtl ? cons.maxWidth - d.localPosition.dx : d.localPosition.dx;
                          setState(() {
                            _dockDragging = true;
                            _dockDrag = (raw - w / 2).clamp(0.0, maxStart);
                          });
                        },
                        onHorizontalDragUpdate: (d) {
                          final delta = isRtl ? -d.delta.dx : d.delta.dx;
                          setState(() {
                            _dockDrag = ((_dockDrag ?? w * tab) + delta).clamp(0.0, maxStart);
                          });
                        },
                        onHorizontalDragEnd: (_) => finishDockDrag(),
                        onHorizontalDragCancel: finishDockDrag,
                        child: Stack(children: [
                          AnimatedPositionedDirectional(
                            duration: _dockDragging ? Duration.zero : const Duration(milliseconds: 360),
                            curve: _navSegSpring,
                            start: pos + 2,
                            top: 5,
                            width: w - 4,
                            height: 48,
                            child: AnimatedScale(
                              scale: _dockDragging ? 1.06 : 1.0,
                              duration: const Duration(milliseconds: 140),
                              child: LiquidShimmer(radius: 999, child: _DockLens(dragging: _dockDragging)),
                            ),
                          ),
                          Row(children: [
                            for (var i = 0; i < tabs.length; i++)
                              Expanded(
                                child: Semantics(
                                  selected: i == tab,
                                  button: true,
                                  label: tabs[i].$2,
                                  child: InkWell(
                                    borderRadius: BorderRadius.circular(999),
                                    onTap: () => go(i),
                                    child: SizedBox(
                                      height: 58,
                                      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                                        AnimatedScale(
                                          scale: i == previewTab ? 1.14 : 1.0,
                                          duration: const Duration(milliseconds: 240),
                                          curve: Curves.easeOutBack,
                                          child: Ico(tabs[i].$1, size: 20, color: i == previewTab ? (SK.isDark ? SK.candle : SK.lilac) : SK.text3),
                                        ),
                                        if (Settings.I.dockLabels) const SizedBox(height: 2),
                                        if (Settings.I.dockLabels) AnimatedDefaultTextStyle(
                                          duration: const Duration(milliseconds: 200),
                                          style: SK.t(
                                            11,
                                            w: i == previewTab ? FontWeight.w600 : FontWeight.w400,
                                            c: i == previewTab
                                                ? (SK.isDark ? const Color(0xFFF2F5F5) : const Color(0xFF1E2430))
                                                : SK.text3,
                                          ),
                                          child: Text(tabs[i].$2),
                                        ),
                                      ]),
                                    ),
                                  ),
                                ),
                              ),
                          ]),
                        ]),
                      );
                    }),
                  ),
                ),
              ),
            ),
          ),
        ),
      ]),
    );
  }
}

/// The #navSeg lens spring: `cubic-bezier(.22, 1.28, .36, 1)` (a soft overshoot).
const _navSegSpring = Cubic(0.22, 1.28, 0.36, 1);

/// Active dock lens, matching the #navSeg `.lg-lens` reference: translucent
/// white → Sage `#92B8B8` → lavender-slate `#A494DC`, a crisp 1.2px white frame,
/// a luminous top lip, and a soft Sage glow that brightens while dragging.
class _DockLens extends StatelessWidget {
  const _DockLens({required this.dragging});
  final bool dragging;

  @override
  Widget build(BuildContext context) {
    final dark = SK.isDark;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 160),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(999),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: dragging ? 0.48 : (dark ? 0.34 : 0.14)),
            blurRadius: dragging ? 28 : 20,
            offset: Offset(0, dragging ? 10 : 6),
          ),
          BoxShadow(
            color: const Color(0xFF9ACCCC).withValues(alpha: dragging ? 0.42 : 0.24),
            blurRadius: dragging ? 22 : 14,
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(999),
        child: BackdropFilter(
          enabled: SK.blurScale > 0,
          filter: ImageFilter.blur(sigmaX: 22 * SK.blurScale, sigmaY: 22 * SK.blurScale),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(999),
              border: Border.all(
                width: 1.2,
                color: Colors.white.withValues(alpha: dragging ? 0.96 : 0.72),
              ),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: dark
                    ? [
                        Colors.white.withValues(alpha: dragging ? 0.44 : 0.34),
                        const Color(0xFF92B8B8).withValues(alpha: dragging ? 0.42 : 0.34),
                        const Color(0xFFA494DC).withValues(alpha: 0.26),
                      ]
                    : [
                        Colors.white.withValues(alpha: 0.82),
                        const Color(0xFF94BABA).withValues(alpha: 0.38),
                        const Color(0xFFA496DA).withValues(alpha: 0.26),
                      ],
                stops: dark ? const [0.0, 0.55, 1.0] : const [0.0, 0.60, 1.0],
              ),
            ),
            // luminous top lip (inset 0 2px 0 white)
            foregroundDecoration: BoxDecoration(
              borderRadius: BorderRadius.circular(999),
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: const Alignment(0, -0.55),
                colors: [
                  Colors.white.withValues(alpha: dragging ? 0.72 : 0.55),
                  Colors.white.withValues(alpha: 0),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Small frosted Liquid Glass chip used in screen headers.
class HeaderChip extends StatelessWidget {
  const HeaderChip({super.key, required this.child, this.onTap});
  final Widget child;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => PressScale(
        onTap: onTap,
        child: Glass(radius: 999, blur: 20, tint: SK.chipTint, border: SK.glassBorder, padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7), child: child),
      );
}

/// A tab page: living background + sticky header chips + sheet that scrolls up over the art.
class TabPage extends StatefulWidget {
  const TabPage({super.key, required this.image, required this.sheet, this.header, this.sheetTop = 200, this.nearness = 0.25, this.pulse = 0});
  final String image;
  final Widget sheet;
  final Widget? header;
  final double sheetTop;
  final double nearness;
  final int pulse;
  @override
  State<TabPage> createState() => _TabPageState();
}

class _SharedSkyScope extends InheritedWidget {
  const _SharedSkyScope({required this.scrollOffset, required super.child});
  final ValueNotifier<double> scrollOffset;

  static ValueNotifier<double>? of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<_SharedSkyScope>()?.scrollOffset;

  @override
  bool updateShouldNotify(covariant _SharedSkyScope oldWidget) => scrollOffset != oldWidget.scrollOffset;
}

class _TabPageState extends State<TabPage> {
  final sc = ScrollController();
  ValueNotifier<double>? _shared;

  @override
  void initState() {
    super.initState();
    sc.addListener(_sync);
  }

  void _sync() {
    if (_shared != null && sc.hasClients) _shared!.value = sc.offset.clamp(0.0, 500.0);
  }

  @override
  void dispose() {
    sc.removeListener(_sync);
    sc.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    _shared = _SharedSkyScope.of(context);
    return Stack(children: [
      if (_shared == null)
        Positioned.fill(child: LivingBackground(image: widget.image, scroll: sc, nearness: widget.nearness, pulse: widget.pulse, orbAt: top + widget.sheetTop * 0.62)),
      CustomScrollView(controller: sc, physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()), cacheExtent: 800, slivers: [
        SliverToBoxAdapter(child: SizedBox(height: top + widget.sheetTop)),
        SliverToBoxAdapter(child: Sheet(child: widget.sheet)),
        SliverFillRemaining(hasScrollBody: false, child: Container(color: SK.sheetFill)),
      ]),
      if (widget.header != null) Positioned(top: top + 10, left: 16, right: 16, child: widget.header!),
    ]);
  }
}
