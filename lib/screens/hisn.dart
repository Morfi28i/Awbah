import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../data/adhkar.dart';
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
import '../services/haptics.dart';

/// Localized chapter title for UI display while keeping [Chapter.title] as
/// the stable Arabic key for [HisnAudio.urlFor] and saved favourites.
String chapterTitle(Chapter c) =>
    L10n.isEn ? (hisnMoreEn[c.title] ?? c.displayName) : c.title;

void openChapter(BuildContext context, Chapter c) => Navigator.push(
  context,
  MaterialPageRoute(builder: (_) => AdhkarReader(chapter: c)),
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
      list = chapters
          .where(
            (c) =>
                c.title.contains(q) ||
                chapterTitle(c).toLowerCase().contains(q.toLowerCase()) ||
                c.items.any((d) => d.text.contains(q)),
          )
          .toList();
    }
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
                            L10n.tr('المِسْبَحة الإلكترونية', 'Digital Misbaha'),
                            style: SK.t(15, w: FontWeight.w600),
                          ),
                          Text(
                            L10n.tr(
                              '${uiDigits(Settings.I.tasbihTotal)} تسبيحة النهارده · اضغط للعدّ أو وضع الخشوع',
                              '${Settings.I.tasbihTotal} today · tap to open beads & Khushoo',
                            ),
                            style: SK.t(11, c: SK.text3),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    GestureDetector(
                      onTap: () {
                        Haptics.selectionClick();
                        setState(() => Settings.I.tasbihTotal++);
                        if (Settings.I.tasbihTotal % 5 == 0) Settings.I.save();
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
                  ],
                ),
              ),
            ),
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
            child: list.isEmpty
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
        ],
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
                    top: Radius.circular(w / 2),
                    bottom: const Radius.circular(10),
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
                padding: const EdgeInsets.fromLTRB(10, 44, 10, 12),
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
                    ? L10n.tr('شيل من المفضلة', 'Remove from favourites')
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
              padding: const EdgeInsets.fromLTRB(20, 30, 20, 18),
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
                      gradient: LinearGradient(
                        colors: [Color(0xFFAEC0C0), Color(0xFF819595)],
                      ),
                    ),
                    child: Center(
                      child: Ico(
                        now.icon,
                        size: 22,
                        color: const Color(0xFF0E1018),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var i = 0; i < others.length; i++) ...[
              if (i > 0)
                Container(
                  width: 1,
                  height: 14,
                  margin: const EdgeInsets.symmetric(horizontal: 14),
                  color: SK.sep,
                ),
              GestureDetector(
                onTap: () => openChapter(context, others[i]),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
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
            ],
          ],
        ),
      ],
    );
  }
}

/// One dhikr at a time with a tap counter; tapping anywhere on the card counts, and it moves on by itself.
class AdhkarReader extends StatefulWidget {
  const AdhkarReader({super.key, required this.chapter});
  final Chapter chapter;
  @override
  State<AdhkarReader> createState() => _AdhkarReaderState();
}

class _AdhkarReaderState extends State<AdhkarReader>
    with SingleTickerProviderStateMixin {
  int i = 0;
  late List<int> counts = List.filled(widget.chapter.items.length, 0);
  int taps = 0;

  /// A gentle side-to-side shake of the card when one dhikr ends and the next begins.
  late final AnimationController _shake = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 420),
  );

  @override
  void initState() {
    super.initState();
    KhushooMode.I.addListener(_onKhushooChanged);
    if (Settings.I.autoKhushoo) {
      KhushooMode.I.enter('adhkar');
    }
  }

  void _onKhushooChanged() {
    if (mounted) setState(() {});
  }

  /// Graduated haptics: strongest at the start of a dhikr's count AND at the start
  /// of the chapter, easing down as both near completion.
  void _countHaptic(Dhikr d) {
    final n = widget.chapter.items.length;
    final inDhikr = counts[i] / d.count; // 0..1 within this dhikr
    final inChapter = (i + inDhikr) / n; // 0..1 across the chapter
    final strength = (1 - inDhikr) * 0.65 + (1 - inChapter) * 0.35;
    if (strength > 0.72) {
      Haptics.heavyImpact();
    } else if (strength > 0.48) {
      Haptics.mediumImpact();
    } else if (strength > 0.26) {
      Haptics.lightImpact();
    } else {
      Haptics.selectionClick();
    }
  }

  void tap() {
    final d = widget.chapter.items[i];
    if (counts[i] >= d.count) return;
    setState(() {
      counts[i]++;
      taps++;
    });
    if (counts[i] >= d.count) {
      // dhikr finished: a short double pulse + the card's shake, then the next one
      Haptics.done();
      _shake.forward(from: 0);
      // finishing the morning / evening adhkar silences today's reminder for them
      if (i == widget.chapter.items.length - 1) {
        final w = widget.chapter.title == 'أذكار الصباح'
            ? 'morning'
            : widget.chapter.title == 'أذكار المساء'
            ? 'evening'
            : null;
        if (w != null && !Settings.I.adhkarRead(w)) {
          Settings.I.markAdhkar(w);
          Notify.rescheduleAll().catchError((_) {});
        } else if (w == null) {
          Achievements.I
              .recordAdhkar(
                'hisn_${widget.chapter.title}',
                widget.chapter.title,
                chapterTitle(widget.chapter),
              )
              .catchError((_) {});
        }
      }
      if (i < widget.chapter.items.length - 1) {
        Future.delayed(const Duration(milliseconds: 700), () {
          if (mounted) setState(() => i++);
        });
      }
    } else {
      _countHaptic(d);
    }
  }

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    final d = widget.chapter.items[i];
    final done = counts[i] >= d.count;
    final allDone = i == widget.chapter.items.length - 1 && done;
    final khushoo = KhushooMode.I.active;
    return Scaffold(
      body: KhushooFocusChrome(
        child: Stack(
          children: [
            Positioned.fill(
              child: LivingBackground(
                image: 'assets/bg/adhkar.jpg',
                pulse: taps,
                orbAt: top + 95,
              ),
            ),
            AnimatedPositioned(
              duration: const Duration(milliseconds: 280),
              curve: Curves.easeOutCubic,
              top: top + (khushoo ? 54 : 150),
              left: 0,
              right: 0,
              bottom: 0,
            child: AnimatedBuilder(
              animation: _shake,
              // damped sine: 3 swings that settle (≈8px → 0)
              builder: (_, c) => Transform.translate(
                offset: Offset(
                  math.sin(_shake.value * math.pi * 6) * 8 * (1 - _shake.value),
                  0,
                ),
                child: c,
              ),
              child: Sheet(
                padding: EdgeInsets.fromLTRB(
                  16,
                  10,
                  16,
                  12 + MediaQuery.paddingOf(context).bottom,
                ),
                child: Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              chapterTitle(widget.chapter),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: SK.t(19, w: FontWeight.w600),
                            ),
                          ),
                          Text(
                            L10n.tr(
                              '${uiDigits(i + 1)} من ${uiDigits(widget.chapter.items.length)}',
                              '${i + 1} of ${widget.chapter.items.length}',
                            ),
                            style: SK.t(12, c: SK.lilac),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      // T-26: a chain of diamond nodes, one per dhikr
                      SizedBox(
                        height: 14,
                        child: TweenAnimationBuilder<double>(
                          tween: Tween(end: i + (done ? 1.0 : 0.0)),
                          duration: const Duration(milliseconds: 360),
                          curve: Curves.easeOutCubic,
                          builder: (_, v, _) => CustomPaint(
                            size: Size.infinite,
                            painter: _ChainPainter(
                              n: widget.chapter.items.length,
                              at: v,
                              rtl:
                                  Directionality.of(context) ==
                                  TextDirection.rtl,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Expanded(
                        // The whole area counts (not just the card), and the card hugs its text.
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: tap,
                          child: Column(
                            children: [
                              Flexible(
                                child: CustomPaint(
                                  painter: MihrabPainter(rise: 34),
                                  child: Padding(
                                    padding: const EdgeInsets.fromLTRB(
                                      18,
                                      40,
                                      18,
                                      12,
                                    ),
                                    child: SingleChildScrollView(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.stretch,
                                        children: [
                                          Text(
                                            d.text,
                                            textAlign: TextAlign.center,
                                            style: widget.chapter.quran
                                                ? SK.q(
                                                    Settings.I.dhikrSize *
                                                        (d.text.length > 160
                                                            ? 0.95
                                                            : 1.05),
                                                    h: 2.1,
                                                  )
                                                : TextStyle(
                                                    fontFamily:
                                                        Settings.I.dhikrFont,
                                                    fontFamilyFallback: const [
                                                      SK.naskh,
                                                    ],
                                                    fontSize:
                                                        Settings.I.dhikrSize *
                                                        (d.text.length > 160
                                                            ? 0.9
                                                            : 1),
                                                    height: 2.0,
                                                    color: SK.pearl,
                                                  ),
                                          ),
                                          if (d.virtue != null) ...[
                                            const SizedBox(height: 10),
                                            Text(
                                              d.virtue!,
                                              style: SK.t(
                                                13,
                                                c: SK.text2,
                                                h: 1.7,
                                              ),
                                            ),
                                          ],
                                          const SizedBox(height: 10),
                                          Row(
                                            children: [
                                              LilacGlass(
                                                radius: 999,
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                      horizontal: 10,
                                                      vertical: 3,
                                                    ),
                                                child: Text(
                                                  d.source,
                                                  style: SK.t(
                                                    11.5,
                                                    c: SK.lilacSoft,
                                                  ),
                                                ),
                                              ),
                                              const SizedBox(width: 8),
                                              Text(
                                                '× ${d.count}',
                                                style: SK.t(12, c: SK.text3),
                                              ),
                                              const Spacer(),
                                              IconButton(
                                                visualDensity:
                                                    VisualDensity.compact,
                                                onPressed: () =>
                                                    SharePlus.instance.share(
                                                      ShareParams(
                                                        text:
                                                            '${d.text}\n\n${d.source}\n${L10n.tr('— من تطبيق أوبة', '— from the AWBAH app')}',
                                                      ),
                                                    ),
                                                icon: Ico(
                                                  'share',
                                                  size: 18,
                                                  color: SK.text2,
                                                ),
                                              ),
                                              IconButton(
                                                visualDensity:
                                                    VisualDensity.compact,
                                                onPressed: () {
                                                  final s = Settings.I,
                                                      t = widget.chapter.title;
                                                  s.favourites.contains(t)
                                                      ? s.favourites.remove(t)
                                                      : s.favourites.add(t);
                                                  s.save();
                                                  setState(() {});
                                                },
                                                icon: Ico(
                                                  'heart',
                                                  size: 18,
                                                  color:
                                                      Settings.I.favourites
                                                          .contains(
                                                            widget
                                                                .chapter
                                                                .title,
                                                          )
                                                      ? SK.candle
                                                      : SK.text2,
                                                  fill:
                                                      Settings.I.favourites
                                                          .contains(
                                                            widget
                                                                .chapter
                                                                .title,
                                                          )
                                                      ? 'x'
                                                      : 'none',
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
                              const SizedBox(height: 10),
                              if (taps == 0)
                                Text(
                                  L10n.tr(
                                    'اضغط في أي حتة عشان تعدّ',
                                    'Tap anywhere to count',
                                  ),
                                  style: SK.t(12, c: SK.text3),
                                ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      // T-26: the count is a mihrab arch that fills with light
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          _navBtn(
                            'back',
                            L10n.tr('اللي فات', 'Previous'),
                            i > 0 ? () => setState(() => i--) : null,
                          ),
                          const SizedBox(width: 22),
                          GestureDetector(
                            onTap: tap,
                            child: SizedBox(
                              width: 132,
                              height: 150,
                              child: TweenAnimationBuilder<double>(
                                tween: Tween(end: counts[i] / d.count),
                                duration: const Duration(milliseconds: 380),
                                curve: Curves.easeOutCubic,
                                builder: (_, v, child) => CustomPaint(
                                  painter: _ArchFillPainter(
                                    v,
                                    done: done,
                                    dark: SK.isDark,
                                  ),
                                  child: child,
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.only(top: 34),
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      TweenAnimationBuilder<double>(
                                        key: ValueKey(taps),
                                        tween: Tween(begin: 0.82, end: 1),
                                        duration: const Duration(
                                          milliseconds: 320,
                                        ),
                                        curve: Curves.easeOutBack,
                                        builder: (_, v, c) =>
                                            Transform.scale(scale: v, child: c),
                                        child: Text(
                                          counts[i] == 0
                                              ? L10n.tr('ابدأ', 'Start')
                                              : uiDigits(counts[i]),
                                          style: SK
                                              .t(
                                                counts[i] == 0 ? 24 : 44,
                                                w: FontWeight.w300,
                                              )
                                              .copyWith(
                                                fontFeatures: const [
                                                  FontFeature.tabularFigures(),
                                                ],
                                              ),
                                        ),
                                      ),
                                      Text(
                                        allDone
                                            ? L10n.tr(
                                                'تقبّل الله',
                                                'Accepted, insha’Allah',
                                              )
                                            : (done
                                                  ? L10n.tr(
                                                      'اللي بعده…',
                                                      'Next…',
                                                    )
                                                  : L10n.tr(
                                                      'من ${uiDigits(d.count)}',
                                                      'of ${d.count}',
                                                    )),
                                        style: SK.t(
                                          11.5,
                                          w: FontWeight.w600,
                                          c: allDone ? SK.candle : SK.text2,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 22),
                          _navBtn(
                            'fwd',
                            allDone
                                ? L10n.tr('خلّصت', 'Done')
                                : L10n.tr('اللي بعده', 'Next'),
                            i < widget.chapter.items.length - 1
                                ? () => setState(() => i++)
                                : () => Navigator.pop(context),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          if (!khushoo)
            Positioned(
              top: top + 10,
              left: 16,
              right: 16,
              child: Row(
                children: [
                  HeaderChip(
                    onTap: () => Navigator.pop(context),
                    child: const Ico('back', size: 18),
                  ),
                  const Spacer(),
                  HeaderChip(
                    onTap: () => KhushooMode.I.toggle('adhkar'),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Ico('khushoo', size: 16, color: SK.candle),
                        const SizedBox(width: 5),
                        Text(
                          L10n.tr('خشوع', 'Khushoo'),
                          style: SK.t(12.5, c: SK.candle, w: FontWeight.w600),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                if (widget.chapter.audio)
                  ValueListenableBuilder<String?>(
                    valueListenable: Listen.now,
                    builder: (_, now, _) {
                      final on = now == 'hisn:${widget.chapter.title}';
                      return HeaderChip(
                        onTap: () async {
                          if (on) return Listen.stop();
                          final url = await HisnAudio.urlFor(
                            widget.chapter.title,
                          );
                          if (url != null) {
                            Listen.toggle('hisn:${widget.chapter.title}', url);
                          } else if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                backgroundColor: SK.plum,
                                content: Text(
                                  L10n.tr(
                                    'الصوت محتاج إنترنت',
                                    'Audio needs an internet connection',
                                  ),
                                  style: SK.t(13),
                                ),
                              ),
                            );
                          }
                        },
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Ico(
                              on ? 'pause' : 'headphones',
                              size: 17,
                              color: SK.lilac,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              on
                                  ? L10n.tr('إيقاف', 'Stop')
                                  : L10n.tr('استمع', 'Listen'),
                              style: SK.t(13),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                const SizedBox(width: 8),
                HeaderChip(
                  onTap: () => showDhikrTypeSheet(
                    context,
                    onChanged: () => setState(() {}),
                  ),
                  child: Text(
                    'Aa',
                    style: TextStyle(
                      fontFamily: Settings.I.dhikrFont,
                      fontSize: 15,
                      color: SK.pearl,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
    );
  }

  Widget _navBtn(String ico, String label, VoidCallback? onTap) => Semantics(
    button: true,
    label: label,
    child: Opacity(
      opacity: onTap == null ? 0.35 : 1,
      child: GestureDetector(
        onTap: onTap == null
            ? null
            : () {
                Haptics.selectionClick();
                onTap();
              },
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Glass(
              radius: 999,
              child: SizedBox(
                width: 48,
                height: 48,
                child: Center(child: Ico(ico, size: 16, color: SK.pearl)),
              ),
            ),
            const SizedBox(height: 6),
            Text(label, style: SK.t(11, c: SK.text3)),
          ],
        ),
      ),
    ),
  );

  @override
  void dispose() {
    KhushooMode.I.removeListener(_onKhushooChanged);
    KhushooMode.I.exit();
    _shake.dispose();
    if (Listen.now.value?.startsWith('hisn:') ?? false) Listen.stop();
    super.dispose();
  }
}

/// Free tasbih with presets and rounds of 33.
class TasbihScreen extends StatefulWidget {
  const TasbihScreen({super.key});
  @override
  State<TasbihScreen> createState() => _TasbihScreenState();
}

class _TasbihScreenState extends State<TasbihScreen> {
  static const _basePresets = [
    'سُبْحَانَ اللهِ',
    'الْحَمْدُ لِلَّهِ',
    'اللهُ أَكْبَرُ',
    'لَا إِلَهَ إِلَّا اللهُ',
    'أَسْتَغْفِرُ اللهَ',
    'اللَّهُمَّ صَلِّ عَلَى مُحَمَّدٍ',
  ];
  List<String> get presets => [..._basePresets, ...Settings.I.customTasbih];
  int p = 0, n = 0, target = 33;

  Future<void> _addCustomPhrase() async {
    final ctl = TextEditingController();
    final added = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: SK.plum,
        title: Text(L10n.tr('إضافة ذكر للتسبيح', 'Add custom dhikr')),
        content: TextField(
          controller: ctl,
          autofocus: true,
          style: SK.t(15),
          decoration: InputDecoration(
            hintText: L10n.tr('اكتب الذكر هنا…', 'Type dhikr here…'),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(L10n.tr('إلغاء', 'Cancel')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, ctl.text.trim()),
            child: Text(L10n.tr('إضافة', 'Add')),
          ),
        ],
      ),
    );
    ctl.dispose();
    if (added == null || added.isEmpty || !mounted) return;
    setState(() {
      Settings.I.customTasbih.add(added);
      p = presets.length - 1;
      n = 0;
    });
    Settings.I.save();
  }

  @override
  void initState() {
    super.initState();
    KhushooMode.I.addListener(_onKhushooChanged);
    if (Settings.I.autoKhushoo) {
      KhushooMode.I.enter('tasbih');
    }
  }

  void _onKhushooChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    KhushooMode.I.removeListener(_onKhushooChanged);
    KhushooMode.I.exit();
    super.dispose();
  }

  void tap() {
    setState(() => n++);
    Settings.I.tasbihTotal++;
    if (n % target == 0) {
      Haptics.heavyImpact();
    } else {
      Haptics.selectionClick();
    }
    if (n % 10 == 0) Settings.I.save();
    Achievements.I
        .recordTasbih(Settings.I.tasbihTotal, phraseAr: presets[p])
        .catchError((_) {});
  }

  void _pick(int i) {
    Haptics.selectionClick();
    setState(() {
      p = (i + presets.length) % presets.length;
      n = 0;
    });
  }

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    final inRound = n == 0 ? 0 : ((n - 1) % target) + 1;
    final round = n == 0 ? 1 : ((n - 1) ~/ target) + 1;
    final khushoo = KhushooMode.I.active;
    return Scaffold(
      body: KhushooFocusChrome(
        child: Stack(
          children: [
            Positioned.fill(
              child: LivingBackground(
                image: 'assets/bg/adhkar.jpg',
                pulse: n,
                orbAt: top + 95,
              ),
            ),
            AnimatedPositioned(
              duration: const Duration(milliseconds: 280),
              curve: Curves.easeOutCubic,
              top: top + (khushoo ? 54 : 150),
              left: 0,
              right: 0,
              bottom: 0,
              child: Sheet(
                padding: EdgeInsets.fromLTRB(
                  16,
                  10,
                  16,
                  16 + MediaQuery.paddingOf(context).bottom,
                ),
                child: Expanded(
                  child: Column(
                    children: [
                      if (!khushoo) ...[
                        // T-26: title + today's total, actions in one glass capsule
                        Row(
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  L10n.tr('المِسْبَحة', 'Misbaha'),
                                  style: SK.t(22, w: FontWeight.w600),
                                ),
                                Text(
                                  L10n.tr(
                                    '${uiDigits(Settings.I.tasbihTotal)} تسبيحة النهارده',
                                    '${Settings.I.tasbihTotal} today',
                                  ),
                                  style: SK.t(11.5, c: SK.text3),
                                ),
                              ],
                            ),
                            const Spacer(),
                            Glass(
                              radius: 999,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 4,
                                vertical: 2,
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  _capAction(
                                    Ico('khushoo', size: 17, color: SK.candle),
                                    L10n.tr('وضع الخشوع', 'Khushoo mode'),
                                    () => KhushooMode.I.toggle('tasbih'),
                                  ),
                                  Container(
                                    width: 1,
                                    height: 18,
                                    color: SK.glassBorder,
                                  ),
                                  _capAction(
                                    Ico('plus', size: 17, color: SK.candle),
                                    L10n.tr('إضافة ذكر', 'Add dhikr'),
                                    _addCustomPhrase,
                                  ),
                                  Container(
                                    width: 1,
                                    height: 18,
                                    color: SK.glassBorder,
                                  ),
                                  _capAction(
                                    Text(
                                      uiDigits(target),
                                      style: SK.t(
                                        13,
                                        w: FontWeight.w700,
                                        c: SK.lilac,
                                      ),
                                    ),
                                    L10n.tr('الهدف', 'Goal'),
                                    () => setState(
                                      () => target = target == 33
                                          ? 99
                                          : (target == 99 ? 100 : 33),
                                    ),
                                  ),
                                  Container(
                                    width: 1,
                                    height: 18,
                                    color: SK.glassBorder,
                                  ),
                                  _capAction(
                                    const Ico('loop', size: 17),
                                    L10n.tr('صفّر', 'Reset'),
                                    () => setState(() => n = 0),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                      ] else
                        const SizedBox(height: 8),
                    // the dhikr itself: swipe or use the arrows, stars mark the set
                    GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onHorizontalDragEnd: (d) {
                        final v = d.primaryVelocity ?? 0;
                        if (v.abs() < 80) return;
                        _pick(p + (v < 0 ? 1 : -1));
                      },
                      child: Row(
                        children: [
                          _arrow('back', () => _pick(p - 1)),
                          Expanded(
                            child: AnimatedSwitcher(
                              duration: const Duration(milliseconds: 280),
                              transitionBuilder: (c, a) => FadeTransition(
                                opacity: a,
                                child: SlideTransition(
                                  position: Tween(
                                    begin: const Offset(0, 0.35),
                                    end: Offset.zero,
                                  ).animate(a),
                                  child: c,
                                ),
                              ),
                              child: Text(
                                presets[p],
                                key: ValueKey(p),
                                textAlign: TextAlign.center,
                                maxLines: 1,
                                style: TextStyle(
                                  fontFamily: Settings.I.dhikrFont,
                                  fontFamilyFallback: const [SK.naskh],
                                  fontSize: 24,
                                  height: 1.6,
                                  color: SK.pearl,
                                ),
                              ),
                            ),
                          ),
                          _arrow('fwd', () => _pick(p + 1)),
                        ],
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        for (var i = 0; i < presets.length; i++)
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 240),
                            margin: const EdgeInsets.symmetric(horizontal: 5),
                            width: i == p ? 7 : 4.5,
                            height: i == p ? 7 : 4.5,
                            transform: Matrix4.rotationZ(0.785398),
                            transformAlignment: Alignment.center,
                            color: i == p ? SK.candle : SK.text3,
                          ),
                      ],
                    ),
                    Expanded(
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: tap,
                        child: Center(
                          child: AspectRatio(
                            aspectRatio: 0.82,
                            child: TweenAnimationBuilder<double>(
                              tween: Tween(end: inRound / target),
                              duration: const Duration(milliseconds: 320),
                              curve: Curves.easeOutCubic,
                              builder: (_, v, child) => CustomPaint(
                                painter: _MisbahaPainter(
                                  progress: v,
                                  beads: 33,
                                  dark: SK.isDark,
                                ),
                                child: child,
                              ),
                              child: Padding(
                                padding: const EdgeInsets.only(top: 40),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    TweenAnimationBuilder<double>(
                                      key: ValueKey(n),
                                      tween: Tween(begin: 0.8, end: 1),
                                      duration: const Duration(
                                        milliseconds: 320,
                                      ),
                                      curve: Curves.easeOutBack,
                                      builder: (_, v, c) =>
                                          Transform.scale(scale: v, child: c),
                                      child: Text(
                                        uiDigits(inRound),
                                        style: SK.t(66, w: FontWeight.w200),
                                      ),
                                    ),
                                    Text(
                                      L10n.tr(
                                        'من ${uiDigits(target)}، الدورة ${uiDigits(round)}',
                                        'of $target · round $round',
                                      ),
                                      style: SK.t(12, c: SK.text3),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    Text(
                      L10n.tr(
                        'دوس على المسبحة · اسحب الذكر لغيره',
                        'Tap the beads · swipe the dhikr to change it',
                      ),
                      style: SK.t(11.5, c: SK.text3),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (!khushoo)
            Positioned(
              top: top + 10,
              right: 16,
              child: HeaderChip(
                onTap: () => Navigator.pop(context),
                child: const Ico('back', size: 18),
              ),
            ),
        ],
      ),
    ),
    );
  }

  Widget _capAction(Widget icon, String label, VoidCallback onTap) => Semantics(
    button: true,
    label: label,
    child: InkWell(
      borderRadius: BorderRadius.circular(99),
      onTap: () {
        Haptics.selectionClick();
        onTap();
      },
      child: SizedBox(width: 44, height: 40, child: Center(child: icon)),
    ),
  );

  Widget _arrow(String ico, VoidCallback onTap) => InkWell(
    borderRadius: BorderRadius.circular(99),
    onTap: onTap,
    child: SizedBox(
      width: 40,
      height: 40,
      child: Center(child: Ico(ico, size: 16, color: SK.text3)),
    ),
  );
}

/// 33 beads strung on a pointed-arch (mihrab) thread, with an imam bead and a
/// tassel at the bottom; beads light up in order as the round progresses.
class _MisbahaPainter extends CustomPainter {
  _MisbahaPainter({
    required this.progress,
    required this.beads,
    required this.dark,
  });
  final double progress;
  final int beads;
  final bool dark;

  Path _arch(Size s) {
    final w = s.width, h = s.height;
    final l = w * 0.1, r = w * 0.9, top = h * 0.04, bottom = h * 0.86;
    final shoulder = top + (r - l) * 0.55;
    final cx = w / 2;
    // starts at the bottom centre (the imam bead) and runs to the right first
    return Path()
      ..moveTo(cx, bottom)
      ..lineTo(r - 26, bottom)
      ..quadraticBezierTo(r, bottom, r, bottom - 26)
      ..lineTo(r, shoulder)
      ..cubicTo(r, top + (r - l) * 0.2, cx + (r - l) * 0.1, top + 8, cx, top)
      ..cubicTo(
        cx - (r - l) * 0.1,
        top + 8,
        l,
        top + (r - l) * 0.2,
        l,
        shoulder,
      )
      ..lineTo(l, bottom - 26)
      ..quadraticBezierTo(l, bottom, l + 26, bottom)
      ..close();
  }

  @override
  void paint(Canvas c, Size s) {
    final path = _arch(s);
    final m = path.computeMetrics().first;
    final len = m.length;
    final sage = const Color(0xFFAEC0C0);
    final candle = SK.candle;
    // thread
    c.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = (dark ? Colors.white : Colors.black).withValues(alpha: 0.14),
    );
    // inner niche glow
    final inner = Rect.fromLTWH(
      s.width * 0.2,
      s.height * 0.2,
      s.width * 0.6,
      s.height * 0.55,
    );
    c.drawOval(
      inner,
      Paint()
        ..shader = RadialGradient(
          colors: [
            sage.withValues(alpha: 0.10 + 0.12 * progress),
            sage.withValues(alpha: 0),
          ],
        ).createShader(inner),
    );
    final lit = (progress * beads).round();
    final gap = len * 0.06; // room around the imam bead
    final r = math.min(s.width, s.height) * 0.032;
    for (var i = 0; i < beads; i++) {
      final d = gap + (len - 2 * gap) * i / (beads - 1);
      final t = m.getTangentForOffset(d)!;
      final on = i < lit;
      final current = on && i == lit - 1;
      final rr = current ? r * 1.35 : r;
      if (on) {
        c.drawCircle(
          t.position,
          rr * 2.2,
          Paint()
            ..color = (current ? candle : sage).withValues(
              alpha: current ? 0.35 : 0.18,
            )
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
        );
      }
      final rect = Rect.fromCircle(center: t.position, radius: rr);
      c.drawCircle(
        t.position,
        rr,
        Paint()
          ..shader = RadialGradient(
            center: const Alignment(-0.35, -0.4),
            colors: on
                ? [
                    Colors.white,
                    current ? candle : sage,
                    (current ? candle : sage).withValues(alpha: 0.7),
                  ]
                : [
                    (dark ? Colors.white : Colors.black).withValues(
                      alpha: 0.30,
                    ),
                    (dark ? const Color(0xFF12141C) : const Color(0xFFB9C4C4)),
                    (dark ? const Color(0xFF06070B) : const Color(0xFF8E9A9A)),
                  ],
            stops: const [0, 0.45, 1],
          ).createShader(rect),
      );
    }
    // imam bead + tassel
    final base = m.getTangentForOffset(0)!.position;
    final imam = Rect.fromCenter(center: base, width: r * 2.2, height: r * 3.2);
    c.drawRRect(
      RRect.fromRectAndRadius(imam, Radius.circular(r)),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: progress >= 0.999
              ? [Colors.white, candle]
              : [sage, const Color(0xFF101218)],
        ).createShader(imam),
    );
    final tassel = Paint()
      ..color = sage.withValues(alpha: 0.55)
      ..strokeWidth = 1.1
      ..strokeCap = StrokeCap.round;
    for (var k = -3; k <= 3; k++) {
      c.drawLine(
        base + Offset(0, r * 1.6),
        base + Offset(k * r * 0.35, r * 1.6 + s.height * 0.08),
        tassel,
      );
    }
  }

  @override
  bool shouldRepaint(_MisbahaPainter o) =>
      o.progress != progress || o.dark != dark;
}

/// Adhkar fonts the user can pick (id, Arabic name, English name).
const dhikrFonts = <(String, String, String)>[
  ('ThmanyahSans', 'ثمانية · هادئ وعصري', 'Thmanyah · calm, modern'),
  ('Naskh', 'نسخ · واضح للقراءة', 'Naskh · clear'),
  ('AmiriQuran', 'أميري · كلاسيكي', 'Amiri · classic'),
  ('UthmanTN', 'عثماني ميسّر', 'Uthmani · easy'),
  ('Kitab', 'كتاب · تشكيل متقن', 'Kitab · precise marks'),
  ('Qalam', 'قلم · نسخ زخرفي', 'Qalam · ornamental'),
  ('Hafs', 'حفص · رسم المصحف', 'Hafs · Mushaf script'),
];

/// «Aa» sheet: pick the adhkar font and size, with a live preview.
Future<void> showDhikrTypeSheet(
  BuildContext context, {
  required VoidCallback onChanged,
}) => showModalBottomSheet(
  context: context,
  backgroundColor: Colors.transparent,
  isScrollControlled: true,
  builder: (_) => ConstrainedBox(
    constraints: BoxConstraints(
      maxHeight: MediaQuery.sizeOf(context).height * 0.82,
    ),
    child: Sheet(
      padding: const EdgeInsets.fromLTRB(18, 10, 18, 28),
      child: StatefulBuilder(
        builder: (context, set) {
          final s = Settings.I;
          void apply(VoidCallback f) {
            set(f);
            s.save();
            onChanged();
          }

          return SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  L10n.tr('خط الأذكار وحجمها', 'Adhkar font & size'),
                  textAlign: TextAlign.center,
                  style: SK.t(16, w: FontWeight.w600),
                ),
                const SizedBox(height: 12),
                // live preview inside a small mihrab niche
                SizedBox(
                  height: 150,
                  child: CustomPaint(
                    painter: MihrabPainter(rise: 30),
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(18, 30, 18, 10),
                        child: AnimatedDefaultTextStyle(
                          duration: const Duration(milliseconds: 220),
                          curve: Curves.easeOutCubic,
                          style: TextStyle(
                            fontFamily: s.dhikrFont,
                            fontFamilyFallback: const [SK.naskh],
                            fontSize: s.dhikrSize,
                            height: 1.9,
                            color: SK.pearl,
                          ),
                          child: const Text(
                            'سُبْحَانَ اللَّهِ وَبِحَمْدِهِ',
                            textAlign: TextAlign.center,
                            maxLines: 2,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Text(L10n.tr('أ', 'A'), style: SK.t(13, c: SK.text3)),
                    Expanded(
                      child: Slider(
                        value: s.dhikrSize.clamp(16, 40),
                        min: 16,
                        max: 40,
                        divisions: 12,
                        activeColor: SK.lilac,
                        inactiveColor: SK.glassBorder,
                        label: uiDigits(s.dhikrSize.round()),
                        onChanged: (x) {
                          Haptics.selectionClick();
                          apply(() => s.dhikrSize = x);
                        },
                      ),
                    ),
                    Text(L10n.tr('أ', 'A'), style: SK.t(22, c: SK.text3)),
                  ],
                ),
                const SizedBox(height: 6),
                for (final (id, ar, en) in dhikrFonts)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 3),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: () {
                        Haptics.selectionClick();
                        apply(() => s.dhikrFont = id);
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        curve: Curves.easeOutCubic,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(16),
                          color: s.dhikrFont == id
                              ? SK.lilac.withValues(alpha: 0.16)
                              : Colors.transparent,
                          border: Border.all(
                            color: s.dhikrFont == id
                                ? SK.lilac.withValues(alpha: 0.85)
                                : SK.glassBorder,
                          ),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                L10n.tr(ar, en),
                                style: SK.t(12.5, c: SK.text2),
                              ),
                            ),
                            Text(
                              'ذِكْرُ اللَّه',
                              style: TextStyle(
                                fontFamily: id,
                                fontSize: 20,
                                height: 1.5,
                                color: SK.pearl,
                              ),
                            ),
                            const SizedBox(width: 10),
                            AnimatedScale(
                              scale: s.dhikrFont == id ? 1 : 0,
                              duration: const Duration(milliseconds: 220),
                              curve: Curves.easeOutBack,
                              child: Ico('check', size: 16, color: SK.lilac),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    ),
  ),
);

/// Reader progress: a thread with one diamond node per dhikr.
class _ChainPainter extends CustomPainter {
  _ChainPainter({required this.n, required this.at, required this.rtl});
  final int n;
  final double at; // dhikrs done (fractional while animating)
  final bool rtl;

  @override
  void paint(Canvas c, Size s) {
    final y = s.height / 2;
    final pad = 6.0;
    double x(double k) {
      final f = n == 1 ? 0.5 : k / (n - 1);
      final px = pad + (s.width - 2 * pad) * f;
      return rtl ? s.width - px : px;
    }

    final sage = const Color(0xFFAEC0C0);
    c.drawLine(
      Offset(pad, y),
      Offset(s.width - pad, y),
      Paint()
        ..color = sage.withValues(alpha: 0.18)
        ..strokeWidth = 1.2,
    );
    final reach = n == 1
        ? (at >= 1 ? 1.0 : 0.0)
        : (at / (n - 1)).clamp(0.0, 1.0);
    final end = x(0) + (x(n - 1.0) - x(0)) * reach;
    c.drawLine(
      Offset(x(0), y),
      Offset(end, y),
      Paint()
        ..color = sage.withValues(alpha: 0.8)
        ..strokeWidth = 1.6,
    );
    final big = n <= 16;
    for (var k = 0; k < n; k++) {
      final current = k == at.floor().clamp(0, n - 1) && at < n;
      final done = k < at - 0.001 && !current;
      final r = current ? 5.0 : (big ? 3.4 : 2.4);
      final path = Path()
        ..moveTo(x(k.toDouble()), y - r)
        ..lineTo(x(k.toDouble()) + r, y)
        ..lineTo(x(k.toDouble()), y + r)
        ..lineTo(x(k.toDouble()) - r, y)
        ..close();
      if (current) {
        c.drawCircle(
          Offset(x(k.toDouble()), y),
          9,
          Paint()
            ..color = SK.candle.withValues(alpha: 0.35)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
        );
      }
      c.drawPath(
        path,
        Paint()
          ..color = current
              ? SK.candle
              : done
              ? sage
              : const Color(0xFF101218),
      );
      if (!done && !current) {
        c.drawPath(
          path,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1
            ..color = sage.withValues(alpha: 0.5),
        );
      }
    }
  }

  @override
  bool shouldRepaint(_ChainPainter o) => o.at != at || o.n != n;
}

/// The reader's counter: a glass mihrab whose light rises with each count.
class _ArchFillPainter extends CustomPainter {
  _ArchFillPainter(this.v, {required this.done, required this.dark});
  final double v;
  final bool done, dark;

  Path _arch(Size s) {
    final w = s.width, h = s.height, cx = w / 2;
    final shoulder = w * 0.52;
    return Path()
      ..moveTo(0, h - 22)
      ..lineTo(0, shoulder)
      ..cubicTo(0, w * 0.2, cx - w * 0.12, 6, cx, 0)
      ..cubicTo(cx + w * 0.12, 6, w, w * 0.2, w, shoulder)
      ..lineTo(w, h - 22)
      ..quadraticBezierTo(w, h, w - 22, h)
      ..lineTo(22, h)
      ..quadraticBezierTo(0, h, 0, h - 22)
      ..close();
  }

  @override
  void paint(Canvas c, Size s) {
    final arch = _arch(s);
    final rect = Offset.zero & s;
    final sage = const Color(0xFFAEC0C0);
    c.drawPath(
      arch,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: dark
              ? [
                  const Color(0x33F2F5F5),
                  const Color(0x660B0D12),
                  const Color(0x66000000),
                ]
              : [
                  const Color(0x99FFFFFF),
                  const Color(0x55E2EAEA),
                  const Color(0x33819595),
                ],
        ).createShader(rect),
    );
    // rising light
    if (v > 0) {
      c.save();
      c.clipPath(arch);
      final top = s.height * (1 - v);
      final wave = Path()..moveTo(0, top);
      for (var x = 0.0; x <= s.width; x += 4) {
        wave.lineTo(
          x,
          top + math.sin(x / s.width * math.pi * 2 + v * 9) * 3 * (1 - v),
        );
      }
      wave
        ..lineTo(s.width, s.height)
        ..lineTo(0, s.height)
        ..close();
      c.drawPath(
        wave,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: done
                ? [
                    SK.candle.withValues(alpha: 0.55),
                    sage.withValues(alpha: 0.35),
                  ]
                : [sage.withValues(alpha: 0.55), sage.withValues(alpha: 0.18)],
          ).createShader(rect),
      );
      c.restore();
    }
    // rim + specular
    c.drawPath(
      arch,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.white.withValues(alpha: 0.75),
            sage.withValues(alpha: 0.35),
            Colors.white.withValues(alpha: 0.25),
          ],
        ).createShader(rect),
    );
    // star at the apex
    final cx = s.width / 2;
    final star = Path();
    for (var k = 0; k < 16; k++) {
      final r = k.isEven ? 5.5 : 2.4;
      final a = -math.pi / 2 + k * math.pi / 8;
      final p = Offset(cx + r * math.cos(a), 18 + r * math.sin(a));
      k == 0 ? star.moveTo(p.dx, p.dy) : star.lineTo(p.dx, p.dy);
    }
    c.drawPath(star..close(), Paint()..color = done ? SK.candle : sage);
  }

  @override
  bool shouldRepaint(_ArchFillPainter o) =>
      o.v != v || o.done != done || o.dark != dark;
}

/// Favourite toggle: an 8-point star (AWBAH's motif) that fills with candle light.
class _FavStar extends CustomPainter {
  _FavStar(this.v);
  final double v;
  @override
  void paint(Canvas c, Size s) {
    final cx = s.width / 2, cy = s.height / 2;
    final r = s.width / 2 * (0.86 + 0.14 * v);
    final p = Path();
    for (var k = 0; k < 16; k++) {
      final rr = k.isEven ? r : r * 0.62;
      final a = -math.pi / 2 + k * math.pi / 8 + v * math.pi / 8;
      final o = Offset(cx + rr * math.cos(a), cy + rr * math.sin(a));
      k == 0 ? p.moveTo(o.dx, o.dy) : p.lineTo(o.dx, o.dy);
    }
    p.close();
    if (v > 0.01) {
      c.drawPath(
        p,
        Paint()..color = SK.candle.withValues(alpha: v.clamp(0.0, 1.0)),
      );
    }
    c.drawPath(
      p,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = Color.lerp(SK.text3, SK.candle, v.clamp(0.0, 1.0))!,
    );
  }

  @override
  bool shouldRepaint(_FavStar o) => o.v != v;
}
