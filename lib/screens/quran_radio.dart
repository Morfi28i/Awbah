import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../data/l10n.dart';
import '../data/quran.dart' show uiDigits;
import '../data/quran_radio.dart';
import '../data/settings.dart';
import '../services/haptics.dart';
import '../services/radio.dart';
import '../theme.dart';
import '../widgets/ico.dart';
import '../widgets/motion.dart';
import '../widgets/pro_list.dart';
import 'more.dart' show FeaturePage;

/// T-75: the live Qur'an radio of each country, nearest first.
class QuranRadioScreen extends StatefulWidget {
  const QuranRadioScreen({super.key});
  @override
  State<QuranRadioScreen> createState() => _QuranRadioScreenState();
}

class _QuranRadioScreenState extends State<QuranRadioScreen> {
  final radio = QuranRadio.I;

  /// What the big card shows: what is on, else the last one, else the nearest.
  RadioStation get _shown {
    final s = Settings.I;
    return radio.station ??
        radioById(s.radioLast) ??
        radioNearest(s.lat, s.lng).first;
  }

  @override
  void initState() {
    super.initState();
    if (Settings.I.radioAutoplay && !radio.on) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && !radio.on) unawaited(radio.play(_shown));
      });
    }
  }

  void _fav(RadioStation s) {
    Haptics.selectionClick();
    final f = Settings.I.radioFavs;
    setState(() => f.contains(s.id) ? f.remove(s.id) : f.add(s.id));
    Settings.I.save();
  }

  @override
  Widget build(BuildContext context) => FeaturePage(
    title: L10n.tr('راديو القرآن', 'Qur’an radio'),
    image: 'assets/bg/quran.jpg',
    child: ListenableBuilder(
      listenable: radio,
      builder: (context, _) {
        final s = Settings.I;
        final near = radioNearest(s.lat, s.lng);
        final favs = [
          for (final e in near)
            if (s.radioFavs.contains(e.id)) e,
        ];
        final rest = [
          for (final e in near)
            if (!s.radioFavs.contains(e.id)) e,
        ];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            RadioCard(station: _shown),
            if (favs.isNotEmpty) ...[
              ProLabel(L10n.tr('المفضّلة', 'Favourites')),
              ProGroup(children: [for (final e in favs) _row(e)]),
            ],
            if (rest.isNotEmpty) ...[
              ProLabel(
                L10n.tr(
                  'الإذاعات، الأقرب ليك الأول',
                  'Stations, nearest first',
                ),
              ),
              ProGroup(children: [for (final e in rest) _row(e)]),
            ],
            ProLabel(L10n.tr('على راحتك', 'Your way')),
            RadioOptions(onChanged: () => setState(() {})),
            const SizedBox(height: 14),
            Text(
              L10n.tr(
                'البث مباشر من الإذاعات نفسها، ومحتاج إنترنت. اللي يتقال فيه من اختيار كل إذاعة.',
                'The sound comes live from the stations themselves and needs the internet. Each station chooses its own programmes.',
              ),
              textAlign: TextAlign.center,
              style: SK.t(12, c: SK.text3, h: 1.6),
            ),
          ],
        );
      },
    ),
  );

  Widget _row(RadioStation e) {
    final here = radio.station?.id == e.id;
    final on = here && radio.on;
    final failed = here && radio.state == RadioState.failed;
    final fav = Settings.I.radioFavs.contains(e.id);
    return Semantics(
      button: true,
      child: InkWell(
        onTap: () {
          Haptics.selectionClick();
          unawaited(radio.toggle(e));
        },
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 58),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(
              children: [
                _badge(e.cc),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        e.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: SK.t(
                          15,
                          w: on ? FontWeight.w600 : FontWeight.w400,
                        ),
                      ),
                      Text(
                        failed
                            ? L10n.tr(
                                'مش شغّالة دلوقتي',
                                'Not on air right now',
                              )
                            : e.national
                            ? e.place
                            : L10n.tr(
                                '${e.place}، إذاعة مستقلة',
                                '${e.place}, independent',
                              ),
                        style: SK.t(12, c: failed ? SK.danger : SK.text3),
                      ),
                    ],
                  ),
                ),
                if (on)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    child: LiveBars(moving: radio.state == RadioState.live),
                  ),
                IconButton(
                  tooltip: fav
                      ? L10n.tr('شيل من المفضّلة', 'Remove from favourites')
                      : L10n.tr('ضيف للمفضّلة', 'Add to favourites'),
                  onPressed: () => _fav(e),
                  icon: Ico(
                    'star',
                    size: 19,
                    color: fav ? SK.candle : SK.text3,
                    fill: fav ? 'currentColor' : 'none',
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _badge(String cc) {
    final c = ProIcon.toneOf('radio');
    return ExcludeSemantics(
      child: Container(
        width: 34,
        height: 34,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          color: c,
        ),
        child: Text(
          cc,
          textScaler: TextScaler.noScaling,
          style: SK.t(12.5, w: FontWeight.w700, c: Colors.white, ls: 0.4),
        ),
      ),
    );
  }
}

/// The station that is on (or would start): its name, its state, one button.
class RadioCard extends StatelessWidget {
  const RadioCard({super.key, required this.station});
  final RadioStation station;

  String _line(QuranRadio r) {
    final mins = r.sleepMinutes;
    return switch (r.state) {
      RadioState.connecting => L10n.tr('بيوصّل…', 'Connecting…'),
      RadioState.live when mins != null => L10n.tr(
        'مباشر، ويقف بعد ${uiDigits(mins)} دقيقة',
        'Live, stops in ${uiDigits(mins)} min',
      ),
      RadioState.live => L10n.tr('مباشر دلوقتي', 'Live now'),
      RadioState.waiting => L10n.tr(
        'مستنّية الأذان يخلص',
        'Waiting for the adhan to finish',
      ),
      RadioState.failed => L10n.tr(
        'مش عارفين نوصل للإذاعة. اتأكد من النت، أو جرّب إذاعة تانية.',
        'We can’t reach the station. Check your connection, or try another one.',
      ),
      RadioState.idle => station.place,
    };
  }

  @override
  Widget build(BuildContext context) {
    final r = QuranRadio.I;
    final on = r.isOn(station);
    final failed = r.state == RadioState.failed;
    return Glass(
      radius: 26,
      padding: const EdgeInsets.fromLTRB(18, 18, 14, 18),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  station.name,
                  style: SK.t(20, w: FontWeight.w600, h: 1.35),
                ),
                const SizedBox(height: 6),
                Semantics(
                  liveRegion: true,
                  child: Row(
                    children: [
                      if (on) ...[
                        LiveBars(moving: r.state == RadioState.live),
                        const SizedBox(width: 8),
                      ],
                      Expanded(
                        child: Text(
                          _line(r),
                          style: SK.t(
                            13,
                            c: failed
                                ? SK.danger
                                : on
                                ? SK.candle
                                : SK.text2,
                            h: 1.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Semantics(
            label: on
                ? L10n.tr('وقّف الراديو', 'Stop the radio')
                : L10n.tr('شغّل الراديو', 'Play the radio'),
            child: PressScale(
              onTap: () {
                Haptics.mediumImpact();
                unawaited(r.toggle(station));
              },
              child: Container(
                width: 62,
                height: 62,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: SK.isDark
                        ? [SK.lilacSoft, SK.lilac]
                        : [SK.lilac, SK.lilacDeep],
                  ),
                ),
                child: Center(
                  child: r.state == RadioState.connecting && on
                      ? SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.4,
                            color: SK.ink,
                          ),
                        )
                      : Ico(on ? 'pause' : 'play', size: 26, color: SK.ink),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Everything the radio can be set to: the same fields in Customize.
class RadioOptions extends StatelessWidget {
  const RadioOptions({super.key, required this.onChanged});
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final s = Settings.I;
    final r = QuranRadio.I;
    void save(VoidCallback f) {
      f();
      s.save();
      onChanged();
    }

    return ProGroup(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 11),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const ProIcon('alarm'),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      L10n.tr('مؤقت النوم', 'Sleep timer'),
                      style: SK.t(15.5),
                    ),
                    Text(
                      r.on
                          ? L10n.tr(
                              'الصوت بيهدى لوحده وبعدين يقف',
                              'The sound fades out, then stops',
                            )
                          : L10n.tr('شغّل إذاعة الأول', 'Play a station first'),
                      style: SK.t(12, c: SK.text3),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        LiquidGlassPill(
                          label: L10n.tr('من غير', 'Off'),
                          selected: r.sleepAt == null,
                          onTap: () => r.setSleep(null),
                        ),
                        for (final m in const [15, 30, 60, 90])
                          LiquidGlassPill(
                            label: L10n.tr(
                              '${uiDigits(m)} دقيقة',
                              '${uiDigits(m)} min',
                            ),
                            selected: r.sleepAt != null && r.sleepChosen == m,
                            onTap: r.on ? () => r.setSleep(m) : null,
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Row(
          children: [
            const ProIcon('sound'),
            const SizedBox(width: 12),
            Text(L10n.tr('الصوت', 'Volume'), style: SK.t(15.5)),
            Expanded(
              child: Slider(
                value: s.radioVolume,
                min: 0.05,
                activeColor: SK.lilac,
                inactiveColor: SK.track,
                semanticFormatterCallback: (v) => '${(v * 100).round()}%',
                onChanged: r.setVolume,
                onChangeEnd: (_) => s.save(),
              ),
            ),
          ],
        ),
        ProSwitchRow(
          icon: 'bell',
          title: L10n.tr('ترجع بعد الأذان', 'Come back after the adhan'),
          sub: L10n.tr(
            'الراديو بيسكت مع الأذان في كل الأحوال',
            'The radio always goes quiet for the adhan',
          ),
          value: s.radioAfterAdhan,
          onChanged: (v) => save(() => s.radioAfterAdhan = v),
        ),
        ProSwitchRow(
          icon: 'radio',
          title: L10n.tr(
            'تشتغل أول ما أفتح الراديو',
            'Play as soon as I open it',
          ),
          sub: L10n.tr('آخر إذاعة سمعتها', 'The last station you heard'),
          value: s.radioAutoplay,
          onChanged: (v) => save(() => s.radioAutoplay = v),
        ),
      ],
    );
  }
}

/// Three small bars that breathe while the sound is live. Still when the
/// system asks for less motion.
class LiveBars extends StatefulWidget {
  const LiveBars({super.key, this.moving = true});
  final bool moving;
  @override
  State<LiveBars> createState() => _LiveBarsState();
}

class _LiveBarsState extends State<LiveBars>
    with SingleTickerProviderStateMixin {
  late final _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  );

  void _sync() {
    final go = widget.moving && !MediaQuery.disableAnimationsOf(context);
    if (go && !_c.isAnimating) _c.repeat();
    if (!go) _c.stop();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(LiveBars old) {
    super.didUpdateWidget(old);
    _sync();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: RepaintBoundary(
      child: CustomPaint(
        size: const Size(16, 14),
        painter: _BarsPainter(_c, SK.candle),
      ),
    ),
  );
}

class _BarsPainter extends CustomPainter {
  _BarsPainter(this.t, this.color) : super(repaint: t);
  final Animation<double> t;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..color = color;
    for (var i = 0; i < 3; i++) {
      final k = 0.35 + 0.65 * math.sin((t.value * 2 + i * 0.7) * math.pi).abs();
      final h = size.height * k;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(i * 6.0, size.height - h, 3.6, h),
          const Radius.circular(2),
        ),
        p,
      );
    }
  }

  @override
  bool shouldRepaint(_BarsPainter old) => old.color != color;
}
