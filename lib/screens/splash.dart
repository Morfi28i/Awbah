import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../data/l10n.dart';
import '../data/settings.dart';
import '../services/notify.dart';
import '../theme.dart';
import '../widgets/logo.dart';
import 'home.dart';
import 'onboarding.dart';

/// Cinematic Liquid Glass intro (~2.4 s):
/// The obsidian sky opens, dual misty-sage halos breathe, the arch traces itself, the orb rises,
/// and the calligraphic Awbah wordmark shimmers in at 120 fps (tap anywhere after 0.9s to skip).
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key, this.launchPayload});
  final String? launchPayload;
  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  late final AnimationController c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2450),
  );
  late final AnimationController drift = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 6),
  )..repeat(reverse: true);
  bool _navigated = false;

  @override
  void initState() {
    super.initState();
    c.forward().whenComplete(_go);
  }

  void _go() {
    if (!mounted || _navigated) return;
    _navigated = true;
    final p = widget.launchPayload;
    final s = Settings.I;
    final Widget next = !s.onboarded
        ? const OnboardingFlow()
        : (s.guest && !s.accountPitched && p == null
              ? const AccountPitchScreen()
              : const HomeShell());
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 460),
        pageBuilder: (_, __, ___) => next,
        transitionsBuilder: (_, a, __, child) => FadeTransition(
          opacity: CurvedAnimation(parent: a, curve: Curves.easeOutCubic),
          child: child,
        ),
      ),
    );
    if (p != null)
      Future.delayed(
        const Duration(milliseconds: 450),
        () => Notify.onOpen?.call(p),
      );
  }

  @override
  void dispose() {
    c.dispose();
    drift.dispose();
    super.dispose();
  }

  double _iv(double a, double b, [Curve curve = Curves.easeOutCubic]) =>
      curve.transform(((c.value - a) / (b - a)).clamp(0.0, 1.0));

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    return Scaffold(
      backgroundColor: SK.bg,
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          if (c.value > 0.35) _go();
        },
        child: AnimatedBuilder(
          animation: Listenable.merge([c, drift]),
          builder: (_, __) {
            final sky = _iv(0, .48, Curves.easeOut);
            final draw = _iv(.08, .52, Curves.easeOutCubic);
            final glow = _iv(.24, .78, Curves.easeOut);
            final word = _iv(.50, .88);
            final bar = _iv(.12, .98, Curves.easeInOut);
            final d = drift.value;
            return Stack(
              fit: StackFit.expand,
              children: [
                Opacity(
                  opacity: 0.85 * sky,
                  child: Transform.scale(
                    scale: 1.10 - 0.06 * sky + 0.015 * math.sin(d * math.pi),
                    child: Image.asset(
                      'assets/bg/splash.jpg',
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => Image.asset(
                        'assets/bg/welcome.jpg',
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                ),
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: -size.width * 0.48,
                  height: size.width * 1.45,
                  child: Opacity(
                    opacity: (0.36 + 0.28 * glow) * (0.85 + 0.15 * d),
                    child: const DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: RadialGradient(
                          colors: [Color(0x70819595), Color(0x00819595)],
                        ),
                      ),
                    ),
                  ),
                ),
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        SK.bg.withValues(alpha: 0.62),
                        SK.bg.withValues(alpha: 0.08),
                        SK.bg.withValues(alpha: 0.88),
                      ],
                      stops: const [0, .46, 1],
                    ),
                  ),
                ),
                Center(
                  child: Opacity(
                    opacity: draw.clamp(0.0, 1.0),
                    child: Transform.scale(
                      scale: 0.92 + 0.08 * Curves.easeOutBack.transform(draw),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Stack(
                            alignment: Alignment.center,
                            children: [
                              Container(
                                width: 158,
                                height: 158,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: SK.lilac.withValues(
                                      alpha: 0.18 * glow,
                                    ),
                                    width: 1,
                                  ),
                                  gradient: RadialGradient(
                                    colors: [
                                      SK.lilac.withValues(alpha: 0.16 * glow),
                                      Colors.transparent,
                                    ],
                                  ),
                                ),
                              ),
                              AwbahMark(
                                size: 112,
                                draw: draw,
                                rise: _iv(.16, .76, Curves.easeOutCubic),
                                glow: glow * (0.85 + 0.15 * d),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          ShaderMask(
                            blendMode: BlendMode.srcIn,
                            shaderCallback: (r) {
                              final sweep = _iv(.42, .95, Curves.easeInOut);
                              return LinearGradient(
                                begin: Alignment(-1.6 + 3.2 * sweep, -0.4),
                                end: Alignment(-0.6 + 3.2 * sweep, 0.4),
                                colors: [
                                  SK.lilacSoft,
                                  const Color(0xFFF2F5F5),
                                  SK.lilac,
                                ],
                                stops: const [0.2, 0.5, 0.8],
                              ).createShader(r);
                            },
                            child: const Text(
                              'أَوْبَة',
                              textDirection: TextDirection.rtl,
                              style: TextStyle(
                                fontFamily: 'ThmanyahSans',
                                fontSize: 48,
                                height: 1.32,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Opacity(
                            opacity: word,
                            child: Text(
                              'AWBAH',
                              textAlign: TextAlign.center,
                              style: SK.t(
                                11.5,
                                w: FontWeight.w600,
                                c: SK.lilac,
                                ls: 6 + 4 * (1 - word),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: MediaQuery.paddingOf(context).bottom + 34,
                  child: Opacity(
                    opacity: word * 0.9,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SizedBox(
                          width: 118,
                          height: 3.5,
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: ColoredBox(
                              color: const Color(0xFF363946)
                                  .withValues(alpha: 0.65),
                              child: Align(
                                alignment: AlignmentDirectional.centerStart,
                                child: FractionallySizedBox(
                                  widthFactor: bar.clamp(0.05, 1.0),
                                  child: Container(
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(4),
                                      gradient: LinearGradient(
                                        colors: [SK.lilac, SK.lilacSoft],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          L10n.tr(
                            'الصلاة · القرآن · حصن المسلم · بهدوء',
                            'Prayer · Qur’an · Adhkar · In Peace',
                          ),
                          textAlign: TextAlign.center,
                          style: SK.t(12, c: SK.text3, ls: 0.4),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
