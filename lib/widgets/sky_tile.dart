import 'package:material_ui/material_ui.dart';

import '../data/settings.dart';
import '../theme.dart';
import 'ico.dart';

/// T-74: a prayer as its own hour of sky (was one of five identical arches).
class SkyTile extends StatelessWidget {
  const SkyTile(
    this.prayer, {
    super.key,
    this.on = false,
    this.muted = false,
    this.done = false,
  });
  final Prayer prayer;
  final bool on, muted;

  /// prayed: a check instead of the hour's icon
  final bool done;

  @override
  Widget build(BuildContext context) {
    final (icon, top, bottom) = switch (prayer) {
      Prayer.fajr => ('dawn', const Color(0xFF2C3142), const Color(0xFF7C8FA0)),
      Prayer.dhuhr => ('sun', const Color(0xFF6E8A96), const Color(0xFF9FB6B8)),
      Prayer.asr => (
        'cloudSun',
        const Color(0xFF68807E),
        const Color(0xFFA3AEA2),
      ),
      Prayer.maghrib => (
        'sunset',
        const Color(0xFF4A4658),
        const Color(0xFF9A8790),
      ),
      _ => ('moon', const Color(0xFF0E1220), const Color(0xFF363946)),
    };
    return AnimatedOpacity(
      duration: const Duration(milliseconds: 220),
      opacity: on ? 1 : (muted ? 0.42 : 0.72),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        width: 54,
        height: 54,
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(19),
          border: Border.all(
            color: on ? SK.lilac : Colors.transparent,
            width: 2,
          ),
        ),
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [top, bottom],
            ),
          ),
          child: Center(
            child: Ico(
              done ? 'check' : icon,
              size: done ? 24 : 20,
              color: Colors.white,
            ),
          ),
        ),
      ),
    );
  }
}
