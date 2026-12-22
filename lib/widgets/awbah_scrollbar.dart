import 'package:flutter/foundation.dart' show kIsWeb, defaultTargetPlatform;
import 'package:material_ui/material_ui.dart';

import '../palette.dart';

/// T-41: AWBAH's scroll behaviour for the browser (and desktop builds).
///
/// Flutter mirrors the scrollbar to the *left* in RTL; on the web that reads as
/// a bug, so vertical scrollbars are pinned to the right edge of AWBAH's column
/// whatever the language. The thumb is a thin Sage-Teal glass capsule that
/// widens and brightens on hover/drag, over a near-invisible track with a
/// Smoky-Slate hairline. Horizontal ribbons keep no bar. Phones are untouched.
class AwbahScrollBehavior extends MaterialScrollBehavior {
  const AwbahScrollBehavior();

  static bool get _pointerPlatform =>
      kIsWeb ||
      switch (defaultTargetPlatform) {
        TargetPlatform.macOS ||
        TargetPlatform.windows ||
        TargetPlatform.linux => true,
        _ => false,
      };

  @override
  Widget buildScrollbar(
    BuildContext context,
    Widget child,
    ScrollableDetails details,
  ) {
    if (!_pointerPlatform) return super.buildScrollbar(context, child, details);
    if (axisDirectionToAxis(details.direction) != Axis.vertical) return child;
    return ScrollbarTheme(
      data: awbahScrollbarTheme,
      child: Scrollbar(
        controller: details.controller,
        scrollbarOrientation: ScrollbarOrientation.right,
        child: child,
      ),
    );
  }
}

const _sage = Tone.mist;
const _slate = Tone.smoke;

final awbahScrollbarTheme = ScrollbarThemeData(
  radius: const Radius.circular(8),
  crossAxisMargin: 3,
  mainAxisMargin: 10,
  minThumbLength: 44,
  interactive: true,
  // «علطول»: always visible in the browser, quiet until hovered
  thumbVisibility: const WidgetStatePropertyAll(true),
  thickness: WidgetStateProperty.resolveWith(
    (s) => s.contains(WidgetState.dragged) || s.contains(WidgetState.hovered)
        ? 8
        : 4,
  ),
  thumbColor: WidgetStateProperty.resolveWith(
    (s) => s.contains(WidgetState.dragged)
        ? _sage.withValues(alpha: 0.95)
        : s.contains(WidgetState.hovered)
        ? _sage.withValues(alpha: 0.78)
        : _sage.withValues(alpha: 0.42),
  ),
  trackVisibility: WidgetStateProperty.resolveWith(
    (s) => s.contains(WidgetState.hovered) || s.contains(WidgetState.dragged),
  ),
  trackColor: WidgetStatePropertyAll(Colors.white.withValues(alpha: 0.035)),
  trackBorderColor: WidgetStatePropertyAll(_slate.withValues(alpha: 0.45)),
);
