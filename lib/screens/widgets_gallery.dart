import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../data/l10n.dart';
import '../data/quran.dart' show uiDigits;
import '../services/haptics.dart';
import '../theme.dart';
import '../widgets/motion.dart';
import 'more.dart';

/// T-20: the 13 Android home-screen widgets, shown in the web PWA.
/// Images are the real previews (rendered from the widgets' own drawing code)
/// bundled in `assets/widgets/`. Tap a card to see what touching it does on the phone.
class WidgetsGalleryScreen extends StatelessWidget {
  const WidgetsGalleryScreen({super.key});

  static List<(String, String, String, String, String)> get items => [
    (
      'today',
      'اليوم',
      'Today',
      'الصلوات والعدّاد وذكر بيتغير كل ١٠ دقايق · المس الصلاة أو الذكر',
      'Prayers, countdown and a dhikr that changes every 10 min · tap a prayer or the dhikr',
    ),
    (
      'next',
      'الصلاة الجاية',
      'Next prayer',
      'عدّاد حي · «صلّيت؟» المس للتأكيد',
      'Live countdown · “Prayed?” tap to confirm',
    ),
    (
      'five',
      'الصلوات الخمس',
      'Five prayers',
      'المس أي صلاة تعلّمها ✓',
      'Tap a prayer to mark it ✓',
    ),
    (
      'prayed',
      'صلّيت؟',
      'Prayed?',
      'سجّل صلواتك من الشاشة الرئيسية',
      'Log your prayers from the home screen',
    ),
    (
      'line',
      'سطر شفاف',
      'Clear line',
      '٣ أوجه باللمس: الصلاة · التاريخ · ذكر',
      '3 faces on tap: prayer · date · dhikr',
    ),
    (
      'hijri',
      'الهجري',
      'Hijri',
      '٣ أوجه: هجري · ميلادي · عدّاد رمضان',
      '3 faces: Hijri · Gregorian · Ramadan countdown',
    ),
    (
      'sun',
      'رحلة الشمس',
      'Sun path',
      'مسار الشمس الحي · بيفتح «اليوم»',
      'The live sun path · opens “Today”',
    ),
    ('dhikr', 'ذكر', 'Dhikr', 'المس للذكر التالي', 'Tap for the next dhikr'),
    (
      'tasbih',
      'السبحة',
      'Tasbih',
      'عدّاد من الشاشة الرئيسية',
      'A counter on the home screen',
    ),
    ('wird', 'الورد', 'Wird', 'ورد الختمة النهارده', 'Today’s Khatma portion'),
    (
      'ayah',
      'آية اليوم',
      'Ayah of the day',
      'آية جديدة كل يوم',
      'A new ayah every day',
    ),
    (
      'night',
      'أوقات الليل',
      'Night times',
      'ثلث الليل الأخير ومنتصفه',
      'The last third and middle of the night',
    ),
    (
      'qibla',
      'القبلة',
      'Qibla',
      'بيفتح البوصلة مباشرة',
      'Opens the compass directly',
    ),
  ];

  /// T-85: how many home-screen cells the smallest face takes (across, down).
  /// The same numbers as `targetCell*` in `res/xml/*_info.xml`.
  static const cells = <String, (int, int)>{
    'next': (1, 1),
    'hijri': (1, 1),
    'tasbih': (1, 1),
    'qibla': (1, 1),
    'line': (2, 1),
    'wird': (2, 1),
    'five': (3, 1),
    'prayed': (3, 1),
    'today': (2, 2),
    'sun': (2, 2),
    'night': (2, 2),
    'dhikr': (2, 2),
    'ayah': (2, 2),
  };

  static String sizeOf(String id) {
    final (w, h) = cells[id]!;
    return '${uiDigits(w)} × ${uiDigits(h)}';
  }

  @override
  Widget build(BuildContext context) => FeaturePage(
    title: L10n.tr('ويدجتس أوبة', 'AWBAH widgets'),
    image: 'assets/bg/isha.jpg',
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: Text(
            L10n.tr(
              '١٣ ويدجت لشاشة أندرويد الرئيسية، كل واحدة هنا بأصغر مقاس ليها زي ما هتنزل عندك. تقدر تكبّرها من الشاشة نفسها، والمس أي واحدة تعرف بتعمل إيه.',
              '13 widgets for the Android home screen, each at its smallest size, just as it lands on yours. Resize them there, and tap one here to see what it does.',
            ),
            style: SK.t(13.5, c: SK.text2, h: 1.7),
          ),
        ),
        LayoutBuilder(
          builder: (context, box) {
            // a home screen is four cells across; on a tablet they stop growing
            final cell = math.min(box.maxWidth / 4, 96.0);
            final by = {for (final it in items) it.$1: it};
            return Wrap(
              alignment: WrapAlignment.center,
              runSpacing: 18,
              children: [
                for (final id in cells.keys)
                  SizedBox(width: cell * cells[id]!.$1, child: _Tile(by[id]!)),
              ],
            );
          },
        ),
      ],
    ),
  );
}

class _Tile extends StatelessWidget {
  const _Tile(this.it);
  final (String, String, String, String, String) it;

  Widget _picture() => Image.asset(
    'assets/widgets/${it.$1}.png',
    fit: BoxFit.contain,
    excludeFromSemantics: true,
    errorBuilder: (_, _, _) => const SizedBox(height: 60),
  );

  void _open(BuildContext context) {
    final (id, ar, en, dAr, dEn) = it;
    Haptics.selectionClick();
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => Sheet(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 30),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 84.0 * WidgetsGalleryScreen.cells[id]!.$1,
              child: _picture(),
            ),
            const SizedBox(height: 14),
            Text(L10n.tr(ar, en), style: SK.t(17, w: FontWeight.w600)),
            const SizedBox(height: 4),
            Text(
              WidgetsGalleryScreen.sizeOf(id),
              style: SK.t(13, c: SK.candle),
            ),
            const SizedBox(height: 8),
            Text(
              L10n.tr(dAr, dEn),
              textAlign: TextAlign.center,
              style: SK.t(13.5, c: SK.text2, h: 1.7),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final (id, ar, en, _, _) = it;
    return Semantics(
      button: true,
      child: PressScale(
        onTap: () => _open(context),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 5),
          child: Column(
            children: [
              _picture(),
              const SizedBox(height: 7),
              Text(
                L10n.tr(ar, en),
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: SK.t(12.5, w: FontWeight.w600, h: 1.3),
              ),
              Text(
                WidgetsGalleryScreen.sizeOf(id),
                style: SK.t(11.5, c: SK.text3),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
