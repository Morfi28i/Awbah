import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../data/l10n.dart';
import '../data/prayer.dart';
import '../data/settings.dart';
import '../services/haptics.dart';
import '../theme.dart';
import 'more.dart';

/// A watch screen AWBAH can draw a face for. Oraimo watches run a closed OS (no
/// third-party apps), but oraimo Health uploads any phone photo as a "photo dial", so AWBAH
/// draws the dial at the watch's exact pixel size and hands it over through the share sheet.
class WatchScreen {
  const WatchScreen(this.ar, this.en, this.w, this.h, {this.round = false});
  final String ar, en;
  final int w, h;
  final bool round;
  // \u2066…\u2069 keeps "240×282" in reading order inside Arabic text.
  String get label => '${L10n.tr(ar, en)} · \u2066$w×$h\u2069';
}

/// Every pixel size published for current oraimo watches, plus common generic sizes.
const watchScreens = [
  WatchScreen(
    'مستطيلة ٢٫٠١″ (Watch 4 Plus وأشباهها)',
    '2.01″ rectangle (Watch 4 Plus & similar)',
    240,
    282,
  ),
  WatchScreen(
    'مستطيلة AMOLED ٢٫٠١″ (Nova AM)',
    '2.01″ AMOLED rectangle (Nova AM)',
    390,
    450,
  ),
  WatchScreen(
    'مستطيلة AMOLED ١٫٩٥″ (Watch ES 2)',
    '1.95″ AMOLED rectangle (Watch ES 2)',
    410,
    502,
  ),
  WatchScreen(
    'دائرية ١٫٣٩″ (Watch 2R)',
    '1.39″ round (Watch 2R)',
    360,
    360,
    round: true,
  ),
  WatchScreen(
    'دائرية AMOLED ١٫٤٣″ (Watch ER)',
    '1.43″ AMOLED round (Watch ER)',
    466,
    466,
    round: true,
  ),
  WatchScreen('مستطيلة صغيرة ١٫٦٩″', '1.69″ small rectangle', 240, 280),
];

enum DialStyle { sky, mihrab, prayers, ayah }

/// Everything a dial needs, resolved before painting so the painter stays pure.
class DialData {
  DialData({required this.ar, required this.hijri, required this.times});
  final bool ar;
  final String hijri;
  final List<(String, String)> times;

  static DialData now() {
    final s = Settings.I;
    final day = PrayerEngine.today();
    const order = [
      Prayer.fajr,
      Prayer.dhuhr,
      Prayer.asr,
      Prayer.maghrib,
      Prayer.isha,
    ];
    return DialData(
      ar: !L10n.isEn,
      hijri: uiHijriLabel(day.date, adjust: s.hijriAdjust),
      times: [
        for (final p in order)
          (
            uiPrayerLabel(p, day.date),
            L10n.isEn ? fmtTime(day.times[p]!) : fmtTimeAr(day.times[p]!),
          ),
      ],
    );
  }
}

/// AWBAH palette (AGENTS.md §2): OLED black sky, Misty Sage-Teal, Smoky Slate hairlines, Pearl.
const _sage = Tone.sage, _sageLt = Tone.mist, _slate = Tone.smoke;
const _pearl = Tone.pearl, _night = Tone.night;

class DialPainter extends CustomPainter {
  DialPainter(this.style, this.round, this.data);
  final DialStyle style;
  final bool round;
  final DialData data;

  @override
  void paint(Canvas c, Size z) {
    final w = z.width, h = z.height, u = math.min(w, h) / 100;
    final full = Offset.zero & z;
    if (round) c.clipPath(Path()..addOval(full));
    // Living night sky: true black with a faint sage glow behind the moon.
    c.drawRect(full, Paint()..color = Colors.black);
    c.drawRect(
      full,
      Paint()
        ..shader = ui.Gradient.radial(
          Offset(w * .5, h * .22),
          math.max(w, h) * .75,
          [
            _sage.withValues(alpha: .20),
            _night.withValues(alpha: .6),
            Colors.black,
          ],
          [0, .45, 1],
        ),
    );
    _stars(c, z, u);
    switch (style) {
      case DialStyle.sky:
        _moon(c, Offset(w * .74, h * .2), u * 9);
        _octagram(
          c,
          Offset(w * .5, h * .74),
          u * 13,
          _sage.withValues(alpha: .5),
          u * .45,
        );
        _brand(c, z, u, h * .9);
      case DialStyle.mihrab:
        _arch(c, z, u);
        _moon(c, Offset(w * .5, h * .3), u * 6);
        _brand(c, z, u, h * .9);
      case DialStyle.prayers:
        _moon(
          c,
          round ? Offset(w * .5, h * .2) : Offset(w * .82, h * .14),
          u * 6,
        );
        _prayers(c, z, u);
      case DialStyle.ayah:
        _moon(c, Offset(w * .5, h * .2), u * 6);
        _text(
          c,
          'أَلَا بِذِكْرِ اللَّهِ تَطْمَئِنُّ الْقُلُوبُ',
          Offset(w * .5, h * .66),
          w * .8,
          u * 6.2,
          _pearl,
          font: SK.amiri,
          fw: FontWeight.w400,
        );
        _text(
          c,
          'الرعد: ٢٨',
          Offset(w * .5, h * .77),
          w * .8,
          u * 3.6,
          _sageLt,
        );
        _brand(c, z, u, h * .9);
    }
    // Hairline rim, so the dial reads as an AWBAH glass surface on the watch.
    final rim = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1, u * .5)
      ..shader = ui.Gradient.linear(
        Offset.zero,
        Offset(w, h),
        [
          Colors.white.withValues(alpha: .45),
          _sageLt.withValues(alpha: .25),
          _slate.withValues(alpha: .35),
        ],
        [0, .5, 1],
      );
    final inset = rim.strokeWidth / 2;
    if (round) {
      c.drawOval(full.deflate(inset), rim);
    } else {
      c.drawRRect(
        RRect.fromRectAndRadius(full.deflate(inset), Radius.circular(u * 9)),
        rim,
      );
    }
  }

  void _stars(Canvas c, Size z, double u) {
    final r = math.Random(28);
    final p = Paint();
    for (var i = 0; i < 46; i++) {
      final o = Offset(
        r.nextDouble() * z.width,
        r.nextDouble() * z.height * .62,
      );
      p.color = _pearl.withValues(alpha: .25 + r.nextDouble() * .55);
      c.drawCircle(o, u * (.25 + r.nextDouble() * .45), p);
    }
  }

  void _moon(Canvas c, Offset o, double r) {
    c.drawCircle(
      o,
      r * 2.2,
      Paint()
        ..shader = ui.Gradient.radial(o, r * 2.2, [
          _sageLt.withValues(alpha: .28),
          Colors.transparent,
        ]),
    );
    // Crescent: full disc minus an offset disc.
    final moon = Path.combine(
      PathOperation.difference,
      Path()..addOval(Rect.fromCircle(center: o, radius: r)),
      Path()..addOval(
        Rect.fromCircle(center: o + Offset(r * .45, -r * .2), radius: r * .86),
      ),
    );
    c.drawPath(
      moon,
      Paint()
        ..shader = ui.Gradient.linear(o - Offset(r, r), o + Offset(r, r), [
          _pearl,
          _sageLt,
        ]),
    );
  }

  /// The 8-point Islamic star (two overlapping squares).
  void _octagram(Canvas c, Offset o, double r, Color col, double sw) {
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = sw
      ..color = col;
    for (final a in [0.0, math.pi / 4]) {
      final path = Path();
      for (var i = 0; i < 4; i++) {
        final t = a + i * math.pi / 2;
        final pt = o + Offset(math.cos(t), math.sin(t)) * r;
        i == 0 ? path.moveTo(pt.dx, pt.dy) : path.lineTo(pt.dx, pt.dy);
      }
      c.drawPath(path..close(), p);
    }
    c.drawCircle(o, r * .42, p..color = col.withValues(alpha: col.a * .7));
  }

  void _arch(Canvas c, Size z, double u) {
    final w = z.width, h = z.height;
    final l = w * .2, r = w * .8, top = h * .1, base = h * .8, sh = h * .42;
    final path = Path()
      ..moveTo(l, base)
      ..lineTo(l, sh)
      ..cubicTo(l, top + (sh - top) * .35, w * .36, top + 6 * u, w * .5, top)
      ..cubicTo(w * .64, top + 6 * u, r, top + (sh - top) * .35, r, sh)
      ..lineTo(r, base);
    c.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = u * .7
        ..shader = ui.Gradient.linear(Offset(0, top), Offset(0, base), [
          _sageLt.withValues(alpha: .85),
          _sage.withValues(alpha: .15),
        ]),
    );
    c.drawLine(
      Offset(w * .12, base),
      Offset(w * .88, base),
      Paint()
        ..strokeWidth = u * .4
        ..color = _slate,
    );
  }

  void _brand(Canvas c, Size z, double u, double y) {
    _text(
      c,
      data.ar ? 'أَوْبَة' : 'AWBAH',
      Offset(z.width / 2, y),
      z.width * .8,
      u * 4.4,
      _sageLt,
      ls: data.ar ? 0 : u * 1.2,
      fw: FontWeight.w600,
    );
  }

  void _prayers(Canvas c, Size z, double u) {
    final w = z.width, h = z.height;
    _text(
      c,
      data.hijri,
      Offset(w / 2, h * .46),
      w * .82,
      math.max(u * 4, 11),
      _sageLt,
    );
    final top = h * .53,
        rowH = h * (round ? .066 : .072),
        half = w * (round ? .28 : .36);
    for (var i = 0; i < data.times.length; i++) {
      final y = top + rowH * i + rowH / 2;
      final (name, t) = data.times[i];
      final lead = data.ar ? w / 2 + half : w / 2 - half,
          trail = data.ar ? w / 2 - half : w / 2 + half;
      _text(
        c,
        name,
        Offset(lead, y),
        w * .4,
        math.max(u * 4.3, 12.5),
        _pearl,
        align: data.ar ? TextAlign.right : TextAlign.left,
      );
      _text(
        c,
        t,
        Offset(trail, y),
        w * .4,
        math.max(u * 4.3, 12.5),
        _sageLt,
        align: data.ar ? TextAlign.left : TextAlign.right,
      );
      if (i < data.times.length - 1) {
        c.drawLine(
          Offset(w / 2 - half, y + rowH / 2),
          Offset(w / 2 + half, y + rowH / 2),
          Paint()
            ..strokeWidth = math.max(1, u * .2)
            ..color = _slate.withValues(alpha: .6),
        );
      }
    }
    _text(
      c,
      data.ar ? 'أَوْبَة' : 'AWBAH',
      Offset(w / 2, top + rowH * 5 + u * 4.5),
      w * .6,
      math.max(u * 3.2, 10),
      _sage,
      ls: data.ar ? 0 : u,
      fw: FontWeight.w600,
    );
  }

  /// Draws [s] centred on [o] (or anchored at its edge for left/right alignment).
  void _text(
    Canvas c,
    String s,
    Offset o,
    double maxW,
    double size,
    Color col, {
    String? font,
    FontWeight fw = FontWeight.w400,
    double ls = 0,
    TextAlign align = TextAlign.center,
  }) {
    final tp = TextPainter(
      text: TextSpan(
        text: s,
        style: TextStyle(
          fontFamily: font ?? SK.ui,
          fontFamilyFallback: const [SK.plex],
          fontSize: size,
          fontWeight: fw,
          color: col,
          letterSpacing: ls,
          height: 1.25,
        ),
      ),
      textAlign: align,
      textDirection: data.ar ? TextDirection.rtl : TextDirection.ltr,
      maxLines: 2,
      ellipsis: '…',
    )..layout(maxWidth: maxW);
    final dx = switch (align) {
      TextAlign.right => o.dx - tp.width,
      TextAlign.left => o.dx,
      _ => o.dx - tp.width / 2,
    };
    tp.paint(c, Offset(dx, o.dy - tp.height / 2));
  }

  @override
  bool shouldRepaint(DialPainter o) =>
      o.style != style || o.round != round || o.data != data;
}

/// Renders the dial at the watch's exact pixel size as PNG bytes.
Future<Uint8List> renderDial(WatchScreen s, DialStyle st, DialData d) async {
  final rec = ui.PictureRecorder();
  DialPainter(
    st,
    s.round,
    d,
  ).paint(Canvas(rec), Size(s.w.toDouble(), s.h.toDouble()));
  final img = await rec.endRecording().toImage(s.w, s.h);
  final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
  return bytes!.buffer.asUint8List();
}

class WatchFacesScreen extends StatefulWidget {
  const WatchFacesScreen({super.key});
  @override
  State<WatchFacesScreen> createState() => _WatchFacesScreenState();
}

class _WatchFacesScreenState extends State<WatchFacesScreen> {
  WatchScreen screen = watchScreens.first;
  DialStyle style = DialStyle.sky;
  late DialData data = DialData.now();
  bool busy = false;

  static String styleName(DialStyle s) => switch (s) {
    DialStyle.sky => L10n.tr('سماء الليل', 'Night sky'),
    DialStyle.mihrab => L10n.tr('المحراب', 'Mihrab'),
    DialStyle.prayers => L10n.tr('مواقيت النهارده', "Today's prayers"),
    DialStyle.ayah => L10n.tr('آية', 'Verse'),
  };

  Future<void> _save() async {
    if (busy) return;
    Haptics.mediumImpact();
    setState(() => busy = true);
    try {
      data = DialData.now();
      final bytes = await renderDial(screen, style, data);
      final name = 'awbah_dial_${style.name}_${screen.w}x${screen.h}.png';
      final XFile file;
      if (kIsWeb) {
        file = XFile.fromData(bytes, mimeType: 'image/png', name: name);
      } else {
        final f = File('${(await getTemporaryDirectory()).path}/$name');
        await f.writeAsBytes(bytes);
        file = XFile(f.path, mimeType: 'image/png');
      }
      await SharePlus.instance.share(
        ShareParams(files: [file], fileNameOverrides: [name]),
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: SK.plum,
            content: Text(
              L10n.tr(
                'تعذّر تجهيز الصورة، جرّب تاني',
                'Could not make the image, try again',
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

  Widget _chip(String label, bool on, VoidCallback tap) => Semantics(
    button: true,
    child: GestureDetector(
      onTap: () {
        Haptics.selectionClick();
        tap();
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          color: on ? _sage.withValues(alpha: .28) : Colors.transparent,
          border: Border.all(
            color: on ? _sageLt : _slate.withValues(alpha: .6),
          ),
        ),
        child: Text(label, style: SK.t(13, c: on ? SK.pearl : SK.text2)),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final aspect = screen.w / screen.h;
    return FeaturePage(
      title: L10n.tr('واجهات ساعة أوبة', 'AWBAH watch faces'),
      image: 'assets/bg/isha.jpg',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            L10n.tr(
              'لساعات أورايمو وأي ساعة بتقبل «صورة كخلفية»: اختار مقاس ساعتك والشكل، احفظ الصورة، وارفعها من تطبيق الساعة.',
              'For oraimo and any watch that takes a photo dial: pick your watch size and a style, save the image, then upload it from your watch app.',
            ),
            style: SK.t(13.5, c: SK.text2, h: 1.7),
          ),
          const SizedBox(height: 18),
          Center(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 320),
              child: Container(
                key: ValueKey('${screen.w}x${screen.h}-${style.name}'),
                height: 260,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Tone.obsidian,
                  borderRadius: BorderRadius.circular(screen.round ? 200 : 46),
                  boxShadow: [
                    BoxShadow(
                      color: _sage.withValues(alpha: .18),
                      blurRadius: 30,
                    ),
                  ],
                ),
                child: AspectRatio(
                  aspectRatio: aspect,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(
                      screen.round ? 200 : 32,
                    ),
                    child: CustomPaint(
                      painter: DialPainter(style, screen.round, data),
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 20),
          Text(L10n.tr('الشكل', 'Style'), style: SK.t(15, w: FontWeight.w600)),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final s in DialStyle.values)
                _chip(
                  styleName(s),
                  s == style,
                  () => setState(() => style = s),
                ),
            ],
          ),
          if (style == DialStyle.prayers)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                L10n.tr(
                  'المواقيت بتتحسب لمدينتك النهارده. المواقيت بتتغيّر كل يوم، فجدّد الصورة كل كام يوم.',
                  "Times are for your city today. They shift daily, so refresh the image every few days.",
                ),
                style: SK.t(12.5, c: SK.text2, h: 1.6),
              ),
            ),
          const SizedBox(height: 18),
          Text(
            L10n.tr('مقاس الساعة', 'Watch size'),
            style: SK.t(15, w: FontWeight.w600),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final s in watchScreens)
                _chip(s.label, s == screen, () => setState(() => screen = s)),
            ],
          ),
          const SizedBox(height: 22),
          Semantics(
            button: true,
            child: GestureDetector(
              onTap: _save,
              child: Container(
                height: 54,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(27),
                  gradient: const LinearGradient(colors: [_sageLt, _sage]),
                ),
                child: busy
                    ? const SizedBox.square(
                        dimension: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.black,
                        ),
                      )
                    : Text(
                        L10n.tr('احفظ / شارك الصورة', 'Save / share image'),
                        style: SK.t(16, w: FontWeight.w700, c: Colors.black),
                      ),
              ),
            ),
          ),
          const SizedBox(height: 22),
          Glass(
            radius: 20,
            padding: const EdgeInsets.all(14),
            child: Text(
              L10n.tr(
                'إزاي تحطها على ساعة أورايمو:\n'
                    '١. احفظ الصورة (من قايمة المشاركة اختار «حفظ في الصور» أو Gallery).\n'
                    '٢. افتح oraimo Health ← الجهاز ← Watch face / Dial ← Custom (صورة).\n'
                    '٣. اختار الصورة، وحدّد مكان الساعة فوق المنطقة الفاضية، واضغط Sync.\n\n'
                    'وعشان الأذان والأذكار يوصلوا الساعة: في oraimo Health ← Notifications فعّل «أوبة»، وفي أوبة خلي الإشعارات شغالة.',
                'Putting it on an oraimo watch:\n'
                    '1. Save the image (in the share sheet pick “Save to Photos” / Gallery).\n'
                    '2. Open oraimo Health → Device → Watch face / Dial → Custom (photo).\n'
                    '3. Pick the image, place the clock over the empty area, then Sync.\n\n'
                    'For adhan and adhkar on the watch: in oraimo Health → Notifications turn on “AWBAH”, and keep AWBAH notifications on.',
              ),
              style: SK.t(13, c: SK.text2, h: 1.75),
            ),
          ),
        ],
      ),
    );
  }
}
