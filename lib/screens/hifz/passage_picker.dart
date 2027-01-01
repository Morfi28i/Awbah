// Choosing what to work on: a surah, or a passage of one.

import 'package:material_ui/material_ui.dart';

import '../../data/l10n.dart';
import '../../data/quran.dart';
import '../../services/haptics.dart';
import '../../theme.dart';
import '../../widgets/tasmee_review.dart' show ayatCount;

Future<T?> _sheet<T>(BuildContext context, Widget child) =>
    showModalBottomSheet<T>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(ctx).height * 0.8,
        ),
        child: Sheet(
          padding: EdgeInsets.fromLTRB(
            18,
            10,
            18,
            14 + MediaQuery.paddingOf(ctx).bottom,
          ),
          child: Flexible(child: child),
        ),
      ),
    );

/// A list to pick one number from: the surahs, or the thirty juz.
Future<int?> pickNumber(
  BuildContext context, {
  required String title,
  required List<String> names,
  required int selected,
}) => _sheet<int>(
  context,
  Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(title, style: SK.t(18, w: FontWeight.w700)),
      const SizedBox(height: 8),
      Expanded(
        child: ListView.builder(
          itemExtent: 50,
          controller: ScrollController(
            initialScrollOffset: ((selected - 3) * 50.0).clamp(0, 1e6),
          ),
          itemCount: names.length,
          itemBuilder: (ctx, i) {
            final on = i + 1 == selected;
            return Semantics(
              button: true,
              child: InkWell(
                onTap: () {
                  Haptics.selectionClick();
                  Navigator.pop(ctx, i + 1);
                },
                child: Semantics(
                  selected: on,
                  button: true,
                  child: Row(
                    children: [
                      SizedBox(
                        width: 38,
                        child: Text(
                          uiDigits(i + 1),
                          style: SK.t(13, c: SK.text3),
                        ),
                      ),
                      Expanded(
                        child: Text(
                          names[i],
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: SK.t(
                            15.5,
                            w: on ? FontWeight.w700 : FontWeight.w400,
                            c: on ? SK.candle : SK.pearl,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    ],
  ),
);

Future<int?> pickSurah(BuildContext context, List<Surah> all, int selected) =>
    pickNumber(
      context,
      title: L10n.tr('اختار السورة', 'Choose a surah'),
      names: [for (final s in all) s.displayName],
      selected: selected,
    );

/// From one ayah of [surah] to another, at most [max] ayat.
Future<(int, int)?> pickAyat(
  BuildContext context,
  Surah surah, {
  required int from,
  required int to,
  required int max,
}) => _sheet<(int, int)>(
  context,
  SingleChildScrollView(
    child: _Range(surah: surah, from: from, to: to, max: max),
  ),
);

class _Range extends StatefulWidget {
  const _Range({
    required this.surah,
    required this.from,
    required this.to,
    required this.max,
  });
  final Surah surah;
  final int from, to, max;
  @override
  State<_Range> createState() => _RangeState();
}

class _RangeState extends State<_Range> {
  late int from = widget.from, to = widget.to;
  late final _fromC = FixedExtentScrollController(initialItem: from - 1);
  late final _toC = FixedExtentScrollController(initialItem: to - 1);

  @override
  void dispose() {
    _fromC.dispose();
    _toC.dispose();
    super.dispose();
  }

  /// The end the user is not turning follows, to keep a passage that makes
  /// sense: forwards, and not longer than the exercise can take.
  void _turned(bool start, int v) => setState(() {
    if (start) {
      from = v;
      final t = to.clamp(from, from + widget.max - 1);
      if (t != to) _toC.jumpToItem((to = t) - 1);
    } else {
      to = v;
      final f = from.clamp(to - widget.max + 1, to);
      if (f != from) _fromC.jumpToItem((from = f) - 1);
    }
  });

  Widget _wheel(String label, FixedExtentScrollController c, bool start) =>
      Expanded(
        child: Semantics(
          child: Column(
            children: [
              Text(label, style: SK.t(12.5, c: SK.text2)),
              SizedBox(
                height: 140,
                child: ListWheelScrollView.useDelegate(
                  controller: c,
                  itemExtent: 40,
                  diameterRatio: 1.6,
                  overAndUnderCenterOpacity: 0.4,
                  physics: const FixedExtentScrollPhysics(),
                  onSelectedItemChanged: (i) {
                    Haptics.selectionClick();
                    _turned(start, i + 1);
                  },
                  childDelegate: ListWheelChildBuilderDelegate(
                    childCount: widget.surah.ayat.length,
                    builder: (_, i) =>
                        Center(child: Text(uiDigits(i + 1), style: SK.t(20))),
                  ),
                ),
              ),
            ],
          ),
        ),
      );

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(widget.surah.titled, style: SK.t(18, w: FontWeight.w700)),
      const SizedBox(height: 4),
      Text(
        L10n.tr(
          'لحد ${ayatCount(widget.max)} في المرة',
          'Up to ${widget.max} ayat at a time',
        ),
        style: SK.t(12.5, c: SK.text2),
      ),
      const SizedBox(height: 14),
      Row(
        children: [
          _wheel(L10n.tr('من آية', 'From ayah'), _fromC, true),
          const SizedBox(width: 10),
          _wheel(L10n.tr('لحد آية', 'To ayah'), _toC, false),
        ],
      ),
      const SizedBox(height: 14),
      PearlButton(
        L10n.tr(
          'اختار ${ayatCount(to - from + 1)}',
          'Choose ${ayatCount(to - from + 1)}',
        ),
        onTap: () => Navigator.pop(context, (from, to)),
      ),
    ],
  );
}

/// A row that shows a choice and opens the sheet that changes it.
class ChoiceRow extends StatelessWidget {
  const ChoiceRow({
    super.key,
    required this.label,
    required this.value,
    required this.onTap,
  });
  final String label, value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    child: InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 54),
        child: Row(
          children: [
            Text(label, style: SK.t(14, c: SK.text2)),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                value,
                textAlign: TextAlign.end,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: SK.t(15, w: FontWeight.w600, c: SK.candle),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
