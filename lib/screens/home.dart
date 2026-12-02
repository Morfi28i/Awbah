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

/// Five tabs under a floating liquid-glass bar with a sliding lens.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key, this.initial = 0});
  final int initial;
  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  late int tab = widget.initial;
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
    HapticFeedback.selectionClick();
    _scrollOffset.value = 0.0;
    setState(() => tab = i);
  }

  @override
  Widget build(BuildContext context) {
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
                filter: ImageFilter.blur(sigmaX: 28, sigmaY: 28),
                child: CustomPaint(
                  foregroundPainter: LiquidRimPainter(radius: 999, dark: SK.isDark, accent: true),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 280),
                    height: 66,
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(999),
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: SK.isDark
                            ? [
                                const Color(0xFF434858).withValues(alpha: 0.36),
                                const Color(0xFF282B38).withValues(alpha: 0.27),
                                const Color(0xFF819595).withValues(alpha: 0.22),
                              ]
                            : [
                                Colors.white.withValues(alpha: 0.72),
                                const Color(0xFFF2F7F7).withValues(alpha: 0.62),
                                const Color(0xFFDFECEC).withValues(alpha: 0.56),
                              ],
                        stops: const [0.0, 0.55, 1.0],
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
                            duration: _dockDragging ? Duration.zero : const Duration(milliseconds: 340),
                            curve: Curves.easeOutBack,
                            start: pos + 2,
                            top: 5,
                            width: w - 4,
                            height: 56,
                            child: AnimatedScale(
                              scale: _dockDragging ? 1.06 : 1.0,
                              duration: const Duration(milliseconds: 140),
                              child: const LiquidShimmer(radius: 999, child: LilacGlass(radius: 999, child: SizedBox())),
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
                                      height: 66,
                                      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                                        AnimatedScale(
                                          scale: i == previewTab ? 1.14 : 1.0,
                                          duration: const Duration(milliseconds: 240),
                                          curve: Curves.easeOutBack,
                                          child: Ico(tabs[i].$1, size: 21, color: i == previewTab ? (SK.isDark ? SK.candle : SK.lilac) : SK.text3),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(tabs[i].$2, style: SK.t(11, w: i == previewTab ? FontWeight.w600 : FontWeight.w500, c: i == previewTab ? SK.pearl : SK.text3)),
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
