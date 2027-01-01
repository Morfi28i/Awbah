part of '../quran_reader.dart';

/// T-79: «التكرار» — nothing, this ayah, or a passage to memorize: from one
/// ayah to another, a number of rounds, with room to say each ayah back.
Future<void> showRepeatSheet(BuildContext context, (Surah, int)? place) =>
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.9,
        ),
        child: Sheet(
          padding: EdgeInsets.fromLTRB(
            18,
            10,
            18,
            18 + MediaQuery.paddingOf(context).bottom,
          ),
          child: Flexible(
            child: SingleChildScrollView(child: _RepeatPicker(place)),
          ),
        ),
      ),
    );

class _RepeatPicker extends StatefulWidget {
  const _RepeatPicker(this.place);
  final (Surah, int)? place;
  @override
  State<_RepeatPicker> createState() => _RepeatPickerState();
}

class _RepeatPickerState extends State<_RepeatPicker> {
  static const _counts = [3, 5, 7, 10, 0];

  /// The last choice, for the next passage.
  static int _times = 5;
  static bool _echo = false;

  late int from, to;
  late final FixedExtentScrollController _fromC, _toC;
  int get _last => widget.place?.$1.ayat.length ?? 1;

  @override
  void initState() {
    super.initState();
    final p = widget.place;
    final l = Recitation.I.loop;
    if (l != null && l.surah == p?.$1.n) {
      from = l.from;
      to = l.to;
      _times = l.times;
      _echo = l.echo;
    } else {
      from = (p?.$2 ?? 1).clamp(1, _last);
      to = (from + 4).clamp(from, _last);
    }
    _fromC = FixedExtentScrollController(initialItem: from - 1);
    _toC = FixedExtentScrollController(initialItem: to - 1);
  }

  @override
  void dispose() {
    _fromC.dispose();
    _toC.dispose();
    super.dispose();
  }

  Widget _wheel(
    String label,
    FixedExtentScrollController c,
    ValueChanged<int> on,
  ) => Expanded(
    child: Semantics(
      child: Column(
        children: [
          Text(label, style: SK.t(12.5, c: SK.text2)),
          SizedBox(
            height: 120,
            child: Stack(
              alignment: Alignment.center,
              children: [
                IgnorePointer(
                  child: Container(
                    height: 38,
                    decoration: BoxDecoration(
                      border: Border.symmetric(
                        horizontal: BorderSide(color: SK.sep, width: 0.7),
                      ),
                    ),
                  ),
                ),
                ListWheelScrollView.useDelegate(
                  controller: c,
                  itemExtent: 38,
                  diameterRatio: 1.6,
                  physics: const FixedExtentScrollPhysics(),
                  onSelectedItemChanged: (i) {
                    Haptics.selectionClick();
                    setState(() => on(i + 1));
                  },
                  childDelegate: ListWheelChildBuilderDelegate(
                    childCount: _last,
                    builder: (_, i) =>
                        Center(child: Text(uiDigits(i + 1), style: SK.t(19))),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );

  Widget _choice(String label, bool on, VoidCallback onTap) => Semantics(
    selected: on,
    label: label,
    child: PressScale(
      scale: 0.96,
      onTap: () {
        Haptics.selectionClick();
        onTap();
      },
      child: ExcludeSemantics(
        child: Container(
          constraints: const BoxConstraints(minHeight: 44, minWidth: 44),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            color: on ? SK.candle.withValues(alpha: 0.2) : SK.surfaceSoft,
            border: Border.all(
              color: on ? SK.candle.withValues(alpha: 0.7) : SK.glassBorder,
            ),
          ),
          child: Center(
            widthFactor: 1,
            heightFactor: 1,
            child: Text(
              label,
              style: SK.t(
                13.5,
                w: on ? FontWeight.w700 : FontWeight.w500,
                c: on ? SK.candle : SK.pearl,
              ),
            ),
          ),
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final r = Recitation.I;
    final place = widget.place;
    return ListenableBuilder(
      listenable: Listenable.merge([r, Settings.I]),
      builder: (context, _) {
        final rec = reciterById(r.playing ? r.reciterId : Settings.I.reciter);
        final can = place != null && rec.byAyah && rec.has(place.$1.n);
        final n = to - from + 1;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              L10n.tr('التكرار', 'Repeat'),
              style: SK.t(18, w: FontWeight.w700),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _choice(
                  L10n.tr('من غير تكرار', 'No repeat'),
                  !r.repeatAyah && r.loop == null,
                  () {
                    r.clearRepeat();
                    Navigator.pop(context);
                  },
                ),
                _choice(L10n.tr('كرر الآية', 'Repeat ayah'), r.repeatAyah, () {
                  r.toggleRepeat();
                  Navigator.pop(context);
                }),
              ],
            ),
            if (place != null) ...[
              const SizedBox(height: 18),
              Text(
                L10n.tr(
                  'مقطع للحفظ من ${place.$1.titled}',
                  'A passage to memorize from ${place.$1.titled}',
                ),
                style: SK.t(14.5, w: FontWeight.w700),
              ),
              const SizedBox(height: 10),
              if (!can) ...[
                Text(
                  L10n.tr(
                    'القارئ ده مسجّل السورة كاملة. اختار قارئ بيتشغّل آية بآية عشان تكرّر مقطع.',
                    'This reciter recorded whole surahs. Choose one who plays ayah by ayah to repeat a passage.',
                  ),
                  style: SK.t(13, c: SK.text2, h: 1.5),
                ),
                const SizedBox(height: 12),
                GlassButton(
                  L10n.tr('اختار قارئ', 'Choose a reciter'),
                  onTap: () => pickReciter(context, surah: place.$1.n),
                ),
              ] else ...[
                Row(
                  children: [
                    _wheel(L10n.tr('من آية', 'From ayah'), _fromC, (v) {
                      from = v;
                      if (to < from) _toC.jumpToItem((to = from) - 1);
                    }),
                    const SizedBox(width: 10),
                    _wheel(L10n.tr('لحد آية', 'To ayah'), _toC, (v) {
                      to = v;
                      if (from > to) _fromC.jumpToItem((from = to) - 1);
                    }),
                  ],
                ),
                const SizedBox(height: 14),
                Text(
                  L10n.tr('عدد المرات', 'How many times'),
                  style: SK.t(12.5, c: SK.text2),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final c in _counts)
                      _choice(
                        c == 0
                            ? L10n.tr('لحد ما أوقفه', 'Until I stop it')
                            : uiDigits(c),
                        _times == c,
                        () => setState(() => _times = c),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  value: _echo,
                  onChanged: (v) => setState(() => _echo = v),
                  title: Text(
                    L10n.tr(
                      'سكتة بعد كل آية تردّدها فيها',
                      'A pause after each ayah to say it back',
                    ),
                    style: SK.t(14),
                  ),
                  subtitle: Text(
                    L10n.tr('بطول الآية نفسها', 'As long as the ayah itself'),
                    style: SK.t(12, c: SK.text2),
                  ),
                ),
                const SizedBox(height: 10),
                PearlButton(
                  n == 1
                      ? L10n.tr('كرّر الآية دي', 'Repeat this ayah')
                      : L10n.tr(
                          'كرّر ${ayatCount(n)}',
                          'Repeat ${ayatCount(n)}',
                        ),
                  onTap: () {
                    unawaited(
                      r.startLoop(
                        RangeLoop(
                          place.$1.n,
                          from,
                          to,
                          times: _times,
                          echo: _echo,
                        ),
                        rec.id,
                      ),
                    );
                    Navigator.pop(context);
                  },
                ),
              ],
            ],
          ],
        );
      },
    );
  }
}
