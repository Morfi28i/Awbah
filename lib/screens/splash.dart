import 'dart:math' as math;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart' show SystemUiOverlayStyle;
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/adhkar.dart';
import '../data/l10n.dart';
import '../data/settings.dart';
import '../services/drive_backup.dart';
import '../services/notify.dart';
import '../services/resume.dart';
import '../services/web_fonts.dart';
import '../theme.dart';
import '../widgets/logo.dart';
import 'home.dart';
import 'onboarding.dart';
import 'showcase.dart';
import 'about.dart' show appVersion;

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
  Dhikr? _introDhikr;
  String? _introMeaning;

  static const _translations = <String, String>{
    'اللَّهُمَّ بِكَ أَصْبَحْنَا، وَبِكَ أَمْسَيْنَا، وَبِكَ نَحْيَا، وَبِكَ نَمُوتُ، وَإِلَيْكَ النُّشُورُ': 'O Allah, by You we reach the morning and evening, live and die, and to You is the resurrection.',
    'بِسْمِ اللَّهِ الَّذِي لَا يَضُرُّ مَعَ اسْمِهِ شَيْءٌ فِي الْأَرْضِ وَلَا فِي السَّمَاءِ وَهُوَ السَّمِيعُ الْعَلِيمُ': 'In the name of Allah, with whose name nothing on earth or in heaven can cause harm; He is the All-Hearing, All-Knowing.',
    'رَضِيتُ بِاللَّهِ رَبًّا، وَبِالْإِسْلَامِ دِينًا، وَبِمُحَمَّدٍ صَلَّى اللَّهُ عَلَيْهِ وَسَلَّمَ نَبِيًّا': 'I am pleased with Allah as my Lord, Islam as my religion, and Muhammad ﷺ as my Prophet.',
    'حَسْبِيَ اللَّهُ لَا إِلَهَ إِلَّا هُوَ، عَلَيْهِ تَوَكَّلْتُ، وَهُوَ رَبُّ الْعَرْشِ الْعَظِيمِ': 'Allah is sufficient for me. There is no god but Him. I put my trust in Him, Lord of the Mighty Throne.',
    'يَا حَيُّ يَا قَيُّومُ بِرَحْمَتِكَ أَسْتَغِيثُ، أَصْلِحْ لِي شَأْنِي كُلَّهُ، وَلَا تَكِلْنِي إِلَى نَفْسِي طَرْفَةَ عَيْنٍ': 'O Ever-Living, O Sustainer, by Your mercy I seek help. Set right all my affairs and do not leave me to myself even for a blink.',
    'سُبْحَانَ اللَّهِ وَبِحَمْدِهِ': 'Glory and praise be to Allah.',
    'اللَّهُمَّ صَلِّ وَسَلِّمْ عَلَى نَبِيِّنَا مُحَمَّدٍ':
        'O Allah, send blessings and peace upon our Prophet Muhammad.',
  };

  Future<void> _chooseIntroDhikr() async {
    final morning = chapters.firstWhere(
      (chapter) => chapter.title == 'أذكار الصباح',
    );
    final choices = morning.items
        .where(
          (dhikr) =>
              dhikr.text.length <= 105 && _translations.containsKey(dhikr.text),
        )
        .toList(growable: false);
    if (choices.isEmpty) return;
    final prefs = await SharedPreferences.getInstance();
    final previous = prefs.getInt('intro.lastDhikrIndex');
    final available = List<int>.generate(choices.length, (i) => i)
      ..remove(previous);
    final index = available[math.Random.secure().nextInt(available.length)];
    await prefs.setInt('intro.lastDhikrIndex', index);
    if (!mounted) return;
    setState(() {
      _introDhikr = choices[index];
      _introMeaning = _translations[choices[index].text];
    });
  }

  String _sourceInEnglish(String source) => switch (source) {
    'صحيح مسلم' => 'Sahih Muslim',
    'رواه أبو داود' => 'Sunan Abi Dawud',
    'رواه الترمذي' => 'Jami at-Tirmidhi',
    'رواه أبو داود والترمذي' => 'Sunan Abi Dawud and Jami at-Tirmidhi',
    'رواه الحاكم وصححه' => 'Al-Hakim (graded authentic)',
    'رواه الطبراني وحسّنه الألباني' =>
      'Al-Tabarani (graded hasan by al-Albani)',
    _ => source,
  };

  @override
  void initState() {
    super.initState();
    _chooseIntroDhikr();
    // Read before the splash ends; until then we assume «linked» (no pitch).
    SharedPreferences.getInstance().then(
      (sp) => _driveLinked = sp.getBool('drive.linked') ?? false,
    );
    if (!Resume.quick || !Settings.I.onboarded) {
      c.forward().whenComplete(_go);
      return;
    }
    // T-110: straight in. The phone's own launch screen stays until the page is
    // drawn; on the web the last frame of the intro covers the fonts loading.
    c.value = 1;
    if (!kIsWeb) WidgetsBinding.instance.deferFirstFrame();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      try {
        await _go();
      } finally {
        if (!kIsWeb) {
          WidgetsBinding.instance
            ..addPostFrameCallback(
              (_) => WidgetsBinding.instance.allowFirstFrame(),
            )
            ..scheduleFrame();
        }
      }
    });
  }

  /// T-45: users who finished onboarding before the account page offered its
  /// benefits see it once (never when opened from a notification, never when
  /// already linked to Google, and only where Google sign-in exists).
  bool _pitchAccount(Settings s, String? payload) =>
      !s.accountPitched &&
      payload == null &&
      DriveBackup.available &&
      !_driveLinked;
  bool _driveLinked = true;

  Future<void> _go() async {
    if (!mounted || _navigated) return;
    _navigated = true;
    if (Settings.I.onboarded) await WebFonts.reader(); // no-op off the web
    if (!mounted) return;
    final p = widget.launchPayload;
    final s = Settings.I;
    final Widget home = !s.onboarded
        ? const OnboardingFlow()
        : _pitchAccount(s, p)
        ? const AccountPitchScreen(next: HomeShell())
        : const HomeShell();
    // Full feature tour once from 1.2.3.0 (new and updating users alike), then a
    // short «what's new» once per update — never twice.
    // New users register (onboarding) first; the tour comes right after it.
    final slides = s.onboarded ? showcaseFor(s) : null;
    final Widget next = slides == null
        ? home
        : ShowcaseScreen(
            slides: slides,
            next: home,
            whatsNew: !identical(slides, fullTour),
          );
    if (slides == null && s.lastSeenVersion != appVersion) {
      s.lastSeenVersion = appVersion;
      s.save();
    }
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        transitionDuration: Duration(milliseconds: Resume.quick ? 0 : 460),
        pageBuilder: (_, _, _) => next,
        transitionsBuilder: (_, a, _, child) => FadeTransition(
          opacity: CurvedAnimation(parent: a, curve: Curves.easeOutCubic),
          child: child,
        ),
      ),
    );
    if (p != null) {
      Future.delayed(
        const Duration(milliseconds: 450),
        () => Notify.onOpen?.call(p),
      );
    }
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
    // Always the night picture, in Light Mode too: the phone's own launch
    // screen before it is black, and AWBAH's name was lost on a greyed sky.
    final (accent, soft) = SK.nightAccent;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SK.bars(lightStatus: true),
      child: Scaffold(
        backgroundColor: Tone.black,
        body: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {
            if (c.value > 0.35) _go();
          },
          child: AnimatedBuilder(
            animation: Listenable.merge([c, drift]),
            builder: (_, _) {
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
                        errorBuilder: (_, _, _) => Image.asset(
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
                          Tone.black.withValues(alpha: 0.62),
                          Tone.black.withValues(alpha: 0.08),
                          Tone.black.withValues(alpha: 0.88),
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
                                      color: accent.withValues(
                                        alpha: 0.18 * glow,
                                      ),
                                      width: 1,
                                    ),
                                    gradient: RadialGradient(
                                      colors: [
                                        accent.withValues(alpha: 0.16 * glow),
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
                                    soft,
                                    const Color(0xFFF2F5F5),
                                    accent,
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
                                  c: accent,
                                  ls: 6 + 4 * (1 - word),
                                ),
                              ),
                            ),
                            if (_introDhikr case final dhikr?) ...[
                              const SizedBox(height: 18),
                              Opacity(
                                opacity: _iv(.14, .43),
                                child: ConstrainedBox(
                                  constraints: BoxConstraints(
                                    maxWidth: math.min(size.width - 48, 460),
                                  ),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        dhikr.text,
                                        textAlign: TextAlign.center,
                                        textDirection: TextDirection.rtl,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontFamily: SK.dhikr,
                                          fontFamilyFallback: [SK.naskh],
                                          fontSize: 18,
                                          height: 1.7,
                                          color: Tone.pearl,
                                        ),
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        L10n.tr(
                                          'ذكر من أذكار الصباح',
                                          _introMeaning ??
                                              'A morning remembrance',
                                        ),
                                        textAlign: TextAlign.center,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: SK.t(
                                          10.5,
                                          c: const Color(0xDEF2F5F5),
                                          h: 1.35,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        L10n.tr(
                                          'المصدر: ${dhikr.source}',
                                          'Source: ${_sourceInEnglish(dhikr.source)}',
                                        ),
                                        textAlign: TextAlign.center,
                                        style: SK.t(9.5, c: Tone.ash),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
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
                                color: const Color(0xFF12141B)
                                    .withValues(alpha: 0.82),
                                child: Align(
                                  alignment: AlignmentDirectional.centerStart,
                                  child: FractionallySizedBox(
                                    widthFactor: bar.clamp(0.05, 1.0),
                                    child: Container(
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(4),
                                        gradient: LinearGradient(
                                          colors: [accent, soft],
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
                            style: SK.t(12, c: Tone.ash, ls: 0.4),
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
      ),
    );
  }
}
