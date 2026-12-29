import 'dart:ui' show ImageFilter;

import 'package:flutter/services.dart' show SystemUiOverlayStyle;
import 'package:material_ui/material_ui.dart';

import '../theme.dart';

/// T-37: a frosted sky veil behind a floating page header, so scrolled cards
/// pass *under* the title / back chip instead of colliding with them (and
/// with the status bar). Put it in the page's Stack, above the scroll view
/// and below the header row.
class HeaderVeil extends StatelessWidget {
  const HeaderVeil({super.key, this.extent = 62, this.scroll});

  /// Height below the status bar that the veil covers.
  final double extent;

  /// When given, the veil fades in only once the page has scrolled, so a
  /// sky / sun at the top of the page stays crisp at rest.
  final ScrollController? scroll;

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    final sc = scroll;
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      height: top + extent,
      child: IgnorePointer(
        child: sc == null
            ? _veil()
            : AnimatedBuilder(
                animation: sc,
                builder: (_, child) {
                  final o = sc.hasClients ? sc.offset : 0.0;
                  final t = ((o - 30) / 70).clamp(0.0, 1.0);
                  return t == 0
                      ? const SizedBox.shrink()
                      : Opacity(opacity: t, child: child);
                },
                child: _veil(),
              ),
      ),
    );
  }

  Widget _veil() => AnnotatedRegion<SystemUiOverlayStyle>(
    value: SK.bars(),
    child: ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                SK.bg.withValues(alpha: 0.96),
                SK.bg.withValues(alpha: 0.78),
              ],
            ),
            border: Border(
              bottom: BorderSide(
                color: Tone.smoke.withValues(alpha: 0.35),
                width: 0.7,
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
