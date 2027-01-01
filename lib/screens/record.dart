import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/l10n.dart';
import '../data/muhasabah_data.dart';
import '../data/quran.dart' show uiDigits;
import '../services/achievements.dart';
import '../services/haptics.dart';
import '../services/muhasabah.dart';
import '../theme.dart';
import '../widgets/ico.dart';
import '../widgets/motion.dart';
import 'achievements_screen.dart';
import 'features.dart' show DeedsScreen;
import 'more.dart' show FeaturePage;

/// T-72 (4): «سجلّي» — today's deeds, achievements and the nightly
/// self-reflection, one screen with three tabs (each was its own place).
class RecordScreen extends StatefulWidget {
  const RecordScreen({super.key, this.initial = 0});

  /// 0 deeds · 1 achievements · 2 self-reflection
  final int initial;

  @override
  State<RecordScreen> createState() => _RecordScreenState();
}

class _RecordScreenState extends State<RecordScreen> {
  late int tab = widget.initial.clamp(0, 2);

  @override
  Widget build(BuildContext context) {
    final names = [
      L10n.tr('الطاعات', 'Deeds'),
      L10n.tr('الإنجازات', 'Achievements'),
      L10n.tr('المحاسبة', 'Reflection'),
    ];
    return FeaturePage(
      title: L10n.tr('سجلّي', 'My record'),
      image: 'assets/bg/profile.jpg',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Glass(
            radius: 999,
            padding: const EdgeInsets.all(3),
            child: Row(
              children: [
                for (var i = 0; i < names.length; i++)
                  Expanded(
                    child: Semantics(
                      button: true,
                      selected: i == tab,
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () {
                          if (i == tab) return;
                          Haptics.selectionClick();
                          setState(() => tab = i);
                        },
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 220),
                          curve: Curves.easeOutCubic,
                          height: 38,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(99),
                            color: i == tab
                                ? SK.lilac.withValues(alpha: 0.22)
                                : Colors.transparent,
                            border: Border.all(
                              color: i == tab
                                  ? SK.lilac.withValues(alpha: 0.7)
                                  : Colors.transparent,
                            ),
                          ),
                          child: Center(
                            child: Text(
                              names[i],
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: SK.t(
                                13,
                                w: i == tab ? FontWeight.w600 : FontWeight.w400,
                                c: i == tab ? SK.pearl : SK.text3,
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
          const SizedBox(height: 16),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 240),
            child: KeyedSubtree(
              key: ValueKey(tab),
              child: switch (tab) {
                0 => const DeedsScreen(embedded: true),
                1 => const ActivityLogScreen(embedded: true),
                _ => const MuhasabahCard(),
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// T-86/T-108: the nightly self-reflection in two light steps: where each
/// prayer was prayed, then a short list to tick. The answers live in
/// [Muhasabah]; the last page gathers what to begin tomorrow with.
class MuhasabahCard extends StatefulWidget {
  const MuhasabahCard({super.key});

  @override
  State<MuhasabahCard> createState() => _MuhasabahCardState();
}

class _MuhasabahCardState extends State<MuhasabahCard> {
  static const _summaryPage = 2;

  /// 0 the prayers · 1 the day's list · 2 the summary.
  late int page = _start();
  bool _wasDone = Muhasabah.I.done;

  /// The prayer whose choices are open: the one tapped, or the next to answer.
  String? _tapped;

  /// «خلصت» was pressed with a prayer still open: say which, don't just go back.
  bool _left = false;

  static int _start() => Muhasabah.I.done
      ? _summaryPage
      : Muhasabah.I.prayersDone
      ? 1
      : 0;

  @override
  void initState() {
    super.initState();
    Muhasabah.I.addListener(_changed);
    Achievements.quiet++;
  }

  @override
  void dispose() {
    Muhasabah.I.removeListener(_changed);
    Achievements.quiet--;
    super.dispose();
  }

  void _changed() {
    if (!mounted) return;
    final done = Muhasabah.I.done;
    setState(() {
      if (done && !_wasDone) page = _summaryPage;
      _wasDone = done;
    });
  }

  void _go(int to) {
    Haptics.selectionClick();
    setState(() {
      page = to;
      _tapped = null;
    });
  }

  /// Closes the list; a prayer passed over comes back first.
  void _finish() {
    Haptics.selectionClick();
    Muhasabah.I.finish();
    setState(() {
      page = _start();
      _left = page == 0;
    });
  }

  @override
  Widget build(BuildContext context) {
    // in its own sheet the height is fixed; inside «سجلّي» the page scrolls
    return LayoutBuilder(
      builder: (context, box) {
        final fixed = box.hasBoundedHeight;
        final body = AnimatedSwitcher(
          duration: const Duration(milliseconds: 220),
          layoutBuilder: (child, _) => child ?? const SizedBox.shrink(),
          child: KeyedSubtree(
            key: ValueKey(page),
            child: fixed ? SingleChildScrollView(child: _page()) : _page(),
          ),
        );
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (fixed) Expanded(child: body) else body,
            const SizedBox(height: 12),
            if (page == 0)
              PearlButton(
                L10n.tr('التالي', 'Next'),
                height: 48,
                onTap: () => _go(1),
              )
            else if (page == 1)
              Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 48,
                      child: TextButton(
                        onPressed: () => _go(0),
                        child: Text(
                          L10n.tr('السابق', 'Previous'),
                          style: SK.t(14, c: SK.text2),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    flex: 2,
                    child: PearlButton(
                      L10n.tr('خلصت', 'Finish'),
                      height: 48,
                      onTap: _finish,
                    ),
                  ),
                ],
              )
            else
              TextButton(
                onPressed: () => _go(0),
                child: Text(
                  L10n.tr('عدّل إجاباتي', 'Change my answers'),
                  style: SK.t(13.5, c: SK.text2),
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _page() => switch (page) {
    0 => _prayers(),
    1 => _day(),
    _ => _summary(),
  };

  Widget _title(String title, String sub) => Padding(
    padding: const EdgeInsets.fromLTRB(6, 2, 6, 12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: SK.t(18, w: FontWeight.w700)),
        const SizedBox(height: 2),
        Semantics(
          liveRegion: _left,
          child: Text(sub, style: SK.t(12.5, c: SK.text2, h: 1.5)),
        ),
      ],
    ),
  );

  // ─── step one: the prayers ───

  Widget _prayers() {
    final m = Muhasabah.I;
    final answers = m.answers;
    final excused = muhasabahFard.any((p) => answers[p] == Muhasabah.excused);
    String? open = _tapped;
    for (final p in muhasabahFard) {
      if (open == null && !m.answered(p)) open = p;
    }
    final left = muhasabahFard
        .where((p) => !m.answered(p))
        .map(muhasabahPrayerName)
        .join(L10n.isRtl ? '، ' : ', ');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _title(
          L10n.tr('صلّيت النهارده إزاي؟', 'How did you pray today?'),
          _left && left.isNotEmpty
              ? L10n.tr('فاضل تقول صلّيت إزاي: $left', 'Still to answer: $left')
              : L10n.tr('ضغطة واحدة لكل صلاة.', 'One tap for each prayer.'),
        ),
        Glass(
          radius: 20,
          padding: const EdgeInsets.fromLTRB(14, 2, 14, 2),
          child: Column(
            children: [
              for (final (i, p) in muhasabahFard.indexed)
                DecoratedBox(
                  decoration: BoxDecoration(
                    border: i == 0
                        ? null
                        : Border(top: BorderSide(color: SK.sep)),
                  ),
                  child: _prayer(p, answers[p], p == open),
                ),
            ],
          ),
        ),
        if (excused || !m.prayersDone)
          TextButton(
            onPressed: () {
              Haptics.selectionClick();
              _tapped = null;
              excused ? m.unexcuse() : m.excusePrayers();
            },
            child: Text(
              excused
                  ? L10n.tr('رجّع أسئلة الصلاة', 'Ask about the prayers again')
                  : L10n.tr(
                      'في حيض أو نفاس؟ الصلاة مش عليكِ',
                      'Menstruating or postnatal? Prayer isn’t due',
                    ),
              textAlign: TextAlign.center,
              style: SK.t(13, c: SK.candle, h: 1.5),
            ),
          ),
      ],
    );
  }

  static String _late() => L10n.tr('بعد وقتها', 'After its time');
  static String _missed() => L10n.tr('فاتتني', 'Missed');

  Widget _prayer(String id, int? v, bool open) {
    final m = Muhasabah.I;
    final name = muhasabahPrayerName(id);
    final how = m.howOf(id);
    final said = !m.answered(id)
        ? null
        : switch (v) {
            Muhasabah.short => _late(),
            Muhasabah.missed => _missed(),
            Muhasabah.excused => L10n.tr('مش عليكِ', 'Not due'),
            _ => muhasabahPlaceName(how ?? ''),
          };
    void pick(Future<void> Function() save) {
      Haptics.selectionClick();
      _tapped = null;
      save();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PressScale(
          onTap: v == Muhasabah.excused
              ? null
              : () {
                  Haptics.selectionClick();
                  setState(() => _tapped = id);
                },
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Row(
              children: [
                Text(name, style: SK.t(15, w: FontWeight.w600)),
                const SizedBox(width: 12),
                Expanded(
                  child: said == null
                      ? const SizedBox.shrink()
                      : Text(
                          said,
                          textAlign: TextAlign.end,
                          style: SK.t(
                            13.5,
                            c: v == Muhasabah.yes ? SK.candle : SK.text2,
                          ),
                        ),
                ),
              ],
            ),
          ),
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          alignment: Alignment.topCenter,
          child: !open
              ? const SizedBox(width: double.infinity)
              : Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Column(
                    children: [
                      for (final row in [
                        muhasabahPlaces.sublist(0, 2),
                        muhasabahPlaces.sublist(2),
                      ]) ...[
                        Row(
                          children: [
                            for (final (i, place) in row.indexed) ...[
                              if (i > 0) const SizedBox(width: 8),
                              Expanded(
                                child: _chip(
                                  muhasabahPlaceName(place),
                                  on: v == Muhasabah.yes && how == place,
                                  of: name,
                                  onTap: () => pick(() => m.pray(id, place)),
                                ),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 8),
                      ],
                      Row(
                        children: [
                          for (final (i, (value, label)) in [
                            (Muhasabah.short, _late()),
                            (Muhasabah.missed, _missed()),
                          ].indexed) ...[
                            if (i > 0) const SizedBox(width: 8),
                            Expanded(
                              child: _chip(
                                label,
                                on: v == value,
                                of: name,
                                quiet: true,
                                onTap: () => pick(() => m.answer(id, value)),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
        ),
        if (m.owed(id))
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Text(
              L10n.tr(
                'اتضافت لصلوات القضاء',
                'Added to your prayers to make up',
              ),
              style: SK.t(12, c: SK.text2, h: 1.4),
            ),
          ),
      ],
    );
  }

  // ─── step two: the day ───

  Widget _day() {
    final m = Muhasabah.I;
    final answers = m.answers;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _title(
          L10n.tr('ويومك كان عامل إيه؟', 'And the rest of your day?'),
          L10n.tr(
            'علّم على اللي عملته، واللي متسجّل عندك متعلّم لوحده.',
            'Tick what you did; what’s already in your record is ticked for you.',
          ),
        ),
        for (final (title, items) in muhasabahDay) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(6, 2, 6, 8),
            child: Text(
              title,
              style: SK.t(13, w: FontWeight.w600, c: SK.text2),
            ),
          ),
          LayoutBuilder(
            builder: (context, box) => Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final (id, text) in items)
                  if (answers[id] != Muhasabah.excused)
                    SizedBox(
                      width: (box.maxWidth - 8) / 2,
                      child: _chip(
                        text,
                        on: answers[id] == Muhasabah.yes,
                        tick: true,
                        onTap: () {
                          Haptics.selectionClick();
                          m.answer(
                            id,
                            answers[id] == Muhasabah.yes
                                ? Muhasabah.short
                                : Muhasabah.yes,
                          );
                        },
                      ),
                    ),
              ],
            ),
          ),
          const SizedBox(height: 14),
        ],
        Text(
          L10n.tr(
            'إجاباتك على جهازك بس، وبتبدأ من جديد كل ليلة.',
            'Your answers stay on your device and start again every night.',
          ),
          textAlign: TextAlign.center,
          style: SK.t(12, c: SK.text2, h: 1.6),
        ),
      ],
    );
  }

  // ─── the end ───

  Widget _summary() {
    final m = Muhasabah.I;
    final answers = m.answers;
    final short = [
      for (final p in muhasabahFard)
        if (answers[p] == Muhasabah.short || answers[p] == Muhasabah.missed)
          L10n.tr(
            '${muhasabahPrayerName(p)} في وقتها',
            '${muhasabahPrayerName(p)} on time',
          ),
      for (final (_, items) in muhasabahDay)
        for (final (id, text) in items)
          if (answers[id] == Muhasabah.short) text,
    ].take(3).toList(); // a few to begin with, not a list of faults
    final first = muhasabahFard.where((p) => m.howOf(p) == 'takbirah').length;
    final jamaah =
        first + muhasabahFard.where((p) => m.howOf(p) == 'jamaah').length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _title(
          L10n.tr('تمّت محاسبة الليلة', 'Tonight’s reflection is done'),
          L10n.tr(
            'تقبّل الله منك وثبّتك.',
            'May Allah accept it and keep you steady.',
          ),
        ),
        if (jamaah > 0) ...[
          Row(
            children: [
              Expanded(child: _stat(jamaah, L10n.tr('في جماعة', 'In jama’ah'))),
              const SizedBox(width: 8),
              Expanded(child: _stat(first, muhasabahPlaceName('takbirah'))),
            ],
          ),
          const SizedBox(height: 10),
        ],
        if (short.isNotEmpty)
          Glass(
            radius: 20,
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  L10n.tr('نبدأ بيها بكرة', 'To begin with tomorrow'),
                  style: SK.t(15, w: FontWeight.w700),
                ),
                const SizedBox(height: 6),
                for (final t in short)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 5),
                    child: Row(
                      children: [
                        Ico('star', size: 13, color: SK.candle),
                        const SizedBox(width: 10),
                        Expanded(child: Text(t, style: SK.t(14, h: 1.5))),
                      ],
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _stat(int n, String label) => Glass(
    radius: 18,
    padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
    child: MergeSemantics(
      child: Column(
        children: [
          Text(
            L10n.tr('${uiDigits(n)} من ٥', '$n of 5'),
            style: SK.t(18, w: FontWeight.w700, c: SK.candle),
          ),
          Text(
            label,
            textAlign: TextAlign.center,
            style: SK.t(12, c: SK.text2),
          ),
        ],
      ),
    ),
  );

  /// One choice. [of] is the prayer it belongs to, for the screen reader.
  Widget _chip(
    String label, {
    required bool on,
    required VoidCallback onTap,
    String? of,
    bool quiet = false,
    bool tick = false,
  }) => Semantics(
    button: true,
    selected: tick ? null : on,
    checked: tick ? on : null,
    label: of == null ? label : '$of: $label',
    excludeSemantics: true,
    onTap: onTap,
    child: PressScale(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        constraints: const BoxConstraints(minHeight: 46),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          color: on
              ? SK.candle.withValues(alpha: 0.18)
              : quiet
              ? Colors.transparent
              : SK.surfaceSoft,
          border: Border.all(
            color: on ? SK.candle.withValues(alpha: 0.6) : SK.sep,
          ),
        ),
        child: Row(
          mainAxisAlignment: tick
              ? MainAxisAlignment.start
              : MainAxisAlignment.center,
          children: [
            if (tick) ...[
              SizedBox.square(
                dimension: 20,
                child: on
                    ? Ico('check', size: 20, color: SK.candle)
                    : Padding(
                        padding: const EdgeInsets.all(2),
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(color: SK.text3, width: 1.2),
                          ),
                        ),
                      ),
              ),
              const SizedBox(width: 8),
            ],
            Flexible(
              child: Text(
                label,
                textAlign: tick ? TextAlign.start : TextAlign.center,
                style: SK.t(
                  13.5,
                  h: 1.35,
                  w: on ? FontWeight.w700 : FontWeight.w500,
                  c: quiet && !on ? SK.text2 : SK.pearl,
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// Tonight's questions over whatever is open: from the reminder, the card on
/// Today, or by itself once a night after Isha.
Future<void> showMuhasabahSheet(BuildContext context) =>
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => SizedBox(
        height: math.min(
          MediaQuery.sizeOf(context).height * 0.88,
          MediaQuery.textScalerOf(context).scale(660),
        ),
        child: Sheet(
          padding: const EdgeInsets.fromLTRB(18, 10, 18, 16),
          child: Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Expanded(child: MuhasabahCard()),
                const SizedBox(height: 4),
                ListenableBuilder(
                  listenable: Muhasabah.I,
                  builder: (context, _) => Muhasabah.I.done
                      ? PearlButton(
                          L10n.tr('تمام', 'Done'),
                          onTap: () => Navigator.pop(context),
                        )
                      : TextButton(
                          onPressed: () => Navigator.pop(context),
                          child: Text(
                            L10n.tr('ذكّرني كمان شوية', 'Remind me in a while'),
                            style: SK.t(13.5, c: SK.text2),
                          ),
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

/// Days of missed Ramadan fasting still to make up (moved from the Sunnah
/// Oasis into the qada screen; same storage key).
class FastQadaCard extends StatefulWidget {
  const FastQadaCard({super.key});
  static const storeKey = 'sakina.f.fastQada.v1';
  @override
  State<FastQadaCard> createState() => _FastQadaCardState();
}

class _FastQadaCardState extends State<FastQadaCard> {
  int days = 0;

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((sp) {
      if (mounted) {
        setState(() => days = sp.getInt(FastQadaCard.storeKey) ?? 0);
      }
    });
  }

  Future<void> _set(int v) async {
    Haptics.selectionClick();
    setState(() => days = v.clamp(0, 9999));
    final sp = await SharedPreferences.getInstance();
    await sp.setInt(FastQadaCard.storeKey, days);
  }

  @override
  Widget build(BuildContext context) => Glass(
    radius: 20,
    padding: const EdgeInsets.all(14),
    child: Row(
      children: [
        Ico('moon', size: 20, color: SK.candle),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                L10n.tr(
                  'أيام صيام القضاء المتبقية',
                  'Remaining Qada fasting days',
                ),
                style: SK.t(14, w: FontWeight.w600),
              ),
              Text(
                L10n.tr(
                  'يُستحب الإثنين والخميس والأيام البيض ١٣–١٥',
                  'Ideal on Mon/Thu & White Days 13–15',
                ),
                style: SK.t(11.5, c: SK.text3),
              ),
            ],
          ),
        ),
        IconButton(
          tooltip: L10n.tr('يوم أقل', 'One day less'),
          onPressed: days > 0 ? () => _set(days - 1) : null,
          icon: Ico('minus', size: 17, color: SK.candle),
        ),
        Text(
          uiDigits(days),
          style: SK.t(18, w: FontWeight.w700, c: SK.candle),
        ),
        IconButton(
          tooltip: L10n.tr('يوم زيادة', 'One day more'),
          onPressed: () => _set(days + 1),
          icon: Ico('plus', size: 17, color: SK.lilac),
        ),
      ],
    ),
  );
}
