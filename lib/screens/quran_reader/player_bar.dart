part of '../quran_reader.dart';

/// The player dock: a floating plum capsule with the reciter, a hairline progress through the queue,
/// and calm controls around one glowing lilac orb. A fade under it keeps the text from running behind.
class _LandscapeReaderPlayerDock extends StatefulWidget {
  const _LandscapeReaderPlayerDock({required this.onPlay, required this.label});
  final VoidCallback onPlay;
  final String label;

  @override
  State<_LandscapeReaderPlayerDock> createState() =>
      _LandscapeReaderPlayerDockState();
}

class _LandscapeReaderPlayerDockState
    extends State<_LandscapeReaderPlayerDock> {
  bool _left = false;
  double _top = 0.32;

  void _move(Offset global, Size screen) {
    setState(() {
      _left = global.dx < screen.width / 2;
      _top = ((global.dy - 86) / screen.height).clamp(0.02, 0.78);
    });
  }

  @override
  Widget build(BuildContext context) {
    final screen = MediaQuery.sizeOf(context);
    return Positioned(
      left: _left ? 10 : null,
      right: _left ? null : 10,
      top: screen.height * _top,
      child: ListenableBuilder(
        listenable: Listenable.merge([Recitation.I, Settings.I]),
        builder: (context, _) {
          final r = Recitation.I;
          final rec = reciterById(r.playing ? r.reciterId : Settings.I.reciter);
          final (name, _) = splitReciter(rec.name);
          return GestureDetector(
            onLongPressMoveUpdate: (d) => _move(d.globalPosition, screen),
            child: Container(
              width: 72,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(26),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: .32),
                    blurRadius: 24,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(26),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
                  child: CustomPaint(
                    foregroundPainter: LiquidRimPainter(
                      radius: 26,
                      dark: SK.isDark,
                      accent: true,
                    ),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        vertical: 9,
                        horizontal: 6,
                      ),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(26),
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: SK.isDark
                              ? [
                                  Tone.slate.withValues(alpha: 0.36),
                                  Tone.slab.withValues(alpha: 0.28),
                                  Tone.sage.withValues(alpha: 0.22),
                                ]
                              : [
                                  Colors.white.withValues(alpha: 0.72),
                                  Tone.shell.withValues(alpha: 0.60),
                                ],
                        ),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.drag_indicator_rounded,
                            size: 17,
                            color: SK.text3,
                          ),
                          const SizedBox(height: 4),
                          Semantics(
                            button: true,
                            label: L10n.tr('القارئ', 'Reciter'),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(18),
                              onTap: () => pickReciter(context),
                              child: ReciterAvatar(name, size: 38),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            properName(name),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: SK.t(9, c: SK.text2),
                          ),
                          const SizedBox(height: 5),
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            constraints: const BoxConstraints.tightFor(
                              width: 42,
                              height: 42,
                            ),
                            tooltip: r.playing
                                ? L10n.tr('إيقاف مؤقت', 'Pause')
                                : widget.label,
                            onPressed: r.playing
                                ? r.togglePause
                                : widget.onPlay,
                            icon: Ico(
                              r.playing ? 'pause' : 'play',
                              size: 19,
                              color: SK.candle,
                            ),
                          ),
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            constraints: const BoxConstraints.tightFor(
                              width: 42,
                              height: 34,
                            ),
                            tooltip: L10n.tr('الآية التالية', 'Next ayah'),
                            onPressed: r.playing ? () => r.skip(1) : null,
                            icon: Ico('next', size: 17, color: SK.text2),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class ReaderPlayerBar extends StatefulWidget {
  const ReaderPlayerBar({
    super.key,
    required this.onPlay,
    required this.label,
    this.onClose,
    this.place,
  });

  /// The ayah in view, where a repeated passage starts by default.
  final (Surah, int)? Function()? place;
  final VoidCallback onPlay;
  final String label;

  /// When given, an × on the bar stops the audio and puts the bar away
  /// (pausing alone keeps it on screen).
  final VoidCallback? onClose;

  @override
  State<ReaderPlayerBar> createState() => _ReaderPlayerBarState();
}

class _ReaderPlayerBarState extends State<ReaderPlayerBar> {
  double? _dragProgress;

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.paddingOf(context).bottom;
    return ListenableBuilder(
      listenable: Listenable.merge([Recitation.I, Settings.I]),
      builder: (_, _) {
        final r = Recitation.I;
        final c = r.current;
        final rec = reciterById(r.playing ? r.reciterId : Settings.I.reciter);
        final (name, style) = splitReciter(rec.name);
        double progressAt(Duration pos) =>
            _dragProgress ??
            (r.duration.inMilliseconds > 0
                ? (pos.inMilliseconds / r.duration.inMilliseconds).clamp(
                    0.0,
                    1.0,
                  )
                : 0.0);
        // Only this subtree rebuilds on each position tick.
        Widget onTick(Widget Function(Duration pos, double progress) b) =>
            RepaintBoundary(
              child: ValueListenableBuilder<Duration>(
                valueListenable: r.tick,
                builder: (_, pos, _) => b(pos, progressAt(pos)),
              ),
            );
        final sp = r.speed == r.speed.roundToDouble()
            ? '${r.speed.toInt()}'
            : '${r.speed}';
        Widget ctl(
          String icon,
          String tip,
          VoidCallback? onTap, {
          Color? color,
          double size = 22,
        }) => IconButton(
          tooltip: tip,
          onPressed: onTap,
          icon: Ico(
            icon,
            size: size,
            color: onTap == null
                ? SK.text3.withValues(alpha: 0.4)
                : (color ?? SK.pearl),
          ),
        );
        // underlined text tags (no pills): reciter · repeat · speed · timer
        Widget tag(
          String? icon,
          String text,
          VoidCallback onTap, {
          bool on = false,
          String? tip,
        }) => Semantics(
          label: tip == text ? null : tip,
          child: PressScale(
            scale: 0.93,
            onTap: onTap,
            child: Container(
              padding: const EdgeInsets.fromLTRB(4, 8, 4, 5),
              decoration: BoxDecoration(
                border: Border(
                  bottom: BorderSide(
                    color: on ? SK.candle : SK.glassBorder,
                    width: on ? 1.6 : 1,
                  ),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (icon != null) ...[
                    Ico(icon, size: 13, color: on ? SK.candle : SK.text2),
                    const SizedBox(width: 4),
                  ],
                  Text(
                    text,
                    textDirection: icon == null ? TextDirection.ltr : null,
                    style: SK.t(
                      11.5,
                      w: on ? FontWeight.w700 : FontWeight.w500,
                      c: on ? SK.candle : SK.text2,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
        final dark = SK.isDark;
        return Container(
          padding: EdgeInsets.fromLTRB(14, 18, 14, 12 + bottom),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                SK.bg.withValues(alpha: 0),
                SK.bg.withValues(alpha: dark ? 0.34 : 0.26),
              ],
              stops: const [0, 0.85],
            ),
          ),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(28),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: dark ? 0.38 : 0.11),
                  blurRadius: 26,
                  offset: const Offset(0, 10),
                ),
                BoxShadow(
                  color: Tone.sage.withValues(alpha: dark ? 0.12 : 0.08),
                  blurRadius: 16,
                  offset: const Offset(0, 2),
                ),
                if (!dark)
                  BoxShadow(
                    color: Colors.white.withValues(alpha: 0.72),
                    blurRadius: 4,
                    offset: const Offset(0, -1),
                  ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(28),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 26, sigmaY: 26),
                child: CustomPaint(
                  foregroundPainter: LiquidRimPainter(
                    radius: 28,
                    dark: dark,
                    accent: true,
                  ),
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(28),
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: dark
                            ? [
                                Tone.coal.withValues(alpha: 0.70),
                                Tone.obsidian.withValues(alpha: 0.80),
                                Tone.coal.withValues(alpha: 0.66),
                              ]
                            : [
                                Colors.white.withValues(alpha: 0.72),
                                Tone.pearl.withValues(alpha: 0.62),
                                Tone.frost.withValues(alpha: 0.56),
                              ],
                        stops: const [0.0, 0.55, 1.0],
                      ),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // progress hairline across the top of the dock
                        ClipRRect(
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(28),
                          ),
                          child: SizedBox(
                            height: 2.5,
                            child: onTick(
                              (_, progress) => Align(
                                alignment: AlignmentDirectional.centerStart,
                                child: AnimatedFractionallySizedBox(
                                  duration: const Duration(milliseconds: 400),
                                  widthFactor: progress.clamp(0.0, 1.0),
                                  child: Container(
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        colors: [SK.candle, SK.lilac],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        // T-37 «منبر التلاوة»: the reciter's niche, his name,
                        // and play as a candle diamond — no Sakina-style
                        // centred transport row.
                        Padding(
                          padding: const EdgeInsets.fromLTRB(12, 10, 10, 4),
                          child: Row(
                            children: [
                              Expanded(
                                child: Semantics(
                                  button: true,
                                  child: InkWell(
                                    borderRadius: BorderRadius.circular(14),
                                    onTap: () => pickReciter(context),
                                    child: Row(
                                      children: [
                                        ReciterAvatar(name, size: 36),
                                        const SizedBox(width: 10),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Text(
                                                properName(name),
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: SK.t(
                                                  13.5,
                                                  w: FontWeight.w600,
                                                ),
                                              ),
                                              Text(
                                                r.echoing
                                                    ? L10n.tr(
                                                        'دورك، ردّد الآية',
                                                        'Your turn: say it back',
                                                      )
                                                    : c == null
                                                    ? '${widget.label}${style == null ? '' : ' · $style'}'
                                                    : L10n.tr(
                                                        'الآية ${arabicDigits(c.$2)} — ${arabicDigits(r.index + 1)} من ${arabicDigits(r.queue.length)}',
                                                        'Ayah ${c.$2} — ${r.index + 1} of ${r.queue.length}',
                                                      ),
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: SK.t(
                                                  11,
                                                  c: c == null
                                                      ? SK.text3
                                                      : SK.candle,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                              if (widget.onClose != null)
                                Semantics(
                                  label: L10n.tr(
                                    'إغلاق المشغّل',
                                    'Close the player',
                                  ),
                                  child: PressScale(
                                    scale: 0.9,
                                    onTap: () {
                                      Haptics.selectionClick();
                                      if (r.playing) r.stop();
                                      widget.onClose!();
                                    },
                                    child: ExcludeSemantics(
                                      child: Container(
                                        width: 34,
                                        height: 34,
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          color: SK.surfaceSoft,
                                          border: Border.all(
                                            color: SK.glassBorder,
                                          ),
                                        ),
                                        child: Center(
                                          child: Ico(
                                            'close',
                                            size: 15,
                                            color: SK.text2,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              const SizedBox(width: 8),
                              Semantics(
                                label: r.playing
                                    ? L10n.tr('إيقاف', 'Stop')
                                    : L10n.tr('تشغيل', 'Play'),
                                child: PressScale(
                                  scale: 0.92,
                                  onTap: r.playing ? r.stop : widget.onPlay,
                                  child: SizedBox(
                                    width: 58,
                                    height: 58,
                                    child: Center(
                                      child: Transform.rotate(
                                        angle: math.pi / 4,
                                        child: AnimatedContainer(
                                          duration: const Duration(
                                            milliseconds: 260,
                                          ),
                                          width: 40,
                                          height: 40,
                                          decoration: BoxDecoration(
                                            borderRadius: BorderRadius.circular(
                                              9,
                                            ),
                                            gradient: LinearGradient(
                                              begin: Alignment.topLeft,
                                              end: Alignment.bottomRight,
                                              colors: dark
                                                  ? [
                                                      Tone.mist,
                                                      SK.candle,
                                                      SK.lilacDeep,
                                                    ]
                                                  : [
                                                      Tone.sageDim,
                                                      SK.lilac,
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
                                                  alpha: r.playing ? 0.5 : 0.25,
                                                ),
                                                blurRadius: r.playing ? 22 : 12,
                                              ),
                                            ],
                                          ),
                                          child: Transform.rotate(
                                            angle: -math.pi / 4,
                                            child: Center(
                                              child: Ico(
                                                r.playing ? 'pause' : 'play',
                                                size: 19,
                                                color: SK.ink,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (r.playing && r.duration.inMilliseconds > 0)
                          Padding(
                            padding: const EdgeInsets.fromLTRB(12, 0, 12, 4),
                            child: onTick(
                              (pos, progress) => Row(
                                children: [
                                  Text(
                                    _formatAudioTime(pos),
                                    textDirection: TextDirection.ltr,
                                    style: SK.t(9.5, c: SK.text3),
                                  ),
                                  Expanded(
                                    child: SliderTheme(
                                      data: SliderTheme.of(context).copyWith(
                                        trackHeight: 2.5,
                                        thumbShape: const RoundSliderThumbShape(
                                          enabledThumbRadius: 5,
                                        ),
                                        overlayShape:
                                            const RoundSliderOverlayShape(
                                              overlayRadius: 10,
                                            ),
                                        activeTrackColor: SK.candle,
                                        inactiveTrackColor: SK.glassBorder,
                                        thumbColor: SK.pearl,
                                        overlayColor: SK.candle.withValues(
                                          alpha: 0.14,
                                        ),
                                      ),
                                      child: Slider(
                                        min: 0,
                                        max: 1000,
                                        value: (progress * 1000).clamp(0, 1000),
                                        onChanged: (v) => setState(
                                          () => _dragProgress = v / 1000,
                                        ),
                                        onChangeEnd: (v) {
                                          setState(() => _dragProgress = null);
                                          unawaited(
                                            r.seek(
                                              Duration(
                                                milliseconds:
                                                    (r.duration.inMilliseconds *
                                                            v /
                                                            1000)
                                                        .round(),
                                              ),
                                            ),
                                          );
                                        },
                                      ),
                                    ),
                                  ),
                                  Text(
                                    _formatAudioTime(r.duration),
                                    textDirection: TextDirection.ltr,
                                    style: SK.t(9.5, c: SK.text3),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(4, 0, 4, 6),
                          child: Row(
                            children: [
                              ctl(
                                'back',
                                L10n.tr('الآية السابقة', 'Previous ayah'),
                                r.playing ? () => r.skip(-1) : null,
                                size: 18,
                              ),
                              Expanded(
                                child: Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceEvenly,
                                  children: [
                                    for (final x in [
                                      tag(
                                        'headphones',
                                        L10n.tr('القارئ', 'Reciter'),
                                        () => pickReciter(context),
                                      ),
                                      tag(
                                        'loop',
                                        _repeatLabel(r),
                                        () => showRepeatSheet(
                                          context,
                                          widget.place?.call(),
                                        ),
                                        on: r.repeatAyah || r.loop != null,
                                        tip: L10n.tr('التكرار', 'Repeat'),
                                      ),
                                      tag(
                                        null,
                                        '$sp×',
                                        r.cycleSpeed,
                                        on: r.speed != 1,
                                        tip: L10n.tr('السرعة', 'Speed'),
                                      ),
                                      tag(
                                        'moon',
                                        r.sleepOn
                                            ? (r.sleepMinutes != null
                                                  ? L10n.tr(
                                                      '${arabicDigits(r.sleepMinutes!)}د',
                                                      '${r.sleepMinutes!}m',
                                                    )
                                                  : L10n.tr(
                                                      'آخر السورة',
                                                      'End of surah',
                                                    ))
                                            : L10n.tr('مؤقّت', 'Timer'),
                                        () => showSleepSheet(context),
                                        on: r.sleepOn,
                                        tip: L10n.tr(
                                          'مؤقّت النوم',
                                          'Sleep timer',
                                        ),
                                      ),
                                    ])
                                      Flexible(
                                        child: FittedBox(
                                          fit: BoxFit.scaleDown,
                                          child: x,
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                              ctl(
                                'fwd',
                                L10n.tr('الآية الجاية', 'Next ayah'),
                                r.playing ? () => r.skip(1) : null,
                                size: 18,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// «كرّر», «الآية», or the round of the repeated passage: «٢ من ٥».
String _repeatLabel(Recitation r) {
  final l = r.loop;
  if (r.repeatAyah) return L10n.tr('الآية', 'Ayah');
  if (l == null) return L10n.tr('كرّر', 'Repeat');
  return l.times == 0
      ? L10n.tr('المرة ${uiDigits(r.round)}', 'Round ${r.round}')
      : L10n.tr(
          '${uiDigits(r.round)} من ${uiDigits(l.times)}',
          '${r.round} of ${l.times}',
        );
}

String _formatAudioTime(Duration value) {
  final seconds = value.inSeconds;
  final minutes = seconds ~/ 60;
  return '$minutes:${(seconds % 60).toString().padLeft(2, '0')}';
}

/// "عبد الباسط عبد الصمد · مرتل" → ("عبد الباسط عبد الصمد", "مرتل").
(String, String?) splitReciter(String n) {
  final i = n.indexOf(' · ');
  return i < 0 ? (n, null) : (n.substring(0, i), n.substring(i + 3));
}

/// A calm monogram for a reciter (first letters of the first two names), in lilac on plum.
class ReciterAvatar extends StatelessWidget {
  const ReciterAvatar(this.name, {super.key, this.size = 40, this.on = false});
  final String name;
  final double size;
  final bool on;
  @override
  Widget build(BuildContext context) {
    final words = properName(name)
        .split(' ')
        .where((x) => x.isNotEmpty)
        .toList();
    // Family name's first letter: العفاسي → ع, عبد الصمد → ص, الحصري → ح.
    var fam = words.isEmpty ? name : words.last;
    if (fam.startsWith('ال') && fam.length > 2) fam = fam.substring(2);
    if (fam.startsWith('al-') && fam.length > 3) {
      fam = fam.substring(3).toUpperCase();
    }
    final m = fam.characters.first;
    // T-37: a small mihrab niche (not a Sakina-style monogram circle)
    return SizedBox(
      width: size * 0.84,
      height: size,
      child: CustomPaint(
        painter: _ReciterNichePainter(on),
        child: Padding(
          padding: EdgeInsets.only(top: size * 0.22),
          child: Center(
            child: Text(
              m,
              style: TextStyle(
                fontFamily: SK.dhikr,
                fontFamilyFallback: const [SK.naskh],
                fontSize: size * 0.44,
                height: 1.1,
                color: on ? SK.ink : SK.lilacSoft,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ReciterNichePainter extends CustomPainter {
  const _ReciterNichePainter(this.on);
  final bool on;
  @override
  void paint(Canvas canvas, Size s) {
    final w = s.width, h = s.height;
    final shoulder = h * 0.42;
    final path = Path()
      ..moveTo(0, h)
      ..lineTo(0, shoulder)
      ..quadraticBezierTo(0, h * 0.12, w / 2, 0)
      ..quadraticBezierTo(w, h * 0.12, w, shoulder)
      ..lineTo(w, h)
      ..close();
    canvas.drawPath(
      path,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: on ? [SK.candle, SK.lilacDeep] : [SK.plum, SK.bg],
        ).createShader(Offset.zero & s),
    );
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = on ? SK.candle : SK.lilac.withValues(alpha: 0.35),
    );
    // sill hairline
    canvas.drawLine(
      Offset(w * 0.18, h - 3),
      Offset(w * 0.82, h - 3),
      Paint()
        ..strokeWidth = 1
        ..color = (on ? SK.ink : SK.lilac).withValues(alpha: 0.35),
    );
  }

  @override
  bool shouldRepaint(_ReciterNichePainter o) => o.on != on;
}

/// T-36: warns in the surah's place when the chosen reciter never recorded it;
/// playback with his voice is blocked (see [Recitation.start]). Tap to switch reciter.
class ReciterGapBanner extends StatelessWidget {
  const ReciterGapBanner({
    super.key,
    required this.surahs,
    required this.nameOf,
  });
  final Iterable<int> surahs;
  final String Function(int) nameOf;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Settings.I,
    builder: (context, _) {
      final r = reciterById(Settings.I.reciter);
      final missing = surahs.where((n) => !r.has(n)).toSet().toList()..sort();
      if (missing.isEmpty) return const SizedBox.shrink();
      final names = missing.map(nameOf).join(L10n.isEn ? ', ' : '، ');
      final (who, _) = splitReciter(r.name);
      return Semantics(
        button: true,
        child: GestureDetector(
          onTap: () => pickReciter(context, surah: missing.first),
          child: Container(
            padding: const EdgeInsets.fromLTRB(12, 9, 12, 9),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              color: const Color(0xE6161A1E),
              border: Border.all(color: SK.candle.withValues(alpha: 0.7)),
            ),
            child: Row(
              children: [
                Ico('info', size: 18, color: SK.candle),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    L10n.tr(
                      '$who مقرأش سورة $names، فمش هتشتغل بصوته. دوس هنا واختار قارئ تاني.',
                      '${properName(who)} has no recording of $names, so it won\'t play in his voice. Tap to choose another reciter.',
                    ),
                    style: SK.t(12, c: SK.pearl, h: 1.45),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}

/// Reciter picker built for a growing list: search, murattal/mujawwad filter, monograms,
/// and switching reciter mid-recitation continues from the same ayah.
Future<void> pickReciter(
  BuildContext context, {
  int? surah,
}) => showModalBottomSheet(
  context: context,
  backgroundColor: Colors.transparent,
  isScrollControlled: true,
  builder: (ctx) {
    var q = '';
    var f = 0; // 0 all, 1 murattal, 2 mujawwad
    var sort = Settings.I.reciterSort; // famous | alpha
    final forSurah =
        surah ?? Recitation.I.current?.$1 ?? Recitation.I.viewingSurah;
    final filters = [
      L10n.tr('الكل', 'All'),
      L10n.tr('مرتل', 'Murattal'),
      L10n.tr('مجوّد', 'Mujawwad'),
    ];
    return StatefulBuilder(
      builder: (ctx, set) {
        final list = reciters.where((r) {
          final (n, st) = splitReciter(r.name);
          final latin = '${properName(n)} ${properName(r.origin)}'
              .toLowerCase();
          if (q.isNotEmpty &&
              !n.contains(q) &&
              !r.origin.contains(q) &&
              !latin.contains(q.toLowerCase())) {
            return false;
          }
          if (f == 1 && st == 'مجوّد') return false;
          if (f == 2 && st != 'مجوّد') return false;
          return true;
        }).toList();
        if (sort == 'alpha') {
          list.sort((a, b) => properName(a.name).compareTo(properName(b.name)));
        }
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.72,
          maxChildSize: 0.92,
          builder: (_, sc) => Sheet(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 20),
            child: Expanded(
              child: ListView(
                controller: sc,
                padding: EdgeInsets.zero,
                children: [
                  // T-37 «مجلس القرّاء»: centred heading, a hairline search
                  // line, an underlined filter rail and a grid of niches.
                  Center(
                    child: Text(
                      L10n.tr('مجلس القرّاء', 'The reciters\' hall'),
                      style: SK.t(21, w: FontWeight.w300),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Center(
                    child: Text(
                      L10n.tr(
                        '${arabicDigits(reciters.length)} صوت · اختار مين يقرا لك',
                        '${reciters.length} voices · pick who recites for you',
                      ),
                      style: SK.t(12, c: SK.text3),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Container(
                    decoration: BoxDecoration(
                      border: Border(
                        bottom: BorderSide(
                          color: SK.candle.withValues(alpha: 0.45),
                        ),
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: TextField(
                            onChanged: (v) => set(() => q = v.trim()),
                            style: SK.t(15),
                            decoration: InputDecoration(
                              border: InputBorder.none,
                              isDense: true,
                              contentPadding: const EdgeInsets.symmetric(
                                vertical: 10,
                              ),
                              hintText: L10n.tr(
                                'دوّر على صوت تحبه…',
                                'Find a voice you love…',
                              ),
                              hintStyle: SK.t(15, c: SK.text3),
                            ),
                          ),
                        ),
                        Ico('search', size: 16, color: SK.candle),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      for (var i = 0; i < filters.length; i++)
                        Semantics(
                          button: true,
                          selected: f == i,
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () {
                              Haptics.selectionClick();
                              set(() => f = i);
                            },
                            child: Padding(
                              padding: const EdgeInsetsDirectional.only(
                                end: 18,
                              ),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 6,
                                    ),
                                    child: Text(
                                      filters[i],
                                      style: SK.t(
                                        13.5,
                                        w: f == i
                                            ? FontWeight.w700
                                            : FontWeight.w400,
                                        c: f == i ? SK.candle : SK.text2,
                                      ),
                                    ),
                                  ),
                                  AnimatedContainer(
                                    duration: const Duration(milliseconds: 220),
                                    width: f == i ? 22 : 0,
                                    height: 2,
                                    color: SK.candle,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      const Spacer(),
                      Semantics(
                        button: true,
                        label: L10n.tr('الترتيب', 'Sort'),
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () {
                            Haptics.selectionClick();
                            set(
                              () =>
                                  sort = sort == 'famous' ? 'alpha' : 'famous',
                            );
                            Settings.I.reciterSort = sort;
                            Settings.I.save();
                          },
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 6),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Ico('sliders', size: 13, color: SK.text3),
                                const SizedBox(width: 4),
                                Text(
                                  sort == 'famous'
                                      ? L10n.tr(
                                          'الأشهر أولاً',
                                          'Most famous first',
                                        )
                                      : L10n.tr('أبجدي أ-ي', 'Alphabetical'),
                                  style: SK.t(11.5, c: SK.text3),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  for (var i = 0; i < list.length; i += 2)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: IntrinsicHeight(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            for (final j in [i, i + 1]) ...[
                              if (j == i + 1) const SizedBox(width: 10),
                              Expanded(
                                child: j < list.length
                                    ? _ReciterSeat(
                                        r: list[j],
                                        forSurah: forSurah,
                                        onTap: () {
                                          final r = list[j];
                                          Settings.I.reciter = r.id;
                                          Settings.I.save();
                                          final rc = Recitation.I;
                                          if (rc.playing &&
                                              rc.reciterId != r.id) {
                                            rc.start(
                                              rc.queue,
                                              r.id,
                                              from: rc.index,
                                              loop: rc.loop,
                                            );
                                          }
                                          Navigator.pop(ctx);
                                        },
                                      )
                                    : const SizedBox(),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  if (list.isEmpty)
                    Padding(
                      padding: const EdgeInsets.all(24),
                      child: Center(
                        child: Text(
                          L10n.tr(
                            'مالقيناش قارئ بالاسم ده',
                            'No reciter by that name',
                          ),
                          style: SK.t(14, c: SK.text3),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  },
);

/// T-37: one reciter as a seat in «مجلس القرّاء» — a pointed niche with
/// his mark, name, style and recording coverage; the chosen one glows candle.
class _ReciterSeat extends StatelessWidget {
  const _ReciterSeat({
    required this.r,
    required this.forSurah,
    required this.onTap,
  });
  final Reciter r;
  final int? forSurah;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final on = Settings.I.reciter == r.id;
    final (n, st) = splitReciter(r.name);
    final gap = forSurah != null && !r.has(forSurah!);
    return Semantics(
      selected: on,
      child: PressScale(
        scale: 0.96,
        onTap: onTap,
        child: CustomPaint(
          painter: _SeatPainter(on),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(10, 22, 10, 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ReciterAvatar(n, size: 34, on: on),
                const SizedBox(height: 8),
                Text(
                  properName(n),
                  maxLines: 2,
                  textAlign: TextAlign.center,
                  overflow: TextOverflow.ellipsis,
                  style: SK.t(
                    13.5,
                    w: on ? FontWeight.w700 : FontWeight.w500,
                    c: on ? SK.candle : SK.pearl,
                  ),
                ),
                if (st != null)
                  Text(properName(st), style: SK.t(11, c: SK.text3)),
                const SizedBox(height: 4),
                if (gap)
                  Text(
                    L10n.tr('⚠ مقرأش السورة دي', '⚠ Not this surah'),
                    textAlign: TextAlign.center,
                    style: SK.t(10.5, c: SK.candle),
                  )
                else if (r.surahCount < 114)
                  Text(
                    L10n.tr(
                      '${uiDigits(r.surahCount)} سورة من ١١٤',
                      '${r.surahCount} of 114 surahs',
                    ),
                    style: SK.t(10.5, c: SK.text3),
                  ),
                // T-44: say when a reciter can only play the whole surah
                if (!gap && !r.byAyah)
                  Text(
                    L10n.tr('بالسورة كاملة', 'Whole surah only'),
                    style: SK.t(10, c: SK.text3),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SeatPainter extends CustomPainter {
  const _SeatPainter(this.on);
  final bool on;
  @override
  void paint(Canvas canvas, Size s) {
    final w = s.width, h = s.height;
    const r = 14.0, rise = 18.0;
    final path = Path()
      ..moveTo(0, h - r)
      ..lineTo(0, rise + 8)
      ..cubicTo(0, rise * 0.4, w * 0.3, rise * 0.15, w / 2, 0)
      ..cubicTo(w * 0.7, rise * 0.15, w, rise * 0.4, w, rise + 8)
      ..lineTo(w, h - r)
      ..quadraticBezierTo(w, h, w - r, h)
      ..lineTo(r, h)
      ..quadraticBezierTo(0, h, 0, h - r)
      ..close();
    canvas.drawPath(
      path,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: on
              ? [
                  SK.candle.withValues(alpha: 0.20),
                  SK.bg.withValues(alpha: 0.4),
                ]
              : [
                  Tone.obsidian.withValues(alpha: 0.84),
                  SK.bg.withValues(alpha: 0.72),
                ],
        ).createShader(Offset.zero & s),
    );
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = on ? 1.4 : 1
        ..color = on
            ? SK.candle.withValues(alpha: 0.85)
            : Tone.smoke.withValues(alpha: 0.6),
    );
  }

  @override
  bool shouldRepaint(_SeatPainter o) => o.on != on;
}
