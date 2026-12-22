import 'package:material_ui/material_ui.dart';

import '../data/l10n.dart';
import '../services/haptics.dart';
import '../theme.dart';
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

  @override
  Widget build(BuildContext context) => FeaturePage(
    title: L10n.tr('ويدجتس أوبة', 'AWBAH widgets'),
    image: 'assets/bg/isha.jpg',
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Text(
            L10n.tr(
              '١٣ ويدجت على شاشة أندرويد الرئيسية — تفاعلية، بتترسم من نفس كود الويدجت. المس أي كارت.',
              '13 Android home-screen widgets — interactive, drawn by the widgets’ own code. Tap any card.',
            ),
            style: SK.t(13.5, c: SK.text2, h: 1.7),
          ),
        ),
        for (final it in items) _Card(it),
      ],
    ),
  );
}

class _Card extends StatefulWidget {
  const _Card(this.it);
  final (String, String, String, String, String) it;
  @override
  State<_Card> createState() => _CardState();
}

class _CardState extends State<_Card> {
  bool open = false;
  @override
  Widget build(BuildContext context) {
    final (id, ar, en, dAr, dEn) = widget.it;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: GestureDetector(
        onTap: () {
          Haptics.selectionClick();
          setState(() => open = !open);
        },
        child: Glass(
          radius: 22,
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: Image.asset(
                  'assets/widgets/$id.png',
                  fit: BoxFit.contain,
                  semanticLabel: L10n.tr(ar, en),
                  errorBuilder: (_, _, _) => const SizedBox(height: 60),
                ),
              ),
              const SizedBox(height: 10),
              Text(L10n.tr(ar, en), style: SK.t(15.5)),
              AnimatedCrossFade(
                duration: const Duration(milliseconds: 260),
                crossFadeState: open
                    ? CrossFadeState.showSecond
                    : CrossFadeState.showFirst,
                firstChild: const SizedBox(width: double.infinity),
                secondChild: Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    L10n.tr(dAr, dEn),
                    style: SK.t(13, c: SK.text3, h: 1.6),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
