import 'package:material_ui/material_ui.dart';

import '../data/l10n.dart';
import '../services/khushoo.dart';
import '../theme.dart';
import 'ico.dart';
import 'motion.dart';

/// Calm vignette + unobtrusive exit pill shared by Qur'an, Adhkar, and Tasbih
/// whenever [KhushooMode.I] is active.
class KhushooFocusChrome extends StatelessWidget {
  const KhushooFocusChrome({
    super.key,
    required this.child,
    this.onExit,
  });

  final Widget child;
  final VoidCallback? onExit;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: KhushooMode.I,
      builder: (context, _) {
        final on = KhushooMode.I.active;
        final top = MediaQuery.paddingOf(context).top;
        return Stack(
          children: [
            child,
            if (on)
              Positioned.fill(
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: RadialGradient(
                        center: Alignment.center,
                        radius: 1.05,
                        colors: [
                          Colors.transparent,
                          Colors.black.withValues(alpha: SK.isDark ? 0.36 : 0.14),
                        ],
                        stops: const [0.58, 1.0],
                      ),
                    ),
                  ),
                ),
              ),
            if (on)
              Positioned(
                top: top + 10,
                left: 0,
                right: 0,
                child: Center(
                  child: PressScale(
                    onTap: () {
                      KhushooMode.I.exit();
                      onExit?.call();
                    },
                    child: Glass(
                      radius: 999,
                      blur: 18,
                      border: SK.candle.withValues(alpha: 0.42),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Ico('khushoo', size: 14, color: SK.candle),
                          const SizedBox(width: 6),
                          Text(
                            L10n.tr(
                              'وضع الخشوع · خروج',
                              'Khushoo · Exit',
                            ),
                            style: SK.t(11.5, w: FontWeight.w600, c: SK.candle),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
