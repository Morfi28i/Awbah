import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/rendering.dart';

import 'dart:ui' show ImageFilter;

import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/l10n.dart';
import '../data/quran.dart';
import '../data/settings.dart';
import '../services/audio.dart';
import '../services/khushoo.dart';
import '../services/shamarly_fonts.dart';
import '../theme.dart';
import '../widgets/duration_picker.dart';
import '../widgets/ico.dart';
import '../widgets/khushoo_chrome.dart';
import '../widgets/living_bg.dart';
import '../widgets/motion.dart';
import '../widgets/quran_share.dart';
import 'features.dart';
import '../services/haptics.dart';
import '../services/web_routes.dart';
import '../services/tafsir.dart';

// ---------- shared ayah actions ----------

Future<String> _fetch(int s, int a, String edition) async {
  // T-16: licensed source (QuranEnc.com terms: verbatim text + credit + version).
  final src = edition == 'en.sahih' ? Tafsir.english : Tafsir.muyassar;
  final t = await Tafsir.ayah(src, s, a);
  if (t == null) {
    return L10n.tr(
      'محتاجين إنترنت عشان نجيب ده.',
      'This needs an internet connection.',
    );
  }
  final v = t.version == null ? '' : ' · v${t.version}';
  return '${t.text}\n\n— ${L10n.isEn ? src.nameEn : src.nameAr} · QuranEnc.com$v';
}

void _show(
  BuildContext context,
  String title,
  Future<String> body, {
  bool latin = false,
}) => showModalBottomSheet(
  context: context,
  backgroundColor: Colors.transparent,
  isScrollControlled: true,
  builder: (_) => ConstrainedBox(
    constraints: BoxConstraints(
      maxHeight: MediaQuery.sizeOf(context).height * 0.7,
    ),
    child: Sheet(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 30),
      child: Flexible(
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(title, style: SK.t(14, c: SK.lilac)),
              const SizedBox(height: 10),
              FutureBuilder<String>(
                future: body,
                builder: (_, snap) => snap.hasData
                    ? Text(
                        snap.data!,
                        textDirection: latin
                            ? TextDirection.ltr
                            : TextDirection.rtl,
                        style: TextStyle(
                          fontFamily: latin ? SK.ui : SK.dhikr,
                          fontSize: 17,
                          height: 1.9,
                          color: SK.pearl,
                        ),
                      )
                    : Padding(
                        padding: EdgeInsets.all(20),
                        child: Center(
                          child: CircularProgressIndicator(color: SK.lilac),
                        ),
                      ),
              ),
            ],
          ),
        ),
      ),
    ),
  ),
);

/// «لوح الآية» — long-press / «المزيد» on an ayah (T-37).
///
/// Not a list sheet: the ayah itself is quoted at the top, under a centred
/// «البقرة ٣» reference, and the five actions are arched stones (three, then
/// two) — each with a one-line hint — in AWBAH's mihrab language.
Future<void> showAyahMenu(
  BuildContext context,
  Surah surah,
  int a, {
  required VoidCallback onChanged,
  required void Function() playFromHere,
}) {
  Haptics.mediumImpact();
  final st = Settings.I;
  final key = '${surah.n}:$a';
  final saved = st.ayahBookmarks.contains(key);
  return showModalBottomSheet(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (ctx) {
      Widget stone(
        String icon,
        String label,
        String hint,
        VoidCallback onTap, {
        bool lit = false,
      }) => Expanded(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Semantics(
            button: true,
            label: label,
            child: PressScale(
              scale: 0.95,
              onTap: () {
                Haptics.selectionClick();
                Navigator.pop(ctx);
                onTap();
              },
              child: Container(
                padding: const EdgeInsets.fromLTRB(6, 18, 6, 12),
                decoration: BoxDecoration(
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(44),
                    bottom: Radius.circular(10),
                  ),
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      (lit ? SK.candle : SK.lilac).withValues(alpha: 0.16),
                      Colors.transparent,
                    ],
                  ),
                  border: Border.all(
                    color: (lit ? SK.candle : SK.lilac).withValues(
                      alpha: lit ? 0.6 : 0.3,
                    ),
                    width: 0.9,
                  ),
                ),
                child: Column(
                  children: [
                    Ico(icon, size: 21, color: lit ? SK.candle : SK.lilacSoft),
                    const SizedBox(height: 8),
                    Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: SK.t(14, w: FontWeight.w600),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      hint,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: SK.t(10.5, c: SK.text3),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      final reciter = reciterById(st.reciter).name;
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
            // centred reference: «البقرة ٣» with page / juz underneath
            Text(
              L10n.tr(
                '${surah.name} ${arabicDigits(a)}',
                '${surah.displayName} $a',
              ),
              textAlign: TextAlign.center,
              style: SK.t(22, w: FontWeight.w300),
            ),
            Text(
              L10n.tr(
                'صفحة ${arabicDigits(QuranMeta.pageOf(surah.n, a))} من المصحف',
                'Mushaf page ${QuranMeta.pageOf(surah.n, a)}',
              ),
              textAlign: TextAlign.center,
              style: SK.t(11.5, c: SK.candle),
            ),
            const SizedBox(height: 10),
            // the ayah itself, quoted between two hairlines
            Container(
              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
              decoration: BoxDecoration(
                border: Border.symmetric(
                  horizontal: BorderSide(
                    color: SK.lilac.withValues(alpha: 0.22),
                    width: 0.7,
                  ),
                ),
              ),
              child: Text(
                surah.ayat[a - 1],
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                textDirection: TextDirection.rtl,
                style: SK.q(18, c: SK.pearl.withValues(alpha: 0.85), h: 1.9),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                stone(
                  'book',
                  L10n.tr('معناها', 'Meaning'),
                  L10n.tr('التفسير الميسّر', 'al-Muyassar'),
                  () => _show(
                    context,
                    L10n.tr(
                      'التفسير الميسّر · ${surah.name} ${arabicDigits(a)}',
                      'Tafsir al-Muyassar · ${surah.displayName} $a',
                    ),
                    _fetch(surah.n, a, 'ar.muyassar'),
                  ),
                ),
                stone(
                  'translate',
                  L10n.tr('بالإنجليزي', 'In English'),
                  'Sahih International',
                  () => _show(
                    context,
                    'Translation · Sahih International',
                    _fetch(surah.n, a, 'en.sahih'),
                    latin: true,
                  ),
                ),
                stone(
                  'play',
                  L10n.tr('شغّل من هنا', 'Play from here'),
                  reciter,
                  playFromHere,
                  lit: true,
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                stone(
                  'bookmark',
                  saved
                      ? L10n.tr('متعلّمة', 'Marked')
                      : L10n.tr('علّم عليها', 'Mark it'),
                  saved
                      ? L10n.tr('لمسة تشيل العلامة', 'Tap to unmark')
                      : L10n.tr('تلاقيها في محفوظاتك', 'Find it in your saves'),
                  () {
                    saved
                        ? st.ayahBookmarks.remove(key)
                        : st.ayahBookmarks.add(key);
                    st.save();
                    onChanged();
                  },
                  lit: saved,
                ),
                stone(
                  'share',
                  L10n.tr('ابعتها لحد', 'Send it'),
                  L10n.tr('صورة أو نص', 'Image or text'),
                  () => showQuranShareSheet(
                    context,
                    title: 'سورة ${surah.name}',
                    subtitle: 'الآية ${arabicDigits(a)}',
                    text: surah.ayat[a - 1],
                    sura: surah.n,
                    ayah: a,
                  ),
                ),
              ],
            ),
          ],
        ),
      );
    },
  );
}

/// Bismillah in the mushaf hand (KFGQPC Hafs text of 1:1).
const bismillah = 'بِسۡمِ ٱللَّهِ ٱلرَّحۡمَٰنِ ٱلرَّحِيمِ';

/// Ornamented surah cartouche, as in the printed Madinah mushaf, drawn in AWBAH's candle gold.
class SurahFrame extends StatelessWidget {
  const SurahFrame(this.name, {super.key});
  final String name;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: CustomPaint(
      painter: _CartouchePainter(SK.isDark),
      child: SizedBox(
        height: 62,
        child: Center(
          child: Text(
            'سُورَةُ $name',
            textAlign: TextAlign.center,
            style: SK.q(23, h: 1.4),
          ),
        ),
      ),
    ),
  );
}

class _CartouchePainter extends CustomPainter {
  const _CartouchePainter(this.isDark);
  final bool isDark;
  @override
  void paint(Canvas canvas, Size s) {
    final gold = Paint()
      ..color = SK.candle.withValues(alpha: 0.75)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    final faint = Paint()
      ..color = SK.candle.withValues(alpha: 0.3)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    final fill = Paint()
      ..shader = LinearGradient(
        colors: [
          SK.candle.withValues(alpha: 0.04),
          SK.lilac.withValues(alpha: 0.14),
          SK.candle.withValues(alpha: 0.04),
        ],
      ).createShader(Offset.zero & s);

    // Outer frame with pointed (mihrab-like) ends.
    Path frame(double inset) {
      final h = s.height, w = s.width, tip = 22.0 - inset * 0.4;
      return Path()
        ..moveTo(inset + tip, inset)
        ..lineTo(w - inset - tip, inset)
        ..lineTo(w - inset, h / 2)
        ..lineTo(w - inset - tip, h - inset)
        ..lineTo(inset + tip, h - inset)
        ..lineTo(inset, h / 2)
        ..close();
    }

    canvas.drawPath(frame(0), fill);
    canvas.drawPath(frame(0), gold);
    canvas.drawPath(frame(5), faint);

    // Eight-point stars at both ends and small diamonds on the long edges.
    void star(Offset c, double r) {
      final p = Paint()..color = SK.candle.withValues(alpha: 0.85);
      for (final rot in [0.0, 0.785398]) {
        canvas.save();
        canvas.translate(c.dx, c.dy);
        canvas.rotate(rot);
        canvas.drawRect(
          Rect.fromCenter(center: Offset.zero, width: r * 1.4, height: r * 1.4),
          p,
        );
        canvas.restore();
      }
      canvas.drawCircle(c, r * 0.35, Paint()..color = SK.ink);
    }

    void diamond(Offset c, double r) {
      canvas.drawPath(
        Path()
          ..moveTo(c.dx, c.dy - r)
          ..lineTo(c.dx + r * 1.6, c.dy)
          ..lineTo(c.dx, c.dy + r)
          ..lineTo(c.dx - r * 1.6, c.dy)
          ..close(),
        Paint()..color = SK.candle.withValues(alpha: 0.7),
      );
    }

    star(Offset(30, s.height / 2), 6);
    star(Offset(s.width - 30, s.height / 2), 6);
    diamond(Offset(s.width / 2, 0), 3);
    diamond(Offset(s.width / 2, s.height), 3);
  }

  @override
  bool shouldRepaint(covariant _CartouchePainter old) => old.isDark != isDark;
}

/// The gold ribbon that marks where you stopped reading.
class StopRibbon extends StatelessWidget {
  const StopRibbon({super.key});
  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsetsDirectional.only(end: 6),
    padding: const EdgeInsets.fromLTRB(9, 3, 7, 3),
    decoration: BoxDecoration(
      color: SK.candle,
      borderRadius: const BorderRadius.horizontal(
        left: Radius.circular(4),
        right: Radius.circular(999),
      ),
      boxShadow: [
        BoxShadow(color: SK.candle.withValues(alpha: 0.45), blurRadius: 12),
      ],
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Ico('bookmark', size: 12, color: SK.ink),
        const SizedBox(width: 4),
        Text(
          L10n.tr('وقفت هنا', 'You stopped here'),
          style: SK.t(11.5, w: FontWeight.w600, c: SK.ink, h: 1.2),
        ),
      ],
    ),
  );
}

/// Floating chip shown for a few seconds when a surah opens at your stop.
class StopHint extends StatelessWidget {
  const StopHint({super.key, required this.text, this.onTap});
  final String text;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: SK.plum,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: SK.candle.withValues(alpha: 0.5)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: SK.isDark ? 0.4 : 0.14),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Ico('bookmark', size: 14, color: SK.candle),
          const SizedBox(width: 8),
          Text(text, style: SK.t(13, c: SK.pearl)),
        ],
      ),
    ),
  );
}

class AyahNumberMedallionPainter extends CustomPainter {
  const AyahNumberMedallionPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final outer = size.shortestSide * 0.47;
    final ink = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.72
      ..strokeJoin = StrokeJoin.round;
    canvas.drawCircle(
      center,
      outer,
      Paint()
        ..shader = RadialGradient(
          colors: [
            color.withValues(alpha: 0.15),
            color.withValues(alpha: 0.055),
          ],
        ).createShader(Rect.fromCircle(center: center, radius: outer)),
    );
    canvas.drawCircle(
      center,
      outer * 0.96,
      ink..color = color.withValues(alpha: 0.82),
    );
    canvas.drawCircle(
      center,
      outer * 0.72,
      ink
        ..color = color.withValues(alpha: 0.48)
        ..strokeWidth = 0.48,
    );

    // A restrained eight-point rosette gives the ayah marker a Mushaf-like
    // ornamental edge while keeping the number itself clear at reading size.
    final rosette = Path();
    for (var i = 0; i < 16; i++) {
      final angle = -math.pi / 2 + i * math.pi / 8;
      final radius = outer * (i.isEven ? 0.84 : 0.72);
      final point = Offset(
        center.dx + math.cos(angle) * radius,
        center.dy + math.sin(angle) * radius,
      );
      if (i == 0) {
        rosette.moveTo(point.dx, point.dy);
      } else {
        rosette.lineTo(point.dx, point.dy);
      }
    }
    rosette.close();
    canvas.drawPath(rosette, ink..color = color.withValues(alpha: 0.54));

    for (var i = 0; i < 8; i++) {
      final angle = -math.pi / 2 + i * math.pi / 4;
      final point = Offset(
        center.dx + math.cos(angle) * outer * 0.88,
        center.dy + math.sin(angle) * outer * 0.88,
      );
      canvas.drawCircle(
        point,
        0.58,
        Paint()..color = color.withValues(alpha: 0.92),
      );
    }
  }

  @override
  bool shouldRepaint(covariant AyahNumberMedallionPainter old) =>
      old.color != color;
}

/// Compact, tappable ayah number medallion that fits naturally into Quran text.
WidgetSpan ayahEnd(int n, {Color? c, GestureRecognizer? recognizer}) =>
    WidgetSpan(
      alignment: PlaceholderAlignment.middle,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 2),
        child: Semantics(
          button: true,
          label: L10n.tr('رقم الآية ${arabicDigits(n)}', 'Ayah $n'),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: recognizer is TapGestureRecognizer
                ? () => recognizer.onTap?.call()
                : null,
            child: CustomPaint(
              size: const Size.square(26),
              painter: AyahNumberMedallionPainter(c ?? SK.candle),
              child: SizedBox.square(
                dimension: 26,
                child: Center(
                  child: Text(
                    arabicDigits(n),
                    textDirection: TextDirection.rtl,
                    style: TextStyle(
                      fontFamily: SK.amiri,
                      fontFamilyFallback: const [SK.uthman, SK.naskh],
                      color: c ?? SK.candle,
                      fontSize: 10.5,
                      height: 1,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );

// ---------- reader chrome (formal symmetrical Liquid Glass top bar & audio dock) ----------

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
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: SK.t(16, w: FontWeight.w600),
                  ),
                  if (subtitle.isNotEmpty) ...[
                    const SizedBox(height: 1),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: SK.t(11, c: SK.candle),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 6),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var i = 0; i < actions.length; i++) ...[
                  if (i > 0) const SizedBox(width: 6),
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
        width: 38,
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
        paper: const Color(0xFF0A0C12),
        ink: const Color(0xFFF2EFE9),
        accent: const Color(0xFFD6AE68),
      );
    case 'sage':
      return (
        paper: const Color(0xFFEBF3EE),
        ink: const Color(0xFF152820),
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
        paper: dark ? const Color(0xFF0E1016) : const Color(0xFFFAFBF9),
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
      (
        'auto',
        'تلقائي',
        'Auto',
        SK.isDark ? const Color(0xFF161A24) : const Color(0xFFFAFBF9),
      ),
      ('cream', 'كريمي', 'Cream', const Color(0xFFF8F2E4)),
      ('night', 'ليلي', 'Night', const Color(0xFF0A0C12)),
      ('sage', 'هادئ', 'Sage', const Color(0xFFEBF3EE)),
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
                                    duration: const Duration(milliseconds: 180),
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
                                                  : const Color(0xFF1F2229),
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
                        SizedBox(
                          height: 50,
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
                                    color: (lineH - spacings[i].$1).abs() < 0.12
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
                          InkWell(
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
                                      : SK.glassBorder.withValues(alpha: 0.45),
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
                                          name,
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
                                          note,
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

/// Royal double-hairline Mushaf page frame with corner arabesque medallions and authentic Mushaf marginalia.
class RoyalMushafPageFrame extends StatelessWidget {
  const RoyalMushafPageFrame({
    super.key,
    required this.rightHeader,
    required this.leftHeader,
    this.pageNumber,
    required this.child,
  });

  final String rightHeader;
  final String leftHeader;
  final int? pageNumber;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final dark = SK.isDark;
    final pal = _mushafPalette(Settings.I.quranPaperTheme);
    final custom = Settings.I.quranPaperTheme != 'auto';
    return Container(
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        color: pal.paper,
        border: Border.all(
          color: pal.accent.withValues(alpha: dark ? 0.44 : 0.46),
          width: 1.25,
        ),
        boxShadow: [
          BoxShadow(
            color: (dark && !custom ? Colors.black : const Color(0xFF363946))
                .withValues(alpha: dark ? 0.65 : 0.08),
            blurRadius: 26,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: CustomPaint(
        foregroundPainter: _MushafCornersPainter(
          pal.accent.withValues(alpha: dark ? 0.55 : 0.48),
        ),
        child: Container(
          padding: const EdgeInsets.fromLTRB(18, 14, 18, 16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(21),
            border: Border.all(
              color: pal.accent.withValues(alpha: dark ? 0.20 : 0.25),
              width: 0.85,
            ),
          ),
          // T-26: header pinned top, page number pinned bottom, text centred —
          // so every page keeps the same frame size (see _RenderFitPage).
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Authentic Mushaf Marginalia Header (حاشية المصحف العلوية)
                  Row(
                    children: [
                      Text(
                        rightHeader,
                        style: SK.t(11, w: FontWeight.w500, c: pal.accent),
                      ),
                      const Spacer(),
                      Text(
                        '✦',
                        style: TextStyle(
                          fontSize: 10,
                          color: pal.accent.withValues(alpha: 0.65),
                        ),
                      ),
                      const Spacer(),
                      Text(
                        leftHeader,
                        style: SK.t(11, w: FontWeight.w500, c: pal.accent),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Container(
                    height: 0.8,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          SK.candle.withValues(alpha: 0.05),
                          SK.candle.withValues(alpha: 0.42),
                          SK.candle.withValues(alpha: 0.05),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                ],
              ),
              child,
              if (pageNumber != null)
                Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 16),
                    Container(
                      height: 0.7,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            SK.candle.withValues(alpha: 0.04),
                            SK.candle.withValues(alpha: 0.30),
                            SK.candle.withValues(alpha: 0.04),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 26,
                          height: 0.8,
                          color: SK.candle.withValues(alpha: 0.36),
                        ),
                        const SizedBox(width: 10),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(999),
                            color: SK.candle.withValues(
                              alpha: dark ? 0.10 : 0.08,
                            ),
                            border: Border.all(
                              color: SK.candle.withValues(alpha: 0.34),
                              width: 0.8,
                            ),
                          ),
                          child: Text(
                            arabicDigits(pageNumber!),
                            style: SK.t(12, w: FontWeight.w600, c: SK.candle),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Container(
                          width: 26,
                          height: 0.8,
                          color: SK.candle.withValues(alpha: 0.36),
                        ),
                      ],
                    ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MushafCornersPainter extends CustomPainter {
  const _MushafCornersPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size s) {
    final p = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1;
    final fill = Paint()..color = color.withValues(alpha: 0.25);
    void ornament(Offset c) {
      final path = Path()
        ..moveTo(c.dx, c.dy - 4.2)
        ..lineTo(c.dx + 4.2, c.dy)
        ..lineTo(c.dx, c.dy + 4.2)
        ..lineTo(c.dx - 4.2, c.dy)
        ..close();
      canvas.drawPath(path, fill);
      canvas.drawPath(path, p);
    }

    const inset = 14.0;
    ornament(const Offset(inset, inset));
    ornament(Offset(s.width - inset, inset));
    ornament(Offset(inset, s.height - inset));
    ornament(Offset(s.width - inset, s.height - inset));
  }

  @override
  bool shouldRepaint(covariant _MushafCornersPainter old) => old.color != color;
}

/// The player dock: a floating plum capsule with the reciter, a hairline progress through the queue,
/// and calm controls around one glowing lilac orb. A fade under it keeps the text from running behind.
class _LandscapeReaderPlayerDock extends StatefulWidget {
  const _LandscapeReaderPlayerDock({required this.onPlay, required this.label});
  final VoidCallback onPlay;
  final String label;

  @override
  State<_LandscapeReaderPlayerDock> createState() =>
      _LandscapeReaderPlayerDockState();
}

class _LandscapeReaderPlayerDockState
    extends State<_LandscapeReaderPlayerDock> {
  bool _left = false;
  double _top = 0.32;

  void _move(Offset global, Size screen) {
    setState(() {
      _left = global.dx < screen.width / 2;
      _top = ((global.dy - 86) / screen.height).clamp(0.02, 0.78);
    });
  }

  @override
  Widget build(BuildContext context) {
    final screen = MediaQuery.sizeOf(context);
    return Positioned(
      left: _left ? 10 : null,
      right: _left ? null : 10,
      top: screen.height * _top,
      child: ListenableBuilder(
        listenable: Listenable.merge([Recitation.I, Settings.I]),
        builder: (context, _) {
          final r = Recitation.I;
          final rec = reciterById(r.playing ? r.reciterId : Settings.I.reciter);
          final (name, _) = splitReciter(rec.name);
          return GestureDetector(
            onLongPressMoveUpdate: (d) => _move(d.globalPosition, screen),
            child: Container(
              width: 72,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(26),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: .32),
                    blurRadius: 24,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(26),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
                  child: CustomPaint(
                    foregroundPainter: LiquidRimPainter(
                      radius: 26,
                      dark: SK.isDark,
                      accent: true,
                    ),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        vertical: 9,
                        horizontal: 6,
                      ),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(26),
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: SK.isDark
                              ? [
                                  const Color(0xFF434858)
                                      .withValues(alpha: 0.36),
                                  const Color(0xFF282B38)
                                      .withValues(alpha: 0.28),
                                  const Color(0xFF819595)
                                      .withValues(alpha: 0.22),
                                ]
                              : [
                                  Colors.white.withValues(alpha: 0.72),
                                  const Color(0xFFEAF2F2)
                                      .withValues(alpha: 0.60),
                                ],
                        ),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.drag_indicator_rounded,
                            size: 17,
                            color: SK.text3,
                          ),
                          const SizedBox(height: 4),
                          InkWell(
                            borderRadius: BorderRadius.circular(18),
                            onTap: () => pickReciter(context),
                            child: ReciterAvatar(name, size: 38),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: SK.t(9, c: SK.text2),
                          ),
                          const SizedBox(height: 5),
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            constraints: const BoxConstraints.tightFor(
                              width: 42,
                              height: 42,
                            ),
                            tooltip: r.playing
                                ? L10n.tr('إيقاف مؤقت', 'Pause')
                                : widget.label,
                            onPressed: r.playing
                                ? r.togglePause
                                : widget.onPlay,
                            icon: Ico(
                              r.playing ? 'pause' : 'play',
                              size: 19,
                              color: SK.candle,
                            ),
                          ),
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            constraints: const BoxConstraints.tightFor(
                              width: 42,
                              height: 34,
                            ),
                            tooltip: L10n.tr('الآية التالية', 'Next ayah'),
                            onPressed: r.playing ? () => r.skip(1) : null,
                            icon: Ico('next', size: 17, color: SK.text2),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class ReaderPlayerBar extends StatefulWidget {
  const ReaderPlayerBar({super.key, required this.onPlay, required this.label});
  final VoidCallback onPlay;
  final String label;

  @override
  State<ReaderPlayerBar> createState() => _ReaderPlayerBarState();
}

class _ReaderPlayerBarState extends State<ReaderPlayerBar> {
  double? _dragProgress;

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.paddingOf(context).bottom;
    return ListenableBuilder(
      listenable: Listenable.merge([Recitation.I, Settings.I]),
      builder: (_, _) {
        final r = Recitation.I;
        final c = r.current;
        final rec = reciterById(r.playing ? r.reciterId : Settings.I.reciter);
        final (name, style) = splitReciter(rec.name);
        double progressAt(Duration pos) =>
            _dragProgress ??
            (r.duration.inMilliseconds > 0
                ? (pos.inMilliseconds / r.duration.inMilliseconds).clamp(
                    0.0,
                    1.0,
                  )
                : 0.0);
        // Only this subtree rebuilds on each position tick.
        Widget onTick(Widget Function(Duration pos, double progress) b) =>
            RepaintBoundary(
              child: ValueListenableBuilder<Duration>(
                valueListenable: r.tick,
                builder: (_, pos, _) => b(pos, progressAt(pos)),
              ),
            );
        final sp = r.speed == r.speed.roundToDouble()
            ? '${r.speed.toInt()}'
            : '${r.speed}';
        Widget ctl(
          String icon,
          String tip,
          VoidCallback? onTap, {
          Color? color,
          double size = 22,
        }) => IconButton(
          tooltip: tip,
          onPressed: onTap,
          icon: Ico(
            icon,
            size: size,
            color: onTap == null
                ? SK.text3.withValues(alpha: 0.4)
                : (color ?? SK.pearl),
          ),
        );
        // underlined text tags (no pills): reciter · repeat · speed · timer
        Widget tag(
          String? icon,
          String text,
          VoidCallback onTap, {
          bool on = false,
          String? tip,
        }) => Semantics(
          button: true,
          label: tip ?? text,
          child: PressScale(
            scale: 0.93,
            onTap: onTap,
            child: Container(
              padding: const EdgeInsets.fromLTRB(4, 8, 4, 5),
              decoration: BoxDecoration(
                border: Border(
                  bottom: BorderSide(
                    color: on ? SK.candle : SK.glassBorder,
                    width: on ? 1.6 : 1,
                  ),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (icon != null) ...[
                    Ico(icon, size: 13, color: on ? SK.candle : SK.text2),
                    const SizedBox(width: 4),
                  ],
                  Text(
                    text,
                    textDirection: icon == null ? TextDirection.ltr : null,
                    style: SK.t(
                      11.5,
                      w: on ? FontWeight.w700 : FontWeight.w500,
                      c: on ? SK.candle : SK.text2,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
        final dark = SK.isDark;
        return Container(
          padding: EdgeInsets.fromLTRB(14, 18, 14, 12 + bottom),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                SK.bg.withValues(alpha: 0),
                SK.bg.withValues(alpha: dark ? 0.34 : 0.26),
              ],
              stops: const [0, 0.85],
            ),
          ),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(28),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: dark ? 0.38 : 0.11),
                  blurRadius: 26,
                  offset: const Offset(0, 10),
                ),
                BoxShadow(
                  color: const Color(0xFF819595)
                      .withValues(alpha: dark ? 0.12 : 0.08),
                  blurRadius: 16,
                  offset: const Offset(0, 2),
                ),
                if (!dark)
                  BoxShadow(
                    color: Colors.white.withValues(alpha: 0.72),
                    blurRadius: 4,
                    offset: const Offset(0, -1),
                  ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(28),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 26, sigmaY: 26),
                child: CustomPaint(
                  foregroundPainter: LiquidRimPainter(
                    radius: 28,
                    dark: dark,
                    accent: true,
                  ),
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(28),
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: dark
                            ? [
                                const Color(0xFF141720).withValues(alpha: 0.70),
                                const Color(0xFF0A0C12).withValues(alpha: 0.80),
                                const Color(0xFF0F1919).withValues(alpha: 0.66),
                              ]
                            : [
                                Colors.white.withValues(alpha: 0.72),
                                const Color(0xFFF2F7F7).withValues(alpha: 0.62),
                                const Color(0xFFDFECEC).withValues(alpha: 0.56),
                              ],
                        stops: const [0.0, 0.55, 1.0],
                      ),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // progress hairline across the top of the dock
                        ClipRRect(
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(28),
                          ),
                          child: SizedBox(
                            height: 2.5,
                            child: onTick(
                              (_, progress) => Align(
                                alignment: AlignmentDirectional.centerStart,
                                child: AnimatedFractionallySizedBox(
                                  duration: const Duration(milliseconds: 400),
                                  widthFactor: progress.clamp(0.0, 1.0),
                                  child: Container(
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        colors: [SK.candle, SK.lilac],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        // T-37 «منبر التلاوة»: the reciter's niche, his name,
                        // and play as a candle diamond — no Sakina-style
                        // centred transport row.
                        Padding(
                          padding: const EdgeInsets.fromLTRB(12, 10, 10, 4),
                          child: Row(
                            children: [
                              Expanded(
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(14),
                                  onTap: () => pickReciter(context),
                                  child: Row(
                                    children: [
                                      ReciterAvatar(name, size: 36),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Text(
                                              name,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: SK.t(
                                                13.5,
                                                w: FontWeight.w600,
                                              ),
                                            ),
                                            Text(
                                              c == null
                                                  ? '${widget.label}${style == null ? '' : ' · $style'}'
                                                  : L10n.tr(
                                                      'الآية ${arabicDigits(c.$2)} — ${arabicDigits(r.index + 1)} من ${arabicDigits(r.queue.length)}',
                                                      'Ayah ${c.$2} — ${r.index + 1} of ${r.queue.length}',
                                                    ),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: SK.t(
                                                11,
                                                c: c == null
                                                    ? SK.text3
                                                    : SK.candle,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Semantics(
                                button: true,
                                label: r.playing
                                    ? L10n.tr('إيقاف', 'Stop')
                                    : L10n.tr('تشغيل', 'Play'),
                                child: PressScale(
                                  scale: 0.92,
                                  onTap: r.playing ? r.stop : widget.onPlay,
                                  child: SizedBox(
                                    width: 58,
                                    height: 58,
                                    child: Center(
                                      child: Transform.rotate(
                                        angle: math.pi / 4,
                                        child: AnimatedContainer(
                                          duration: const Duration(
                                            milliseconds: 260,
                                          ),
                                          width: 40,
                                          height: 40,
                                          decoration: BoxDecoration(
                                            borderRadius: BorderRadius.circular(
                                              9,
                                            ),
                                            gradient: LinearGradient(
                                              begin: Alignment.topLeft,
                                              end: Alignment.bottomRight,
                                              colors: dark
                                                  ? [
                                                      const Color(0xFFAEC0C0),
                                                      SK.candle,
                                                      SK.lilacDeep,
                                                    ]
                                                  : [
                                                      const Color(0xFF5D7676),
                                                      SK.lilac,
                                                      SK.lilacDeep,
                                                    ],
                                            ),
                                            border: Border.all(
                                              color: Colors.white.withValues(
                                                alpha: 0.4,
                                              ),
                                            ),
                                            boxShadow: [
                                              BoxShadow(
                                                color: SK.candle.withValues(
                                                  alpha: r.playing ? 0.5 : 0.25,
                                                ),
                                                blurRadius: r.playing ? 22 : 12,
                                              ),
                                            ],
                                          ),
                                          child: Transform.rotate(
                                            angle: -math.pi / 4,
                                            child: Center(
                                              child: Ico(
                                                r.playing ? 'pause' : 'play',
                                                size: 19,
                                                color: SK.ink,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (r.playing && r.duration.inMilliseconds > 0)
                          Padding(
                            padding: const EdgeInsets.fromLTRB(12, 0, 12, 4),
                            child: onTick(
                              (pos, progress) => Row(
                                children: [
                                  Text(
                                    _formatAudioTime(pos),
                                    textDirection: TextDirection.ltr,
                                    style: SK.t(9.5, c: SK.text3),
                                  ),
                                  Expanded(
                                    child: SliderTheme(
                                      data: SliderTheme.of(context).copyWith(
                                        trackHeight: 2.5,
                                        thumbShape: const RoundSliderThumbShape(
                                          enabledThumbRadius: 5,
                                        ),
                                        overlayShape:
                                            const RoundSliderOverlayShape(
                                              overlayRadius: 10,
                                            ),
                                        activeTrackColor: SK.candle,
                                        inactiveTrackColor: SK.glassBorder,
                                        thumbColor: SK.pearl,
                                        overlayColor: SK.candle.withValues(
                                          alpha: 0.14,
                                        ),
                                      ),
                                      child: Slider(
                                        min: 0,
                                        max: 1000,
                                        value: (progress * 1000).clamp(0, 1000),
                                        onChanged: (v) => setState(
                                          () => _dragProgress = v / 1000,
                                        ),
                                        onChangeEnd: (v) {
                                          setState(() => _dragProgress = null);
                                          unawaited(
                                            r.seek(
                                              Duration(
                                                milliseconds:
                                                    (r.duration.inMilliseconds *
                                                            v /
                                                            1000)
                                                        .round(),
                                              ),
                                            ),
                                          );
                                        },
                                      ),
                                    ),
                                  ),
                                  Text(
                                    _formatAudioTime(r.duration),
                                    textDirection: TextDirection.ltr,
                                    style: SK.t(9.5, c: SK.text3),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(4, 0, 4, 6),
                          child: Row(
                            children: [
                              ctl(
                                'back',
                                L10n.tr('الآية اللي قبلها', 'Previous ayah'),
                                r.playing ? () => r.skip(-1) : null,
                                size: 18,
                              ),
                              Expanded(
                                child: Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceEvenly,
                                  children: [
                                    tag(
                                      'headphones',
                                      L10n.tr('القارئ', 'Reciter'),
                                      () => pickReciter(context),
                                    ),
                                    tag(
                                      'loop',
                                      L10n.tr('كرّر', 'Repeat'),
                                      r.toggleRepeat,
                                      on: r.repeatAyah,
                                      tip: L10n.tr('كرر الآية', 'Repeat ayah'),
                                    ),
                                    tag(
                                      null,
                                      '$sp×',
                                      r.cycleSpeed,
                                      on: r.speed != 1,
                                      tip: L10n.tr('السرعة', 'Speed'),
                                    ),
                                    tag(
                                      'moon',
                                      r.sleepOn
                                          ? (r.sleepMinutes != null
                                                ? L10n.tr(
                                                    '${arabicDigits(r.sleepMinutes!)}د',
                                                    '${r.sleepMinutes!}m',
                                                  )
                                                : L10n.tr(
                                                    'آخر السورة',
                                                    'End of surah',
                                                  ))
                                          : L10n.tr('مؤقّت', 'Timer'),
                                      () => showSleepSheet(context),
                                      on: r.sleepOn,
                                      tip: L10n.tr(
                                        'مؤقّت النوم',
                                        'Sleep timer',
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              ctl(
                                'fwd',
                                L10n.tr('الآية اللي بعدها', 'Next ayah'),
                                r.playing ? () => r.skip(1) : null,
                                size: 18,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

String _formatAudioTime(Duration value) {
  final seconds = value.inSeconds;
  final minutes = seconds ~/ 60;
  return '$minutes:${(seconds % 60).toString().padLeft(2, '0')}';
}

/// "عبد الباسط عبد الصمد · مرتل" → ("عبد الباسط عبد الصمد", "مرتل").
(String, String?) splitReciter(String n) {
  final i = n.indexOf(' · ');
  return i < 0 ? (n, null) : (n.substring(0, i), n.substring(i + 3));
}

/// A calm monogram for a reciter (first letters of the first two names), in lilac on plum.
class ReciterAvatar extends StatelessWidget {
  const ReciterAvatar(this.name, {super.key, this.size = 40, this.on = false});
  final String name;
  final double size;
  final bool on;
  @override
  Widget build(BuildContext context) {
    final words = name.split(' ').where((x) => x.isNotEmpty).toList();
    // Family name's first letter: العفاسي → ع, عبد الصمد → ص, الحصري → ح.
    var fam = words.isEmpty ? name : words.last;
    if (fam.startsWith('ال') && fam.length > 2) fam = fam.substring(2);
    final m = fam.characters.first;
    // T-37: a small mihrab niche (not a Sakina-style monogram circle)
    return SizedBox(
      width: size * 0.84,
      height: size,
      child: CustomPaint(
        painter: _ReciterNichePainter(on),
        child: Padding(
          padding: EdgeInsets.only(top: size * 0.22),
          child: Center(
            child: Text(
              m,
              style: TextStyle(
                fontFamily: SK.dhikr,
                fontFamilyFallback: const [SK.naskh],
                fontSize: size * 0.44,
                height: 1.1,
                color: on ? SK.ink : SK.lilacSoft,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ReciterNichePainter extends CustomPainter {
  const _ReciterNichePainter(this.on);
  final bool on;
  @override
  void paint(Canvas canvas, Size s) {
    final w = s.width, h = s.height;
    final shoulder = h * 0.42;
    final path = Path()
      ..moveTo(0, h)
      ..lineTo(0, shoulder)
      ..quadraticBezierTo(0, h * 0.12, w / 2, 0)
      ..quadraticBezierTo(w, h * 0.12, w, shoulder)
      ..lineTo(w, h)
      ..close();
    canvas.drawPath(
      path,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: on ? [SK.candle, SK.lilacDeep] : [SK.plum, SK.bg],
        ).createShader(Offset.zero & s),
    );
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = on ? SK.candle : SK.lilac.withValues(alpha: 0.35),
    );
    // sill hairline
    canvas.drawLine(
      Offset(w * 0.18, h - 3),
      Offset(w * 0.82, h - 3),
      Paint()
        ..strokeWidth = 1
        ..color = (on ? SK.ink : SK.lilac).withValues(alpha: 0.35),
    );
  }

  @override
  bool shouldRepaint(_ReciterNichePainter o) => o.on != on;
}

/// T-36: warns in the surah's place when the chosen reciter never recorded it;
/// playback with his voice is blocked (see [Recitation.start]). Tap to switch reciter.
class ReciterGapBanner extends StatelessWidget {
  const ReciterGapBanner({
    super.key,
    required this.surahs,
    required this.nameOf,
  });
  final Iterable<int> surahs;
  final String Function(int) nameOf;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Settings.I,
    builder: (context, _) {
      final r = reciterById(Settings.I.reciter);
      final missing = surahs.where((n) => !r.has(n)).toSet().toList()..sort();
      if (missing.isEmpty) return const SizedBox.shrink();
      final names = missing.map(nameOf).join('، ');
      final (who, _) = splitReciter(r.name);
      return Semantics(
        button: true,
        child: GestureDetector(
          onTap: () => pickReciter(context, surah: missing.first),
          child: Container(
            padding: const EdgeInsets.fromLTRB(12, 9, 12, 9),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              color: const Color(0xE6161922),
              border: Border.all(color: SK.candle.withValues(alpha: 0.7)),
            ),
            child: Row(
              children: [
                Ico('info', size: 18, color: SK.candle),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    L10n.tr(
                      '$who مقرأش سورة $names، فمش هتشتغل بصوته. دوس هنا واختار قارئ تاني.',
                      '$who has no recording of $names, so it won\'t play in his voice. Tap to choose another reciter.',
                    ),
                    style: SK.t(12, c: SK.pearl, h: 1.45),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}

/// Reciter picker built for a growing list: search, murattal/mujawwad filter, monograms,
/// and switching reciter mid-recitation continues from the same ayah.
Future<void> pickReciter(
  BuildContext context, {
  int? surah,
}) => showModalBottomSheet(
  context: context,
  backgroundColor: Colors.transparent,
  isScrollControlled: true,
  builder: (ctx) {
    var q = '';
    var f = 0; // 0 all, 1 murattal, 2 mujawwad
    var sort = Settings.I.reciterSort; // famous | alpha
    final forSurah =
        surah ?? Recitation.I.current?.$1 ?? Recitation.I.viewingSurah;
    final filters = [
      L10n.tr('الكل', 'All'),
      L10n.tr('مرتل', 'Murattal'),
      L10n.tr('مجوّد', 'Mujawwad'),
    ];
    return StatefulBuilder(
      builder: (ctx, set) {
        final list = reciters.where((r) {
          final (n, st) = splitReciter(r.name);
          if (q.isNotEmpty && !n.contains(q) && !r.origin.contains(q)) {
            return false;
          }
          if (f == 1 && st == 'مجوّد') return false;
          if (f == 2 && st != 'مجوّد') return false;
          return true;
        }).toList();
        if (sort == 'alpha') {
          list.sort((a, b) => a.name.compareTo(b.name));
        }
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.72,
          maxChildSize: 0.92,
          builder: (_, sc) => Sheet(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 20),
            child: Expanded(
              child: ListView(
                controller: sc,
                padding: EdgeInsets.zero,
                children: [
                  // T-37 «مجلس القرّاء»: centred heading, a hairline search
                  // line, an underlined filter rail and a grid of niches.
                  Center(
                    child: Text(
                      L10n.tr('مجلس القرّاء', 'The reciters\' hall'),
                      style: SK.t(21, w: FontWeight.w300),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Center(
                    child: Text(
                      L10n.tr(
                        '${arabicDigits(reciters.length)} صوت · اختار مين يقرا لك',
                        '${reciters.length} voices · pick who recites for you',
                      ),
                      style: SK.t(12, c: SK.text3),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Container(
                    decoration: BoxDecoration(
                      border: Border(
                        bottom: BorderSide(
                          color: SK.candle.withValues(alpha: 0.45),
                        ),
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: TextField(
                            onChanged: (v) => set(() => q = v.trim()),
                            style: SK.t(15),
                            decoration: InputDecoration(
                              border: InputBorder.none,
                              isDense: true,
                              contentPadding: const EdgeInsets.symmetric(
                                vertical: 10,
                              ),
                              hintText: L10n.tr(
                                'دوّر على صوت تحبه…',
                                'Find a voice you love…',
                              ),
                              hintStyle: SK.t(15, c: SK.text3),
                            ),
                          ),
                        ),
                        Ico('search', size: 16, color: SK.candle),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      for (var i = 0; i < filters.length; i++)
                        Semantics(
                          button: true,
                          selected: f == i,
                          label: filters[i],
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () {
                              Haptics.selectionClick();
                              set(() => f = i);
                            },
                            child: Padding(
                              padding: const EdgeInsetsDirectional.only(
                                end: 18,
                              ),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 6,
                                    ),
                                    child: Text(
                                      filters[i],
                                      style: SK.t(
                                        13.5,
                                        w: f == i
                                            ? FontWeight.w700
                                            : FontWeight.w400,
                                        c: f == i ? SK.candle : SK.text2,
                                      ),
                                    ),
                                  ),
                                  AnimatedContainer(
                                    duration: const Duration(milliseconds: 220),
                                    width: f == i ? 22 : 0,
                                    height: 2,
                                    color: SK.candle,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      const Spacer(),
                      Semantics(
                        button: true,
                        label: L10n.tr('الترتيب', 'Sort'),
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () {
                            Haptics.selectionClick();
                            set(
                              () =>
                                  sort = sort == 'famous' ? 'alpha' : 'famous',
                            );
                            Settings.I.reciterSort = sort;
                            Settings.I.save();
                          },
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 6),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Ico('sliders', size: 13, color: SK.text3),
                                const SizedBox(width: 4),
                                Text(
                                  sort == 'famous'
                                      ? L10n.tr(
                                          'الأشهر أولاً',
                                          'Most famous first',
                                        )
                                      : L10n.tr('أبجدي أ-ي', 'Alphabetical'),
                                  style: SK.t(11.5, c: SK.text3),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  for (var i = 0; i < list.length; i += 2)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: IntrinsicHeight(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            for (final j in [i, i + 1]) ...[
                              if (j == i + 1) const SizedBox(width: 10),
                              Expanded(
                                child: j < list.length
                                    ? _ReciterSeat(
                                        r: list[j],
                                        forSurah: forSurah,
                                        onTap: () {
                                          final r = list[j];
                                          Settings.I.reciter = r.id;
                                          Settings.I.save();
                                          final rc = Recitation.I;
                                          if (rc.playing &&
                                              rc.reciterId != r.id) {
                                            rc.start(
                                              rc.queue,
                                              r.id,
                                              from: rc.index,
                                            );
                                          }
                                          Navigator.pop(ctx);
                                        },
                                      )
                                    : const SizedBox(),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  if (list.isEmpty)
                    Padding(
                      padding: const EdgeInsets.all(24),
                      child: Center(
                        child: Text(
                          L10n.tr(
                            'مفيش قارئ بالاسم ده',
                            'No reciter by that name',
                          ),
                          style: SK.t(14, c: SK.text3),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  },
);

/// T-37: one reciter as a seat in «مجلس القرّاء» — a pointed niche with
/// his mark, name, style and recording coverage; the chosen one glows candle.
class _ReciterSeat extends StatelessWidget {
  const _ReciterSeat({
    required this.r,
    required this.forSurah,
    required this.onTap,
  });
  final Reciter r;
  final int? forSurah;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final on = Settings.I.reciter == r.id;
    final (n, st) = splitReciter(r.name);
    final gap = forSurah != null && !r.has(forSurah!);
    return Semantics(
      button: true,
      selected: on,
      label: n,
      child: PressScale(
        scale: 0.96,
        onTap: onTap,
        child: CustomPaint(
          painter: _SeatPainter(on),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(10, 22, 10, 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ReciterAvatar(n, size: 34, on: on),
                const SizedBox(height: 8),
                Text(
                  n,
                  maxLines: 2,
                  textAlign: TextAlign.center,
                  overflow: TextOverflow.ellipsis,
                  style: SK.t(
                    13.5,
                    w: on ? FontWeight.w700 : FontWeight.w500,
                    c: on ? SK.candle : SK.pearl,
                  ),
                ),
                if (st != null) Text(st, style: SK.t(11, c: SK.text3)),
                const SizedBox(height: 4),
                if (gap)
                  Text(
                    L10n.tr('⚠ مقرأش السورة دي', '⚠ Not this surah'),
                    textAlign: TextAlign.center,
                    style: SK.t(10.5, c: SK.candle),
                  )
                else if (r.surahCount < 114)
                  Text(
                    L10n.tr(
                      '${uiDigits(r.surahCount)} سورة من ١١٤',
                      '${r.surahCount} of 114 surahs',
                    ),
                    style: SK.t(10.5, c: SK.text3),
                  ),
                // T-44: say when a reciter can only play the whole surah
                if (!gap && !r.byAyah)
                  Text(
                    L10n.tr('بالسورة كاملة', 'Whole surah only'),
                    style: SK.t(10, c: SK.text3),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SeatPainter extends CustomPainter {
  const _SeatPainter(this.on);
  final bool on;
  @override
  void paint(Canvas canvas, Size s) {
    final w = s.width, h = s.height;
    const r = 14.0, rise = 18.0;
    final path = Path()
      ..moveTo(0, h - r)
      ..lineTo(0, rise + 8)
      ..cubicTo(0, rise * 0.4, w * 0.3, rise * 0.15, w / 2, 0)
      ..cubicTo(w * 0.7, rise * 0.15, w, rise * 0.4, w, rise + 8)
      ..lineTo(w, h - r)
      ..quadraticBezierTo(w, h, w - r, h)
      ..lineTo(r, h)
      ..quadraticBezierTo(0, h, 0, h - r)
      ..close();
    canvas.drawPath(
      path,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: on
              ? [
                  SK.candle.withValues(alpha: 0.20),
                  SK.bg.withValues(alpha: 0.4),
                ]
              : [
                  const Color(0xFF0E1016).withValues(alpha: 0.84),
                  SK.bg.withValues(alpha: 0.72),
                ],
        ).createShader(Offset.zero & s),
    );
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = on ? 1.4 : 1
        ..color = on
            ? SK.candle.withValues(alpha: 0.85)
            : const Color(0xFF696773).withValues(alpha: 0.6),
    );
  }

  @override
  bool shouldRepaint(_SeatPainter o) => o.on != on;
}

/// T-26: remembers where the finger went down so the ayah popup can open
/// right beside the tapped ayah; a real drag (scroll) dismisses it.
class AyahTapTracker {
  Offset? at;
  Offset? _down;
  void down(PointerDownEvent e) => at = _down = e.position;
  bool moved(PointerMoveEvent e) =>
      _down != null && (e.position - _down!).distance > 28;
}

/// Positions [child] beside [anchor]: above it when the ayah is low on the
/// screen, below it otherwise, with a pointed mihrab tip aimed at the ayah.
/// It grows out of the tapped point (scale + fade) — no bottom sheet.
class AyahPopup extends StatefulWidget {
  const AyahPopup({super.key, required this.anchor, required this.child});
  final Offset? anchor;
  final Widget child;

  @override
  State<AyahPopup> createState() => _AyahPopupState();
}

class _AyahPopupState extends State<AyahPopup> {
  // T-37: pin the anchor of the ayah that opened the popup, so tapping one of
  // its own actions (which also reaches the page's pointer tracker) never
  // makes the panel jump to the finger.
  late final Offset? anchor = widget.anchor;
  Widget get child => widget.child;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final mq = MediaQuery.of(context);
      final size = box.biggest;
      final w = math.min(340.0, size.width - 24);
      final p = anchor ?? Offset(size.width / 2, size.height * 0.6);
      final above = p.dy > size.height * 0.5;
      final left = (p.dx - w / 2).clamp(12.0, size.width - w - 12);
      final tipX = (p.dx - left).clamp(26.0, w - 26);
      const gap = 30.0;
      final reduce = mq.disableAnimations;
      return Stack(
        children: [
          Positioned(
            left: left,
            width: w,
            top: above ? null : math.min(p.dy + gap, size.height - 190),
            bottom: above
                ? math.min(
                    size.height - p.dy + gap,
                    size.height - mq.padding.top - 190,
                  )
                : null,
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: reduce ? 1 : 0, end: 1),
              duration: const Duration(milliseconds: 320),
              curve: Curves.easeOutBack,
              builder: (_, t, c) => Opacity(
                opacity: t.clamp(0.0, 1.0),
                child: Transform.scale(
                  scale: 0.82 + 0.18 * t,
                  alignment: Alignment((tipX / w) * 2 - 1, above ? 1 : -1),
                  child: c,
                ),
              ),
              child: CustomPaint(painter: _PopupTip(tipX, above), child: child),
            ),
          ),
        ],
      );
    },
  );
}

class _PopupTip extends CustomPainter {
  _PopupTip(this.x, this.down);
  final double x;
  final bool down; // tip points down (popup above the ayah)
  @override
  void paint(Canvas canvas, Size s) {
    final y = down ? s.height - 1 : 1.0;
    final d = down ? 1.0 : -1.0;
    final tip = Path()
      ..moveTo(x - 13, y)
      ..quadraticBezierTo(x - 4, y + d * 4, x, y + d * 13)
      ..quadraticBezierTo(x + 4, y + d * 4, x + 13, y)
      ..close();
    canvas.drawPath(tip, Paint()..color = const Color(0xF5161922));
    canvas.drawPath(
      Path()
        ..moveTo(x - 13, y)
        ..quadraticBezierTo(x - 4, y + d * 4, x, y + d * 13)
        ..quadraticBezierTo(x + 4, y + d * 4, x + 13, y),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = const Color(0x80AEC0C0),
    );
    canvas.drawCircle(Offset(x, y + d * 21), 2.4, Paint()..color = SK.candle);
  }

  @override
  bool shouldRepaint(_PopupTip o) => o.x != x || o.down != down;
}

/// The ayah's quick actions, in AWBAH's glass: a header with the surah & ayah
/// in a small arch, and the actions as round glass wells.
class AyahActionBar extends StatelessWidget {
  const AyahActionBar({
    super.key,
    required this.surah,
    required this.a,
    required this.onPlay,
    required this.onChanged,
    required this.onClose,
  });
  final Surah surah;
  final int a;
  final VoidCallback onPlay;
  final VoidCallback onChanged;
  final VoidCallback onClose;
  @override
  Widget build(BuildContext context) {
    final st = Settings.I;
    final key = '${surah.n}:$a';
    final saved = st.ayahBookmarks.contains(key);
    final rtl = Directionality.of(context) == TextDirection.rtl;
    // T-37: «قوس الإجراءات» — the five actions sit on a pointed mihrab arch,
    // «استمع» crowns the apex, the reference rests on the arch's sill and the
    // panel is closed from a candle diamond on the sill (no corner X).
    final acts = <(String, String, VoidCallback, bool)>[
      (
        'book',
        L10n.tr('التفسير', 'Tafsir'),
        () => _show(
          context,
          L10n.tr(
            'التفسير الميسّر · ${surah.name} ${arabicDigits(a)}',
            'Tafsir al-Muyassar · ${surah.displayName} $a',
          ),
          _fetch(surah.n, a, 'ar.muyassar'),
        ),
        false,
      ),
      (
        'bookmark',
        saved ? L10n.tr('محفوظة', 'Saved') : L10n.tr('احفظ', 'Save'),
        () {
          saved ? st.ayahBookmarks.remove(key) : st.ayahBookmarks.add(key);
          st.save();
          onChanged();
        },
        saved,
      ),
      ('play', L10n.tr('استمع', 'Listen'), onPlay, true),
      (
        'share',
        L10n.tr('مشاركة', 'Share'),
        () => showQuranShareSheet(
          context,
          title: 'سورة ${surah.name}',
          subtitle: 'الآية ${arabicDigits(a)}',
          text: surah.ayat[a - 1],
          sura: surah.n,
          ayah: a,
        ),
        false,
      ),
      (
        'grid',
        L10n.tr('المزيد', 'More'),
        () => showAyahMenu(
          context,
          surah,
          a,
          onChanged: onChanged,
          playFromHere: onPlay,
        ),
        false,
      ),
    ];
    // fraction across the width, and drop from the apex (px) for each stone
    const fx = [0.11, 0.30, 0.5, 0.70, 0.89];
    const dy = [66.0, 26.0, 0.0, 26.0, 66.0];
    const h = 176.0;
    Widget stone(int i, double w) {
      final (icon, label, onTap, hot) = acts[i];
      final apex = i == 2;
      final d = apex ? 50.0 : 40.0;
      final f = rtl ? 1 - fx[i] : fx[i];
      return Positioned(
        left: f * w - 34,
        top: 10 + dy[i],
        width: 68,
        child: Semantics(
          button: true,
          label: label,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () {
              Haptics.selectionClick();
              onTap();
            },
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  width: d,
                  height: d,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: apex
                        ? SK.candle
                        : hot
                        ? const Color(0xFFAEC0C0)
                        : const Color(0xFF161922),
                    border: Border.all(
                      color: apex
                          ? const Color(0xFFF2F5F5)
                          : const Color(0x80AEC0C0),
                      width: apex ? 1.4 : 1,
                    ),
                    boxShadow: apex
                        ? [
                            BoxShadow(
                              color: SK.candle.withValues(alpha: 0.45),
                              blurRadius: 18,
                            ),
                          ]
                        : null,
                  ),
                  child: Center(
                    child: Ico(
                      icon,
                      size: apex ? 22 : 17,
                      color: apex || hot
                          ? const Color(0xFF0E1018)
                          : const Color(0xFFF2F5F5),
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.fade,
                  softWrap: false,
                  style: SK.t(
                    10.5,
                    w: apex ? FontWeight.w700 : FontWeight.w500,
                    c: apex ? SK.candle : const Color(0xCCF2F5F5),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return ClipPath(
      clipper: const _ArchClip(),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: SizedBox(
          height: h,
          child: LayoutBuilder(
            builder: (context, c) {
              final w = c.maxWidth;
              return Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned.fill(
                    child: CustomPaint(painter: _ArchPanelPainter(fx, dy)),
                  ),
                  for (var i = 0; i < 5; i++) stone(i, w),
                  // the sill: reference + candle-diamond close
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 10,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Flexible(
                          child: Text(
                            L10n.tr(
                              'آية ${arabicDigits(a)} من ${surah.name}',
                              'Ayah $a of ${surah.displayName}',
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: SK.t(
                              12,
                              w: FontWeight.w600,
                              c: const Color(0xFFAEC0C0),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Semantics(
                          button: true,
                          label: L10n.tr('إغلاق', 'Close'),
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: onClose,
                            child: Padding(
                              padding: const EdgeInsets.all(6),
                              child: Transform.rotate(
                                angle: math.pi / 4,
                                child: Container(
                                  width: 18,
                                  height: 18,
                                  decoration: BoxDecoration(
                                    border: Border.all(color: SK.candle),
                                    color: const Color(0x33000000),
                                  ),
                                  child: Transform.rotate(
                                    angle: -math.pi / 4,
                                    child: Center(
                                      child: Ico(
                                        'close',
                                        size: 10,
                                        color: SK.candle,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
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
    );
  }
}

/// Outline of the actions arch: a pointed mihrab whose shoulders drop to a
/// flat sill. Shared by the clip and the painter.
Path _archPath(Size s) {
  final w = s.width, h = s.height;
  const r = 18.0;
  return Path()
    ..moveTo(0, h - r)
    ..lineTo(0, 70)
    ..cubicTo(0, 30, w * 0.30, 14, w / 2, 0)
    ..cubicTo(w * 0.70, 14, w, 30, w, 70)
    ..lineTo(w, h - r)
    ..quadraticBezierTo(w, h, w - r, h)
    ..lineTo(r, h)
    ..quadraticBezierTo(0, h, 0, h - r)
    ..close();
}

class _ArchClip extends CustomClipper<Path> {
  const _ArchClip();
  @override
  Path getClip(Size size) => _archPath(size);
  @override
  bool shouldReclip(_ArchClip old) => false;
}

class _ArchPanelPainter extends CustomPainter {
  const _ArchPanelPainter(this.fx, this.dy);
  final List<double> fx;
  final List<double> dy;
  @override
  void paint(Canvas canvas, Size s) {
    final outline = _archPath(s);
    canvas.drawPath(
      outline,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFA0E1016), Color(0xFC07080B), Color(0xFF000000)],
        ).createShader(Offset.zero & s),
    );
    canvas.drawPath(
      outline,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = const Color(0x99AEC0C0),
    );
    // the inner arch the stones rest on (dashed hairline through their centres)
    final inner = Path()..moveTo(fx[0] * s.width, 10 + dy[0] + 20);
    for (var i = 1; i < fx.length; i++) {
      final r = i == 2 ? 25.0 : 20.0;
      inner.lineTo(fx[i] * s.width, 10 + dy[i] + r);
    }
    final hair = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = const Color(0x55696773);
    for (final m in inner.computeMetrics()) {
      for (var t = 0.0; t < m.length; t += 7) {
        canvas.drawPath(m.extractPath(t, t + 3.5), hair);
      }
    }
    // sill hairline with a centre diamond
    final y = s.height - 38;
    canvas.drawLine(
      Offset(s.width * 0.18, y),
      Offset(s.width * 0.82, y),
      Paint()
        ..strokeWidth = 1
        ..color = const Color(0x40AEC0C0),
    );
    canvas.save();
    canvas.translate(s.width / 2, y);
    canvas.rotate(math.pi / 4);
    canvas.drawRect(
      const Rect.fromLTWH(-2.5, -2.5, 5, 5),
      Paint()..color = SK.candle,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_ArchPanelPainter o) => false;
}

/// Hides the bars while reading down, brings them back on scroll up or a tap on the page.
mixin _ChromeToggle<T extends StatefulWidget> on State<T> {
  bool chrome = true;
  bool onScroll(UserScrollNotification n) {
    if (n.direction == ScrollDirection.reverse && chrome) {
      setState(() => chrome = false);
    }
    if (n.direction == ScrollDirection.forward && !chrome) {
      setState(() => chrome = true);
    }
    return false;
  }

  void toggleChrome() => setState(() => chrome = !chrome);

  Widget slide({required bool top, required Widget child, bool keep = false}) =>
      AnimatedSlide(
        offset: chrome || keep ? Offset.zero : Offset(0, top ? -1.2 : 1.2),
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
        child: child,
      );
}

/// Raw two-pointer [Listener] for conflict-free 2-finger pinch-to-zoom.
/// Because it tracks active pointer IDs outside the GestureArena, 1-finger vertical
/// scrolling and 1-finger horizontal [PageView] swiping NEVER conflict.
class _TwoFingerPinchZoom extends StatefulWidget {
  const _TwoFingerPinchZoom({
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
    this.onActiveChanged,
    required this.child,
  });

  final double value;
  final double min;
  final double max;
  final ValueChanged<double> onChanged;
  final ValueChanged<bool>? onActiveChanged;
  final Widget child;

  @override
  State<_TwoFingerPinchZoom> createState() => _TwoFingerPinchZoomState();
}

class _TwoFingerPinchZoomState extends State<_TwoFingerPinchZoom> {
  final Map<int, Offset> _pointers = <int, Offset>{};
  double? _baseDistance;
  double _baseValue = 26;
  int? _lastHapticStep;
  bool _active = false;

  void _anchorTwoPointers() {
    if (_pointers.length < 2) return;
    final it = _pointers.values.iterator;
    it.moveNext();
    final p0 = it.current;
    it.moveNext();
    final p1 = it.current;
    final dist = (p0 - p1).distance;
    if (dist > 8.0) {
      _baseDistance = dist;
      _baseValue = widget.value;
      _lastHapticStep = widget.value.round();
      if (!_active) {
        _active = true;
        widget.onActiveChanged?.call(true);
      }
    }
  }

  void _releaseIfNeeded() {
    if (_pointers.length >= 2) {
      _anchorTwoPointers();
      return;
    }
    _baseDistance = null;
    if (_active) {
      _active = false;
      widget.onActiveChanged?.call(false);
    }
  }

  void _onPointerDown(PointerDownEvent e) {
    _pointers[e.pointer] = e.position;
    if (_pointers.length == 2) {
      _anchorTwoPointers();
    }
  }

  void _onPointerMove(PointerMoveEvent e) {
    if (!_pointers.containsKey(e.pointer)) return;
    _pointers[e.pointer] = e.position;
    if (_pointers.length < 2) return;
    if (_baseDistance == null || _baseDistance! <= 8.0) {
      _anchorTwoPointers();
      return;
    }
    final it = _pointers.values.iterator;
    it.moveNext();
    final p0 = it.current;
    it.moveNext();
    final p1 = it.current;
    final dist = (p0 - p1).distance;
    final scale = (dist / _baseDistance!).clamp(0.35, 2.8);
    final next = (_baseValue * scale).clamp(widget.min, widget.max);
    if ((next - widget.value).abs() >= 0.12) {
      widget.onChanged(next);
      final step = next.round();
      if (_lastHapticStep != step) {
        _lastHapticStep = step;
        Haptics.selectionClick();
      }
    }
  }

  void _onPointerUpOrCancel(PointerEvent e) {
    _pointers.remove(e.pointer);
    _releaseIfNeeded();
  }

  @override
  Widget build(BuildContext context) => Listener(
    behavior: HitTestBehavior.translucent,
    onPointerDown: _onPointerDown,
    onPointerMove: _onPointerMove,
    onPointerUp: _onPointerUpOrCancel,
    onPointerCancel: _onPointerUpOrCancel,
    child: widget.child,
  );
}

class _ZoomHudPill extends StatelessWidget {
  const _ZoomHudPill({required this.visible, required this.size});
  final bool visible;
  final double size;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: AnimatedOpacity(
      opacity: visible ? 1.0 : 0.0,
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOutCubic,
      child: AnimatedScale(
        scale: visible ? 1.0 : 0.92,
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOutCubic,
        child: LilacGlass(
          radius: 999,
          blur: 20,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Ico('quran', size: 14, color: SK.candle),
              const SizedBox(width: 6),
              Text(
                L10n.tr(
                  'حجم الخط، ${arabicDigits(size.round())}',
                  'Font size · ${size.round()}',
                ),
                style: SK.t(12.5, w: FontWeight.w600, c: SK.pearl),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

// ---------- surah reader (continuous) ----------

class SurahReader extends StatefulWidget {
  const SurahReader({super.key, required this.n, this.ayah});
  final int n;

  /// Open at this ayah (e.g. from "continue reading"). When null, opens where you stopped in this surah.
  final int? ayah;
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
      setState(() => s = v[widget.n - 1]);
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

  /// Listening counts as reading: the ayah being recited becomes the stop.
  void _onRecite() {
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
                  'التحميل ماكملش، اتأكد من النت',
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
                                                          TextSpan(
                                                            text: surah.ayat[i],
                                                            recognizer: _tapFor(
                                                              i + 1,
                                                            ),
                                                            style:
                                                                (selected ==
                                                                        i + 1 ||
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
                                                                          alpha:
                                                                              0.22,
                                                                        ),
                                                                    color: SK
                                                                        .pearl,
                                                                  )
                                                                : mark == i + 1
                                                                ? TextStyle(
                                                                    backgroundColor: SK
                                                                        .candle
                                                                        .withValues(
                                                                          alpha:
                                                                              0.12,
                                                                        ),
                                                                  )
                                                                : (Settings
                                                                          .I
                                                                          .ayahBookmarks
                                                                          .contains(
                                                                            '${surah.n}:${i + 1}',
                                                                          )
                                                                      ? TextStyle(
                                                                          color:
                                                                              SK.lilacSoft,
                                                                        )
                                                                      : null),
                                                          ),
                                                          ayahEnd(
                                                            i + 1,
                                                            recognizer:
                                                                _numberTapFor(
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
                        if (MediaQuery.orientationOf(context) !=
                                Orientation.landscape &&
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
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              if (MediaQuery.orientationOf(context) == Orientation.landscape &&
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

class MushafReader extends StatefulWidget {
  const MushafReader({
    super.key,
    this.page = 1,
    this.highlightSurah,
    this.highlightAyah,
  });
  final int page;
  final int? highlightSurah;
  final int? highlightAyah;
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
  (int, int)? mark; // where you stopped, marked with the ribbon
  final _tap = <String, TapGestureRecognizer>{};
  final _numberTap = <String, TapGestureRecognizer>{};

  @override
  void initState() {
    super.initState();
    page = widget.page;
    if (widget.highlightSurah != null && widget.highlightAyah != null) {
      selected = (widget.highlightSurah!, widget.highlightAyah!);
    }
    Future.wait([Quran.load(), QuranMeta.load()])
        .then((v) => setState(() => all = v[0] as List<Surah>));
    ReadMark.load().then(
      (m) => m != null && mounted ? setState(() => mark = (m.s, m.a)) : null,
    );
    Recitation.I.addListener(_follow);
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
  void _follow() {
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

  @override
  void dispose() {
    _zoomHudTimer?.cancel();
    KhushooMode.I.exit();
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
      listenable: Listenable.merge([Recitation.I, Settings.I]),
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
            spans.add(
              const WidgetSpan(
                alignment: PlaceholderAlignment.middle,
                child: StopRibbon(),
              ),
            );
          }
          spans.add(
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
          spans.add(ayahEnd(a, recognizer: _numberTapFor(s, a)));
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
                      if (MediaQuery.orientationOf(context) !=
                              Orientation.landscape &&
                          _showPlayer &&
                          (sel == null || Recitation.I.playing))
                        slide(
                          top: false,
                          keep: true,
                          child: ReaderPlayerBar(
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
Future<void> openMushaf(BuildContext context) async {
  final sp = await SharedPreferences.getInstance();
  if (!context.mounted) return;
  Navigator.push(
    context,
    MaterialPageRoute(
      builder: (_) => MushafReader(page: sp.getInt('mushaf.last') ?? 1),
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
    canvas.drawCircle(c, rad, Paint()..color = const Color(0xFF363946));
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
        ..color = const Color(0xFFAEC0C0).withValues(alpha: 0.55),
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
