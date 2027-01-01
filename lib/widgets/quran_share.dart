import 'dart:io';

import 'package:flutter/foundation.dart' show kIsWeb;

import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../data/l10n.dart';

import '../theme.dart';
import 'ico.dart';
import 'motion.dart';
import '../services/haptics.dart';
import '../services/tafsir.dart';

/// Share an ayah OR an entire Mushaf page either as an ornamental image matching AWBAH's
/// Emerald & Gold visual tone (Dark / Light / Midnight Gold) OR as clean plain text.
Future<void> showQuranShareSheet(
  BuildContext context, {
  required String title,
  required String text,
  String subtitle = '',
  bool isFullPage = false,
  int? sura,
  int? ayah,
}) => showModalBottomSheet(
  context: context,
  isScrollControlled: true,
  backgroundColor: Colors.transparent,
  builder: (_) => _QuranShareSheet(
    title: title,
    text: text,
    subtitle: subtitle,
    isFullPage: isFullPage,
    sura: sura,
    ayah: ayah,
  ),
);

class _QuranShareSheet extends StatefulWidget {
  const _QuranShareSheet({
    required this.title,
    required this.text,
    required this.subtitle,
    required this.isFullPage,
    this.sura,
    this.ayah,
  });
  final int? sura;
  final int? ayah;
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

  // T-16: optional tafsir / translation (QuranEnc.com, credited on the card).
  TafsirSource? tafsirSrc;
  TafsirText? tafsir;
  bool tafsirLoading = false;

  bool get _canTafsir =>
      !widget.isFullPage && widget.sura != null && widget.ayah != null;

  // Called inside _chip's setState: mutate synchronously, setState only later.
  void _pickTafsir(TafsirSource s) {
    if (tafsirSrc == s) {
      tafsirSrc = null;
      return;
    }
    tafsirSrc = s;
    tafsir = null;
    tafsirLoading = true;
    Tafsir.ayah(s, widget.sura!, widget.ayah!).then((t) {
      if (!mounted || tafsirSrc != s) return;
      setState(() {
        tafsir = t;
        tafsirLoading = false;
      });
      if (t == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: SK.plum,
            content: Text(
              L10n.tr(
                'التفسير محتاج إنترنت، جرّب تاني',
                'The tafsir needs an internet connection, try again',
              ),
              style: SK.t(13),
            ),
          ),
        );
        setState(() => tafsirSrc = null);
      }
    });
  }

  String get _tafsirCredit {
    final s = tafsirSrc!;
    final v = tafsir?.version;
    return '${L10n.tr(s.nameAr, s.nameEn)} · ${tafsir?.site ?? s.site}${v == null ? '' : ' · v$v'}';
  }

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
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(title, style: SK.t(12, c: SK.text3)),
        const SizedBox(height: 6),
        Wrap(spacing: 6, runSpacing: 6, children: chips),
      ],
    ),
  );

  (Color bg1, Color bg2, Color fg, Color accent, Color border) _palette() {
    final effective = tone == _CardTone.app
        ? (SK.isDark ? _CardTone.emerald : _CardTone.ivory)
        : tone;
    return switch (effective) {
      _CardTone.emerald => (
        Tone.charcoal,
        Tone.black,
        Tone.pearl,
        Tone.sage,
        const Color(0x66696773),
      ),
      _CardTone.ivory => (
        Tone.porcelain,
        Tone.frost,
        Tone.coal,
        Tone.sageDeep,
        const Color(0x4D696773),
      ),
      _CardTone.midnight => (
        Tone.slab,
        Tone.black,
        Tone.shell,
        Tone.sage,
        const Color(0x59819595),
      ),
      _CardTone.sky => (
        Tone.coal,
        Tone.black,
        Tone.pearl,
        Tone.mist,
        const Color(0x59AEC0C0),
      ),
      _CardTone.app => (
        Tone.charcoal,
        Tone.black,
        Tone.pearl,
        Tone.sage,
        const Color(0x66696773),
      ),
    };
  }

  Future<void> _share() async {
    if (busy) return;
    Haptics.mediumImpact();
    if (!asImage) {
      final header = widget.subtitle.isEmpty
          ? widget.title
          : '${widget.title}${L10n.sep}${widget.subtitle}';
      await SharePlus.instance.share(
        ShareParams(
          text:
              '${widget.text}${tafsirSrc != null && tafsir != null ? '\n\n${tafsir!.text}\n($_tafsirCredit)' : ''}\n\n— $header · ${L10n.tr('تطبيق أوبة', 'AWBAH app')}',
        ),
      );
      if (mounted) Navigator.pop(context);
      return;
    }
    setState(() => busy = true);
    try {
      await Future<void>.delayed(const Duration(milliseconds: 60));
      final boundary =
          _key.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary == null) return;
      final img = await boundary.toImage(pixelRatio: 3.0);
      final data = await img.toByteData(format: ui.ImageByteFormat.png);
      if (data == null) return;
      final bytes = data.buffer.asUint8List();
      final name = 'awbah_quran_${DateTime.now().millisecondsSinceEpoch}.png';
      final XFile file;
      if (kIsWeb) {
        // T-20: no file system in the browser — share the PNG bytes (Web Share API,
        // or a download where the browser can't share files).
        file = XFile.fromData(bytes, mimeType: 'image/png', name: name);
      } else {
        final dir = await getTemporaryDirectory();
        final f = File('${dir.path}/$name');
        await f.writeAsBytes(bytes);
        file = XFile(f.path);
      }
      await SharePlus.instance.share(
        ShareParams(
          files: [file],
          fileNameOverrides: [name],
          text: '${widget.title} · ${L10n.tr('أوبة', 'AWBAH')}',
        ),
      );
      if (mounted) Navigator.pop(context);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: SK.plum,
            content: Text(
              L10n.tr(
                'تعذّر حفظ الصورة، جرّب المشاركة كنص',
                'Could not save the image, try sharing as text',
              ),
              style: SK.t(13),
            ),
          ),
        );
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
    final fontSize =
        (widget.isFullPage ? 16.5 : (widget.text.length > 220 ? 19.0 : 23.0)) *
        scale;

    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.90,
      ),
      child: Sheet(
        padding: const EdgeInsets.fromLTRB(18, 10, 18, 28),
        child: Flexible(
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Text(
                      widget.isFullPage
                          ? L10n.tr('مشاركة الصفحة', 'Share page')
                          : L10n.tr('مشاركة الآية', 'Share ayah'),
                      style: SK.t(21, w: FontWeight.w400),
                    ),
                    const Spacer(),
                    IconButton(
                      tooltip: L10n.tr('إغلاق', 'Close'),
                      onPressed: () => Navigator.pop(context),
                      icon: Ico('close', size: 18, color: SK.text3),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                // Mode toggle: Image vs Plain Text
                LiquidGlassSegment(
                  labels: [
                    L10n.tr('صورة بتون التطبيق', 'Image in app tone'),
                    L10n.tr('نص بس', 'Text only'),
                  ],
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
                        (_CardTone.app, L10n.tr('تون التطبيق', 'App tone')),
                        (
                          _CardTone.emerald,
                          L10n.tr('داكن ضبابي', 'Misty dark'),
                        ),
                        (_CardTone.ivory, L10n.tr('عاجي فاتح', 'Light ivory')),
                        (
                          _CardTone.midnight,
                          L10n.tr('ليلي هادئ', 'Calm night'),
                        ),
                        (_CardTone.sky, L10n.tr('سماء أوبة', 'AWBAH sky')),
                      ])
                        LiquidGlassPill(
                          label: lbl,
                          selected: tone == t,
                          fontSize: 12,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          onTap: () {
                            Haptics.selectionClick();
                            setState(() => tone = t);
                          },
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _row(L10n.tr('الخط', 'Script'), [
                    _chip(
                      L10n.tr('خط المصحف', 'Mushaf script'),
                      font == null,
                      () => font = null,
                    ),
                    for (final f in SK.quranFonts.where(
                      (f) => f.$1 != 'Shamarly',
                    ))
                      _chip(
                        SK.mushafShortName(f.$1),
                        font == f.$1,
                        () => font = f.$1,
                      ),
                  ]),
                  _row(L10n.tr('الحجم والمحاذاة', 'Size & alignment'), [
                    _chip(
                      L10n.tr('أصغر', 'Smaller'),
                      false,
                      () => scale = (scale - 0.1).clamp(0.7, 1.6),
                    ),
                    _chip(
                      '${(scale * 100).round()}${L10n.isEn ? '%' : '٪'}',
                      true,
                      () => scale = 1.0,
                    ),
                    _chip(
                      L10n.tr('أكبر', 'Larger'),
                      false,
                      () => scale = (scale + 0.1).clamp(0.7, 1.6),
                    ),
                    _chip(
                      L10n.tr('توسيط', 'Centered'),
                      !justify,
                      () => justify = false,
                    ),
                    _chip(
                      L10n.tr('ضبط الأطراف', 'Justified'),
                      justify,
                      () => justify = true,
                    ),
                  ]),
                  _row(L10n.tr('المقاس', 'Size'), [
                    _chip(
                      L10n.tr('تلقائي', 'Auto'),
                      ratio == null,
                      () => ratio = null,
                    ),
                    _chip(
                      L10n.tr('مربع ١:١', 'Square 1:1'),
                      ratio == 1,
                      () => ratio = 1,
                    ),
                    _chip(
                      L10n.tr('بوست ٤:٥', 'Post 4:5'),
                      ratio == 0.8,
                      () => ratio = 0.8,
                    ),
                    _chip(
                      L10n.tr('ستوري ٩:١٦', 'Story 9:16'),
                      ratio == 9 / 16,
                      () => ratio = 9 / 16,
                    ),
                  ]),
                  _row(L10n.tr('إظهار', 'Show'), [
                    _chip(
                      L10n.tr('اسم السورة والآية', 'Surah & ayah name'),
                      showHeader,
                      () => showHeader = !showHeader,
                    ),
                    _chip(
                      L10n.tr('الزخارف', 'Ornaments'),
                      showOrnaments,
                      () => showOrnaments = !showOrnaments,
                    ),
                    _chip(
                      L10n.tr('علامة أوبة', 'AWBAH mark'),
                      showBrand,
                      () => showBrand = !showBrand,
                    ),
                  ]),
                  if (_canTafsir)
                    _row(L10n.tr('التفسير', 'Tafsir'), [
                      _chip(
                        L10n.tr('التفسير الميسر', 'Al-Muyassar (Arabic)'),
                        tafsirSrc == Tafsir.muyassar,
                        () => _pickTafsir(Tafsir.muyassar),
                      ),
                      _chip(
                        L10n.lang == 'ar' || L10n.lang == 'en'
                            ? L10n.tr('ترجمة إنجليزية', 'English translation')
                            : L10n.languages
                                  .firstWhere((l) => l.$1 == L10n.lang)
                                  .$2,
                        tafsirSrc == Tafsir.translationFor(L10n.lang),
                        () => _pickTafsir(Tafsir.translationFor(L10n.lang)),
                      ),
                    ]),
                  const SizedBox(height: 4),
                  // Live rendered card captured into PNG
                  RepaintBoundary(
                    key: _key,
                    child: _ratioBox(
                      Container(
                        padding: const EdgeInsets.fromLTRB(22, 24, 22, 20),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(28),
                          gradient: LinearGradient(
                            begin: Alignment.topRight,
                            end: Alignment.bottomLeft,
                            colors: [bg1, bg2],
                          ),
                          // «سماء أوبة»: the app's night sky behind the verses, dimmed for legibility.
                          image: tone == _CardTone.sky
                              ? const DecorationImage(
                                  image: AssetImage('assets/bg/isha.jpg'),
                                  fit: BoxFit.cover,
                                  colorFilter: ColorFilter.mode(
                                    Color(0x8C000000),
                                    BlendMode.darken,
                                  ),
                                )
                              : null,
                          border: Border.all(color: border, width: 1.4),
                        ),
                        child: Stack(
                          children: [
                            if (showOrnaments) ...[
                              Positioned(
                                left: -34,
                                top: -34,
                                child: IslamicFiligree(
                                  size: 130,
                                  color: accent,
                                  opacity: 0.10,
                                  rotate: false,
                                ),
                              ),
                              Positioned(
                                right: -34,
                                bottom: -34,
                                child: IslamicFiligree(
                                  size: 110,
                                  color: accent,
                                  opacity: 0.08,
                                  rotate: false,
                                ),
                              ),
                            ],
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              mainAxisAlignment: ratio == null
                                  ? MainAxisAlignment.start
                                  : MainAxisAlignment.center,
                              mainAxisSize: ratio == null
                                  ? MainAxisSize.min
                                  : MainAxisSize.max,
                              children: [
                                if (showHeader)
                                  Row(
                                    children: [
                                      Container(
                                        width: 24,
                                        height: 1,
                                        color: accent.withValues(alpha: 0.5),
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        // «سورة الفاتحة،» + «الآية ١»: the
                                        // separator stays on the title
                                        widget.subtitle.isEmpty
                                            ? widget.title
                                            : '${widget.title}${L10n.sep.trimRight()}',
                                        style: SK.t(
                                          13.5,
                                          w: FontWeight.w600,
                                          c: accent,
                                        ),
                                      ),
                                      if (widget.subtitle.isNotEmpty) ...[
                                        const SizedBox(width: 6),
                                        Text(
                                          widget.subtitle,
                                          style: SK.t(
                                            11.5,
                                            c: fg.withValues(alpha: 0.65),
                                          ),
                                        ),
                                      ],
                                      const Spacer(),
                                      Container(
                                        width: 8,
                                        height: 8,
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          color: accent,
                                        ),
                                      ),
                                    ],
                                  ),
                                if (showHeader) const SizedBox(height: 16),
                                _fit(
                                  Text(
                                    widget.isFullPage
                                        ? widget.text
                                        : '﴿ ${widget.text} ﴾',
                                    textAlign: (widget.isFullPage || justify)
                                        ? TextAlign.justify
                                        : TextAlign.center,
                                    textDirection: TextDirection.rtl,
                                    style: SK.q(
                                      fontSize,
                                      c: fg,
                                      h: widget.isFullPage ? 1.95 : 2.15,
                                      font: font,
                                    ),
                                  ),
                                ),
                                if (tafsirSrc != null &&
                                    (tafsir != null || tafsirLoading)) ...[
                                  const SizedBox(height: 14),
                                  Container(
                                    height: 1,
                                    color: accent.withValues(alpha: 0.25),
                                  ),
                                  const SizedBox(height: 12),
                                  if (tafsir == null)
                                    Center(
                                      child: SizedBox(
                                        width: 18,
                                        height: 18,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 1.6,
                                          color: accent,
                                        ),
                                      ),
                                    )
                                  else ...[
                                    Text(
                                      tafsir!.text,
                                      textAlign: TextAlign.center,
                                      textDirection: tafsirSrc!.rtl
                                          ? TextDirection.rtl
                                          : TextDirection.ltr,
                                      style: SK.t(
                                        12.5 * scale.clamp(0.8, 1.2),
                                        c: fg.withValues(alpha: 0.86),
                                        h: 1.7,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      _tafsirCredit,
                                      textAlign: TextAlign.center,
                                      style: SK.t(
                                        9.5,
                                        c: accent.withValues(alpha: 0.8),
                                      ),
                                    ),
                                  ],
                                ],
                                if (showBrand) ...[
                                  const SizedBox(height: 18),
                                  Container(
                                    height: 1,
                                    color: border.withValues(alpha: 0.5),
                                  ),
                                  const SizedBox(height: 10),
                                  Row(
                                    children: [
                                      Text(
                                        'أَوْبَة · AWBAH',
                                        style: SK.t(
                                          11.5,
                                          w: FontWeight.w500,
                                          c: accent,
                                        ),
                                      ),
                                      const Spacer(),
                                      if (widget.subtitle.isNotEmpty &&
                                          !showHeader)
                                        Text(
                                          widget.title,
                                          style: SK.t(
                                            10.5,
                                            c: fg.withValues(alpha: 0.55),
                                          ),
                                        ),
                                    ],
                                  ),
                                ],
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ] else ...[
                  Glass(
                    radius: 20,
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          widget.text,
                          textDirection: TextDirection.rtl,
                          textAlign: TextAlign.justify,
                          style: SK.q(18, h: 1.95),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          '— ${widget.title}${widget.subtitle.isEmpty ? '' : '${L10n.sep}${widget.subtitle}'}',
                          style: SK.t(12, c: SK.candle),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                Row(
                  children: [
                    if (!asImage) ...[
                      Expanded(
                        child: GlassButton(
                          L10n.tr('نسخ النص', 'Copy text'),
                          onTap: () async {
                            await Clipboard.setData(
                              ClipboardData(
                                text: '${widget.text}\n[${widget.title}]',
                              ),
                            );
                            if (context.mounted) {
                              Navigator.pop(context);
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  backgroundColor: SK.plum,
                                  content: Text(
                                    L10n.tr('اتنسخ النص', 'Text copied'),
                                    style: SK.t(13),
                                  ),
                                ),
                              );
                            }
                          },
                        ),
                      ),
                      const SizedBox(width: 10),
                    ],
                    Expanded(
                      child: PearlButton(
                        busy
                            ? L10n.tr(
                                'جاري تجهيز الصورة…',
                                'Preparing the image…',
                              )
                            : (asImage
                                  ? L10n.tr('مشاركة الصورة', 'Share image')
                                  : L10n.tr('مشاركة النص', 'Share text')),
                        onTap: busy ? null : _share,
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
  }
}

String arabicDigitsStr(String s) => s;
