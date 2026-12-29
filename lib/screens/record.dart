import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/l10n.dart';
import '../data/muhasabah_data.dart';
import '../data/quran.dart' show uiDigits;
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

/// T-86/T-89: the nightly self-reflection, one part of the day at a time. Each
/// question takes «نعم» or «قصّرت» (a prayer: on time, late or missed), so an
/// honest night can be finished too; the answers live in [Muhasabah]. The last
/// page gathers what fell short, to begin tomorrow with.
class MuhasabahCard extends StatefulWidget {
  const MuhasabahCard({super.key});

  @override
  State<MuhasabahCard> createState() => _MuhasabahCardState();
}

class _MuhasabahCardState extends State<MuhasabahCard> {
  /// The part on screen; one past the last is the summary.
  late int page = _firstOpen();
  bool _wasDone = Muhasabah.I.done;

  /// The first part with a question left, or the summary.
  static int _firstOpen() {
    final parts = muhasabahSections;
    final i = parts.indexWhere((p) => !Muhasabah.I.partDone(p));
    return i < 0 ? parts.length : i;
  }

  @override
  void initState() {
    super.initState();
    Muhasabah.I.addListener(_changed);
  }

  @override
  void dispose() {
    Muhasabah.I.removeListener(_changed);
    super.dispose();
  }

  void _changed() {
    if (!mounted) return;
    final done = Muhasabah.I.done;
    setState(() {
      if (done && !_wasDone) page = muhasabahSections.length;
      _wasDone = done;
    });
  }

  void _go(int to) {
    Haptics.selectionClick();
    setState(() => page = to);
  }

  @override
  Widget build(BuildContext context) {
    final m = Muhasabah.I;
    final parts = muhasabahSections;
    final summary = page >= parts.length;
    // in its own sheet the height is fixed; inside «سجلّي» the page scrolls
    return LayoutBuilder(
      builder: (context, box) {
        final fixed = box.hasBoundedHeight;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                for (final (i, p) in parts.indexed) Expanded(child: _dot(i, p)),
              ],
            ),
            const SizedBox(height: 8),
            // the parts differ in length: only they scroll, so the icons above and
            // the buttons below never move from under the finger
            if (fixed)
              Expanded(child: _pages(m, parts, fixed))
            else
              _pages(m, parts, fixed),
            const SizedBox(height: 12),
            if (!summary)
              Row(
                children: [
                  if (page > 0) ...[
                    Expanded(
                      child: _nav(L10n.tr('السابق', 'Previous'), page - 1),
                    ),
                    const SizedBox(width: 8),
                  ],
                  Expanded(
                    flex: 2,
                    child: _nav(
                      L10n.tr('التالي', 'Next'),
                      // from the last part, back to whatever was passed over
                      page + 1 < parts.length ? page + 1 : _firstOpen(),
                      strong: true,
                    ),
                  ),
                ],
              ),
          ],
        );
      },
    );
  }

  Widget _pages(Muhasabah m, List<MuhasabahSection> parts, bool fixed) {
    final body = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        page >= parts.length ? _summary(m, parts) : _part(m, parts[page]),
        const SizedBox(height: 14),
        Text(
          L10n.tr(
            'محفوظة على جهازك بس، وبتبدأ من جديد كل ليلة.',
            'Kept on your device only, and starts again every night.',
          ),
          textAlign: TextAlign.center,
          style: SK.t(12.5, c: SK.text2, h: 1.6),
        ),
      ],
    );
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 220),
      layoutBuilder: (child, _) => child ?? const SizedBox.shrink(),
      child: KeyedSubtree(
        key: ValueKey(page),
        child: fixed ? SingleChildScrollView(child: body) : body,
      ),
    );
  }

  /// A part's icon: filled once answered, ringed while it is open.
  Widget _dot(int i, MuhasabahSection p) {
    final on = i == page;
    final done = Muhasabah.I.partDone(p);
    return Semantics(
      button: true,
      selected: on,
      label: p.title,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _go(i),
        child: SizedBox(
          height: 48,
          child: Center(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: done
                    ? SK.candle.withValues(alpha: 0.2)
                    : Colors.transparent,
                border: Border.all(
                  color: on ? SK.candle : SK.sep,
                  width: on ? 1.6 : 1,
                ),
              ),
              child: Center(
                child: Ico(
                  p.icon,
                  size: 17,
                  color: on || done ? SK.candle : SK.text3,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _part(Muhasabah m, MuhasabahSection p) {
    final answers = m.answers;
    final prayer = p.id == 'prayer';
    final open = p.items.any((q) => !answers.containsKey(q.$1));
    final excused = p.items.any((q) => answers[q.$1] == Muhasabah.excused);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(6, 0, 6, 10),
          child: Text(p.title, style: SK.t(18, w: FontWeight.w700)),
        ),
        Glass(
          radius: 20,
          padding: const EdgeInsets.fromLTRB(14, 4, 14, 4),
          child: Column(
            children: [
              for (final (i, (id, text)) in p.items.indexed)
                Container(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  decoration: BoxDecoration(
                    border: i == 0
                        ? null
                        : Border(top: BorderSide(color: SK.sep)),
                  ),
                  child: muhasabahFard.contains(id)
                      ? _prayerRow(id, text, answers[id])
                      : _question(id, text, answers[id]),
                ),
            ],
          ),
        ),
        if (prayer && (excused || open))
          TextButton(
            onPressed: () {
              Haptics.selectionClick();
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

  Widget _notDue() =>
      Text(L10n.tr('مش عليكِ', 'Not due'), style: SK.t(13, c: SK.text2));

  Widget _prayerRow(String id, String name, int? v) => Row(
    children: [
      SizedBox(
        width: 62,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: AlignmentDirectional.centerStart,
          child: Text(name, style: SK.t(14.5, w: FontWeight.w600)),
        ),
      ),
      const SizedBox(width: 6),
      if (v == Muhasabah.excused)
        Expanded(
          child: SizedBox(height: 44, child: Center(child: _notDue())),
        )
      else
        for (final (value, label) in [
          (Muhasabah.yes, L10n.tr('في وقتها', 'On time')),
          (Muhasabah.short, L10n.tr('متأخرة', 'Late')),
          (Muhasabah.missed, L10n.tr('فاتتني', 'Missed')),
        ]) ...[
          if (value > 0) const SizedBox(width: 6),
          _choice('$name: $label', label, v == value, id, value),
        ],
    ],
  );

  Widget _question(String id, String text, int? v) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Row(
        children: [
          Expanded(child: Text(text, style: SK.t(14, h: 1.5))),
          if (v == Muhasabah.excused) _notDue(),
        ],
      ),
      if (v != Muhasabah.excused) ...[
        const SizedBox(height: 6),
        Row(
          children: [
            for (final (value, label) in [
              (Muhasabah.yes, L10n.tr('نعم', 'Yes')),
              (Muhasabah.short, L10n.tr('قصّرت', 'I fell short')),
            ]) ...[
              if (value > 0) const SizedBox(width: 8),
              _choice('$text $label', label, v == value, id, value),
            ],
          ],
        ),
      ],
    ],
  );

  Widget _summary(Muhasabah m, List<MuhasabahSection> parts) {
    final answers = m.answers;
    String goal(String id, String text) => muhasabahFard.contains(id)
        ? L10n.tr('$text في وقتها', '$text on time')
        : text.replaceAll(RegExp(r'\s*[؟?]\s*$'), '');
    final short = [
      for (final p in parts)
        for (final (id, text) in p.items)
          if (answers[id] == Muhasabah.short || answers[id] == Muhasabah.missed)
            goal(id, text),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(6, 4, 6, 12),
          child: Text(
            short.isEmpty
                ? L10n.tr(
                    'تمّت محاسبة الليلة، تقبّل الله منك وثبّتك.',
                    'Tonight’s reflection is done. May Allah accept it and keep you steady.',
                  )
                : L10n.tr(
                    'تمّت محاسبة الليلة، تقبّل الله منك. اللي قصّرت فيه النهارده، بكرة فرصة جديدة ليه.',
                    'Tonight’s reflection is done, may Allah accept it. Where you fell short today, tomorrow is a new chance.',
                  ),
            style: SK.t(14.5, c: SK.candle, h: 1.6),
          ),
        ),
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
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Ico('star', size: 13, color: SK.candle),
                        ),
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

  Widget _nav(String label, int to, {bool strong = false}) => strong
      ? PearlButton(label, height: 48, onTap: () => _go(to))
      : SizedBox(
          height: 48,
          child: TextButton(
            onPressed: () => _go(to),
            child: Text(label, style: SK.t(14, c: SK.text2)),
          ),
        );

  Widget _choice(String full, String label, bool on, String id, int value) =>
      Expanded(
        child: Semantics(
          button: true,
          selected: on,
          label: full,
          excludeSemantics: true,
          onTap: () => Muhasabah.I.answer(id, value),
          child: PressScale(
            onTap: () {
              Haptics.selectionClick();
              Muhasabah.I.answer(id, value);
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              constraints: const BoxConstraints(minHeight: 44),
              padding: const EdgeInsets.symmetric(horizontal: 6),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                color: on ? SK.candle.withValues(alpha: 0.18) : SK.surfaceSoft,
                border: Border.all(
                  color: on ? SK.candle.withValues(alpha: 0.6) : SK.sep,
                ),
              ),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  style: SK.t(
                    13.5,
                    w: on ? FontWeight.w700 : FontWeight.w500,
                    c: on ? SK.candle : SK.text2,
                  ),
                ),
              ),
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
        height: MediaQuery.sizeOf(context).height * 0.88,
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
