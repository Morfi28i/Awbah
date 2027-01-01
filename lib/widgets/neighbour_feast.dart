import 'package:material_ui/material_ui.dart';

import '../data/l10n.dart';
import '../data/neighbour_feasts.dart';
import '../screens/about.dart' show openLink;
import '../theme.dart';
import 'ico.dart';
import 'motion.dart';

/// T-111: a quiet line on Today the day before such a feast and on the day.
class NeighbourFeastCard extends StatelessWidget {
  const NeighbourFeastCard(this.feast, {super.key});
  final (NeighbourFeast, int) feast;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    child: PressScale(
      onTap: () => showFeastRulings(context, feast.$1),
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 12, 14, 12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          color: SK.surfaceSoft,
          border: Border.all(color: SK.sep),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(feastLine(feast), style: SK.t(14, w: FontWeight.w600)),
                  const SizedBox(height: 3),
                  Text(
                    L10n.tr(
                      'اعرف اللي ينصّ عليه الدين فيه',
                      'See what the religion says about it',
                    ),
                    style: SK.t(12, c: SK.text2, h: 1.4),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Ico('info', size: 20, color: SK.lilac),
          ],
        ),
      ),
    ),
  );
}

String feastLine((NeighbourFeast, int) f) => f.$2 == 0
    ? L10n.tr('النهارده ${f.$1.name}', 'Today: ${f.$1.name}')
    : L10n.tr('بكره ${f.$1.name}', 'Tomorrow: ${f.$1.name}');

Future<void> showFeastRulings(
  BuildContext context,
  NeighbourFeast f,
) => showModalBottomSheet<void>(
  context: context,
  backgroundColor: Colors.transparent,
  isScrollControlled: true,
  constraints: BoxConstraints(
    maxHeight: MediaQuery.sizeOf(context).height * 0.88,
  ),
  builder: (ctx) => Sheet(
    padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
    child: SingleChildScrollView(
      padding: EdgeInsets.only(bottom: 24 + MediaQuery.paddingOf(ctx).bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            f.name,
            textAlign: TextAlign.center,
            style: SK.t(22, w: FontWeight.w400),
          ),
          const SizedBox(height: 16),
          Text(
            birrAyah,
            textAlign: TextAlign.center,
            textDirection: TextDirection.rtl,
            style: TextStyle(
              fontFamily: 'Hafs',
              fontFamilyFallback: const [SK.naskh],
              fontSize: 20,
              height: 1.9,
              color: SK.pearl,
            ),
          ),
          if (L10n.lang != 'ar') ...[
            const SizedBox(height: 6),
            Text(
              L10n.tr(
                'لا ينهاكم الله عن برّ من لم يقاتلوكم في الدين والعدل معهم.',
                'Allah does not forbid you to be kind and fair to those who have not fought you over religion or driven you from your homes. Allah loves those who are fair. (meaning)',
              ),
              textAlign: TextAlign.center,
              style: SK.t(13, c: SK.text2, h: 1.6),
            ),
          ],
          const SizedBox(height: 4),
          Text(
            L10n.tr('سورة الممتحنة: ٨', 'Surah Al-Mumtahanah 8'),
            textAlign: TextAlign.center,
            style: SK.t(11.5, c: SK.text3),
          ),
          const SizedBox(height: 18),
          for (final (icon, title, body) in feastRulings())
            Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Ico(icon, size: 20, color: SK.lilac),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(title, style: SK.t(15, w: FontWeight.w600)),
                        const SizedBox(height: 4),
                        Text(body, style: SK.t(13, c: SK.text2, h: 1.65)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          Text(
            L10n.tr('اقرا الفتاوى كاملة', 'Read the fatwas in full'),
            style: SK.t(12, c: SK.text3),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final (name, url) in feastSources())
                Semantics(
                  link: true,
                  child: PressScale(
                    onTap: () => openLink(ctx, Uri.parse(url)),
                    child: Container(
                      constraints: const BoxConstraints(minHeight: 44),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        color: SK.surfaceSoft,
                        border: Border.all(color: SK.sep),
                      ),
                      child: Text(name, style: SK.t(12.5)),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    ),
  ),
);
