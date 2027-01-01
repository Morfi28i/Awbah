import 'package:material_ui/material_ui.dart';

import '../data/l10n.dart';
import '../data/quran.dart';
import '../data/settings.dart';
import '../theme.dart';
import '../widgets/ico.dart';
import '../widgets/motion.dart';
import '../widgets/mihrab_frame.dart';
import 'home.dart';
import 'quran_reader.dart';
import 'features.dart' show KhatmaScreen;
import 'more.dart' show SavedAyatScreen;
import 'hifz/hifz_screen.dart';
import 'sunnah_hub.dart' show SurahVirtuesScreen;
import '../services/tasmee/tasmee_live.dart';
import '../services/tasmee/tasmee_review.dart';
import '../widgets/place_tiles.dart';
import '../widgets/tasmee_review.dart';
import '../services/radio.dart';
import 'quran_radio.dart';

export 'quran_reader.dart'
    show SurahReader, MushafReader, openMushaf, pickReciter;

/// Surah number inside an eight-pointed star (two overlapping squares), sized so even "١١٤" fits.
class SurahBadge extends StatelessWidget {
  const SurahBadge(this.n, {super.key});
  final int n;
  @override
  Widget build(BuildContext context) => SizedBox(
    width: 34,
    height: 40,
    // T-26: the surah number sits in a small mihrab arch (not a star badge)
    child: CustomPaint(
      painter: _ArchBadge(SK.isDark),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(6, 13, 6, 5),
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

class _ArchBadge extends CustomPainter {
  const _ArchBadge(this.isDark);
  final bool isDark;
  @override
  void paint(Canvas canvas, Size s) {
    final w = s.width, h = s.height, rise = w * 0.5;
    final path = Path()
      ..moveTo(1, h - 1)
      ..lineTo(1, rise)
      ..cubicTo(1, rise * 0.45, w / 2 - w * 0.2, 4, w / 2, 1)
      ..cubicTo(w / 2 + w * 0.2, 4, w - 1, rise * 0.45, w - 1, rise)
      ..lineTo(w - 1, h - 1)
      ..close();
    canvas.drawPath(path, Paint()..color = SK.lilac.withValues(alpha: 0.10));
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.1
        ..color = SK.lilac.withValues(alpha: 0.7),
    );
  }

  @override
  bool shouldRepaint(_ArchBadge o) => o.isDark != isDark;
}

Future<void> openSurah(BuildContext context, int n, {int? ayah}) async {
  await QuranMeta.load();
  if (!context.mounted) return;
  if (Settings.I.quranMushafMode) {
    final pg = QuranMeta.pageOf(n, ayah ?? 1);
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) =>
            MushafReader(page: pg, highlightSurah: n, highlightAyah: ayah),
      ),
    );
  } else {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => SurahReader(n: n, ayah: ayah),
      ),
    );
  }
  await ReadMark.load();
}

/// T-79: recites [g] from memory: here when its surah is already open,
/// otherwise in a reader of its own ([replace]: in place of the open one).
Future<void> openReview(
  BuildContext context,
  ReviewGroup g, {
  bool replace = false,
}) async {
  final all = await Quran.load();
  await QuranMeta.load();
  if (!context.mounted) return;
  if (replace && TasmeeLive.I.surah?.n == g.surah) {
    await TasmeeLive.I.begin(all[g.surah - 1], g.from, to: g.to, review: true);
    return;
  }
  final route = MaterialPageRoute<void>(
    builder: (_) => Settings.I.quranMushafMode
        ? MushafReader(page: QuranMeta.pageOf(g.surah, g.from), review: g)
        : SurahReader(n: g.surah, ayah: g.from, review: g),
  );
  final nav = Navigator.of(context);
  await (replace ? nav.pushReplacement(route) : nav.push(route));
  await ReadMark.load();
}

class QuranTab extends StatefulWidget {
  const QuranTab({super.key});
  @override
  State<QuranTab> createState() => _QuranTabState();
}

class _QuranTabState extends State<QuranTab> {
  List<Surah> all = [];
  String q = '';
  ReadMark? mark;
  KhatmaPlan? plan;
  final TextEditingController _searchController = TextEditingController();

  /// «٣ آيات محفوظة» with the Arabic number agreement.
  static String _savedLine(int n) {
    if (n == 0) return L10n.tr('لسه مفيش', 'None yet');
    final ar = switch (n) {
      1 => 'آية واحدة محفوظة',
      2 => 'آيتين محفوظين',
      <= 10 => '${uiDigits(n)} آيات محفوظة',
      _ => '${uiDigits(n)} آية محفوظة',
    };
    return L10n.tr(ar, '$n saved');
  }

  /// T-72: the Qur’an's own places, beside the Mushaf
  void _open(Widget w) => Navigator.push(
    context,
    MaterialPageRoute(builder: (_) => w),
  ).then((_) => _loadPlan());

  void _loadPlan() => KhatmaPlan.load().then((p) {
    if (mounted) setState(() => plan = p);
  });

  @override
  void initState() {
    super.initState();
    Quran.load().then((v) => setState(() => all = v));
    QuranMeta.load().then((_) => mounted ? setState(() {}) : null);
    _loadPlan();
    TasmeeReview.load().ignore();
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
        : all
              .where(
                (s) =>
                    s.name.contains(q) ||
                    s.displayName.toLowerCase().contains(q.toLowerCase()) ||
                    s.n.toString() == q,
              )
              .toList();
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
          // T-26: one mihrab «doorway» holds the title, the Mushaf's facts and
          // the open button — not a header + stat chips + a separate card.
          if (q.isEmpty)
            MotionReveal(
              index: 0,
              child: PressScale(
                onTap: () => openMushaf(context),
                child: CustomPaint(
                  painter: const MihrabPainter(rise: 46),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(22, 30, 22, 20),
                    child: Column(
                      children: [
                        CustomPaint(
                          size: const Size(30, 30),
                          painter: _StarPainter(SK.isDark),
                        ),
                        const SizedBox(height: 10),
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
                          style: SK.t(30, w: FontWeight.w600),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          L10n.tr(
                            '١١٤ سورة،  ٣٠ جزءاً،  ٦٠٤ صفحة',
                            '114 surahs  ·  30 juz  ·  604 pages',
                          ),
                          style: SK.t(12.5, c: SK.text2, ls: 0.4),
                        ),
                        const SizedBox(height: 16),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 11,
                          ),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(14),
                            gradient: LinearGradient(
                              colors: SK.isDark
                                  ? const [Tone.mist, Tone.sage]
                                  : [SK.lilac, SK.lilacDeep],
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: (SK.isDark ? Tone.mist : SK.lilac)
                                    .withValues(alpha: 0.30),
                                blurRadius: 16,
                              ),
                            ],
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Ico('book', size: 18, color: SK.ink),
                              const SizedBox(width: 8),
                              Text(
                                L10n.tr('افتح المصحف', 'Open the Mushaf'),
                                style: SK.t(15, w: FontWeight.w700, c: SK.ink),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          L10n.tr(
                            'تصفّح الصفحات واستمع آيةً بآية',
                            'Turn pages and listen ayah by ayah',
                          ),
                          style: SK.t(11.5, c: SK.text3),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          if (q.isEmpty) ...[
            const SizedBox(height: 12),
            MotionReveal(
              index: 1,
              child: ListenableBuilder(
                listenable: Listenable.merge([
                  QuranRadio.I,
                  TasmeeReview.items,
                ]),
                builder: (_, _) => PlaceTiles([
                  (
                    'book',
                    L10n.tr('الختمة', 'Khatma'),
                    plan == null
                        ? L10n.tr('ابدأ ختمة', 'Start a khatma')
                        : L10n.tr('وِرد النهارده', 'Today’s portion'),
                    () => _open(const KhatmaScreen()),
                  ),
                  (
                    'bookmark',
                    L10n.tr('آياتي', 'My ayat'),
                    _savedLine(Settings.I.ayahBookmarks.length),
                    () => _open(const SavedAyatScreen()),
                  ),
                  (
                    'cal',
                    L10n.tr('الحفظ', 'Memorization'),
                    L10n.tr('كمّل الآية، وخطتك', 'Exercises and your plan'),
                    () => _open(const HifzScreen()),
                  ),
                  (
                    'mic',
                    L10n.tr('مراجعة الغلطات', 'Review your mistakes'),
                    reviewLine(),
                    () async {
                      final g = await showTasmeeReview(context);
                      if (g != null && context.mounted) {
                        await openReview(context, g);
                      }
                    },
                  ),
                  (
                    'star',
                    L10n.tr('فضائل السور', 'Virtues of surahs'),
                    '',
                    () => _open(const SurahVirtuesScreen()),
                  ),
                  (
                    'radio',
                    L10n.tr('راديو القرآن', 'Qur’an radio'),
                    QuranRadio.I.on
                        ? L10n.tr('شغّال دلوقتي', 'On now')
                        : L10n.tr('إذاعات الدول مباشر', 'Live, by country'),
                    () => _open(const QuranRadioScreen()),
                  ),
                ]),
              ),
            ),
          ],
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
                    padding: const EdgeInsets.fromLTRB(4, 8, 4, 0),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            L10n.tr('فهرس السُّوَر', 'SURAH INDEX'),
                            style: SK.t(
                              13,
                              w: FontWeight.w600,
                              c: SK.lilacSoft,
                              ls: 0.5,
                            ),
                          ),
                        ),
                        Text(
                          '${L10n.tr(arabicDigits(list.length), '${list.length}')} ${L10n.tr('سورة', 'surahs')}',
                          style: SK.t(11.5, c: SK.text3),
                        ),
                      ],
                    ),
                  ),
                  // T-26: search lives inside the index as a quiet underlined
                  // line (no separate search pill above the page)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(4, 2, 4, 8),
                    child: Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _searchController,
                            onChanged: (v) => setState(() => q = v.trim()),
                            style: SK.t(14.5),
                            decoration: InputDecoration(
                              isDense: true,
                              contentPadding: const EdgeInsets.symmetric(
                                vertical: 10,
                              ),
                              enabledBorder: UnderlineInputBorder(
                                borderSide: BorderSide(color: SK.sep),
                              ),
                              focusedBorder: UnderlineInputBorder(
                                borderSide: BorderSide(
                                  color: SK.candle,
                                  width: 1.4,
                                ),
                              ),
                              hintText: L10n.tr(
                                'دوّر باسم السورة أو رقمها…',
                                'Find a surah by name or number…',
                              ),
                              hintStyle: SK.t(14, c: SK.text3),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        if (q.isNotEmpty)
                          IconButton(
                            tooltip: L10n.tr('مسح البحث', 'Clear search'),
                            visualDensity: VisualDensity.compact,
                            onPressed: () {
                              _searchController.clear();
                              setState(() => q = '');
                            },
                            icon: Ico('close', size: 16, color: SK.text3),
                          )
                        else
                          Ico('search', size: 17, color: SK.text3),
                      ],
                    ),
                  ),
                  Divider(height: 1, color: SK.sep),
                  // T-56 empty state: a search with no match says so
                  if (list.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 28),
                      child: Text(
                        L10n.tr(
                          'مفيش سورة بالاسم ده. جرّب اسم تاني أو رقم السورة.',
                          'No surah matches that. Try another name or the surah number.',
                        ),
                        textAlign: TextAlign.center,
                        style: SK.t(13, c: SK.text2, h: 1.5),
                      ),
                    ),
                  for (var i = 0; i < list.length; i++)
                    Semantics(
                      button: true,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(15),
                        onTap: () => openSurah(context, list[i].n),
                        child: Container(
                          constraints: const BoxConstraints(minHeight: 66),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 2,
                            vertical: 6,
                          ),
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
                                      L10n.isEn
                                          ? '${list[i].displayName}  ·  ${list[i].name}'
                                          : list[i].name,
                                      style: SK.t(16, w: FontWeight.w500),
                                    ),
                                    Text(
                                      L10n.tr(
                                        list[i].meccan ? 'مكية' : 'مدنية',
                                        list[i].meccan ? 'Meccan' : 'Medinan',
                                      ),
                                      style: SK.t(11.5, c: SK.text3),
                                    ),
                                  ],
                                ),
                              ),
                              Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    L10n.tr(
                                      arabicDigits(list[i].ayat.length),
                                      '${list[i].ayat.length}',
                                    ),
                                    style: SK.t(
                                      15,
                                      w: FontWeight.w300,
                                      c: SK.lilacSoft,
                                      h: 1.1,
                                    ),
                                  ),
                                  Text(
                                    L10n.tr('آية', 'ayahs'),
                                    style: SK.t(10, c: SK.text3),
                                  ),
                                ],
                              ),
                            ],
                          ),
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
                  L10n.tr('ارجع لآخر مكان قريت فيه', 'CONTINUE READING'),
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
                      Text(surah.titled, style: SK.t(20, w: FontWeight.w500)),
                      Text(
                        L10n.tr(
                          'الآية ${arabicDigits(a)}${meta ? '، صفحة ${arabicDigits(QuranMeta.pageOf(surah.n, a))}، الجزء ${arabicDigits(QuranMeta.juzOf(surah.n, a))}' : ''}',
                          'Ayah $a${meta ? ' · Page ${QuranMeta.pageOf(surah.n, a)} · Juz ${QuranMeta.juzOf(surah.n, a)}' : ''}',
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
