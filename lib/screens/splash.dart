import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../data/settings.dart';
import '../theme.dart';
import '../services/notify.dart';
import '../widgets/logo.dart';
import 'home.dart';
import 'onboarding.dart';

/// Animated intro (~2.4 s): the dawn sky slowly opens, the arch traces itself, the orb rises
/// inside it and blooms, then the name settles. Everything is transforms and one painter: 120 fps.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key, this.launchPayload});
  final String? launchPayload;
  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with TickerProviderStateMixin {
  late final AnimationController c = AnimationController(vsync: this, duration: const Duration(milliseconds: 2600));
  late final AnimationController drift = AnimationController(vsync: this, duration: const Duration(seconds: 6))..repeat(reverse: true);

  @override
  void initState() {
    super.initState();
    c.forward().whenComplete(_go);
  }

  void _go() {
    if (!mounted) return;
    final p = widget.launchPayload;
    final s = Settings.I;
    // guests from older versions see the welcome + account page once
    Widget next = !s.onboarded ? const OnboardingFlow() : (s.guest && !s.accountPitched && p == null ? const AccountPitchScreen() : const HomeShell());
    Navigator.of(context).pushReplacement(PageRouteBuilder(
      transitionDuration: const Duration(milliseconds: 420),
      pageBuilder: (_, __, ___) => next,
      transitionsBuilder: (_, a, __, child) => FadeTransition(opacity: CurvedAnimation(parent: a, curve: Curves.easeOut), child: child),
    ));
    // opened from a notification: go where it points once home is up
    if (p != null) Future.delayed(const Duration(milliseconds: 450), () => Notify.onOpen?.call(p));
  }

  @override
  void dispose() {
    c.dispose();
    drift.dispose();
    super.dispose();
  }

  double _iv(double a, double b, [Curve curve = Curves.easeOutCubic]) => curve.transform(((c.value - a) / (b - a)).clamp(0.0, 1.0));

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    return Scaffold(
      backgroundColor: SK.bg,
      body: AnimatedBuilder(
        animation: Listenable.merge([c, drift]),
        builder: (_, __) {
          final sky = _iv(0, .5, Curves.easeOut);
          final draw = _iv(.1, .5, Curves.easeOutCubic);
          final glow = _iv(.3, .8, Curves.easeOut);
          final word = _iv(.6, .92);
          final d = drift.value;
          return Stack(fit: StackFit.expand, children: [
            // the dawn painting, slowly opening and drifting
            Opacity(
              opacity: 0.85 * sky,
              child: Transform.scale(
                scale: 1.12 - 0.08 * sky + 0.015 * math.sin(d * math.pi),
                child: Image.asset('assets/bg/splash.jpg', fit: BoxFit.cover, errorBuilder: (_, __, ___) => Image.asset('assets/bg/welcome.jpg', fit: BoxFit.cover)),
              ),
            ),
            // warm light breathing up from the horizon
            Positioned(
              left: 0,
              right: 0,
              bottom: -size.width * 0.5,
              height: size.width * 1.4,
              child: Opacity(
                opacity: (0.35 + 0.25 * glow) * (0.85 + 0.15 * d),
                child: const DecoratedBox(decoration: BoxDecoration(gradient: RadialGradient(colors: [Color(0x66819595), Color(0x00819595)]))),
              ),
            ),
            DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [SK.bg.withValues(alpha: 0.6), SK.bg.withValues(alpha: 0), SK.bg.withValues(alpha: 0.8)], stops: const [0, .45, 1]))),
            // Awbah crest + calligraphic wordmark: arch traces itself, orb rises, name blooms
            Center(
              child: Opacity(
                opacity: draw.clamp(0.0, 1.0),
                child: Transform.scale(
                  scale: 0.92 + 0.08 * Curves.easeOutBack.transform(draw),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SakinaMark(size: 112, draw: draw, rise: _iv(.18, .78, Curves.easeOutCubic), glow: glow * (0.85 + 0.15 * d)),
                      const SizedBox(height: 10),
                      ShaderMask(
                        blendMode: BlendMode.srcIn,
                        shaderCallback: (r) {
                          final sweep = _iv(.45, .95, Curves.easeInOut);
                          return LinearGradient(
                            begin: Alignment(-1.6 + 3.2 * sweep, -0.4),
                            end: Alignment(-0.6 + 3.2 * sweep, 0.4),
                            colors: [SK.lilacSoft, const Color(0xFFF2F5F5), SK.lilac],
                            stops: const [0.2, 0.5, 0.8],
                          ).createShader(r);
                        },
                        child: const Text(
                          'أَوْبَة',
                          textDirection: TextDirection.rtl,
                          style: TextStyle(fontFamily: 'ThmanyahSans', fontSize: 46, height: 1.35, fontWeight: FontWeight.w700, color: Colors.white),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Opacity(
                        opacity: word,
                        child: Text('AWBAH', textAlign: TextAlign.center, style: SK.t(11, w: FontWeight.w600, c: SK.lilac, ls: 6 + 4 * (1 - word))),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: MediaQuery.paddingOf(context).bottom + 36,
              child: Opacity(opacity: word * 0.8, child: Text('مواقيت الصلاة · حصن المسلم · القرآن', textAlign: TextAlign.center, style: SK.t(12, c: SK.text3, ls: 0.4))),
            ),
          ]);
        },
      ),
    );
  }
}
