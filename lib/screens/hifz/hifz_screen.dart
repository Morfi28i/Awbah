// «الحفظ»: everything for memorizing in one place. The ayat due for review
// today, the two exercises (T-101, T-102), and the plan's calculator.

import 'package:material_ui/material_ui.dart';

import '../../data/days.dart';
import '../../data/l10n.dart';
import '../../data/quran.dart' show uiDigits;
import '../../data/prayer.dart';
import '../../services/tasmee/tasmee_review.dart';
import '../../theme.dart';
import '../../widgets/pro_list.dart';
import '../../widgets/tasmee_review.dart';
import '../more.dart';
import '../quran_screens.dart' show openReview;
import 'fade_screen.dart';
import 'quiz_screen.dart';

class HifzScreen extends StatefulWidget {
  const HifzScreen({super.key});
  @override
  State<HifzScreen> createState() => _HifzScreenState();
}

class _HifzScreenState extends State<HifzScreen> {
  double pagesPerDay = 1.0;

  @override
  void initState() {
    super.initState();
    TasmeeReview.load().ignore();
  }

  void _open(Widget w) =>
      Navigator.push(context, MaterialPageRoute<void>(builder: (_) => w));

  @override
  Widget build(BuildContext context) {
    final days = (604 / pagesPerDay).ceil();
    final finishDate = DateTime.now().plusDays(days);
    return FeaturePage(
      title: L10n.tr('الحفظ', 'Memorization'),
      image: 'assets/bg/quran.jpg',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ProGroup(
            children: [
              ValueListenableBuilder(
                valueListenable: TasmeeReview.items,
                builder: (_, _, _) => ProRow(
                  icon: 'mic',
                  title: L10n.tr('مراجعة الغلطات', 'Review your mistakes'),
                  sub: reviewLine(),
                  onTap: () async {
                    final g = await showTasmeeReview(context);
                    if (g != null && context.mounted) {
                      await openReview(context, g);
                    }
                  },
                ),
              ),
              ProRow(
                icon: 'check',
                title: L10n.tr('كمّل الآية', 'Complete the ayah'),
                sub: L10n.tr(
                  'أسئلة سريعة، ومعاها الآيات المتشابهة',
                  'Quick questions, with the look-alike ayat',
                ),
                onTap: () => _open(const HifzQuizScreen()),
              ),
              ProRow(
                icon: 'book',
                title: L10n.tr('إخفاء الكلمات', 'Hide the words'),
                sub: L10n.tr(
                  'الكلمات بتختفي شوية بشوية لحد ما تقولها من حفظك',
                  'The words go a few at a time, until you say it by heart',
                ),
                onTap: () => _open(const FadeScreen()),
              ),
            ],
          ),
          const SizedBox(height: 22),
          Text(
            L10n.tr('حاسبة خطة الحفظ', 'Plan calculator'),
            style: SK.t(16, w: FontWeight.w700),
          ),
          const SizedBox(height: 10),
          Glass(
            radius: 22,
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  L10n.tr(
                    'المقدار اليومي: ${pagesPerDay == pagesPerDay.roundToDouble() ? uiDigits(pagesPerDay.round()) : digitsStyled(pagesPerDay.toStringAsFixed(1))} صفحة / يوم',
                    'Daily target: $pagesPerDay page(s) / day',
                  ),
                  style: SK.t(15, w: FontWeight.w700, c: SK.candle),
                ),
                Slider(
                  value: pagesPerDay,
                  min: 0.5,
                  max: 5.0,
                  divisions: 9,
                  activeColor: SK.candle,
                  inactiveColor: SK.glassBorder,
                  onChanged: (x) => setState(() => pagesPerDay = x),
                ),
                const SizedBox(height: 8),
                Text(
                  L10n.tr(
                    'تُتمّ حفظ المصحف كاملاً (٦٠٤ صفحات) في ${uiDigits(days)} يوماً إن شاء الله · تقريباً ${uiGregorianFull(finishDate)}',
                    'Full Qur’an (604 pages) finished in $days days · around ${uiGregorianFull(finishDate)}',
                  ),
                  style: SK.t(13.5, c: SK.pearl, h: 1.6),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Glass(
            radius: 20,
            padding: const EdgeInsets.all(15),
            child: Text(
              L10n.tr(
                'قاعدة ذهبية للمراجعة: اجعل مراجعة الماضي يومياً ضعف مقدار الحفظ الجديد (الماضي القريب: آخر ٥ صفحات + الماضي البعيد: جزء يومياً) ليثبت في قلبك.',
                'Golden rule: review twice as much old material as new memorization each day so it stays anchored.',
              ),
              style: SK.t(13, c: SK.text2, h: 1.6),
            ),
          ),
        ],
      ),
    );
  }
}
