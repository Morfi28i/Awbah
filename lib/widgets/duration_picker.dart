import 'package:material_ui/material_ui.dart';

import '../data/l10n.dart';
import '../data/quran.dart' show uiDigits;
import '../services/haptics.dart';
import '../theme.dart';

/// T-48: «مدة مخصصة» — one calm sheet used by every setting that has a duration
/// (reminder intervals, iqama, before-adhan, silent-after-adhan, capsule seconds…).
/// Minutes are picked as hours + minutes wheels, seconds on one wheel. The result
/// is always clamped to [min]..[max]; null means the user cancelled.
Future<int?> pickDuration(
  BuildContext context, {
  required String titleAr,
  required String titleEn,
  required int initial,
  required int min,
  required int max,
  bool seconds = false,
}) {
  var value = initial.clamp(min, max);
  return showModalBottomSheet<int>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (ctx) => Sheet(
      padding: const EdgeInsets.fromLTRB(18, 10, 18, 24),
      child: StatefulBuilder(
        builder: (ctx, set) {
          Widget wheel(
            int count,
            int selected,
            String Function(int) label,
            ValueChanged<int> on,
          ) => SizedBox(
            height: 150,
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
                ListWheelScrollView(
                  controller: FixedExtentScrollController(
                    initialItem: selected,
                  ),
                  itemExtent: 38,
                  diameterRatio: 1.6,
                  physics: const FixedExtentScrollPhysics(),
                  onSelectedItemChanged: (i) {
                    Haptics.selectionClick();
                    set(() => on(i));
                  },
                  children: [
                    for (var i = 0; i < count; i++)
                      Center(child: Text(label(i), style: SK.t(18))),
                  ],
                ),
              ],
            ),
          );

          final List<Widget> wheels;
          if (seconds) {
            wheels = [
              Expanded(
                child: wheel(
                  max - min + 1,
                  value - min,
                  (i) => L10n.tr('${uiDigits(min + i)} ثانية', '${min + i} s'),
                  (i) => value = min + i,
                ),
              ),
            ];
          } else {
            final h = value ~/ 60, m = value % 60;
            wheels = [
              Expanded(
                child: wheel(
                  max ~/ 60 + 1,
                  h,
                  (i) => L10n.tr('${uiDigits(i)} ساعة', '$i h'),
                  (i) => value = i * 60 + value % 60,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: wheel(
                  60,
                  m,
                  (i) => L10n.tr('${uiDigits(i)} دقيقة', '$i min'),
                  (i) => value = (value ~/ 60) * 60 + i,
                ),
              ),
            ];
          }
          final ok = value.clamp(min, max);
          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                L10n.tr(titleAr, titleEn),
                textAlign: TextAlign.center,
                style: SK.t(17, w: FontWeight.w600),
              ),
              const SizedBox(height: 4),
              Text(
                durationLabel(ok, seconds: seconds),
                key: const ValueKey('duration_value'),
                textAlign: TextAlign.center,
                style: SK.t(14, c: SK.lilac),
              ),
              if (ok != value)
                Text(
                  L10n.tr(
                    'المسموح من ${durationLabel(min, seconds: seconds)} لـ ${durationLabel(max, seconds: seconds)}',
                    'Allowed: ${durationLabel(min, seconds: seconds)} to ${durationLabel(max, seconds: seconds)}',
                  ),
                  textAlign: TextAlign.center,
                  style: SK.t(11.5, c: SK.text3),
                ),
              const SizedBox(height: 8),
              Directionality(
                textDirection: TextDirection.ltr,
                child: Row(children: wheels),
              ),
              const SizedBox(height: 14),
              PearlButton(
                L10n.tr('تمام', 'Done'),
                onTap: () => Navigator.pop(ctx, ok),
              ),
              const SizedBox(height: 8),
              GlassButton(
                L10n.tr('إلغاء', 'Cancel'),
                onTap: () => Navigator.pop(ctx),
              ),
            ],
          );
        },
      ),
    ),
  );
}

/// «١ ساعة و٣٠ دقيقة» / "1h 30m" — readable label for any duration.
String durationLabel(int v, {bool seconds = false}) {
  if (seconds) return L10n.tr('${uiDigits(v)} ث', '${v}s');
  if (v == 0) return L10n.tr('لأ', 'Off');
  final h = v ~/ 60, m = v % 60;
  if (h == 0) return L10n.tr('${uiDigits(m)} د', '${m}m');
  final hAr = switch (h) {
    1 => 'ساعة',
    2 => 'ساعتين',
    _ => '${uiDigits(h)} ساعات',
  };
  if (m == 0) return L10n.tr(hAr, '${h}h');
  return L10n.tr('$hAr و${uiDigits(m)} د', '${h}h ${m}m');
}
