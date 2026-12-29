import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../data/adhkar.dart';
import '../data/l10n.dart';
import '../data/prayer.dart';
import '../data/settings.dart';
import '../services/haptics.dart';
import '../services/notify.dart';
import '../theme.dart';
import '../widgets/living_bg.dart';
import '../widgets/mihrab_frame.dart';
import '../widgets/motion.dart';
import '../widgets/ico.dart';
import 'hisn.dart';

/// «النداء» — AWBAH's full-screen adhan, shown over the lock screen when the
/// alarm fires (or from the test buttons).
///
/// T-37: no bottom sheet / two-pill layout. The prayer stands inside AWBAH's
/// mihrab arch with a breathing candle halo while the call plays, the
/// after-adhan dua is set as a quiet inscription under it, and the call is
/// silenced from a single candle diamond flanked by two text links.
class AdhanScreen extends StatefulWidget {
  const AdhanScreen({super.key, required this.prayer});
  final String prayer;
  @override
  State<AdhanScreen> createState() => _AdhanScreenState();
}

class _AdhanScreenState extends State<AdhanScreen>
    with SingleTickerProviderStateMixin {
  // the adhan itself plays from the alarm notification (works with the app closed); this screen controls it
  bool playing = true;
  late final AnimationController _breath = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2600),
  )..repeat(reverse: true);

  Prayer get p => Prayer.values.firstWhere(
    (e) => e.name == widget.prayer,
    orElse: () => Prayer.maghrib,
  );

  @override
  void dispose() {
    _breath.dispose();
    super.dispose();
  }

  Future<void> _silence() async {
    await AdhanNative.stop();
    try {
      final active = await Notify.plugin.getActiveNotifications();
      for (final n in active) {
        if (n.id != null) await Notify.plugin.cancel(id: n.id!);
      }
    } catch (_) {}
    _breath.stop();
    if (mounted) setState(() => playing = false);
  }

  Future<void> _stop() async {
    await _silence();
    if (mounted) Navigator.pop(context);
  }

  Future<void> _afterPrayer() async {
    await _silence();
    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => AdhkarReader(
          chapter: chapters.firstWhere((c) => c.title == 'الأذكار بعد السلام'),
        ),
      ),
    );
  }

  Widget _link(String icon, String label, VoidCallback onTap) => Semantics(
    button: true,
    label: label,
    child: InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Ico(icon, size: 18, color: Tone.mist),
            const SizedBox(height: 6),
            Text(
              label,
              textAlign: TextAlign.center,
              style: SK
                  .t(12.5, c: Tone.dew)
                  .copyWith(
                    decoration: TextDecoration.underline,
                    decorationColor: Tone.sage.withValues(alpha: 0.6),
                    decorationThickness: 0.8,
                  ),
            ),
          ],
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final t = PrayerEngine.today().times[p]!;
    final name = uiPrayerLabel(p, now);
    final pad = MediaQuery.paddingOf(context);
    final dua = chapters
        .firstWhere((c) => c.title == 'الأذكار بعد الأذان')
        .items
        .first
        .text;
    // This screen is always a dark sky with an OLED floor, in Light Mode too:
    // everything outside the mihrab is written in night tones, never in SK's.
    return Scaffold(
      body: Stack(
        children: [
          Positioned.fill(
            child: LivingBackground(
              image: 'assets/bg/${p.name}.jpg',
              nearness: 1,
              orbAt: pad.top + 120,
            ),
          ),
          // a soft OLED floor so the inscription and controls stay legible
          Positioned.fill(
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    stops: const [0.35, 0.75],
                    colors: [
                      Colors.transparent,
                      Colors.black.withValues(alpha: 0.72),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(24, pad.top + 18, 24, pad.bottom + 18),
            child: Column(
              children: [
                // header line: AWBAH wordmark · the time of this prayer
                Row(
                  children: [
                    Text('AWBAH', style: SK.t(11, c: Tone.mist, ls: 3.2)),
                    const Spacer(),
                    Directionality(
                      textDirection: TextDirection.ltr,
                      child: Text(
                        fmtTime(t),
                        style: SK.t(13, c: Tone.dew, ls: 0.6),
                      ),
                    ),
                  ],
                ),
                const Spacer(flex: 2),
                // the prayer inside the mihrab, with a breathing candle halo
                SizedBox(
                  width: 236,
                  height: 300,
                  child: AnimatedBuilder(
                    animation: _breath,
                    builder: (_, child) {
                      final b = Curves.easeInOut.transform(_breath.value);
                      return Stack(
                        alignment: Alignment.center,
                        children: [
                          Positioned(
                            top: 34,
                            child: Container(
                              width: 120 + 26 * b,
                              height: 120 + 26 * b,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: RadialGradient(
                                  colors: [
                                    SK.candle.withValues(
                                      alpha: playing ? 0.30 + 0.16 * b : 0.12,
                                    ),
                                    SK.candle.withValues(alpha: 0),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          child!,
                        ],
                      );
                    },
                    child: CustomPaint(
                      painter: const MihrabPainter(rise: 64, arch: true),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 92, 16, 22),
                        child: Column(
                          children: [
                            Text(
                              L10n.tr('نداء', 'The call to'),
                              style: SK.t(13, c: SK.candle, ls: 1.2),
                            ),
                            const SizedBox(height: 2),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                name,
                                style: SK.t(46, w: FontWeight.w200, h: 1.2),
                              ),
                            ),
                            const Spacer(),
                            Container(
                              height: 0.8,
                              width: 90,
                              color: SK.lilac.withValues(alpha: 0.35),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              L10n.tr(
                                'بصوت ${voiceTitle(Settings.I.voiceFor(p))}',
                                'Voice: ${voiceTitle(Settings.I.voiceFor(p))}',
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: SK.t(12, c: SK.text3),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                const Spacer(),
                // the after-adhan dua as an inscription, no card
                Row(
                  children: [
                    Expanded(
                      child: Container(
                        height: 0.7,
                        color: Tone.sage.withValues(alpha: 0.4),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      child: Transform.rotate(
                        angle: math.pi / 4,
                        child: Container(width: 6, height: 6, color: Tone.mist),
                      ),
                    ),
                    Expanded(
                      child: Container(
                        height: 0.7,
                        color: Tone.sage.withValues(alpha: 0.4),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  L10n.tr('لما المؤذن يخلّص، قول', 'When the call ends, say'),
                  style: SK.t(12, c: Tone.mist),
                ),
                const SizedBox(height: 4),
                Text(
                  dua,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: SK.dhikr,
                    fontFamilyFallback: [SK.naskh],
                    fontSize: 17.5,
                    height: 1.95,
                    color: Tone.pearl,
                  ),
                ),
                Text(
                  L10n.tr('البخاري', 'al-Bukhari'),
                  style: SK.t(11, c: Tone.mist),
                ),
                const Spacer(),
                // one candle diamond silences the call; text links either side
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: _link(
                        'check',
                        L10n.tr('صلّيتها', 'Prayed it'),
                        () {
                          Haptics.mediumImpact();
                          Settings.I.markPrayed(p.name, true);
                          _stop();
                        },
                      ),
                    ),
                    Semantics(
                      button: true,
                      label: playing
                          ? L10n.tr('سكّت النداء', 'Silence the call')
                          : L10n.tr('اقفل', 'Close'),
                      child: PressScale(
                        scale: 0.92,
                        onTap: () {
                          Haptics.mediumImpact();
                          _stop();
                        },
                        child: Column(
                          children: [
                            SizedBox(
                              width: 76,
                              height: 76,
                              child: Center(
                                child: Transform.rotate(
                                  angle: math.pi / 4,
                                  child: Container(
                                    width: 52,
                                    height: 52,
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(12),
                                      gradient: LinearGradient(
                                        begin: Alignment.topLeft,
                                        end: Alignment.bottomRight,
                                        colors: [
                                          Tone.mist,
                                          SK.candle,
                                          SK.lilacDeep,
                                        ],
                                      ),
                                      border: Border.all(
                                        color: Colors.white.withValues(
                                          alpha: 0.4,
                                        ),
                                      ),
                                      boxShadow: [
                                        BoxShadow(
                                          color: SK.candle.withValues(
                                            alpha: 0.45,
                                          ),
                                          blurRadius: 24,
                                        ),
                                      ],
                                    ),
                                    child: Transform.rotate(
                                      angle: -math.pi / 4,
                                      child: Center(
                                        child: Ico(
                                          playing ? 'pause' : 'check',
                                          size: 22,
                                          color: SK.ink,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            Text(
                              playing
                                  ? L10n.tr('سكّت النداء', 'Silence')
                                  : L10n.tr('اقفل', 'Close'),
                              style: SK.t(12.5, c: Tone.pearl),
                            ),
                          ],
                        ),
                      ),
                    ),
                    Expanded(
                      child: _link(
                        'beads',
                        L10n.tr('أذكار ختام الصلاة', 'After-prayer adhkar'),
                        _afterPrayer,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          // white clock and battery at every hour, day skies included
          Positioned.fill(
            child: IgnorePointer(
              child: AnnotatedRegion<SystemUiOverlayStyle>(
                value: SK.bars(lightStatus: true),
                child: const SizedBox.expand(),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
