import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../data/l10n.dart';
import '../data/settings.dart';
import '../screens/achievements_screen.dart';
import '../services/achievements.dart';
import '../services/khushoo.dart';
import '../theme.dart';
import 'ico.dart';
import 'motion.dart';

/// Mounts near the app root (alongside SideDhikrHost) to celebrate new worship
/// milestones & completions with intensity scaling progressively by `banner.tier` (1..4).
class CelebrationHost extends StatefulWidget {
  const CelebrationHost({super.key, required this.child, this.navigatorKey});
  final Widget child;
  final GlobalKey<NavigatorState>? navigatorKey;

  @override
  State<CelebrationHost> createState() => _CelebrationHostState();
}

class _CelebrationHostState extends State<CelebrationHost> {
  Timer? _autoTimer;
  String? _shownId;

  @override
  void initState() {
    super.initState();
    Achievements.I.addListener(_onChanged);
    KhushooMode.I.addListener(_onChanged);
  }

  @override
  void dispose() {
    _autoTimer?.cancel();
    Achievements.I.removeListener(_onChanged);
    KhushooMode.I.removeListener(_onChanged);
    super.dispose();
  }

  void _onChanged() {
    if (!mounted) return;
    final b = Achievements.I.currentBanner;
    if (b == null) {
      _shownId = null;
      _autoTimer?.cancel();
    } else if (_shownId != b.id) {
      _shownId = b.id;
      _autoTimer?.cancel();
      final seconds = b.tier >= 4
          ? 8
          : b.tier == 3
          ? 6
          : b.tier == 2
          ? 5
          : 3;
      _autoTimer = Timer(Duration(seconds: seconds), () {
        if (mounted && Achievements.I.currentBanner?.id == b.id) {
          Achievements.I.dismissBanner();
        }
      });
    }
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final banner = Achievements.I.currentBanner;
    final pausedForKhushoo =
        KhushooMode.I.active && banner != null && banner.tier < 4;
    return Stack(
      children: [
        widget.child,
        if (banner != null && !pausedForKhushoo)
          Positioned(
            top: MediaQuery.paddingOf(context).top + 12,
            left: 16,
            right: 16,
            child: Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: _CelebrationCard(
                  key: ValueKey(banner.id),
                  banner: banner,
                  onDismiss: Achievements.I.dismissBanner,
                  onViewLog: () {
                    Achievements.I.dismissBanner();
                    final nav =
                        widget.navigatorKey?.currentState ??
                        Navigator.maybeOf(context);
                    if (nav != null) {
                      nav.push(
                        MaterialPageRoute(
                          builder: (_) => const ActivityLogScreen(),
                        ),
                      );
                    }
                  },
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _CelebrationCard extends StatefulWidget {
  const _CelebrationCard({
    super.key,
    required this.banner,
    required this.onDismiss,
    required this.onViewLog,
  });

  final AchievementBanner banner;
  final VoidCallback onDismiss;
  final VoidCallback onViewLog;

  @override
  State<_CelebrationCard> createState() => _CelebrationCardState();
}

class _CelebrationCardState extends State<_CelebrationCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _anim = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: widget.banner.tier >= 3 ? 1600 : 800),
  )..forward();

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final b = widget.banner;
    final accent = switch (b.tier) {
      4 => SK.candle,
      3 => SK.lilac,
      2 => SK.lilacSoft,
      _ => SK.text2,
    };

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 360),
      curve: Curves.easeOutBack,
      builder: (_, v, child) => Transform.translate(
        offset: Offset(0, -18 * (1 - v)),
        child: Opacity(opacity: v.clamp(0.0, 1.0), child: child),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: GestureDetector(
          onHorizontalDragEnd: (_) => widget.onDismiss(),
          child: Glass(
            radius: b.tier >= 3 ? 24 : 20,
            blur: 22,
            border: accent.withValues(alpha: b.tier >= 3 ? 0.65 : 0.40),
            tint: b.tier >= 3
                ? accent.withValues(alpha: SK.isDark ? 0.16 : 0.10)
                : null,
            padding: EdgeInsets.fromLTRB(
              14,
              b.tier >= 3 ? 14 : 11,
              14,
              b.tier >= 3 ? 14 : 11,
            ),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                if (b.tier >= 3)
                  Positioned.fill(
                    child: IgnorePointer(
                      child: AnimatedBuilder(
                        animation: _anim,
                        builder: (_, _) => CustomPaint(
                          painter: _SparkPainter(
                            progress: _anim.value,
                            color: accent,
                            count: b.tier == 4 ? 14 : 8,
                          ),
                        ),
                      ),
                    ),
                  ),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: b.tier >= 3 ? 38 : 32,
                          height: b.tier >= 3 ? 38 : 32,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: accent.withValues(alpha: 0.16),
                            border: Border.all(
                              color: accent.withValues(alpha: 0.45),
                            ),
                          ),
                          child: Center(
                            child: Ico(
                              b.tier == 4 ? 'crown' : 'star',
                              size: b.tier >= 3 ? 19 : 16,
                              color: accent,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 7,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(999),
                                      color: accent.withValues(alpha: 0.15),
                                    ),
                                    child: Text(
                                      b.badge,
                                      style: SK.t(
                                        10,
                                        w: FontWeight.w700,
                                        c: accent,
                                      ),
                                    ),
                                  ),
                                  if (b.rateLabel != null) ...[
                                    const SizedBox(width: 6),
                                    Text(
                                      b.rateLabel!,
                                      style: SK.t(10.5, c: SK.text3),
                                    ),
                                  ],
                                ],
                              ),
                              const SizedBox(height: 3),
                              Text(
                                b.title,
                                style: SK.t(
                                  b.tier >= 3 ? 15.5 : 14,
                                  w: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                        PressScale(
                          onTap: widget.onDismiss,
                          child: Padding(
                            padding: const EdgeInsets.all(6),
                            child: Ico('close', size: 16, color: SK.text3),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 5),
                    Text(
                      b.subtitle,
                      style: SK.t(12, c: SK.text2, h: 1.45),
                    ),
                    if (b.proof != null) ...[
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(12),
                          color: SK.surfaceSoft,
                        ),
                        child: Text(
                          b.proof!,
                          style: TextStyle(
                            fontFamily: Settings.I.dhikrFont,
                            fontFamilyFallback: const [SK.naskh],
                            fontSize: 13,
                            height: 1.55,
                            color: SK.pearl,
                          ),
                        ),
                      ),
                    ],
                    if (b.tier >= 2) ...[
                      const SizedBox(height: 8),
                      Align(
                        alignment: AlignmentDirectional.centerEnd,
                        child: PressScale(
                          onTap: widget.onViewLog,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(999),
                              color: accent.withValues(alpha: 0.16),
                            ),
                            child: Text(
                              L10n.tr('سجل الإنجازات', 'View activity log'),
                              style: SK.t(11, w: FontWeight.w600, c: accent),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SparkPainter extends CustomPainter {
  const _SparkPainter({
    required this.progress,
    required this.color,
    required this.count,
  });

  final double progress;
  final Color color;
  final int count;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..style = PaintingStyle.fill;
    final fade = (1 - progress).clamp(0.0, 1.0);
    for (var i = 0; i < count; i++) {
      final angle = (i / count) * math.pi * 2;
      final dist = 24 + progress * (34 + (i % 3) * 14);
      final dx = size.width * (i.isEven ? 0.15 : 0.85) + math.cos(angle) * dist;
      final dy = size.height * 0.4 + math.sin(angle) * (dist * 0.55);
      p.color = color.withValues(alpha: 0.35 * fade);
      canvas.drawCircle(Offset(dx, dy), 2.2 + (i % 2), p);
    }
  }

  @override
  bool shouldRepaint(_SparkPainter old) =>
      old.progress != progress || old.color != color;
}
