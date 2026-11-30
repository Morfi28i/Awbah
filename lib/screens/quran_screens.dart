import 'package:material_ui/material_ui.dart';

import '../data/l10n.dart';
import '../data/quran.dart';
import '../theme.dart';
import '../widgets/ico.dart';
import '../widgets/motion.dart';
import 'home.dart';
import 'quran_reader.dart';

export 'quran_reader.dart' show SurahReader, MushafReader, openMushaf, pickReciter;

/// Surah number inside an eight-pointed star (two overlapping squares), sized so even "١١٤" fits.
class SurahBadge extends StatelessWidget {
  const SurahBadge(this.n, {super.key});
  final int n;
  @override
  Widget build(BuildContext context) => SizedBox(
        width: 38,
        height: 38,
        child: CustomPaint(
          painter: _StarPainter(SK.isDark),
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: FittedBox(fit: BoxFit.scaleDown, child: Text(arabicDigits(n), style: SK.t(12.5, w: FontWeight.w500, c: SK.lilacSoft, h: 1))),
            ),
          ),
        ),
      );
}

class _StarPainter extends CustomPainter {
  const _StarPainter(this.isDark);
  final bool isDark;
  @override
  void paint(Canvas canvas, Size s) {
    final c = s.center(Offset.zero);
    final r = s.width * 0.36;
    final fill = Paint()..color = SK.lilac.withValues(alpha: 0.10);
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = SK.lilac.withValues(alpha: 0.75);
    for (final a in [0.0, 0.7853981633974483]) {
      canvas.save();
      canvas.translate(c.dx, c.dy);
      canvas.rotate(a);
      final rect = RRect.fromRectAndRadius(Rect.fromCenter(center: Offset.zero, width: r * 2, height: r * 2), const Radius.circular(3));
      canvas.drawRRect(rect, fill);
      canvas.drawRRect(rect, line);
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_StarPainter o) => o.isDark != isDark;
}

void openSurah(BuildContext context, int n, {int? ayah}) => Navigator.push(context, MaterialPageRoute(builder: (_) => SurahReader(n: n, ayah: ayah))).then((_) => ReadMark.load());

class QuranTab extends StatefulWidget {
  const QuranTab({super.key});
  @override
  State<QuranTab> createState() => _QuranTabState();
}

class _QuranTabState extends State<QuranTab> {
  List<Surah> all = [];
  String q = '';
  ReadMark? mark;

  @override
  void initState() {
    super.initState();
    Quran.load().then((v) => setState(() => all = v));
    QuranMeta.load().then((_) => mounted ? setState(() {}) : null);
    ReadMark.load();
    ReadMark.notifier.addListener(_onMark);
  }

  void _onMark() => mounted ? setState(() => mark = ReadMark.notifier.value) : null;

  @override
  void dispose() {
    ReadMark.notifier.removeListener(_onMark);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final list = q.isEmpty ? all : all.where((s) => s.name.contains(q) || s.n.toString() == q).toList();
    final m = mark;
    final last = all.isEmpty || m == null ? null : all[m.s - 1];
    return TabPage(
      image: 'assets/bg/quran.jpg',
      sheetTop: 170,
      sheet: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(L10n.tr('القرآن الكريم', 'The Noble Qur’an'), style: SK.t(26, w: FontWeight.w300)),
        const SizedBox(height: 12),
        MotionReveal(
          index: 0,
          child: Glass(
            radius: 14,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(children: [
              Ico('search', size: 18, color: SK.text3),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  onChanged: (v) => setState(() => q = v.trim()),
                  style: SK.t(15),
                  decoration: InputDecoration(border: InputBorder.none, hintText: L10n.tr('اسم السورة أو رقمها', 'Surah name or number'), hintStyle: SK.t(15, c: SK.text3)),
                ),
              ),
            ]),
          ),
        ),
        const SizedBox(height: 12),
        if (q.isEmpty)
          MotionReveal(
            index: 1,
            child: PressScale(
              onTap: () => openMushaf(context),
              child: LiquidShimmer(
                radius: 24,
                child: LilacGlass(
                  radius: 24,
                  padding: const EdgeInsets.all(16),
                  child: Row(children: [
                    Ico('book', size: 24, color: SK.lilacSoft),
                    const SizedBox(width: 12),
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(L10n.tr('المصحف', 'Mushaf'), style: SK.t(19)),
                      Text(L10n.tr('٦٠٤ صفحة · قلّب زي المصحف الورقي · استماع آية بآية', '604 pages · swipe like the printed Mushaf · ayah-by-ayah audio'), style: SK.t(12, c: SK.lilacSoft)),
                    ])),
                    Ico('fwd', size: 18, color: SK.lilacSoft),
                  ]),
                ),
              ),
            ),
          ),
        const SizedBox(height: 12),
        if (last != null && m != null && q.isEmpty)
          MotionReveal(index: 2, child: ContinueReading(surah: last, mark: m, onTap: () => openSurah(context, last.n, ayah: m.a))),
        const SizedBox(height: 12),
        MotionReveal(
          index: 3,
          child: Glass(
            radius: 24,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Column(children: [
              for (var i = 0; i < list.length; i++)
                InkWell(
                  onTap: () => openSurah(context, list[i].n),
                  child: Container(
                    height: 58,
                    decoration: BoxDecoration(border: i < list.length - 1 ? Border(bottom: BorderSide(color: SK.sep)) : null),
                    child: Row(children: [
                      SurahBadge(list[i].n),
                      const SizedBox(width: 12),
                      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children: [
                        Text(list[i].name, style: SK.t(15.5)),
                        Text('${list[i].meccan ? 'مكية' : 'مدنية'} · ${list[i].ayat.length} آية', style: SK.t(11.5, c: SK.text3)),
                      ])),
                    ]),
                  ),
                ),
            ]),
          ),
        ),
      ]),
    );
  }
}




/// "Continue reading": the exact ayah you stopped at, its words in the mushaf hand,
/// where it sits (page, juz) and how far you are through the surah.
class ContinueReading extends StatelessWidget {
  const ContinueReading({super.key, required this.surah, required this.mark, required this.onTap});
  final Surah surah;
  final ReadMark mark;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final a = mark.a.clamp(1, surah.ayat.length);
    final frac = a / surah.ayat.length;
    final meta = QuranMeta.pages.isNotEmpty;
    return PressScale(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          gradient: LinearGradient(begin: Alignment.topRight, end: Alignment.bottomLeft, colors: [SK.candle.withValues(alpha: 0.10), SK.isDark ? SK.pearl.withValues(alpha: 0.04) : SK.glassTint]),
          border: Border.all(color: SK.candle.withValues(alpha: 0.32)),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            Ico('bookmark', size: 15, color: SK.candle),
            const SizedBox(width: 6),
            Text('كمّل من مكان ما وقفت', style: SK.t(12.5, c: SK.candle)),
            const Spacer(),
            Text(mark.ago, style: SK.t(11.5, c: SK.text3)),
          ]),
          const SizedBox(height: 8),
          Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('سورة ${surah.name}', style: SK.t(20)),
                Text(
                  'الآية ${arabicDigits(a)}${meta ? ' · صفحة ${arabicDigits(QuranMeta.pageOf(surah.n, a))} · الجزء ${arabicDigits(QuranMeta.juzOf(surah.n, a))}' : ''}',
                  style: SK.t(12, c: SK.text2),
                ),
              ]),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(color: SK.candle, borderRadius: BorderRadius.circular(999)),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Text('كمّل', style: SK.t(13.5, w: FontWeight.w600, c: SK.ink)),
                const SizedBox(width: 4),
                Ico('fwd', size: 14, color: SK.ink),
              ]),
            ),
          ]),
          const SizedBox(height: 10),
          Text(surah.ayat[a - 1], maxLines: 1, overflow: TextOverflow.ellipsis, textDirection: TextDirection.rtl, style: SK.q(19, c: SK.text2, h: 1.7)),
          const SizedBox(height: 10),
          Row(children: [
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(99),
                child: LinearProgressIndicator(value: frac, minHeight: 4, color: SK.candle, backgroundColor: SK.track),
              ),
            ),
            const SizedBox(width: 10),
            Text('${arabicDigits((frac * 100).round())}٪ من السورة', style: SK.t(11.5, c: SK.text3)),
          ]),
        ]),
      ),
    );
  }
}
