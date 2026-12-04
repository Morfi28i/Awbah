import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../theme.dart';
import 'ico.dart';
import 'motion.dart';
import '../services/haptics.dart';

/// Share an ayah OR an entire Mushaf page either as an ornamental image matching Sakina's
/// Emerald & Gold visual tone (Dark / Light / Midnight Gold) OR as clean plain text.
Future<void> showQuranShareSheet(
  BuildContext context, {
  required String title,
  required String text,
  String subtitle = '',
  bool isFullPage = false,
}) =>
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _QuranShareSheet(title: title, text: text, subtitle: subtitle, isFullPage: isFullPage),
    );

class _QuranShareSheet extends StatefulWidget {
  const _QuranShareSheet({required this.title, required this.text, required this.subtitle, required this.isFullPage});
  final String title;
  final String text;
  final String subtitle;
  final bool isFullPage;

  @override
  State<_QuranShareSheet> createState() => _QuranShareSheetState();
}

enum _CardTone { app, emerald, ivory, midnight, sky }

class _QuranShareSheetState extends State<_QuranShareSheet> {
  final _key = GlobalKey();
  bool asImage = true;
  _CardTone tone = _CardTone.app;
  bool busy = false;

  // Card customization (live preview = the exported PNG)
  String? font; // null = the reader's Mushaf font
  double scale = 1.0; // text size multiplier
  bool justify = false;
  double? ratio; // null = fit the verses; else width / height
  bool showHeader = true;
  bool showOrnaments = true;
  bool showBrand = true;

  Widget _chip(String label, bool on, VoidCallback onTap) => LiquidGlassPill(
    label: label,
    selected: on,
    fontSize: 12,
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
    onTap: () {
      Haptics.selectionClick();
      setState(onTap);
    },
  );

  Widget _row(String title, List<Widget> chips) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text(title, style: SK.t(12, c: SK.text3)),
      const SizedBox(height: 6),
      Wrap(spacing: 6, runSpacing: 6, children: chips),
    ]),
  );

  (Color bg1, Color bg2, Color fg, Color accent, Color border) _palette() {
    final effective = tone == _CardTone.app ? (SK.isDark ? _CardTone.emerald : _CardTone.ivory) : tone;
    return switch (effective) {
      _CardTone.emerald => (const Color(0xFF363946), const Color(0xFF000000), const Color(0xFFF2F5F5), const Color(0xFF819595), const Color(0x66696773)),
      _CardTone.ivory => (const Color(0xFFF7F9F9), const Color(0xFFE5ECEC), const Color(0xFF181A20), const Color(0xFF4F6666), const Color(0x4D696773)),
      _CardTone.midnight => (const Color(0xFF1C1E26), const Color(0xFF000000), const Color(0xFFE8EEEE), const Color(0xFF819595), const Color(0x59819595)),
      _CardTone.sky => (const Color(0xFF1A1C24), const Color(0xFF000000), const Color(0xFFF2F5F5), const Color(0xFFAEC0C0), const Color(0x59AEC0C0)),
      _CardTone.app => (const Color(0xFF363946), const Color(0xFF000000), const Color(0xFFF2F5F5), const Color(0xFF819595), const Color(0x66696773)),
    };
  }

  Future<void> _share() async {
    if (busy) return;
    Haptics.mediumImpact();
    if (!asImage) {
      final header = widget.subtitle.isEmpty ? widget.title : '${widget.title} · ${widget.subtitle}';
      await SharePlus.instance.share(ShareParams(text: '${widget.text}\n\n— $header · تطبيق أوبة'));
      if (mounted) Navigator.pop(context);
      return;
    }
    setState(() => busy = true);
    try {
      await Future<void>.delayed(const Duration(milliseconds: 60));
      final boundary = _key.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary == null) return;
      final img = await boundary.toImage(pixelRatio: 3.0);
      final data = await img.toByteData(format: ui.ImageByteFormat.png);
      if (data == null) return;
      final dir = await getTemporaryDirectory();
      final f = File('${dir.path}/awbah_quran_${DateTime.now().millisecondsSinceEpoch}.png');
      await f.writeAsBytes(data.buffer.asUint8List());
      await SharePlus.instance.share(ShareParams(files: [XFile(f.path)], text: '${widget.title} · أوبة'));
      if (mounted) Navigator.pop(context);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(backgroundColor: SK.plum, content: Text('تعذّر حفظ الصورة، جرّب المشاركة كنص', style: SK.t(13))));
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  /// In a fixed ratio the verses shrink to the space left (never overflow).
  Widget _fit(Widget text) => ratio == null
      ? text
      : Flexible(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: SizedBox(width: 296, child: text),
          ),
        );

  /// Fixed share ratios scale the text down to fit (FittedBox) instead of clipping.
  Widget _ratioBox(Widget card) {
    final r = ratio;
    if (r == null) return card;
    return AspectRatio(
      aspectRatio: r,
      child: FittedBox(
        fit: BoxFit.contain,
        child: SizedBox(width: 340, height: 340 / r, child: card),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final (bg1, bg2, fg, accent, border) = _palette();
    final fontSize = (widget.isFullPage ? 16.5 : (widget.text.length > 220 ? 19.0 : 23.0)) * scale;

    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.90),
      child: Sheet(
        padding: const EdgeInsets.fromLTRB(18, 10, 18, 28),
        child: Flexible(
          child: SingleChildScrollView(
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Row(children: [
                Text(widget.isFullPage ? 'مشاركة الصفحة' : 'مشاركة الآية', style: SK.t(21, w: FontWeight.w400)),
                const Spacer(),
                IconButton(onPressed: () => Navigator.pop(context), icon: Ico('close', size: 18, color: SK.text3)),
              ]),
              const SizedBox(height: 10),
              // Mode toggle: Image vs Plain Text
              LiquidGlassSegment(
                labels: const ['صورة بتون التطبيق', 'نص بس'],
                selected: asImage ? 0 : 1,
                height: 38,
                radius: 16,
                fontSize: 13,
                onChanged: (i) {
                  Haptics.selectionClick();
                  setState(() => asImage = i == 0);
                },
              ),
              const SizedBox(height: 12),
              if (asImage) ...[
                // Card tone chips
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final (t, lbl) in [
                      (_CardTone.app, 'تون التطبيق'),
                      (_CardTone.emerald, 'داكن ضبابي'),
                      (_CardTone.ivory, 'عاجي فاتح'),
                      (_CardTone.midnight, 'ليلي هادئ'),
                      (_CardTone.sky, 'سماء أوبة'),
                    ])
                      LiquidGlassPill(
                        label: lbl,
                        selected: tone == t,
                        fontSize: 12,
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        onTap: () {
                          Haptics.selectionClick();
                          setState(() => tone = t);
                        },
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                _row('الخط', [
                  _chip('خط المصحف', font == null, () => font = null),
                  for (final f in SK.quranFonts.where((f) => f.$1 != 'Shamarly'))
                    _chip(SK.mushafShortName(f.$1), font == f.$1, () => font = f.$1),
                ]),
                _row('الحجم والمحاذاة', [
                  _chip('أصغر', false, () => scale = (scale - 0.1).clamp(0.7, 1.6)),
                  _chip('${(scale * 100).round()}٪', true, () => scale = 1.0),
                  _chip('أكبر', false, () => scale = (scale + 0.1).clamp(0.7, 1.6)),
                  _chip('توسيط', !justify, () => justify = false),
                  _chip('ضبط الأطراف', justify, () => justify = true),
                ]),
                _row('المقاس', [
                  _chip('تلقائي', ratio == null, () => ratio = null),
                  _chip('مربع ١:١', ratio == 1, () => ratio = 1),
                  _chip('بوست ٤:٥', ratio == 0.8, () => ratio = 0.8),
                  _chip('ستوري ٩:١٦', ratio == 9 / 16, () => ratio = 9 / 16),
                ]),
                _row('إظهار', [
                  _chip('اسم السورة والآية', showHeader, () => showHeader = !showHeader),
                  _chip('الزخارف', showOrnaments, () => showOrnaments = !showOrnaments),
                  _chip('علامة أوبة', showBrand, () => showBrand = !showBrand),
                ]),
                const SizedBox(height: 4),
                // Live rendered card captured into PNG
                RepaintBoundary(
                  key: _key,
                  child: _ratioBox(Container(
                    padding: const EdgeInsets.fromLTRB(22, 24, 22, 20),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(28),
                      gradient: LinearGradient(begin: Alignment.topRight, end: Alignment.bottomLeft, colors: [bg1, bg2]),
                      // «سماء أوبة»: the app's night sky behind the verses, dimmed for legibility.
                      image: tone == _CardTone.sky
                          ? const DecorationImage(
                              image: AssetImage('assets/bg/isha.jpg'),
                              fit: BoxFit.cover,
                              colorFilter: ColorFilter.mode(Color(0x8C000000), BlendMode.darken),
                            )
                          : null,
                      border: Border.all(color: border, width: 1.4),
                    ),
                    child: Stack(children: [
                      if (showOrnaments) ...[
                        Positioned(
                          left: -34,
                          top: -34,
                          child: IslamicFiligree(size: 130, color: accent, opacity: 0.10, rotate: false),
                        ),
                        Positioned(
                          right: -34,
                          bottom: -34,
                          child: IslamicFiligree(size: 110, color: accent, opacity: 0.08, rotate: false),
                        ),
                      ],
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        mainAxisAlignment: ratio == null ? MainAxisAlignment.start : MainAxisAlignment.center,
                        mainAxisSize: ratio == null ? MainAxisSize.min : MainAxisSize.max,
                        children: [
                        if (showHeader) Row(children: [
                          Container(width: 24, height: 1, color: accent.withValues(alpha: 0.5)),
                          const SizedBox(width: 8),
                          Text(widget.title, style: SK.t(13.5, w: FontWeight.w600, c: accent)),
                          if (widget.subtitle.isNotEmpty) ...[
                            const SizedBox(width: 6),
                            Text('· ${widget.subtitle}', style: SK.t(11.5, c: fg.withValues(alpha: 0.65))),
                          ],
                          const Spacer(),
                          Container(width: 8, height: 8, decoration: BoxDecoration(shape: BoxShape.circle, color: accent)),
                        ]),
                        if (showHeader) const SizedBox(height: 16),
                        _fit(Text(
                          widget.isFullPage ? widget.text : '﴿ ${widget.text} ﴾',
                          textAlign: (widget.isFullPage || justify) ? TextAlign.justify : TextAlign.center,
                          textDirection: TextDirection.rtl,
                          style: SK.q(fontSize, c: fg, h: widget.isFullPage ? 1.95 : 2.15, font: font),
                        )),
                        if (showBrand) ...[
                          const SizedBox(height: 18),
                          Container(height: 1, color: border.withValues(alpha: 0.5)),
                          const SizedBox(height: 10),
                          Row(children: [
                            Text('أَوْبَة · AWBAH', style: SK.t(11.5, w: FontWeight.w500, c: accent)),
                            const Spacer(),
                            if (widget.subtitle.isNotEmpty && !showHeader)
                              Text(widget.title, style: SK.t(10.5, c: fg.withValues(alpha: 0.55))),
                          ]),
                        ],
                      ]),
                    ]),
                  )),
                ),
              ] else ...[
                Glass(
                  radius: 20,
                  padding: const EdgeInsets.all(16),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    Text(widget.text, textDirection: TextDirection.rtl, textAlign: TextAlign.justify, style: SK.q(18, h: 1.95)),
                    const SizedBox(height: 10),
                    Text('— ${widget.title}${widget.subtitle.isEmpty ? '' : ' · ${widget.subtitle}'}', style: SK.t(12, c: SK.candle)),
                  ]),
                ),
              ],
              const SizedBox(height: 16),
              Row(children: [
                if (!asImage) ...[
                  Expanded(
                    child: GlassButton('نسخ النص', onTap: () async {
                      await Clipboard.setData(ClipboardData(text: '${widget.text}\n[${widget.title}]'));
                      if (context.mounted) {
                        Navigator.pop(context);
                        ScaffoldMessenger.of(context).showSnackBar(SnackBar(backgroundColor: SK.plum, content: Text('اتنسخ النص', style: SK.t(13))));
                      }
                    }),
                  ),
                  const SizedBox(width: 10),
                ],
                Expanded(
                  child: PearlButton(
                    busy ? 'جاري تجهيز الصورة…' : (asImage ? 'مشاركة الصورة' : 'مشاركة النص'),
                    onTap: busy ? null : _share,
                  ),
                ),
              ]),
            ]),
          ),
        ),
      ),
    );
  }
}

String arabicDigitsStr(String s) => s;
