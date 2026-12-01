import 'package:material_ui/material_ui.dart';

import '../data/l10n.dart';
import '../data/quran.dart';
import '../theme.dart';
import '../widgets/ico.dart';
import '../widgets/motion.dart';
import 'home.dart';
import 'quran_reader.dart';

export 'quran_reader.dart'
    show SurahReader, MushafReader, openMushaf, pickReciter;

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
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              arabicDigits(n),
              style: SK.t(12.5, w: FontWeight.w500, c: SK.lilacSoft, h: 1),
            ),
          ),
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
      final rect = RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset.zero, width: r * 2, height: r * 2),
        const Radius.circular(3),
      );
      canvas.drawRRect(rect, fill);
      canvas.drawRRect(rect, line);
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_StarPainter o) => o.isDark != isDark;
}

void openSurah(BuildContext context, int n, {int? ayah}) => Navigator.push(
  context,
  MaterialPageRoute(
    builder: (_) => SurahReader(n: n, ayah: ayah),
  ),
).then((_) => ReadMark.load());

class QuranTab extends StatefulWidget {
  const QuranTab({super.key});
  @override
  State<QuranTab> createState() => _QuranTabState();
}

class _QuranTabState extends State<QuranTab> {
  List<Surah> all = [];
  String q = '';
  ReadMark? mark;
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    Quran.load().then((v) => setState(() => all = v));
    QuranMeta.load().then((_) => mounted ? setState(() {}) : null);
    ReadMark.load();
    ReadMark.notifier.addListener(_onMark);
  }

  void _onMark() =>
      mounted ? setState(() => mark = ReadMark.notifier.value) : null;

  @override
  void dispose() {
    ReadMark.notifier.removeListener(_onMark);
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final list = q.isEmpty
        ? all
        : all.where((s) => s.name.contains(q) || s.n.toString() == q).toList();
    final m = mark;
    final last = all.isEmpty || m == null || m.s < 1 || m.s > all.length
        ? null
        : all[m.s - 1];
    return TabPage(
      image: 'assets/bg/quran.jpg',
      sheetTop: 170,
      sheet: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      L10n.tr('مَجَالِسُ النُّور', 'A QUIET PLACE TO READ'),
                      style: SK.t(
                        10.5,
                        w: FontWeight.w600,
                        c: SK.candle,
                        ls: 1.2,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      L10n.tr('القرآن الكريم', 'The Noble Qur’an'),
                      style: SK.t(28, w: FontWeight.w500),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      L10n.tr(
                        'اقرأ، واستمع، وتابع وِردك',
                        'Read, listen, and keep your place',
                      ),
                      style: SK.t(13, c: SK.text3),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Container(
                width: 54,
                height: 54,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      SK.candle.withValues(alpha: 0.28),
                      SK.plum.withValues(alpha: 0.70),
                    ],
                  ),
                  border: Border.all(color: SK.candle.withValues(alpha: 0.50)),
                  boxShadow: [
                    BoxShadow(
                      color: SK.candle.withValues(alpha: 0.16),
                      blurRadius: 18,
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),
                child: Center(
                  child: Ico('book', size: 24, color: SK.lilacSoft),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              _QuranMetric(
                value: L10n.tr('١١٤', '114'),
                label: L10n.tr('سورة', 'Surahs'),
              ),
              const SizedBox(width: 8),
              _QuranMetric(
                value: L10n.tr('٣٠', '30'),
                label: L10n.tr('جزءاً', 'Juz'),
              ),
              const SizedBox(width: 8),
              _QuranMetric(
                value: L10n.tr('٦٠٤', '604'),
                label: L10n.tr('صفحة', 'Pages'),
              ),
            ],
          ),
          const SizedBox(height: 16),
          MotionReveal(
            index: 0,
            child: Glass(
              radius: 18,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
              blur: 8,
              child: Row(
                children: [
                  Ico('search', size: 19, color: SK.lilacSoft),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: _searchController,
                      onChanged: (v) => setState(() => q = v.trim()),
                      style: SK.t(15),
                      decoration: InputDecoration(
                        border: InputBorder.none,
                        hintText: L10n.tr(
                          'اسم السورة أو رقمها',
                          'Surah name or number',
                        ),
                        hintStyle: SK.t(15, c: SK.text3),
                      ),
                    ),
                  ),
                  if (q.isNotEmpty)
                    IconButton(
                      tooltip: L10n.tr('مسح البحث', 'Clear search'),
                      visualDensity: VisualDensity.compact,
                      onPressed: () {
                        _searchController.clear();
                        setState(() => q = '');
                      },
                      icon: Ico('close', size: 16, color: SK.text3),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          if (q.isEmpty)
            MotionReveal(
              index: 1,
              child: PressScale(
                onTap: () => openMushaf(context),
                child: LiquidShimmer(
                  radius: 26,
                  child: LilacGlass(
                    radius: 26,
                    padding: const EdgeInsets.fromLTRB(18, 15, 18, 15),
                    blur: 9,
                    child: Row(
                      children: [
                        Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            color: SK.bg.withValues(alpha: 0.20),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: SK.pearl.withValues(alpha: 0.15),
                            ),
                          ),
                          child: Center(
                            child: Ico('book', size: 23, color: SK.lilacSoft),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                L10n.tr('افتح المصحف', 'Open the Mushaf'),
                                style: SK.t(18, w: FontWeight.w600),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                L10n.tr(
                                  'تصفّح الصفحات واستمع آيةً بآية',
                                  'Turn pages and listen ayah by ayah',
                                ),
                                style: SK.t(12.5, c: SK.lilacSoft),
                              ),
                            ],
                          ),
                        ),
                        Ico(
                          L10n.isEn ? 'fwd' : 'back',
                          size: 17,
                          color: SK.lilacSoft,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          const SizedBox(height: 12),
          if (last != null && m != null && q.isEmpty)
            MotionReveal(
              index: 2,
              child: ContinueReading(
                surah: last,
                mark: m,
                onTap: () => openSurah(context, last.n, ayah: m.a),
              ),
            ),
          const SizedBox(height: 12),
          MotionReveal(
            index: 3,
            child: Glass(
              radius: 24,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              blur: 6,
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(4, 8, 4, 6),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            L10n.tr('السُّوَر', 'SURAH INDEX'),
                            style: SK.t(
                              12,
                              w: FontWeight.w600,
                              c: SK.lilacSoft,
                              ls: 0.5,
                            ),
                          ),
                        ),
                        Text(
                          '${list.length} ${L10n.tr('سورة', 'surahs')}',
                          style: SK.t(11.5, c: SK.text3),
                        ),
                      ],
                    ),
                  ),
                  Divider(height: 1, color: SK.sep),
                  for (var i = 0; i < list.length; i++)
                    InkWell(
                      borderRadius: BorderRadius.circular(15),
                      onTap: () => openSurah(context, list[i].n),
                      child: Container(
                        height: 66,
                        padding: const EdgeInsets.symmetric(horizontal: 2),
                        decoration: BoxDecoration(
                          border: i < list.length - 1
                              ? Border(bottom: BorderSide(color: SK.sep))
                              : null,
                        ),
                        child: Row(
                          children: [
                            SurahBadge(list[i].n),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    list[i].name,
                                    style: SK.t(16, w: FontWeight.w500),
                                  ),
                                  Text(
                                    '${L10n.tr(list[i].meccan ? 'مكية' : 'مدنية', list[i].meccan ? 'Meccan' : 'Medinan')} · ${L10n.tr(arabicDigits(list[i].ayat.length), list[i].ayat.length.toString())} ${L10n.tr('آية', 'ayahs')}',
                                    style: SK.t(11.5, c: SK.text3),
                                  ),
                                ],
                              ),
                            ),
                            Ico(
                              L10n.isEn ? 'fwd' : 'back',
                              size: 15,
                              color: SK.text3,
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _QuranMetric extends StatelessWidget {
  const _QuranMetric({required this.value, required this.label});
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) => Expanded(
    child: Glass(
      radius: 15,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      blur: 5,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            value,
            style: SK.t(13, w: FontWeight.w600, c: SK.lilacSoft),
          ),
          const SizedBox(width: 5),
          Text(label, style: SK.t(11.5, c: SK.text2)),
        ],
      ),
    ),
  );
}

/// "Continue reading": the exact ayah you stopped at, its words in the mushaf hand,
/// where it sits (page, juz) and how far you are through the surah.
class ContinueReading extends StatelessWidget {
  const ContinueReading({
    super.key,
    required this.surah,
    required this.mark,
    required this.onTap,
  });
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
          gradient: LinearGradient(
            begin: Alignment.topRight,
            end: Alignment.bottomLeft,
            colors: [
              SK.candle.withValues(alpha: 0.10),
              SK.isDark ? SK.pearl.withValues(alpha: 0.04) : SK.glassTint,
            ],
          ),
          border: Border.all(color: SK.candle.withValues(alpha: 0.32)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Ico('bookmark', size: 15, color: SK.candle),
                const SizedBox(width: 6),
                Text(
                  L10n.tr('كمّل من مكان ما وقفت', 'CONTINUE READING'),
                  style: SK.t(12.5, w: FontWeight.w600, c: SK.candle),
                ),
                const Spacer(),
                Text(mark.ago, style: SK.t(11.5, c: SK.text3)),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        L10n.tr('سورة ${surah.name}', 'Surah ${surah.name}'),
                        style: SK.t(20, w: FontWeight.w500),
                      ),
                      Text(
                        L10n.tr(
                          'الآية ${arabicDigits(a)}${meta ? ' · صفحة ${arabicDigits(QuranMeta.pageOf(surah.n, a))} · الجزء ${arabicDigits(QuranMeta.juzOf(surah.n, a))}' : ''}',
                          'Ayah ${a}${meta ? ' · Page ${QuranMeta.pageOf(surah.n, a)} · Juz ${QuranMeta.juzOf(surah.n, a)}' : ''}',
                        ),
                        style: SK.t(12, c: SK.text2),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: SK.candle,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        L10n.tr('كمّل', 'Continue'),
                        style: SK.t(13.5, w: FontWeight.w600, c: SK.ink),
                      ),
                      const SizedBox(width: 4),
                      Ico('fwd', size: 14, color: SK.ink),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              surah.ayat[a - 1],
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textDirection: TextDirection.rtl,
              style: SK.q(19, c: SK.text2, h: 1.7),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(99),
                    child: LinearProgressIndicator(
                      value: frac,
                      minHeight: 4,
                      color: SK.candle,
                      backgroundColor: SK.track,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  L10n.tr(
                    '${arabicDigits((frac * 100).round())}٪ من السورة',
                    '${(frac * 100).round()}% of surah',
                  ),
                  style: SK.t(11.5, c: SK.text3),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
