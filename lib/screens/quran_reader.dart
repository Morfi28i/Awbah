import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'dart:ui' show ImageFilter;

import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart' show ScrollDirection, RenderParagraph;
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/quran.dart';
import '../data/settings.dart';
import '../services/audio.dart';
import '../services/shamarly_fonts.dart';
import '../theme.dart';
import '../widgets/ico.dart';
import '../widgets/living_bg.dart';
import '../widgets/motion.dart';
import '../widgets/quran_share.dart';
import 'features.dart';
import '../services/haptics.dart';
import '../services/web_routes.dart';

// ---------- shared ayah actions ----------

Future<String> _fetch(int s, int a, String edition) async {
  try {
    final r = await http.get(
      Uri.parse('https://api.alquran.cloud/v1/ayah/$s:$a/$edition'),
    );
    return (jsonDecode(utf8.decode(r.bodyBytes))['data']['text'] as String);
  } catch (_) {
    return 'محتاجين إنترنت عشان نجيب ده.';
  }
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

/// Long-press menu on an ayah: tafsir, translation, listen (from here), bookmark, share.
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
  return showModalBottomSheet(
    context: context,
    backgroundColor: Colors.transparent,
    builder: (ctx) {
      Widget item(String icon, String label, VoidCallback onTap) => ListTile(
        leading: Ico(icon, size: 20, color: SK.lilac),
        title: Text(label, style: SK.t(15.5)),
        onTap: () {
          Navigator.pop(ctx);
          onTap();
        },
      );
      return Sheet(
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Text(
                'سورة ${surah.name} · الآية ${arabicDigits(a)} · صفحة ${arabicDigits(QuranMeta.pageOf(surah.n, a))}',
                style: SK.t(13, c: SK.text3),
              ),
            ),
            item(
              'book',
              'التفسير الميسّر',
              () => _show(
                context,
                'التفسير الميسّر · ${surah.name} ${arabicDigits(a)}',
                _fetch(surah.n, a, 'ar.muyassar'),
              ),
            ),
            item(
              'translate',
              'الترجمة',
              () => _show(
                context,
                'Translation · Sahih International',
                _fetch(surah.n, a, 'en.sahih'),
                latin: true,
              ),
            ),
            item(
              'play',
              'الاستماع من هنا · ${reciterById(st.reciter).name}',
              playFromHere,
            ),
            item(
              'bookmark',
              st.ayahBookmarks.contains(key) ? 'شيل من المفضلة' : 'أضف للمفضلة',
              () {
                st.ayahBookmarks.contains(key)
                    ? st.ayahBookmarks.remove(key)
                    : st.ayahBookmarks.add(key);
                st.save();
                onChanged();
              },
            ),
            item(
              'share',
              'نشر',
              () => showQuranShareSheet(
                context,
                title: 'سورة ${surah.name}',
                subtitle: 'الآية ${arabicDigits(a)}',
                text: surah.ayat[a - 1],
              ),
            ),
          ],
        ),
      );
    },
  );
}

/// Bismillah in the mushaf hand (KFGQPC Hafs text of 1:1).
const bismillah = 'بِسۡمِ ٱللَّهِ ٱلرَّحۡمَٰنِ ٱلرَّحِيمِ';

/// Ornamented surah cartouche, as in the printed Madinah mushaf, drawn in Sakina's candle gold.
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
          'وقفت هنا',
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
          label: 'رقم الآية ${arabicDigits(n)}',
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

/// Luxury Mushaf Edition & Text Size Sheet: choose by actual Mushaf name with live calligraphic Bismillah preview.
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
    return StatefulBuilder(
      builder: (ctx, set) => ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.86,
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
                      Ico('quran', size: 18, color: SK.candle),
                      const SizedBox(width: 8),
                      Text(
                        'اختيار المصحف وحجم القراءة',
                        style: SK.t(18, w: FontWeight.w500),
                      ),
                      const Spacer(),
                      IconButton(
                        onPressed: () => Navigator.pop(ctx),
                        icon: Ico('close', size: 17, color: SK.text3),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'ترتيب عرض الآيات',
                    style: SK.t(12.5, w: FontWeight.w500, c: SK.text2),
                  ),
                  const SizedBox(height: 7),
                  LiquidGlassOptionGroup(
                    radius: 18,
                    children: [
                      for (final (isMushaf, title, subtitle) in [
                        (
                          true,
                          'ترتيب صفحات المصحف',
                          '٦٠٤ صفحة · بالخط المختار',
                        ),
                        (
                          false,
                          'السورة متصلة',
                          'قراءة متتابعة بالترتيب القرآني',
                        ),
                      ])
                        InkWell(
                          borderRadius: BorderRadius.circular(14),
                          onTap: () {
                            if (isMushaf != mushafLayout) {
                              Navigator.pop(ctx);
                              onLayoutSelected(isMushaf);
                            }
                          },
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 180),
                            margin: const EdgeInsets.symmetric(vertical: 3),
                            padding: const EdgeInsets.symmetric(
                              vertical: 10,
                              horizontal: 12,
                            ),
                            decoration: BoxDecoration(
                              color: isMushaf == mushafLayout
                                  ? SK.candle.withValues(alpha: 0.16)
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: isMushaf == mushafLayout
                                    ? SK.candle.withValues(alpha: 0.9)
                                    : SK.glassBorder.withValues(alpha: 0.5),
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
                                        title,
                                        style: SK.t(
                                          13.5,
                                          w: FontWeight.w600,
                                          c: isMushaf == mushafLayout
                                              ? SK.candle
                                              : SK.pearl,
                                        ),
                                      ),
                                      Text(
                                        subtitle,
                                        style: SK.t(11, c: SK.text3),
                                      ),
                                    ],
                                  ),
                                ),
                                if (isMushaf == mushafLayout)
                                  Ico('check', size: 16, color: SK.candle),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Glass(
                    radius: 20,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 14,
                    ),
                    child: Column(
                      children: [
                        Text(
                          SK.mushafShortName(font),
                          style: SK.t(11.5, w: FontWeight.w600, c: SK.candle),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '﴿ ٱلۡحَمۡدُ لِلَّهِ رَبِّ ٱلۡعَٰلَمِينَ ﴾',
                          textAlign: TextAlign.center,
                          style: SK.q(
                            v,
                            font:
                                font == 'Shamarly' && ShamarlyFonts.isLoaded(1)
                                ? ShamarlyFonts.family(1)
                                : font,
                            h: 1.85,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Text('أ', style: SK.t(14, c: SK.text3)),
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
                      Text('أ', style: SK.t(22, c: SK.text3)),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'اختر خط القراءة',
                    style: SK.t(12.5, w: FontWeight.w500, c: SK.text2),
                  ),
                  const SizedBox(height: 8),
                  LiquidGlassOptionGroup(
                    radius: 22,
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
                            curve: Curves.easeOutCubic,
                            margin: const EdgeInsets.symmetric(vertical: 3),
                            padding: const EdgeInsets.symmetric(
                              vertical: 11,
                              horizontal: 10,
                            ),
                            decoration: BoxDecoration(
                              color: font == id
                                  ? SK.candle.withValues(alpha: 0.16)
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: font == id
                                    ? SK.candle.withValues(alpha: 0.9)
                                    : SK.glassBorder.withValues(alpha: 0.5),
                                width: font == id ? 1.3 : 0.7,
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            name,
                                            style: SK.t(
                                              14.5,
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
                                            style: SK.t(11, c: SK.text3),
                                          ),
                                        ],
                                      ),
                                    ),
                                    if (font == id)
                                      Container(
                                        decoration: BoxDecoration(
                                          color: SK.candle,
                                          borderRadius: BorderRadius.circular(
                                            999,
                                          ),
                                        ),
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 5,
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Ico(
                                              'check',
                                              size: 13,
                                              color: SK.ink,
                                            ),
                                            const SizedBox(width: 4),
                                            Text(
                                              'تم الاختيار',
                                              style: SK.t(
                                                10.5,
                                                w: FontWeight.w700,
                                                c: SK.ink,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  bismillah,
                                  textDirection: TextDirection.rtl,
                                  textAlign: TextAlign.right,
                                  style: SK.q(
                                    19,
                                    font: id,
                                    c: font == id ? SK.pearl : SK.text2,
                                    h: 1.65,
                                  ),
                                ),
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
      ),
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
          'تم حفظ موضع القراءة · الآية ${arabicDigits(a)}',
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
    return Container(
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        color: dark ? const Color(0xFF0E1016) : const Color(0xFFFAFBF9),
        border: Border.all(
          color: SK.candle.withValues(alpha: dark ? 0.44 : 0.46),
          width: 1.25,
        ),
        boxShadow: [
          BoxShadow(
            color: (dark ? Colors.black : const Color(0xFF363946)).withValues(
              alpha: dark ? 0.65 : 0.08,
            ),
            blurRadius: 26,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: CustomPaint(
        foregroundPainter: _MushafCornersPainter(
          SK.candle.withValues(alpha: dark ? 0.55 : 0.48),
        ),
        child: Container(
          padding: const EdgeInsets.fromLTRB(18, 14, 18, 16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(21),
            border: Border.all(
              color: SK.candle.withValues(alpha: dark ? 0.20 : 0.25),
              width: 0.85,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Authentic Mushaf Marginalia Header (حاشية المصحف العلوية)
              Row(
                children: [
                  Text(
                    rightHeader,
                    style: SK.t(11, w: FontWeight.w500, c: SK.candle),
                  ),
                  const Spacer(),
                  Text(
                    '✦',
                    style: TextStyle(
                      fontSize: 10,
                      color: SK.candle.withValues(alpha: 0.65),
                    ),
                  ),
                  const Spacer(),
                  Text(
                    leftHeader,
                    style: SK.t(11, w: FontWeight.w500, c: SK.candle),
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
              child,
              if (pageNumber != null) ...[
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
                        color: SK.candle.withValues(alpha: dark ? 0.10 : 0.08),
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
                                  const Color(0xFF434858).withValues(alpha: 0.36),
                                  const Color(0xFF282B38).withValues(alpha: 0.28),
                                  const Color(0xFF819595).withValues(alpha: 0.22),
                                ]
                              : [
                                  Colors.white.withValues(alpha: 0.72),
                                  const Color(0xFFEAF2F2).withValues(alpha: 0.60),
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
                            tooltip: r.playing ? 'إيقاف مؤقت' : widget.label,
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
                            tooltip: 'الآية التالية',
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
      builder: (_, __) {
        final r = Recitation.I;
        final c = r.current;
        final rec = reciterById(r.playing ? r.reciterId : Settings.I.reciter);
        final (name, style) = splitReciter(rec.name);
        final audioProgress = r.duration.inMilliseconds > 0
            ? (r.position.inMilliseconds / r.duration.inMilliseconds).clamp(
                0.0,
                1.0,
              )
            : 0.0;
        final progress = _dragProgress ?? audioProgress;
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
                  color: const Color(0xFF819595).withValues(
                    alpha: dark ? 0.12 : 0.08,
                  ),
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
                                const Color(0xFF434858).withValues(alpha: 0.36),
                                const Color(0xFF282B38).withValues(alpha: 0.28),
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
                            child: Align(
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
                        Padding(
                          padding: const EdgeInsets.fromLTRB(12, 10, 12, 7),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(16),
                            onTap: () => pickReciter(context),
                            child: Row(
                              children: [
                                ReciterAvatar(name, size: 34),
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
                                        style: SK.t(13.5, w: FontWeight.w600),
                                      ),
                                      Text(
                                        c == null
                                            ? '${widget.label}${style == null ? '' : ' · $style'}'
                                            : 'الآية ${arabicDigits(c.$2)} · ${arabicDigits(r.index + 1)} من ${arabicDigits(r.queue.length)}',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: SK.t(
                                          11,
                                          c: c == null ? SK.text3 : SK.candle,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                PressScale(
                                  scale: 0.93,
                                  onTap: () => showSleepSheet(context),
                                  child: Container(
                                    margin: const EdgeInsetsDirectional.only(
                                      end: 6,
                                    ),
                                    padding: EdgeInsets.symmetric(
                                      horizontal: r.sleepOn ? 10 : 8,
                                      vertical: 6,
                                    ),
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(999),
                                      color: r.sleepOn
                                          ? SK.candle.withValues(alpha: 0.16)
                                          : SK.surfaceSoft,
                                      border: Border.all(
                                        color: r.sleepOn
                                            ? SK.candle.withValues(alpha: 0.5)
                                            : SK.glassBorder,
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Ico(
                                          'moon',
                                          size: 14,
                                          color: r.sleepOn
                                              ? SK.candle
                                              : SK.text2,
                                        ),
                                        if (r.sleepOn) ...[
                                          const SizedBox(width: 4),
                                          Text(
                                            r.sleepMinutes != null
                                                ? '${arabicDigits(r.sleepMinutes!)}د'
                                                : 'آخر السورة',
                                            style: SK.t(11, c: SK.candle),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                ),
                                LiquidGlassPill(
                                  label: 'القارئ',
                                  selected: false,
                                  fontSize: 11.5,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 5,
                                  ),
                                  leading: Ico(
                                    'headphones',
                                    size: 13,
                                    color: SK.lilac,
                                  ),
                                  onTap: () => pickReciter(context),
                                ),
                              ],
                            ),
                          ),
                        ),
                        if (r.playing && r.duration.inMilliseconds > 0)
                          Padding(
                            padding: const EdgeInsets.fromLTRB(12, 0, 12, 4),
                            child: Row(
                              children: [
                                Text(
                                  _formatAudioTime(r.position),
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
                        Container(
                          height: 0.7,
                          margin: const EdgeInsets.symmetric(horizontal: 14),
                          color: SK.sep,
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(10, 4, 10, 8),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                            children: [
                              PressScale(
                                scale: 0.92,
                                onTap: r.cycleSpeed,
                                child: Container(
                                  width: 42,
                                  height: 30,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(999),
                                    color: r.speed == 1
                                        ? SK.surfaceSoft
                                        : SK.candle.withValues(alpha: 0.16),
                                    border: Border.all(
                                      color: r.speed == 1
                                          ? SK.glassBorder
                                          : SK.candle.withValues(alpha: 0.5),
                                    ),
                                  ),
                                  child: Text(
                                    '$sp×',
                                    textDirection: TextDirection.ltr,
                                    style: SK.t(
                                      12,
                                      w: FontWeight.w600,
                                      c: r.speed == 1 ? SK.text2 : SK.candle,
                                    ),
                                  ),
                                ),
                              ),
                              ctl(
                                'back',
                                'الآية اللي قبلها',
                                r.playing ? () => r.skip(-1) : null,
                                size: 20,
                              ),
                              PressScale(
                                scale: 0.92,
                                onTap: r.playing ? r.stop : widget.onPlay,
                                child: Container(
                                  width: 50,
                                  height: 50,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    gradient: LinearGradient(
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                      colors: dark
                                          ? [
                                              const Color(0xFFAEC0C0),
                                              SK.lilac,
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
                                        alpha: 0.35,
                                      ),
                                      width: 1,
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: SK.lilac.withValues(
                                          alpha: r.playing ? 0.48 : 0.28,
                                        ),
                                        blurRadius: r.playing ? 22 : 14,
                                        offset: const Offset(0, 4),
                                      ),
                                    ],
                                  ),
                                  child: Center(
                                    child: Ico(
                                      r.playing ? 'pause' : 'play',
                                      size: 21,
                                      color: SK.ink,
                                    ),
                                  ),
                                ),
                              ),
                              ctl(
                                'fwd',
                                'الآية اللي بعدها',
                                r.playing ? () => r.skip(1) : null,
                                size: 20,
                              ),
                              ctl(
                                'loop',
                                'كرر الآية',
                                r.toggleRepeat,
                                color: r.repeatAyah ? SK.candle : SK.text3,
                                size: 19,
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
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: on ? [SK.candle, SK.lilacDeep] : [SK.plum, SK.bg],
        ),
        border: Border.all(
          color: on ? SK.candle : SK.lilac.withValues(alpha: 0.3),
        ),
      ),
      child: Text(
        m,
        style: TextStyle(
          fontFamily: SK.dhikr,
          fontFamilyFallback: const [SK.naskh],
          fontSize: size * 0.5,
          height: 1.1,
          color: on ? SK.ink : SK.lilacSoft,
        ),
      ),
    );
  }
}

/// Reciter picker built for a growing list: search, murattal/mujawwad filter, monograms,
/// and switching reciter mid-recitation continues from the same ayah.
Future<void> pickReciter(BuildContext context) => showModalBottomSheet(
  context: context,
  backgroundColor: Colors.transparent,
  isScrollControlled: true,
  builder: (ctx) {
    var q = '';
    var f = 0; // 0 all, 1 murattal, 2 mujawwad
    var sort = Settings.I.reciterSort; // famous | alpha
    const filters = ['الكل', 'مرتل', 'مجوّد'];
    return StatefulBuilder(
      builder: (ctx, set) {
        final list = reciters.where((r) {
          final (n, st) = splitReciter(r.name);
          if (q.isNotEmpty && !n.contains(q) && !r.origin.contains(q))
            return false;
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
                  Row(
                    children: [
                      Text('اختار القارئ', style: SK.t(22, w: FontWeight.w300)),
                      const Spacer(),
                      Text(
                        '${arabicDigits(reciters.length)} قارئ',
                        style: SK.t(12, c: SK.text3),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Glass(
                    radius: 14,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Row(
                      children: [
                        Ico('search', size: 18, color: SK.text3),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextField(
                            onChanged: (v) => set(() => q = v.trim()),
                            style: SK.t(15),
                            decoration: InputDecoration(
                              border: InputBorder.none,
                              hintText: 'اسم القارئ',
                              hintStyle: SK.t(15, c: SK.text3),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      for (var i = 0; i < filters.length; i++)
                        Padding(
                          padding: const EdgeInsetsDirectional.only(end: 6),
                          child: LiquidGlassPill(
                            label: filters[i],
                            selected: f == i,
                            fontSize: 12.5,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 7,
                            ),
                            onTap: () {
                              Haptics.selectionClick();
                              set(() => f = i);
                            },
                          ),
                        ),
                      const Spacer(),
                      LiquidGlassPill(
                        label: sort == 'famous' ? 'الأشهر أولاً' : 'أبجدي أ-ي',
                        selected: false,
                        accentOutline: true,
                        fontSize: 11.5,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 11,
                          vertical: 7,
                        ),
                        onTap: () {
                          Haptics.selectionClick();
                          set(
                            () => sort = sort == 'famous' ? 'alpha' : 'famous',
                          );
                          Settings.I.reciterSort = sort;
                          Settings.I.save();
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  for (final r in list)
                    Builder(
                      builder: (_) {
                        final on = Settings.I.reciter == r.id;
                        final (n, st) = splitReciter(r.name);
                        return InkWell(
                          borderRadius: BorderRadius.circular(18),
                          onTap: () {
                            Settings.I.reciter = r.id;
                            Settings.I.save();
                            final rc = Recitation.I;
                            if (rc.playing && rc.reciterId != r.id)
                              rc.start(rc.queue, r.id, from: rc.index);
                            Navigator.pop(ctx);
                          },
                          child: Container(
                            margin: const EdgeInsets.symmetric(vertical: 3),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(18),
                              color: on
                                  ? SK.candle.withValues(alpha: 0.08)
                                  : null,
                              border: Border.all(
                                color: on
                                    ? SK.candle.withValues(alpha: 0.35)
                                    : Colors.transparent,
                              ),
                            ),
                            child: Row(
                              children: [
                                ReciterAvatar(n, on: on),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        n,
                                        style: SK.t(
                                          15.5,
                                          w: on
                                              ? FontWeight.w500
                                              : FontWeight.w400,
                                        ),
                                      ),
                                      if (st != null)
                                        Text(st, style: SK.t(12, c: SK.text3)),
                                    ],
                                  ),
                                ),
                                if (on)
                                  Ico('check', size: 18, color: SK.candle),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  if (list.isEmpty)
                    Padding(
                      padding: const EdgeInsets.all(24),
                      child: Center(
                        child: Text(
                          'مفيش قارئ بالاسم ده',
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

/// Shown when an ayah is tapped: the common actions one tap away (long-press still opens the full menu).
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
    Widget act(String icon, String label, VoidCallback onTap, {Color? color}) =>
        Expanded(
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Ico(icon, size: 20, color: color ?? SK.pearl),
                  const SizedBox(height: 4),
                  Text(label, style: SK.t(11.5, c: SK.text2)),
                ],
              ),
            ),
          ),
        );
    return Container(
      padding: const EdgeInsets.fromLTRB(6, 4, 6, 4),
      decoration: BoxDecoration(
        color: SK.plum,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: SK.candle.withValues(alpha: 0.3)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: SK.isDark ? 0.6 : 0.16),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 6, 4, 0),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    '${surah.name} · الآية ${arabicDigits(a)}',
                    style: SK.t(12.5, c: SK.candle),
                  ),
                ),
                GestureDetector(
                  onTap: onClose,
                  child: Padding(
                    padding: EdgeInsets.all(4),
                    child: Ico('close', size: 16, color: SK.text3),
                  ),
                ),
              ],
            ),
          ),
          Row(
            children: [
              act(
                'book',
                'التفسير',
                () => _show(
                  context,
                  'التفسير الميسّر · ${surah.name} ${arabicDigits(a)}',
                  _fetch(surah.n, a, 'ar.muyassar'),
                ),
              ),
              act('play', 'استمع', onPlay),
              act('bookmark', saved ? 'محفوظة' : 'احفظ', () {
                saved
                    ? st.ayahBookmarks.remove(key)
                    : st.ayahBookmarks.add(key);
                st.save();
                onChanged();
              }, color: saved ? SK.candle : SK.pearl),
              act(
                'share',
                'مشاركة',
                () => showQuranShareSheet(
                  context,
                  title: 'سورة ${surah.name}',
                  subtitle: 'الآية ${arabicDigits(a)}',
                  text: surah.ayat[a - 1],
                ),
              ),
              act(
                'grid',
                'المزيد',
                () => showAyahMenu(
                  context,
                  surah,
                  a,
                  onChanged: onChanged,
                  playFromHere: onPlay,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Hides the bars while reading down, brings them back on scroll up or a tap on the page.
mixin _ChromeToggle<T extends StatefulWidget> on State<T> {
  bool chrome = true;
  bool onScroll(UserScrollNotification n) {
    if (n.direction == ScrollDirection.reverse && chrome)
      setState(() => chrome = false);
    if (n.direction == ScrollDirection.forward && !chrome)
      setState(() => chrome = true);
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
                'حجم الخط · ${arabicDigits(size.round())}',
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
        if (tries < 40)
          Future.delayed(
            const Duration(milliseconds: 50),
            () => _jumpWhenReady(a, tries + 1),
          );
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
              ? 'السورة اتحمّلت، تقدر تسمعها من غير نت'
              : 'التحميل ماكملش، اتأكد من النت',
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
      body: Stack(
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
                    : toggleChrome(),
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
                        padding: const EdgeInsets.fromLTRB(14, 6, 14, 240),
                        child: surah == null
                            ? const SizedBox(height: 200)
                            : ListenableBuilder(
                                listenable: Listenable.merge([
                                  Recitation.I,
                                  Settings.I,
                                ]),
                                builder: (_, __) {
                                  final cur = Recitation.I.current;
                                  final starts = <int>[];
                                  var off = 0;
                                  for (var i = 0; i < surah.ayat.length; i++) {
                                    if (mark == i + 1) off += 1;
                                    starts.add(off);
                                    off +=
                                        surah.ayat[i].length +
                                        ' ﴿${arabicDigits(i + 1)}﴾ '.length;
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
                                              text:
                                                  'كنت واقف هنا · الآية ${arabicDigits(mark!)}',
                                              onTap: () =>
                                                  setState(() => hint = false),
                                            ),
                                          ),
                                        ),
                                      RoyalMushafPageFrame(
                                        rightHeader: meta
                                            ? 'الجزء ${arabicDigits(QuranMeta.juzOf(surah.n, mark ?? 1))} · الحزب ${arabicDigits(QuranMeta.hizbOf(surah.n, mark ?? 1))}'
                                            : 'القرآن الكريم',
                                        leftHeader:
                                            'سورة ${surah.name} · ${surah.meccan ? 'مكية' : 'مدنية'}',
                                        pageNumber: meta
                                            ? QuranMeta.pageOf(surah.n, at)
                                            : null,
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.stretch,
                                          children: [
                                            SurahFrame(surah.name),
                                            Text(
                                              '${surah.meccan ? 'مكية' : 'مدنية'} · ${arabicDigits(surah.ayat.length)} آية · ${SK.mushafShortName()}',
                                              textAlign: TextAlign.center,
                                              style: SK.t(11.5, c: SK.text3),
                                            ),
                                            const SizedBox(height: 12),
                                            if (surah.n != 1 && surah.n != 9)
                                              Padding(
                                                padding: const EdgeInsets.only(
                                                  bottom: 10,
                                                ),
                                                child: Text(
                                                  bismillah,
                                                  textAlign: TextAlign.center,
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
                                                        child: StopRibbon(),
                                                      ),
                                                    TextSpan(
                                                      text: surah.ayat[i],
                                                      recognizer: _tapFor(
                                                        i + 1,
                                                      ),
                                                      style:
                                                          (selected == i + 1 ||
                                                              (cur != null &&
                                                                  cur.$1 ==
                                                                      surah.n &&
                                                                  cur.$2 ==
                                                                      i + 1))
                                                          ? TextStyle(
                                                              backgroundColor: SK
                                                                  .lilac
                                                                  .withValues(
                                                                    alpha: 0.22,
                                                                  ),
                                                              color: SK.pearl,
                                                            )
                                                          : mark == i + 1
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
                                                                    .contains(
                                                                      '${surah.n}:${i + 1}',
                                                                    )
                                                                ? TextStyle(
                                                                    color: SK
                                                                        .lilacSoft,
                                                                  )
                                                                : null),
                                                    ),
                                                    ayahEnd(
                                                      i + 1,
                                                      recognizer: _numberTapFor(
                                                        i + 1,
                                                      ),
                                                    ),
                                                  ],
                                                ],
                                              ),
                                              textAlign: TextAlign.justify,
                                              textDirection: TextDirection.rtl,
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
                builder: (_, __) => ReaderTopBar(
                  title: surah == null ? '' : 'سورة ${surah.name}',
                  subtitle: meta
                      ? 'الجزء ${arabicDigits(QuranMeta.juzOf(surah.n, mark ?? 1))} · صفحة ${arabicDigits(QuranMeta.pageOf(surah.n, mark ?? 1))}'
                      : '',
                  actions: [
                    if (surah != null)
                      BarIcon(
                        'book',
                        tip: 'المصحف',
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
                        tip: 'تحميل التلاوة',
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
                      label: SK.mushafShortName(),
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
                    if (selected != null)
                      Padding(
                        padding: EdgeInsets.fromLTRB(
                          14,
                          18,
                          14,
                          Recitation.I.playing
                              ? 6
                              : 14 + MediaQuery.paddingOf(context).bottom,
                        ),
                        child: AyahActionBar(
                          surah: surah,
                          a: selected!,
                          onPlay: () => _play(selected! - 1),
                          onChanged: () => setState(() {}),
                          onClose: () => setState(() => selected = null),
                        ),
                      ),
                    if (MediaQuery.orientationOf(context) !=
                            Orientation.landscape &&
                        (selected == null || Recitation.I.playing))
                      slide(
                        top: false,
                        keep: true,
                        child: ReaderPlayerBar(
                          label: 'استمع للسورة',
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
              label: 'استمع للسورة',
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
        ],
      ),
    );
  }
}

// ---------- mushaf (604 pages, swipe like the printed mushaf) ----------

class MushafReader extends StatefulWidget {
  const MushafReader({super.key, this.page = 1});
  final int page;
  @override
  State<MushafReader> createState() => _MushafReaderState();
}

class _MushafReaderState extends State<MushafReader> with _ChromeToggle {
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
    if (p != page)
      pc.animateToPage(
        p - 1,
        duration: const Duration(milliseconds: 380),
        curve: Curves.easeOutCubic,
      );
  }

  @override
  void dispose() {
    _zoomHudTimer?.cancel();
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
      builder: (_, __) {
        final cur = Recitation.I.current;
        final selectedFont = Settings.I.quranFont;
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
              style: SK.q(size, h: 2.08, font: pageFont),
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
          if (mark == (s, a))
            spans.add(
              const WidgetSpan(
                alignment: PlaceholderAlignment.middle,
                child: StopRibbon(),
              ),
            );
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
                'الجزء ${arabicDigits(QuranMeta.juzOf(firstAyah.$1, firstAyah.$2))} · الحزب ${arabicDigits(QuranMeta.hizbOf(firstAyah.$1, firstAyah.$2))}',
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
      body: Stack(
        children: [
          Positioned.fill(child: ColoredBox(color: SK.bg)),
          Positioned.fill(
            child: all.isEmpty || QuranMeta.pages.isEmpty
                ? Center(child: CircularProgressIndicator(color: SK.lilac))
                : NotificationListener<UserScrollNotification>(
                    onNotification: (n) =>
                        n.metrics.axis == Axis.vertical ? onScroll(n) : false,
                    child: GestureDetector(
                      behavior: HitTestBehavior.translucent,
                      onTap: () => selected != null
                          ? setState(() => selected = null)
                          : toggleChrome(),
                      child: _TwoFingerPinchZoom(
                        value: size,
                        min: 20.0,
                        max: 38.0,
                        onChanged: _setSize,
                        onActiveChanged: _onPinchActiveChanged,
                        child: PageView.builder(
                          controller: pc,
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
                            final first = QuranMeta.ayatOn(p + 1, all).first;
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
                builder: (_, __) => ReaderTopBar(
                  title: first == null ? '' : 'سورة ${all[first.$1 - 1].name}',
                  subtitle: first == null
                      ? ''
                      : 'الجزء ${arabicDigits(QuranMeta.juzOf(first.$1, first.$2))} · صفحة ${arabicDigits(page)}',
                  actions: [
                    BarIcon(
                      _showPlayer && !Recitation.I.playing ? 'close' : 'headphones',
                      tip: _showPlayer ? 'إخفاء المشغّل' : 'استمع للصفحة',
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
                      tip: 'مشاركة الصفحة',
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
                              'صفحة ${arabicDigits(page)} · الجزء ${arabicDigits(QuranMeta.juzOf(first.$1, first.$2))}',
                          text: buf.toString().trim(),
                          isFullPage: true,
                        );
                      },
                    ),
                    LiquidGlassPill(
                      label: SK.mushafShortName(),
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
                            final firstAyah = QuranMeta.ayatOn(page, all).first;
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
                  if (sel != null && all.isNotEmpty)
                    Padding(
                      padding: EdgeInsets.fromLTRB(
                        14,
                        18,
                        14,
                        Recitation.I.playing
                            ? 6
                            : 14 + MediaQuery.paddingOf(context).bottom,
                      ),
                      child: AyahActionBar(
                        surah: all[sel.$1 - 1],
                        a: sel.$2,
                        onPlay: () => _play(sel.$1, sel.$2),
                        onChanged: () => setState(() {}),
                        onClose: () => setState(() => selected = null),
                      ),
                    ),
                  if (MediaQuery.orientationOf(context) !=
                          Orientation.landscape &&
                      _showPlayer &&
                      (sel == null || Recitation.I.playing))
                    slide(
                      top: false,
                      keep: true,
                      child: ReaderPlayerBar(
                        label: 'استمع للصفحة',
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
              label: 'استمع للصفحة',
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
        ],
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
Future<void> showSleepSheet(BuildContext context) => showModalBottomSheet(
  context: context,
  backgroundColor: Colors.transparent,
  builder: (ctx) {
    final r = Recitation.I;
    Widget opt(String label, VoidCallback onTap, {bool on = false}) => InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () {
        onTap();
        Navigator.pop(ctx);
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        margin: const EdgeInsets.symmetric(vertical: 2),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          color: on ? SK.candle.withValues(alpha: 0.10) : null,
          border: Border.all(
            color: on ? SK.candle.withValues(alpha: 0.4) : Colors.transparent,
          ),
        ),
        child: Row(
          children: [
            Text(label, style: SK.t(15.5)),
            const Spacer(),
            if (on) Ico('check', size: 17, color: SK.candle),
          ],
        ),
      ),
    );
    return Sheet(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 26),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Ico('moon', size: 18, color: SK.candle),
              const SizedBox(width: 8),
              Text('مؤقّت النوم', style: SK.t(20, w: FontWeight.w300)),
            ],
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(2, 4, 2, 10),
            child: Text(
              'الصوت بيوطى بالراحة لحد ما يقف',
              style: SK.t(12.5, c: SK.text3),
            ),
          ),
          LiquidGlassOptionGroup(
            children: [
              for (final m in [15, 30, 45, 60])
                opt(
                  '${arabicDigits(m)} دقيقة',
                  () => r.setSleep(Duration(minutes: m)),
                ),
              opt(
                'لحد آخر السورة',
                () => r.setSleep(null, endOfSurah: true),
                on: r.sleepEndOfSurah,
              ),
              if (r.sleepOn) opt('إلغاء المؤقّت', () => r.setSleep(null)),
            ],
          ),
        ],
      ),
    );
  },
);

/// Lays the Mushaf page out a little wider and scales it back down so the
/// text *reflows* into fewer lines: the page keeps the full screen width (no
/// narrow pillar) and fits the height whenever [minScale] allows it.
class _FitPage extends SingleChildRenderObjectWidget {
  const _FitPage({required this.maxHeight, required this.minScale, required super.child});
  final double maxHeight;
  final double minScale;

  @override
  _RenderFitPage createRenderObject(BuildContext context) => _RenderFitPage(maxHeight, minScale);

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
    _s = s;
    size = constraints.constrain(Size(w, c.size.height * s));
  }

  Matrix4 get _m => Matrix4.diagonal3Values(_s, _s, 1);

  @override
  void paint(PaintingContext context, Offset offset) {
    final c = child;
    if (c == null) return;
    if (_s == 1) return context.paintChild(c, offset);
    layer = context.pushTransform(needsCompositing, offset, _m, (ctx, o) => ctx.paintChild(c, o),
        oldLayer: layer is TransformLayer ? layer as TransformLayer : null);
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
  void applyPaintTransform(RenderBox child, Matrix4 transform) => transform.scale(_s, _s, 1);
}

