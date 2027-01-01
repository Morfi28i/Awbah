// T-79: «مراجعة الغلطات» — the ayat that slipped in Tasmee, brought back on
// their day (1 → 3 → 7 → 14 → 30), to be recited again in the reader.

import 'package:material_ui/material_ui.dart';

import '../data/days.dart';
import '../data/l10n.dart';
import '../data/quran.dart';
import '../services/haptics.dart';
import '../services/tasmee/tasmee_review.dart';
import '../theme.dart';
import 'ico.dart';
import 'motion.dart';

String _n(int n) => L10n.isEn ? '$n' : arabicDigits(n);

/// «٣ آيات» with the Arabic number agreement.
String ayatCount(int n) => L10n.tr(switch (n) {
  1 => 'آية واحدة',
  2 => 'آيتين',
  <= 10 => '${_n(n)} آيات',
  _ => '${_n(n)} آية',
}, n == 1 ? 'One ayah' : '$n ayat');

/// The short line under the review's tile: what is due today.
String reviewLine() {
  final due = TasmeeReview.due().length;
  if (due > 0) {
    return L10n.tr('${ayatCount(due)} النهارده', '${ayatCount(due)} due today');
  }
  return TasmeeReview.items.value.isEmpty
      ? L10n.tr('آيات غلطت فيها', 'Ayat you slipped in')
      : L10n.tr('خلصت النهارده', 'Done for today');
}

/// «البقرة ٢٥٥–٢٥٧»
String reviewName(ReviewGroup g, List<Surah> all) =>
    '${all[g.surah - 1].displayName} ${_n(g.from)}${g.to == g.from ? '' : '–${_n(g.to)}'}';

/// The review sheet; returns the run the user chose to recite now.
Future<ReviewGroup?> showTasmeeReview(BuildContext context) =>
    showModalBottomSheet<ReviewGroup>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (sheet) => ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.75,
        ),
        child: Sheet(
          padding: EdgeInsets.fromLTRB(
            20,
            10,
            20,
            20 + MediaQuery.paddingOf(context).bottom,
          ),
          child: Flexible(
            child: FutureBuilder<List<Surah>>(
              future: TasmeeReview.load().then((_) => Quran.load()),
              builder: (_, snap) => snap.hasData
                  ? ValueListenableBuilder(
                      valueListenable: TasmeeReview.items,
                      builder: (_, _, _) => _Review(all: snap.data!),
                    )
                  : Padding(
                      padding: const EdgeInsets.all(24),
                      child: Center(
                        child: CircularProgressIndicator(color: SK.candle),
                      ),
                    ),
            ),
          ),
        ),
      ),
    );

class _Review extends StatelessWidget {
  const _Review({required this.all});
  final List<Surah> all;

  static String _inDays(int d) => d == 1
      ? L10n.tr('بكرة', 'Tomorrow')
      : L10n.tr(switch (d) {
          2 => 'بعد يومين',
          <= 10 => 'بعد ${_n(d)} أيام',
          _ => 'بعد ${_n(d)} يوم',
        }, 'In $d days');

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final groups = TasmeeReview.groups(now);
    final later = <int, int>{};
    for (final i in TasmeeReview.items.value) {
      final d = daysBetween(now, i.due);
      if (d > 0) later[d] = (later[d] ?? 0) + 1;
    }
    final days = later.keys.toList()..sort();
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            L10n.tr('مراجعة الغلطات', 'Review your mistakes'),
            style: SK.t(18, w: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          Text(
            L10n.tr(
              'الآية اللي تغلط فيها في التسميع بترجعلك بعد يوم، وكل ما تقولها صح بتبعد: ٣ أيام، أسبوع، أسبوعين، شهر. محفوظة على جهازك، وفي نسختك الاحتياطية لو عملتها.',
              'An ayah you slip in comes back the next day. Each time you say it right it waits longer: 3 days, a week, two weeks, a month. Kept on this device, and in your backup if you make one.',
            ),
            style: SK.t(12.5, c: SK.text2, h: 1.55),
          ),
          const SizedBox(height: 16),
          if (groups.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 14),
              child: Text(
                days.isEmpty
                    ? L10n.tr(
                        'مفيش آيات للمراجعة. افتح المصحف، دوس على آية واختار «سمّع».',
                        'Nothing to review. Open the Mushaf, tap an ayah and choose «Recite».',
                      )
                    : L10n.tr(
                        'خلصت مراجعة النهارده.',
                        'Today’s review is done.',
                      ),
                textAlign: TextAlign.center,
                style: SK.t(14, c: SK.pearl, h: 1.5),
              ),
            )
          else
            for (final g in groups) _row(context, g),
          if (days.isNotEmpty) ...[
            const SizedBox(height: 14),
            Text(
              L10n.tr('الجاي', 'Coming up'),
              style: SK.t(13, w: FontWeight.w700),
            ),
            for (final d in days.take(5))
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(_inDays(d), style: SK.t(13, c: SK.text2)),
                    ),
                    Text(ayatCount(later[d]!), style: SK.t(13)),
                  ],
                ),
              ),
          ],
        ],
      ),
    );
  }

  Widget _row(BuildContext context, ReviewGroup g) {
    final name = reviewName(g, all);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              label: L10n.tr('سمّع $name', 'Recite $name'),
              child: PressScale(
                scale: 0.98,
                onTap: () {
                  Haptics.selectionClick();
                  Navigator.pop(context, g);
                },
                child: ExcludeSemantics(
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 52),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      color: SK.surfaceSoft,
                      border: Border.all(color: SK.glassBorder),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            name,
                            style: SK.t(14.5, w: FontWeight.w600),
                          ),
                        ),
                        Ico('mic', size: 17, color: SK.candle),
                        const SizedBox(width: 6),
                        Text(
                          L10n.tr('سمّع', 'Recite'),
                          style: SK.t(13, w: FontWeight.w600, c: SK.candle),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          IconButton(
            tooltip: L10n.tr('شيلها من المراجعة', 'Remove from the review'),
            onPressed: () async {
              for (var a = g.from; a <= g.to; a++) {
                await TasmeeReview.remove(g.surah, a);
              }
            },
            icon: Ico('close', size: 15, color: SK.text2),
          ),
        ],
      ),
    );
  }
}
