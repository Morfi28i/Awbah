import 'package:material_ui/material_ui.dart';

import '../data/l10n.dart';
import '../data/quran.dart' show arabicDigits;
import '../data/settings.dart';
import '../services/haptics.dart';
import '../services/notify.dart';
import '../services/os.dart';
import '../theme.dart';
import '../widgets/motion.dart';
import '../widgets/duration_picker.dart';
import '../widgets/ico.dart';

/// T-39: fonts the side capsule can use (must match `SKFontsGuard.side` and
/// the allow-list in SideDhikr.kt).
const sideFonts = <(String, String, String)>[
  ('ThmanyahSans', 'ثمانية', 'Thmanyah'),
  ('Naskh', 'نسخ', 'Naskh'),
  ('AmiriQuran', 'أميري', 'Amiri'),
  ('Kitab', 'كتاب', 'Kitab'),
  ('Qalam', 'قلم', 'Qalam'),
];

const _secs = [0, 4, 6, 8, 12, 20];
const _pos = [0.14, 0.30, 0.55, 0.74];

/// T-39 «خصّص نسمة الذكر»: everything about the side capsule — duration, font,
/// size, edge, height, opacity and lines — with a live phone preview. The
/// defaults reproduce the original capsule; «رجّع الافتراضي» restores them.
Future<void> showSideDhikrSheet(
  BuildContext context, {
  required VoidCallback onChanged,
}) => showModalBottomSheet(
  context: context,
  backgroundColor: Colors.transparent,
  isScrollControlled: true,
  builder: (_) => ConstrainedBox(
    constraints: BoxConstraints(
      maxHeight: MediaQuery.sizeOf(context).height * 0.88,
    ),
    child: Sheet(
      padding: const EdgeInsets.fromLTRB(18, 10, 18, 24),
      child: StatefulBuilder(
        builder: (context, set) {
          final s = Settings.I;
          void apply(VoidCallback f) {
            Haptics.selectionClick();
            set(f);
            s.save();
            onChanged();
          }

          Widget label(String ar, String en, [String? value]) => Padding(
            padding: const EdgeInsets.only(top: 14, bottom: 6),
            child: Row(
              children: [
                Transform.rotate(
                  angle: 0.785398,
                  child: Container(width: 6, height: 6, color: SK.candle),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    L10n.tr(ar, en),
                    style: SK.t(13.5, c: SK.text2, w: FontWeight.w600),
                  ),
                ),
                if (value != null) Text(value, style: SK.t(12.5, c: SK.lilac)),
              ],
            ),
          );

          Widget chips<T>(
            List<T> values,
            String Function(T) text,
            bool Function(T) on,
            void Function(T) pick, {
            TextStyle Function(T)? style,
          }) => Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final v in values)
                Semantics(
                  button: true,
                  child: GestureDetector(
                    onTap: () => apply(() => pick(v)),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      curve: Curves.easeOutCubic,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 13,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        color: on(v)
                            ? SK.lilac.withValues(alpha: 0.18)
                            : (SK.isDark
                                  ? Colors.white.withValues(alpha: 0.04)
                                  : Colors.black.withValues(alpha: 0.04)),
                        border: Border.all(
                          color: on(v)
                              ? SK.lilac.withValues(alpha: 0.85)
                              : SK.glassBorder,
                        ),
                      ),
                      child: Text(
                        text(v),
                        style:
                            style?.call(v) ??
                            SK.t(12.5, c: on(v) ? SK.pearl : SK.text2),
                      ),
                    ),
                  ),
                ),
            ],
          );

          Widget slider(
            double v,
            double min,
            double max,
            int div,
            String shown,
            ValueChanged<double> on,
          ) => SliderTheme(
            data: SliderTheme.of(context).copyWith(
              trackHeight: 3,
              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 8),
            ),
            child: Slider(
              value: v.clamp(min, max),
              min: min,
              max: max,
              divisions: div,
              activeColor: SK.lilac,
              inactiveColor: SK.glassBorder,
              label: shown,
              onChanged: (x) => apply(() => on(x)),
            ),
          );

          final activeEvery = s.effectiveDhikrEvery > 0
              ? s.effectiveDhikrEvery
              : 30;
          final isDefault =
              activeEvery == 30 &&
              s.sideEvery == 0 &&
              s.sideSecs == 0 &&
              s.sideFont == 'ThmanyahSans' &&
              s.sideSize == 14.5 &&
              !s.sideLeft &&
              s.sidePos == 0.30 &&
              s.sideOpacity == 0.95 &&
              s.sideLines == 2;

          // Sheet lays its child in an unbounded Column, so bound the
          // scroll view ourselves (88% max − crown, padding and safe area).
          return ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight:
                  MediaQuery.sizeOf(context).height * 0.88 -
                  56 -
                  MediaQuery.paddingOf(context).bottom,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    L10n.tr('خصّص نسمة الذكر', 'Customize the dhikr breeze'),
                    textAlign: TextAlign.center,
                    style: SK.t(16, w: FontWeight.w600),
                  ),
                  const SizedBox(height: 12),
                  _PhonePreview(s: s),
                  label(
                    'الوقت بين كل ذكر والتاني',
                    'Time between each dhikr',
                    Notify.formatDhikrInterval(activeEvery),
                  ),
                  // T-48: presets + «مخصص» (-1 opens the duration picker)
                  chips<int>(
                    [...Settings.dhikrIntervals.where((v) => v > 0), -1],
                    (v) => v != -1
                        ? Notify.formatDhikrInterval(v)
                        : Settings.dhikrIntervals.contains(activeEvery)
                        ? L10n.tr('مخصص…', 'Custom…')
                        : '${L10n.tr('مخصص', 'Custom')} · ${durationLabel(activeEvery)}',
                    (v) => v == -1
                        ? !Settings.dhikrIntervals.contains(activeEvery)
                        : activeEvery == v,
                    (v) {
                      if (v != -1) return s.setSyncedDhikrEvery(v);
                      pickDuration(
                        context,
                        titleAr: 'الوقت بين كل ذكر والتاني',
                        titleEn: 'Time between each dhikr',
                        initial: activeEvery,
                        min: 1,
                        max: Settings.maxEvery,
                      ).then((m) {
                        if (m != null) apply(() => s.setSyncedDhikrEvery(m));
                      });
                    },
                  ),
                  label(
                    'مدة الظهور',
                    'On-screen time',
                    s.sideSecs == 0
                        ? L10n.tr('على قد الذكر', 'fits the dhikr')
                        : L10n.tr(
                            '${arabicDigits(s.sideSecs)} ثانية',
                            '${s.sideSecs}s',
                          ),
                  ),
                  chips<int>(
                    [..._secs, -1],
                    (v) => v == 0
                        ? L10n.tr('تلقائي', 'Auto')
                        : v != -1
                        ? L10n.tr('${arabicDigits(v)} ث', '${v}s')
                        : _secs.contains(s.sideSecs)
                        ? L10n.tr('مخصص…', 'Custom…')
                        : '${L10n.tr('مخصص', 'Custom')} · ${durationLabel(s.sideSecs, seconds: true)}',
                    (v) =>
                        v == -1 ? !_secs.contains(s.sideSecs) : s.sideSecs == v,
                    (v) {
                      if (v != -1) {
                        s.sideSecs = v;
                        return;
                      }
                      pickDuration(
                        context,
                        titleAr: 'مدة الظهور',
                        titleEn: 'On-screen time',
                        initial: s.sideSecs == 0 ? 8 : s.sideSecs,
                        min: 3,
                        max: 30,
                        seconds: true,
                      ).then((x) {
                        if (x != null) apply(() => s.sideSecs = x);
                      });
                    },
                  ),
                  label('الخط', 'Font'),
                  chips<(String, String, String)>(
                    sideFonts,
                    (f) => L10n.tr(f.$2, f.$3),
                    (f) => s.sideFont == f.$1,
                    (f) => s.sideFont = f.$1,
                    style: (f) => TextStyle(
                      fontFamily: f.$1,
                      fontSize: 15,
                      height: 1.3,
                      color: s.sideFont == f.$1 ? SK.pearl : SK.text2,
                    ),
                  ),
                  label(
                    'حجم الخط',
                    'Text size',
                    arabicDigits(s.sideSize.round()),
                  ),
                  slider(
                    s.sideSize,
                    12,
                    22,
                    10,
                    arabicDigits(s.sideSize.round()),
                    (x) => s.sideSize = x,
                  ),
                  label('أقصى عدد سطور', 'Max lines'),
                  chips<int>(
                    const [1, 2, 3, 4],
                    (v) => arabicDigits(v),
                    (v) => s.sideLines == v,
                    (v) => s.sideLines = v,
                  ),
                  label('الجنب', 'Edge'),
                  chips<bool>(
                    const [false, true],
                    (v) =>
                        v ? L10n.tr('شمال', 'Left') : L10n.tr('يمين', 'Right'),
                    (v) => s.sideLeft == v,
                    (v) => s.sideLeft = v,
                  ),
                  label('مكانها في الشاشة', 'Height on screen'),
                  chips<double>(
                    _pos,
                    (v) => switch (_pos.indexOf(v)) {
                      0 => L10n.tr('فوق', 'Top'),
                      1 => L10n.tr('فوق النص', 'Upper'),
                      2 => L10n.tr('النص', 'Middle'),
                      _ => L10n.tr('تحت', 'Low'),
                    },
                    (v) => (s.sidePos - v).abs() < 0.01,
                    (v) => s.sidePos = v,
                  ),
                  label(
                    'وضوح الكبسولة',
                    'Capsule opacity',
                    '${arabicDigits((s.sideOpacity * 100).round())}٪',
                  ),
                  slider(
                    s.sideOpacity,
                    0.6,
                    1,
                    8,
                    '${arabicDigits((s.sideOpacity * 100).round())}٪',
                    (x) => s.sideOpacity = (x * 20).round() / 20,
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: GlassButton(
                          L10n.tr('جرّب دلوقتي', 'Try it now'),
                          onTap: () async {
                            if (OS.android &&
                                !await AdhanNative.canDrawOverlays()) {
                              await AdhanNative.overlayAccess();
                              return;
                            }
                            await AdhanNative.sideDhikr(on: true);
                            await AdhanNative.sideDhikrPreview();
                          },
                        ),
                      ),
                      if (!isDefault) ...[
                        const SizedBox(width: 8),
                        PressScale(
                          label: L10n.tr('رجّع الأصل', 'Reset'),
                          onTap: () => apply(() {
                            s.setSyncedDhikrEvery(30);
                            s.sideSecs = 0;
                            s.sideFont = 'ThmanyahSans';
                            s.sideSize = 14.5;
                            s.sideLeft = false;
                            s.sidePos = 0.30;
                            s.sideOpacity = 0.95;
                            s.sideLines = 2;
                          }),
                          child: Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(color: SK.glassBorder),
                            ),
                            child: Ico('loop', size: 18, color: SK.text2),
                          ),
                        ),
                      ],
                    ],
                  ),
                  // keep «جرّب» clear of the system navigation bar
                  SizedBox(height: 8 + MediaQuery.paddingOf(context).bottom),
                ],
              ),
            ),
          );
        },
      ),
    ),
  ),
);

class _PhonePreview extends StatelessWidget {
  const _PhonePreview({required this.s});
  final Settings s;

  @override
  Widget build(BuildContext context) {
    const h = 210.0;
    const r = 14.0;
    final left = s.sideLeft;
    final capsule = AnimatedOpacity(
      duration: const Duration(milliseconds: 220),
      opacity: s.sideOpacity,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 170),
        padding: const EdgeInsets.fromLTRB(10, 6, 10, 6),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Tone.obsidian, Tone.night, Tone.black],
          ),
          border: Border.all(color: const Color(0x80AEC0C0), width: 0.8),
          borderRadius: left
              ? const BorderRadius.horizontal(right: Radius.circular(r))
              : const BorderRadius.horizontal(left: Radius.circular(r)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          textDirection: TextDirection.rtl,
          children: [
            Transform.rotate(
              angle: 0.785398,
              child: Container(width: 5, height: 5, color: Tone.mist),
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'سُبْحَانَ اللَّهِ وَبِحَمْدِهِ، سُبْحَانَ اللَّهِ الْعَظِيمِ',
                    textDirection: TextDirection.rtl,
                    maxLines: s.sideLines,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: s.sideFont,
                      fontFamilyFallback: const [SK.naskh],
                      // the phone is drawn at ~0.6 scale
                      fontSize: s.sideSize * 0.62,
                      height: 1.3,
                      color: Tone.pearl,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'كلمتان خفيفتان على اللسان ثقيلتان في الميزان حبيبتان إلى الرحمن',
                    textDirection: TextDirection.rtl,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: s.sideFont,
                      fontFamilyFallback: const [SK.naskh],
                      fontSize: (s.sideSize * 0.46).clamp(6.5, 9.5),
                      height: 1.2,
                      color: const Color(0xB8AEC0C0),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
    return Center(
      child: Container(
        width: 118 * 1.9,
        height: h,
        decoration: BoxDecoration(
          color: Colors.black,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: SK.glassBorder, width: 1.2),
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          children: [
            // faint app lines underneath, so the overlay reads as "over an app"
            for (var i = 0; i < 7; i++)
              Positioned(
                left: 18,
                right: 18 + (i.isOdd ? 40.0 : 0),
                top: 22 + i * 26.0,
                child: Container(
                  height: 7,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.05),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
            AnimatedAlign(
              duration: const Duration(milliseconds: 320),
              curve: Curves.easeOutCubic,
              alignment: Alignment(
                left ? -1 : 1,
                (s.sidePos.clamp(0.08, 0.80) * 2 - 1) * 0.92,
              ),
              child: capsule,
            ),
          ],
        ),
      ),
    );
  }
}
