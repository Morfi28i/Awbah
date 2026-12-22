import 'package:material_ui/material_ui.dart';

import '../services/haptics.dart';
import '../theme.dart';
import 'motion.dart';
import 'pro_list.dart';

/// T-72: one place a tab leads to (icon, name, a quiet line under it).
typedef PlaceTile = (String icon, String title, String sub, VoidCallback onTap);

/// T-72: a tab's own places as glass tiles, two per row
/// (Qur’an: khatma, my ayat… · Adhkar: duas, ruqyah…).
class PlaceTiles extends StatelessWidget {
  const PlaceTiles(this.tiles, {super.key});
  final List<PlaceTile> tiles;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      for (var r = 0; r < tiles.length; r += 2) ...[
        if (r > 0) const SizedBox(height: 8),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: _tile(tiles[r])),
              // an odd last tile takes the whole row
              if (r + 1 < tiles.length) ...[
                const SizedBox(width: 8),
                Expanded(child: _tile(tiles[r + 1])),
              ],
            ],
          ),
        ),
      ],
    ],
  );

  Widget _tile(PlaceTile t) => Semantics(
    button: true,
    label: t.$2,
    child: PressScale(
      onTap: () {
        Haptics.selectionClick();
        t.$4();
      },
      child: Glass(
        radius: 18,
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ProIcon(t.$1),
            const SizedBox(height: 10),
            Text(
              t.$2,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: SK.t(14, w: FontWeight.w600),
            ),
            if (t.$3.isNotEmpty)
              Text(
                t.$3,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: SK.t(11, c: SK.text3),
              ),
          ],
        ),
      ),
    ),
  );
}
