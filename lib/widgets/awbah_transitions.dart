import 'dart:math' as math;
import 'dart:ui';

import 'package:material_ui/material_ui.dart';

/// T-26: AWBAH's own motion language for moving between pages (not Sakina's).
///
/// * Pushed pages rise as a **liquid-glass sheet**: rounded corners that
///   settle to square, a short lift from below and a fade, while the page
///   underneath recedes (scale ↓, dim, soft blur) like glass behind glass.
/// * Tabs open through a **mihrab arch** that grows out of the dock's centre.
class AwbahGlassTransitionsBuilder extends PageTransitionsBuilder {
  const AwbahGlassTransitionsBuilder();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) => _GlassSheet(
    animation: animation,
    secondary: secondaryAnimation,
    child: child,
  );
}

class _GlassSheet extends StatelessWidget {
  const _GlassSheet({
    required this.animation,
    required this.secondary,
    required this.child,
  });
  final Animation<double> animation;
  final Animation<double> secondary;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (reduce) return FadeTransition(opacity: animation, child: child);
    final inC = CurvedAnimation(
      parent: animation,
      curve: const Cubic(0.2, 0.9, 0.25, 1),
      reverseCurve: Curves.easeInCubic,
    );
    final outC = CurvedAnimation(parent: secondary, curve: Curves.easeOutCubic);
    return AnimatedBuilder(
      animation: Listenable.merge([inC, outC]),
      child: child,
      builder: (context, child) {
        final t = inC.value; // 0 → 1 entering
        final o = outC.value; // 0 → 1 as a page covers this one
        final radius = 30 * (1 - t);
        Widget page = ClipRRect(
          borderRadius: BorderRadius.circular(radius),
          child: child,
        );
        // entering: lift + scale up + fade
        page = Opacity(
          opacity: t.clamp(0.0, 1.0),
          child: Transform.translate(
            offset: Offset(0, 46 * (1 - t)),
            child: Transform.scale(scale: 0.94 + 0.06 * t, child: page),
          ),
        );
        // covered: recede behind the new glass sheet
        if (o > 0.001) {
          page = Transform.scale(
            scale: 1 - 0.05 * o,
            child: ColorFiltered(
              colorFilter: ColorFilter.mode(
                Colors.black.withValues(alpha: 0.35 * o),
                BlendMode.srcATop,
              ),
              child: ImageFiltered(
                enabled: o > 0.02,
                imageFilter: ImageFilter.blur(sigmaX: 6 * o, sigmaY: 6 * o),
                child: page,
              ),
            ),
          );
        }
        return page;
      },
    );
  }
}

/// Tab switch: the incoming tab is revealed through a pointed arch that
/// grows from the dock's centre; the outgoing one softly sinks and fades.
Widget mihrabTabTransition(Widget child, Animation<double> a) {
  return AnimatedBuilder(
    animation: a,
    child: child,
    builder: (context, child) {
      final t = Curves.easeOutCubic.transform(a.value);
      // AnimatedSwitcher runs the outgoing child's animation in reverse, so
      // the same reveal shrinks it back into the dock.
      return ClipPath(
        clipper: _ArchReveal(t),
        child: Opacity(
          opacity: (0.35 + 0.65 * t).clamp(0.0, 1.0),
          child: Transform.scale(scale: 0.985 + 0.015 * t, child: child),
        ),
      );
    },
  );
}

class _ArchReveal extends CustomClipper<Path> {
  _ArchReveal(this.t);
  final double t;

  @override
  Path getClip(Size s) {
    if (t >= 0.999) return Path()..addRect(Offset.zero & s);
    final cx = s.width / 2;
    final base = s.height + 40; // below the dock
    final reach = math.sqrt(s.width * s.width / 4 + s.height * s.height) * 1.15;
    final h = reach * t;
    final w = math.max(70.0, s.width * 1.3 * t);
    final top = base - h;
    final shoulder = top + w * 0.45;
    return Path()
      ..moveTo(cx - w / 2, base)
      ..lineTo(cx - w / 2, shoulder)
      ..cubicTo(cx - w / 2, top + w * 0.18, cx - w * 0.12, top + 6, cx, top)
      ..cubicTo(
        cx + w * 0.12,
        top + 6,
        cx + w / 2,
        top + w * 0.18,
        cx + w / 2,
        shoulder,
      )
      ..lineTo(cx + w / 2, base)
      ..close();
  }

  @override
  bool shouldReclip(_ArchReveal old) => old.t != t;
}
