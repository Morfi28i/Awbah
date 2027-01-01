part of '../quran_reader.dart';

/// Formal symmetrical Liquid Glass top bar with centered Surah title, Juz/Page subtitle, and crisp glass action pills.
class ReaderTopBar extends StatelessWidget {
  const ReaderTopBar({
    super.key,
    required this.title,
    required this.subtitle,
    required this.actions,
  });
  final String title;
  final String subtitle;
  final List<Widget> actions;
  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    // a phone under 400 wide: closer icons, so the surah's name keeps its room
    final tight = readerTight(context);
    final gap = tight ? 2.0 : 6.0;
    return Container(
      padding: EdgeInsets.fromLTRB(12, top + 10, 12, 8),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            SK.bg,
            SK.bg.withValues(alpha: 0.92),
            SK.bg.withValues(alpha: 0.0),
          ],
          stops: const [0.0, 0.72, 1.0],
        ),
      ),
      child: Glass(
        radius: 22,
        blur: 18,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
        child: Row(
          children: [
            PressScale(
              scale: 0.92,
              label: L10n.tr('رجوع', 'Back'),
              onTap: () => Navigator.pop(context),
              child: Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: SK.surfaceSoft,
                  border: Border.all(color: SK.glassBorder),
                ),
                child: const Center(child: Ico('back', size: 18)),
              ),
            ),
            SizedBox(width: gap + 2),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      title,
                      maxLines: 1,
                      style: SK.t(16, w: FontWeight.w600),
                    ),
                  ),
                  if (subtitle.isNotEmpty) ...[
                    const SizedBox(height: 1),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        subtitle,
                        maxLines: 1,
                        style: SK.t(11, c: SK.candle),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            SizedBox(width: gap),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var i = 0; i < actions.length; i++) ...[
                  if (i > 0) SizedBox(width: gap),
                  actions[i],
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Whether the reader's bar has to save room (a small phone, or big text).
bool readerTight(BuildContext context) =>
    MediaQuery.sizeOf(context).width < 400 ||
    MediaQuery.textScalerOf(context).scale(1) > 1.25;

/// «خصصها»: the words where they fit, the sliders icon where they don't.
class _CustomizeButton extends StatelessWidget {
  const _CustomizeButton(this.onTap);
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => readerTight(context)
      ? BarIcon(
          'sliders',
          tip: L10n.tr('خصصها', 'Customize'),
          color: SK.candle,
          onTap: onTap,
        )
      : LiquidGlassPill(
          label: L10n.tr('خصصها', 'Customize'),
          selected: false,
          accentOutline: true,
          fontSize: 11,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          onTap: onTap,
        );
}

class BarIcon extends StatelessWidget {
  const BarIcon(
    this.icon, {
    super.key,
    required this.onTap,
    this.tip,
    this.color,
    this.child,
  });
  final String icon;
  final VoidCallback? onTap;
  final String? tip;
  final Color? color;
  final Widget? child;
  @override
  Widget build(BuildContext context) {
    final btn = PressScale(
      scale: 0.92,
      onTap: onTap,
      child: Container(
        width: readerTight(context) ? 35 : 38,
        height: 38,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: SK.surfaceSoft,
          border: Border.all(color: SK.glassBorder),
        ),
        child: Center(
          child: child ?? Ico(icon, size: 18, color: color ?? SK.pearl),
        ),
      ),
    );
    return tip == null ? btn : Tooltip(message: tip!, child: btn);
  }
}

({Color paper, Color ink, Color accent}) _mushafPalette(String theme) {
  switch (theme) {
    case 'cream':
      return (
        paper: const Color(0xFFF8F2E4),
        ink: const Color(0xFF231B12),
        accent: const Color(0xFF9C6D24),
      );
    case 'night':
      return (
        paper: Tone.obsidian,
        ink: Tone.shell,
        accent: const Color(0xFFD6AE68),
      );
    case 'sage':
      return (
        paper: Tone.shell,
        ink: Tone.slab,
        accent: const Color(0xFF2D7057),
      );
    case 'sepia':
      return (
        paper: const Color(0xFFEFE4CF),
        ink: const Color(0xFF2B2014),
        accent: const Color(0xFF8B5E27),
      );
    default:
      final dark = SK.isDark;
      return (
        paper: dark ? Tone.obsidian : Tone.porcelain,
        ink: SK.pearl,
        accent: SK.candle,
      );
  }
}

/// Streamlined, pro-grade «خصصها» customization sheet for Mushaf paper theme, script,
/// font size, line spacing, natural Mushaf page mode, and automatic Khushoo mode.
Future<void> showSizeSheet(
  BuildContext context,
  double value,
  double min,
  double max,
  ValueChanged<double> onChanged, {
  required bool mushafLayout,
  required ValueChanged<bool> onLayoutSelected,
}) => showModalBottomSheet(
  context: context,
  isScrollControlled: true,
  backgroundColor: Colors.transparent,
  builder: (_) {
    var v = value.clamp(min, max);
    var font = Settings.I.quranFont;
    var paper = Settings.I.quranPaperTheme;
    var lineH = Settings.I.quranLineHeight;
    var autoKhushoo = Settings.I.autoKhushoo;
    final themes = <(String id, String ar, String en, Color dot)>[
      ('auto', 'تلقائي', 'Auto', SK.isDark ? Tone.coal : Tone.porcelain),
      ('cream', 'كريمي', 'Cream', const Color(0xFFF8F2E4)),
      ('night', 'ليلي', 'Night', Tone.obsidian),
      ('sage', 'هادئ', 'Sage', Tone.shell),
      ('sepia', 'عتيق', 'Sepia', const Color(0xFFEFE4CF)),
    ];
    final spacings = <(double h, String ar, String en)>[
      (1.78, 'مدمج', 'Compact'),
      (2.05, 'متوازن', 'Balanced'),
      (2.35, 'مريح', 'Spacious'),
    ];
    return StatefulBuilder(
      builder: (ctx, set) {
        final pal = _mushafPalette(paper);
        return ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * 0.88,
          ),
          child: Sheet(
            padding: const EdgeInsets.fromLTRB(18, 10, 18, 28),
            child: Flexible(
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Ico('sliders', size: 18, color: SK.candle),
                        const SizedBox(width: 8),
                        Text(
                          L10n.tr('خصصها · المصحف', 'Customize · Mushaf'),
                          style: SK.t(18, w: FontWeight.w600),
                        ),
                        const Spacer(),
                        IconButton(
                          tooltip: L10n.tr('إغلاق', 'Close'),
                          onPressed: () => Navigator.pop(ctx),
                          icon: Ico('close', size: 17, color: SK.text3),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 14,
                      ),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(20),
                        color: pal.paper,
                        border: Border.all(
                          color: pal.accent.withValues(alpha: 0.42),
                        ),
                      ),
                      child: Column(
                        children: [
                          Text(
                            SK.mushafShortName(font),
                            style: SK.t(11, w: FontWeight.w600, c: pal.accent),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '﴿ ٱلۡحَمۡدُ لِلَّهِ رَبِّ ٱلۡعَٰلَمِينَ ﴾',
                            textAlign: TextAlign.center,
                            textDirection: TextDirection.rtl,
                            style: SK.q(
                              v,
                              font:
                                  font == 'Shamarly' &&
                                      ShamarlyFonts.isLoaded(1)
                                  ? ShamarlyFonts.family(1)
                                  : font,
                              c: pal.ink,
                              h: lineH,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      L10n.tr('ثيم ورق المصحف', 'Mushaf paper theme'),
                      style: SK.t(12.5, w: FontWeight.w600, c: SK.text2),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        for (final (id, ar, en, dot) in themes)
                          Expanded(
                            child: Semantics(
                              button: true,
                              child: GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTap: () {
                                  Haptics.selectionClick();
                                  set(() => paper = id);
                                  Settings.I.quranPaperTheme = id;
                                  Settings.I.save();
                                },
                                child: Column(
                                  children: [
                                    AnimatedContainer(
                                      duration: const Duration(
                                        milliseconds: 180,
                                      ),
                                      width: 38,
                                      height: 38,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: dot,
                                        border: Border.all(
                                          color: paper == id
                                              ? SK.candle
                                              : SK.glassBorder,
                                          width: paper == id ? 2.4 : 1.0,
                                        ),
                                      ),
                                      child: paper == id
                                          ? Center(
                                              child: Ico(
                                                'check',
                                                size: 16,
                                                color:
                                                    id == 'night' ||
                                                        (id == 'auto' &&
                                                            SK.isDark)
                                                    ? Colors.white
                                                    : Tone.slab,
                                              ),
                                            )
                                          : null,
                                    ),
                                    const SizedBox(height: 5),
                                    Text(
                                      L10n.tr(ar, en),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: SK.t(
                                        10.5,
                                        w: paper == id
                                            ? FontWeight.w700
                                            : FontWeight.w400,
                                        c: paper == id ? SK.candle : SK.text3,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Text(
                      L10n.tr('ترتيب الصفحات والتركيز', 'Page layout & focus'),
                      style: SK.t(12.5, w: FontWeight.w600, c: SK.text2),
                    ),
                    const SizedBox(height: 7),
                    LiquidGlassSegment(
                      labels: [
                        L10n.tr('صفحات المصحف الطبيعي', 'Printed Mushaf pages'),
                        L10n.tr('سورة متصلة', 'Continuous surah'),
                      ],
                      selected: mushafLayout ? 0 : 1,
                      height: 38,
                      radius: 14,
                      onChanged: (idx) {
                        final wantMushaf = idx == 0;
                        Settings.I.quranMushafMode = wantMushaf;
                        Settings.I.save();
                        if (wantMushaf != mushafLayout) {
                          Navigator.pop(ctx);
                          onLayoutSelected(wantMushaf);
                        }
                      },
                    ),
                    const SizedBox(height: 8),
                    LiquidGlassOptionGroup(
                      radius: 16,
                      children: [
                        MergeSemantics(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(minHeight: 50),
                            child: Row(
                              children: [
                                Ico('khushoo', size: 17, color: SK.candle),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    L10n.tr(
                                      'وضع الخشوع التلقائي عند الفتح',
                                      'Auto-enter Khushoo focus mode',
                                    ),
                                    style: SK.t(13, w: FontWeight.w500),
                                  ),
                                ),
                                Switch(
                                  value: autoKhushoo,
                                  onChanged: (x) {
                                    Haptics.selectionClick();
                                    set(() => autoKhushoo = x);
                                    Settings.I.autoKhushoo = x;
                                    Settings.I.save();
                                  },
                                  activeTrackColor: SK.lilacDeep,
                                  activeThumbColor: Colors.white,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Text(
                          L10n.tr('الحجم والتباعد', 'Size & spacing'),
                          style: SK.t(12.5, w: FontWeight.w600, c: SK.text2),
                        ),
                        const Spacer(),
                        Text(
                          L10n.tr(
                            '${arabicDigits(v.round())} pt',
                            '${v.round()} pt',
                          ),
                          style: SK.t(11.5, c: SK.candle, w: FontWeight.w600),
                        ),
                      ],
                    ),
                    Row(
                      children: [
                        Text(L10n.tr('أ', 'A'), style: SK.t(13, c: SK.text3)),
                        Expanded(
                          child: Slider(
                            value: v,
                            min: min,
                            max: max,
                            divisions: ((max - min) / 2).round(),
                            activeColor: SK.candle,
                            inactiveColor: SK.glassBorder,
                            onChanged: (x) {
                              set(() => v = x);
                              onChanged(x);
                            },
                          ),
                        ),
                        Text(L10n.tr('أ', 'A'), style: SK.t(21, c: SK.text3)),
                      ],
                    ),
                    Row(
                      children: [
                        for (var i = 0; i < spacings.length; i++) ...[
                          if (i > 0) const SizedBox(width: 8),
                          Expanded(
                            child: Semantics(
                              button: true,
                              child: GestureDetector(
                                onTap: () {
                                  Haptics.selectionClick();
                                  final hVal = spacings[i].$1;
                                  set(() => lineH = hVal);
                                  Settings.I.quranLineHeight = hVal;
                                  Settings.I.save();
                                },
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 160),
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 8,
                                  ),
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(12),
                                    color: (lineH - spacings[i].$1).abs() < 0.12
                                        ? SK.candle.withValues(alpha: 0.16)
                                        : SK.surfaceSoft,
                                    border: Border.all(
                                      color:
                                          (lineH - spacings[i].$1).abs() < 0.12
                                          ? SK.candle.withValues(alpha: 0.6)
                                          : SK.glassBorder,
                                    ),
                                  ),
                                  child: Text(
                                    L10n.tr(spacings[i].$2, spacings[i].$3),
                                    textAlign: TextAlign.center,
                                    style: SK.t(
                                      11.5,
                                      w: (lineH - spacings[i].$1).abs() < 0.12
                                          ? FontWeight.w700
                                          : FontWeight.w400,
                                      c: (lineH - spacings[i].$1).abs() < 0.12
                                          ? SK.candle
                                          : SK.text2,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 14),
                    Text(
                      L10n.tr('خطوط المصحف والطبعات', 'Mushaf script'),
                      style: SK.t(12.5, w: FontWeight.w600, c: SK.text2),
                    ),
                    const SizedBox(height: 8),
                    LiquidGlassOptionGroup(
                      radius: 20,
                      children: [
                        for (final (id, name, note) in SK.quranFonts)
                          Semantics(
                            button: true,
                            child: InkWell(
                              borderRadius: BorderRadius.circular(14),
                              onTap: () async {
                                Haptics.selectionClick();
                                set(() => font = id);
                                Settings.I.quranFont = id;
                                Settings.I.save();
                                if (id == 'Shamarly' &&
                                    await ShamarlyFonts.loadPage(1) &&
                                    context.mounted) {
                                  set(() {});
                                }
                              },
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 180),
                                margin: const EdgeInsets.symmetric(vertical: 2),
                                padding: const EdgeInsets.symmetric(
                                  vertical: 9,
                                  horizontal: 10,
                                ),
                                decoration: BoxDecoration(
                                  color: font == id
                                      ? SK.candle.withValues(alpha: 0.15)
                                      : Colors.transparent,
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: font == id
                                        ? SK.candle.withValues(alpha: 0.85)
                                        : SK.glassBorder.withValues(
                                            alpha: 0.45,
                                          ),
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            L10n.isEn
                                                ? SK.mushafShortName(id)
                                                : name,
                                            style: SK.t(
                                              13.5,
                                              w: font == id
                                                  ? FontWeight.w700
                                                  : FontWeight.w500,
                                              c: font == id
                                                  ? SK.candle
                                                  : SK.pearl,
                                            ),
                                          ),
                                          Text(
                                            SK.mushafNote(id, note),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: SK.t(10.5, c: SK.text3),
                                          ),
                                        ],
                                      ),
                                    ),
                                    if (font == id)
                                      Ico('check', size: 16, color: SK.candle),
                                  ],
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  },
);

void _confirmReadPosition(BuildContext context, int s, int a) {
  ReadMark.save(s, a);
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        duration: const Duration(milliseconds: 1400),
        backgroundColor: SK.plum,
        content: Text(
          L10n.tr(
            'تم حفظ موضع القراءة · الآية ${arabicDigits(a)}',
            'Reading position saved · Ayah $a',
          ),
          style: SK.t(13),
        ),
      ),
    );
}
