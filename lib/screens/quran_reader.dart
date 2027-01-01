import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/rendering.dart';

import 'dart:ui' show ImageFilter;

import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/l10n.dart';
import '../data/latin_names.dart';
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
import 'hifz/fade_screen.dart';
import '../services/haptics.dart';
import '../services/web_routes.dart';
import '../services/tafsir.dart';
import '../services/tasmee/tasmee_history.dart';
import '../services/tasmee/tasmee_live.dart';
import '../services/tasmee/tasmee_review.dart';
import '../widgets/tasmee_dock.dart';
import '../widgets/tasmee_review.dart' show ayatCount;
import '../widgets/tajweed_sheet.dart';

part 'quran_reader/reader_bars.dart';
part 'quran_reader/page_frame.dart';
part 'quran_reader/player_bar.dart';
part 'quran_reader/repeat_sheet.dart';
part 'quran_reader/ayah_actions.dart';
part 'quran_reader/pinch_zoom.dart';
part 'quran_reader/surah_reader.dart';
part 'quran_reader/mushaf_reader.dart';

/// T-79: a reader opened from the review starts reciting its ayat by itself.
void _beginReview(ReviewGroup? g, List<Surah> all) {
  if (g == null) return;
  TasmeeLive.I.begin(
    all[g.surah - 1],
    g.from,
    to: g.to,
    // T-102: a passage just memorized may have nothing due in it
    review: TasmeeReview.due().any(
      (i) => i.surah == g.surah && i.ayah >= g.from && i.ayah <= g.to,
    ),
  );
}

// ---------- shared ayah actions ----------

/// «بالإنجليزي» / "In English", or the app language's own name (T-50).
String _translationLabel() => switch (L10n.lang) {
  'ar' => 'بالإنجليزي',
  'en' => 'In English',
  final c => L10n.languages.firstWhere((l) => l.$1 == c).$2,
};

Future<String> _fetch(int s, int a, String edition) async {
  // T-16: licensed source (QuranEnc.com terms: verbatim text + credit + version).
  // T-50: the translation follows the app language (two sources, see Tafsir).
  final src = edition == 'en.sahih'
      ? Tafsir.translationFor(L10n.lang)
      : Tafsir.muyassar;
  final t = await Tafsir.ayah(src, s, a);
  if (t == null) {
    return L10n.tr(
      'ده بيتجاب من النت، اتأكد إنك متوصّل.',
      'This needs an internet connection.',
    );
  }
  final v = t.version == null ? '' : ' · v${t.version}';
  return '${t.text}\n\n— ${L10n.tr(src.nameAr, src.nameEn)} · ${t.site}$v';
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
  // the caller (the ayah arch) closes as this sheet opens: anything opened
  // from here hangs on the navigator, which outlives both
  final host = Navigator.of(context).context;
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
                  top: Radius.circular(20),
                  bottom: Radius.circular(20),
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
      );
      final reciter = properName(reciterById(st.reciter).name);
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
                    host,
                    L10n.tr(
                      'التفسير الميسّر · ${surah.name} ${arabicDigits(a)}',
                      'Tafsir al-Muyassar · ${surah.displayName} $a',
                    ),
                    _fetch(surah.n, a, 'ar.muyassar'),
                  ),
                ),
                stone(
                  'translate',
                  _translationLabel(),
                  Tafsir.translationFor(L10n.lang).nameEn,
                  () => _show(
                    host,
                    '${_translationLabel()} · ${Tafsir.translationFor(L10n.lang).nameEn}',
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
                    host,
                    title: 'سورة ${surah.name}',
                    subtitle: 'الآية ${arabicDigits(a)}',
                    text: surah.ayat[a - 1],
                    sura: surah.n,
                    ayah: a,
                  ),
                ),
                // T-51: read this ayah aloud and hear back the tajweed remarks
                stone(
                  'sound',
                  L10n.tr('تجويدي', 'Tajweed'),
                  L10n.tr('صحّح المدود', 'Check madd & more'),
                  () => showTajweedSheet(host, surah, a),
                ),
              ],
            ),
            const SizedBox(height: 8),
            // memorizing it
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // T-51: recite from this ayah, from memory
                stone(
                  'mic',
                  L10n.tr('سمّع من هنا', 'Tasmee from here'),
                  L10n.tr('من حفظك', 'From memory'),
                  () => TasmeeLive.I.begin(surah, a),
                ),
                // T-102
                stone(
                  'book',
                  L10n.tr('إخفاء الكلمات', 'Hide the words'),
                  L10n.tr('تحفظها خطوة بخطوة', 'Learn it step by step'),
                  () => Navigator.of(host).push(
                    MaterialPageRoute<void>(
                      builder: (_) => FadeScreen(surah: surah.n, ayah: a),
                    ),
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
        Flexible(
          child: Text(
            L10n.tr('وقفت هنا', 'You stopped here'),
            style: SK.t(11.5, w: FontWeight.w600, c: SK.ink, h: 1.2),
          ),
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
  Widget build(BuildContext context) => Semantics(
    button: onTap != null ? true : null,
    child: GestureDetector(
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
///
/// [weak] (T-51): Tasmee keeps slipping on this ayah — a small soft-red dot
/// sits on the medallion's rim, inside its box so no line ever moves.
WidgetSpan ayahEnd(
  int n, {
  Color? c,
  GestureRecognizer? recognizer,
  bool weak = false,
}) => WidgetSpan(
  alignment: PlaceholderAlignment.middle,
  child: Padding(
    padding: const EdgeInsets.symmetric(horizontal: 2),
    child: Semantics(
      button: true,
      label: weak
          ? L10n.tr(
              'رقم الآية ${arabicDigits(n)}، محتاجة مراجعة',
              'Ayah $n, needs review',
            )
          : L10n.tr('رقم الآية ${arabicDigits(n)}', 'Ayah $n'),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: recognizer is TapGestureRecognizer
            ? () => recognizer.onTap?.call()
            : null,
        child: CustomPaint(
          size: const Size.square(26),
          painter: AyahNumberMedallionPainter(c ?? SK.candle),
          foregroundPainter: weak ? const _WeakDotPainter() : null,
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

/// The «محتاجة مراجعة» dot on a weak ayah's number (top of the rim).
class _WeakDotPainter extends CustomPainter {
  const _WeakDotPainter();
  @override
  void paint(Canvas canvas, Size size) {
    final o = Offset(size.width / 2, 2.6);
    canvas
      ..drawCircle(o, 3.4, Paint()..color = SK.bg)
      ..drawCircle(
        o,
        2.5,
        Paint()..color = Color.lerp(SK.danger, SK.pearl, 0.15)!,
      );
  }

  @override
  bool shouldRepaint(covariant _WeakDotPainter old) => false;
}

// ---------- reader chrome (formal symmetrical Liquid Glass top bar & audio dock) ----------
