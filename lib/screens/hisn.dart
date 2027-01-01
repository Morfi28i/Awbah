import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../data/adhkar.dart';
import '../data/dhikr_kind.dart';
import '../data/adhkar_meanings.dart';
import '../data/adhkar_search.dart';
import '../data/hisn_sharh.dart';
import '../data/hisn_takhrij.dart';
import '../data/isnad.dart';
import '../data/hisn_more.dart' show hisnMoreEn;
import '../data/l10n.dart';
import '../data/quran.dart' show arabicDigits, uiDigits;
import '../data/settings.dart';
import '../services/achievements.dart';
import '../services/audio.dart';
import '../services/khushoo.dart';
import '../services/notify.dart';
import '../theme.dart';
import '../widgets/ico.dart';
import '../widgets/khushoo_chrome.dart';
import '../widgets/living_bg.dart';
import '../widgets/motion.dart';
import '../widgets/mihrab_frame.dart';
import 'home.dart';
import 'features.dart' show DuaScreen;
import 'sunnah_hub.dart'
    show AsmaAlHusnaScreen, RuqyahAndCalmScreen, SocialAdabDuasScreen;
import '../widgets/place_tiles.dart';
import '../services/haptics.dart';

part 'hisn/adhkar_reader.dart';
part 'hisn/tasbih.dart';
part 'hisn/takhrij.dart';

/// Localized chapter title for UI display while keeping [Chapter.title] as
/// the stable Arabic key for [HisnAudio.urlFor] and saved favourites.
String chapterTitle(Chapter c) =>
    L10n.isEn ? L10n.t(hisnMoreEn[c.title] ?? c.displayName) : c.title;

/// [start]: open on that dhikr (a search hit) instead of the first one.
void openChapter(BuildContext context, Chapter c, {int start = 0}) =>
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => AdhkarReader(chapter: c, start: start),
      ),
    );

class HisnTab extends StatefulWidget {
  const HisnTab({super.key});
  @override
  State<HisnTab> createState() => _HisnTabState();
}

class _HisnTabState extends State<HisnTab> {
  int cat = 0;
  String q = '';
  static const cats = [...adhkarGroups, 'المفضلة'];

  @override
  void initState() {
    super.initState();
    // search also looks in each dhikr's meaning in the app language
    AdhkarMeanings.load().then((_) {
      if (mounted && q.isNotEmpty) setState(() {});
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = Settings.I;
    var list = chapters
        .where(
          (c) => cats[cat] == 'المفضلة'
              ? s.favourites.contains(c.title)
              : c.group == cats[cat],
        )
        .toList();
    if (cats[cat] == adhkarGroups.first) {
      list = list.skip(3).toList(); // already in the «now» gate above
    }
    if (q.isNotEmpty) {
      // the dhikr text without its tashkeel: «قدر الله» finds «قَدَرُ اللَّهِ»
      list = chapters
          .where((c) => chapterMatches(c, chapterTitle(c), q))
          .toList();
    }
    final hits = q.isEmpty ? const <DhikrHit>[] : searchAdhkar(q);
    return TabPage(
      image: 'assets/bg/adhkar.jpg',
      sheetTop: 170,
      sheet: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // T-26: one «now» gate that knows the hour (morning / evening / sleep),
          // with the other two as quiet links — not twin morning/evening cards.
          MotionReveal(index: 0, child: _nowGate()),
          const SizedBox(height: 12),
          MotionReveal(
            index: 1,
            child: PressScale(
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const TasbihScreen()),
              ).then((_) => mounted ? setState(() {}) : null),
              child: Glass(
                radius: 20,
                border: SK.candle.withValues(alpha: 0.32),
                padding: const EdgeInsets.fromLTRB(14, 11, 14, 11),
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: SK.candle.withValues(alpha: 0.14),
                        border: Border.all(
                          color: SK.candle.withValues(alpha: 0.4),
                        ),
                      ),
                      child: Center(
                        child: Ico('beads', size: 19, color: SK.candle),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            L10n.tr(
                              'المِسْبَحة الإلكترونية',
                              'Digital Misbaha',
                            ),
                            style: SK.t(15, w: FontWeight.w600),
                          ),
                          Text(
                            L10n.tr(
                              '${uiDigits(Settings.I.saidToday())} تسبيحة النهارده، اضغط للعدّ أو وضع الخشوع',
                              '${Settings.I.saidToday()} today · tap to open beads & Khushoo',
                            ),
                            style: SK.t(11, c: SK.text3),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Semantics(
                      button: true,
                      child: GestureDetector(
                        onTap: () {
                          Haptics.selectionClick();
                          setState(() => Settings.I.countTasbih(1));
                          if (Settings.I.tasbihTotal % 5 == 0) {
                            Settings.I.save();
                          }
                          Achievements.I
                              .recordTasbih(Settings.I.tasbihTotal)
                              .catchError((_) {});
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 11,
                            vertical: 7,
                          ),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(999),
                            color: SK.candle.withValues(alpha: 0.18),
                            border: Border.all(
                              color: SK.candle.withValues(alpha: 0.45),
                            ),
                          ),
                          child: Text(
                            L10n.tr('+١ سبّح', '+1'),
                            style: SK.t(12, w: FontWeight.w700, c: SK.candle),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          // T-72: every du’a, the ruqyah and the Names live in this tab now
          const SizedBox(height: 10),
          MotionReveal(
            index: 1,
            child: PlaceTiles([
              (
                'hands',
                L10n.tr('الأدعية', 'Du’as'),
                L10n.tr('لكل حال دعاء', 'A du’a for every state'),
                () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const DuaScreen()),
                ),
              ),
              (
                'shield',
                L10n.tr('الرقية الشرعية', 'Ruqyah'),
                L10n.tr('من القرآن والسنة', 'From the Qur’an & Sunnah'),
                () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const RuqyahAndCalmScreen(calmMode: false),
                  ),
                ),
              ),
              (
                'star',
                L10n.tr('أسماء الله الحسنى', 'The Beautiful Names'),
                L10n.tr('٩٩ اسماً بمعانيها', '99 names & meanings'),
                () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const AsmaAlHusnaScreen()),
                ),
              ),
              (
                'heart',
                L10n.tr('أدعية المناسبات', 'Duas for occasions'),
                L10n.tr(
                  'سفر، إفطار، زواج، مريض…',
                  'Travel, iftar, wedding, the sick…',
                ),
                () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const SocialAdabDuasScreen(),
                  ),
                ),
              ),
            ]),
          ),
          const SizedBox(height: 14),
          // categories as a text ribbon marked by a small 8-point star (no pills)
          MotionReveal(
            index: 1,
            child: SizedBox(
              height: 40,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  for (var i = 0; i < cats.length; i++)
                    Semantics(
                      selected: cat == i && q.isEmpty,
                      button: true,
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () {
                          Haptics.selectionClick();
                          setState(() => cat = i);
                        },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 11),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              AnimatedDefaultTextStyle(
                                duration: const Duration(milliseconds: 200),
                                style: SK.t(
                                  14,
                                  w: cat == i
                                      ? FontWeight.w700
                                      : FontWeight.w400,
                                  c: cat == i ? SK.pearl : SK.text3,
                                ),
                                child: Text(
                                  cats[i] == 'المفضلة'
                                      ? L10n.tr('المفضلة', 'Favourites')
                                      : groupLabel(cats[i]),
                                ),
                              ),
                              const SizedBox(height: 4),
                              AnimatedScale(
                                scale: cat == i ? 1 : 0,
                                duration: const Duration(milliseconds: 260),
                                curve: Curves.easeOutBack,
                                child: Transform.rotate(
                                  angle: 0.7853981633974483,
                                  child: Container(
                                    width: 5.5,
                                    height: 5.5,
                                    color: SK.candle,
                                  ),
                                ),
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
          const SizedBox(height: 4),
          // T-37: search as a single candle-underlined line, no glass box
          MotionReveal(
            index: 2,
            child: TextField(
              onChanged: (v) => setState(() => q = v.trim()),
              style: SK.t(14.5),
              decoration: InputDecoration(
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(vertical: 12),
                enabledBorder: UnderlineInputBorder(
                  borderSide: BorderSide(
                    color: SK.lilac.withValues(alpha: 0.25),
                  ),
                ),
                focusedBorder: UnderlineInputBorder(
                  borderSide: BorderSide(color: SK.candle, width: 1.4),
                ),
                suffixIcon: Ico('search', size: 17, color: SK.text3),
                suffixIconConstraints: const BoxConstraints(minWidth: 28),
                hintText: L10n.tr(
                  'دوّر على ذكر أو دعاء…',
                  'Find a dhikr or dua…',
                ),
                hintStyle: SK.t(14, c: SK.text3),
              ),
            ),
          ),
          const SizedBox(height: 16),
          // T-37: «رفّ الأبواب» — every chapter is a small mihrab on a shelf,
          // two to a row; its lamp (8-point star) at the apex pins it.
          MotionReveal(
            index: 3,
            child: list.isEmpty && hits.isEmpty
                ? Padding(
                    padding: const EdgeInsets.all(20),
                    child: Text(
                      q.isNotEmpty
                          ? L10n.tr(
                              'مفيش ذكر فيه «$q» — جرّب كلمة تانية',
                              'Nothing with «$q» — try another word',
                            )
                          : L10n.tr(
                              'نوّر القنديل فوق أي باب، ويستناك هنا',
                              'Light the lamp atop any chapter to keep it here',
                            ),
                      style: SK.t(13, c: SK.text3),
                      textAlign: TextAlign.center,
                    ),
                  )
                : LayoutBuilder(
                    builder: (_, box) {
                      final w = (box.maxWidth - 12) / 2;
                      return Wrap(
                        spacing: 12,
                        runSpacing: 12,
                        children: [for (final c in list) _niche(c, w)],
                      );
                    },
                  ),
          ),
          if (hits.isNotEmpty) ...[
            const SizedBox(height: 18),
            Text(
              L10n.tr('الأذكار اللي فيها «$q»', 'Adhkar with «$q»'),
              style: SK.t(12.5, c: SK.text3, w: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            for (final h in hits) _hitRow(h),
          ],
        ],
      ),
    );
  }

  /// A found dhikr: its first words, its chapter; opens the reader on it.
  Widget _hitRow(DhikrHit h) {
    final d = h.dhikr;
    final kind = kindOf(
      d.text,
      chapter: h.chapter.title,
      source: d.source,
      quranChapter: h.chapter.quran,
    );
    final text = d.text.replaceAll(RegExp(r'\s+'), ' ').trim();
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: PressScale(
        onTap: () => openChapter(context, h.chapter, start: h.index),
        child: Container(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            color: SK.lilac.withValues(alpha: 0.06),
            border: Border.all(color: SK.lilac.withValues(alpha: 0.22)),
          ),
          child: Row(
            children: [
              Ico(kind.icon, size: 16, color: SK.candle),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      text,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      textDirection: TextDirection.rtl,
                      style: TextStyle(
                        fontFamily: Settings.I.dhikrFont,
                        fontFamilyFallback: const [SK.naskh],
                        fontSize: 15,
                        height: 1.6,
                        color: SK.pearl,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${kind.label}${L10n.sep}${chapterTitle(h.chapter)}',
                      style: SK.t(11, c: SK.text3),
                    ),
                  ],
                ),
              ),
              Ico('fwd', size: 14, color: SK.text3),
            ],
          ),
        ),
      ),
    );
  }

  Widget _niche(Chapter c, double w) {
    final s = Settings.I;
    final fav = s.favourites.contains(c.title);
    return SizedBox(
      width: w,
      height: 132,
      child: Stack(
        children: [
          Positioned.fill(
            child: PressScale(
              onTap: () => openChapter(context, c),
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.vertical(
                    top: const Radius.circular(22),
                    bottom: const Radius.circular(22),
                  ),
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      SK.lilac.withValues(alpha: fav ? 0.16 : 0.08),
                      SK.lilac.withValues(alpha: 0.02),
                    ],
                  ),
                  border: Border.all(
                    color: fav
                        ? SK.candle.withValues(alpha: 0.6)
                        : SK.lilac.withValues(alpha: 0.28),
                    width: 0.9,
                  ),
                ),
                padding: const EdgeInsets.fromLTRB(10, 38, 10, 12),
                child: Column(
                  children: [
                    Expanded(
                      child: Center(
                        child: Text(
                          chapterTitle(c),
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: SK.t(14.5, w: FontWeight.w500, h: 1.35),
                        ),
                      ),
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Transform.rotate(
                          angle: 0.785398,
                          child: Container(
                            width: 4.5,
                            height: 4.5,
                            color: SK.lilac.withValues(alpha: 0.7),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          L10n.tr(
                            '${uiDigits(c.items.length)} ${c.items.length > 10 || c.items.length < 3 ? 'ذِكر' : 'أذكار'}',
                            '${c.items.length} dhikr',
                          ),
                          style: SK.t(11.5, c: SK.text3),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
          // the lamp at the apex: tap to pin / unpin
          Positioned(
            top: 4,
            left: 0,
            right: 0,
            child: Center(
              child: Semantics(
                button: true,
                label: fav
                    ? L10n.tr('اشطب من المفضلة', 'Remove from favourites')
                    : L10n.tr('ضيف للمفضلة', 'Add to favourites'),
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () {
                    Haptics.selectionClick();
                    fav
                        ? s.favourites.remove(c.title)
                        : s.favourites.add(c.title);
                    s.save();
                    setState(() {});
                  },
                  child: Padding(
                    padding: const EdgeInsets.all(8),
                    child: TweenAnimationBuilder<double>(
                      tween: Tween(end: fav ? 1 : 0),
                      duration: const Duration(milliseconds: 300),
                      curve: Curves.easeOutBack,
                      builder: (_, v, _) => CustomPaint(
                        size: const Size(20, 20),
                        painter: _FavStar(v),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _nowGate() {
    final h = DateTime.now().hour;
    final morning = chapters[0], evening = chapters[1], sleep = chapters[2];
    final now = (h >= 3 && h < 14)
        ? morning
        : (h >= 14 && h < 21 ? evening : sleep);
    final others = [morning, evening, sleep].where((c) => c != now).toList();
    final mins = (now.items.fold<int>(0, (a, d) => a + d.text.length) / 900)
        .ceil()
        .clamp(1, 30);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PressScale(
          onTap: () => openChapter(context, now),
          child: CustomPaint(
            painter: const MihrabPainter(rise: 30),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          L10n.tr('وقتها دلوقتي', 'RIGHT NOW'),
                          style: SK.t(
                            10.5,
                            w: FontWeight.w600,
                            c: SK.candle,
                            ls: 1.2,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          chapterTitle(now),
                          style: SK.t(24, w: FontWeight.w600),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          L10n.tr(
                            '${arabicDigits(now.items.length)} ذكر · حوالي ${arabicDigits(mins)} دقايق',
                            '${now.items.length} adhkar · about $mins min',
                          ),
                          style: SK.t(12, c: SK.text2),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    width: 50,
                    height: 50,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(colors: [Tone.mist, Tone.sage]),
                    ),
                    child: Center(
                      child: Ico(now.icon, size: 22, color: Tone.obsidian),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          alignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            for (var i = 0; i < others.length; i++) ...[
              if (i > 0)
                Container(
                  width: 1,
                  height: 14,
                  margin: const EdgeInsets.symmetric(horizontal: 14),
                  color: SK.sep,
                ),
              Semantics(
                button: true,
                child: GestureDetector(
                  onTap: () => openChapter(context, others[i]),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Ico(others[i].icon, size: 14, color: SK.lilac),
                        const SizedBox(width: 6),
                        Text(
                          chapterTitle(others[i]),
                          style: SK.t(13, w: FontWeight.w500, c: SK.lilacSoft),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }
}
