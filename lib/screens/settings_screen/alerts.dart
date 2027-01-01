part of '../settings_screen.dart';

/// Adhan & iqama per prayer, reminders, voices: the depth of AlMosaly's alert settings, organised.
class AlertsSettings extends StatefulWidget {
  const AlertsSettings({super.key, this.focus});

  /// T-72: the part to scroll to on opening (the settings search):
  /// adhan · volume · silence · reminders · dhikr · salawat · quiet ·
  /// updates · help.
  final String? focus;

  @override
  State<AlertsSettings> createState() => _AlertsSettingsState();
}

class _AlertsSettingsState extends State<AlertsSettings> {
  String open = 'fajr';

  /// T-72: one key per part [AlertsSettings.focus] can name
  final _parts = {
    for (final k in const [
      'adhan',
      'volume',
      'silence',
      'reminders',
      'dhikr',
      'salawat',
      'quiet',
      'updates',
      'help',
    ])
      k: GlobalKey(),
  };

  @override
  void initState() {
    super.initState();
    final at = _parts[widget.focus];
    if (at != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final c = at.currentContext;
        if (c != null && c.mounted) {
          Scrollable.ensureVisible(
            c,
            duration: const Duration(milliseconds: 420),
            curve: Curves.easeOutCubic,
            alignment: 0.08,
          );
        }
      });
    }
    Notify.resumeTick.addListener(_onResume);
  }

  @override
  void dispose() {
    Notify.resumeTick.removeListener(_onResume);
    super.dispose();
  }

  void _onResume() {
    if (mounted) setState(() {});
  }

  static const _five = [
    Prayer.fajr,
    Prayer.dhuhr,
    Prayer.asr,
    Prayer.maghrib,
    Prayer.isha,
  ];
  String get _sel => open.isEmpty ? 'fajr' : open;

  /// (name, what it does, icon) per alert mode, quietest first.
  static List<(String, String, String)> get _modes => [
    (
      L10n.tr('صامت', 'Silent'),
      L10n.tr('المعاد قدامك بس، من غير صوت', 'Just the time, no sound'),
      'circle',
    ),
    (
      L10n.tr('نغمة', 'Tone'),
      L10n.tr('نغمة قصيرة تلفت نظرك', 'A short tone to catch you'),
      'bell',
    ),
    (
      L10n.tr('أذان قصير', 'Short adhan'),
      L10n.tr('التكبير والشهادتين', 'The takbir and the two testimonies'),
      'sound',
    ),
    (
      L10n.tr('أذان كامل', 'Full adhan'),
      L10n.tr(
        'الأذان كله بصوت المؤذن اللي تختاره',
        'The whole adhan, in your muezzin’s voice',
      ),
      'mihrab',
    ),
  ];

  /// One rung of the «how loud» ladder: bars that grow with the mode.
  // T-37: a numbered diamond step (no trailing icon list).
  Widget _fixStep(
    int n,
    String icon,
    String title,
    String sub,
    VoidCallback onTap, {
    bool last = false,
  }) => Semantics(
    button: true,
    child: InkWell(
      onTap: () {
        Haptics.selectionClick();
        onTap();
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          children: [
            SizedBox(
              width: 34,
              height: 34,
              child: Center(
                child: Transform.rotate(
                  angle: 0.785398,
                  child: Container(
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(5),
                      border: Border.all(
                        color: SK.candle.withValues(alpha: 0.6),
                      ),
                    ),
                    child: Transform.rotate(
                      angle: -0.785398,
                      child: Center(
                        child: Text(
                          uiDigits(n),
                          style: SK.t(12, c: SK.candle, w: FontWeight.w600),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: SK.t(15)),
                  Text(sub, style: SK.t(11.5, c: SK.text3)),
                ],
              ),
            ),
            Ico(icon, size: 17, color: SK.lilac.withValues(alpha: 0.7)),
          ],
        ),
      ),
    ),
  );

  Widget _textLink(String label, VoidCallback onTap) => Semantics(
    button: true,
    child: InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: SK
              .t(12.5, c: SK.lilacSoft)
              .copyWith(
                decoration: TextDecoration.underline,
                decorationColor: SK.lilac.withValues(alpha: 0.5),
              ),
        ),
      ),
    ),
  );

  Widget _rung(int i, bool on, VoidCallback onTap) => Semantics(
    button: true,
    selected: on,
    child: InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () {
        Haptics.selectionClick();
        onTap();
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 7),
        child: Row(
          children: [
            SizedBox(
              width: 28,
              height: 22,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  for (var b = 0; b < 4; b++)
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 220),
                      width: 4,
                      height: 6.0 + b * 5,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(2),
                        color: b <= i
                            ? (on ? SK.candle : SK.lilac.withValues(alpha: 0.5))
                            : SK.lilac.withValues(alpha: 0.12),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _modes[i].$1,
                    style: SK.t(
                      14.5,
                      w: on ? FontWeight.w700 : FontWeight.w400,
                      c: on ? SK.candle : SK.pearl,
                    ),
                  ),
                  Text(_modes[i].$2, style: SK.t(11.5, c: SK.text3)),
                ],
              ),
            ),
            if (on) Ico('check', size: 16, color: SK.candle),
          ],
        ),
      ),
    ),
  );

  /// A minutes ruler: ticks on a hairline, the chosen one a candle diamond.
  /// T-48: «مخصص…» for any duration — opens the shared picker, then saves.
  Future<void> _custom(
    String ar,
    String en,
    int value,
    int min,
    int max,
    ValueChanged<int> on,
  ) async {
    final v = await pickDuration(
      context,
      titleAr: ar,
      titleEn: en,
      initial: value,
      min: min,
      max: max,
    );
    if (v == null || !mounted) return;
    setState(() {
      on(v);
      _apply();
    });
  }

  Widget _customPill(bool isCustom, int value, VoidCallback onTap) =>
      LiquidGlassPill(
        label: isCustom
            ? '${L10n.tr('مخصص', 'Custom')} · ${durationLabel(value)}'
            : L10n.tr('مخصص…', 'Custom…'),
        selected: isCustom,
        fontSize: 12.5,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        onTap: onTap,
      );

  /// A preset row (segment) with a last «مخصص» choice.
  Widget _segCustom(
    List<int> presets,
    String Function(int) label,
    int value,
    ValueChanged<int> on,
    VoidCallback custom,
  ) {
    final i = presets.indexOf(value);
    return _seg(
      [
        for (final m in presets) label(m),
        i < 0 ? durationLabel(value) : L10n.tr('مخصص', 'Custom'),
      ],
      i < 0 ? presets.length : i,
      (k) => k == presets.length ? custom() : on(presets[k]),
    );
  }

  Widget _ruler(
    List<int> mins,
    int value,
    ValueChanged<int> on, {
    VoidCallback? custom,
  }) => Padding(
    padding: const EdgeInsets.only(top: 6, bottom: 4),
    child: Stack(
      alignment: Alignment.topCenter,
      children: [
        Positioned(
          top: 11,
          left: 14,
          right: 14,
          child: Container(height: 1, color: SK.lilac.withValues(alpha: 0.3)),
        ),
        Row(
          children: [
            for (final m in mins)
              Expanded(
                child: Semantics(
                  button: true,
                  selected: m == value,
                  label: m == 0
                      ? L10n.tr('من غير تذكير', 'No reminder')
                      : L10n.tr('${uiDigits(m)} دقيقة', '$m minutes'),
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () {
                      Haptics.selectionClick();
                      on(m);
                    },
                    child: Column(
                      children: [
                        SizedBox(
                          height: 22,
                          child: Center(
                            child: Transform.rotate(
                              angle: 0.785398,
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 200),
                                width: m == value ? 12 : 6,
                                height: m == value ? 12 : 6,
                                color: m == value
                                    ? SK.candle
                                    : SK.lilac.withValues(alpha: 0.55),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          m == 0
                              ? L10n.tr('ولا حاجة', 'None')
                              : L10n.tr('${uiDigits(m)} د', '${m}m'),
                          style: SK.t(
                            11.5,
                            w: m == value ? FontWeight.w700 : FontWeight.w400,
                            c: m == value ? SK.candle : SK.text3,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            if (custom != null)
              Expanded(
                child: Semantics(
                  button: true,
                  selected: !mins.contains(value),
                  label: L10n.tr('مدة مخصصة', 'Custom duration'),
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () {
                      Haptics.selectionClick();
                      custom();
                    },
                    child: Column(
                      children: [
                        SizedBox(
                          height: 22,
                          child: Center(
                            child: Ico(
                              'plus',
                              size: 13,
                              color: mins.contains(value)
                                  ? SK.lilac
                                  : SK.candle,
                            ),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          mins.contains(value)
                              ? L10n.tr('مخصص', 'Custom')
                              : durationLabel(value),
                          style: SK.t(
                            11.5,
                            w: mins.contains(value)
                                ? FontWeight.w400
                                : FontWeight.w700,
                            c: mins.contains(value) ? SK.text3 : SK.candle,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final s = Settings.I;
    return FeaturePage(
      title: L10n.tr('تنبيهات الصلاة', 'Prayer alerts'),
      image: 'assets/bg/isha.jpg',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // T-37 «ساعة الصلوات»: pick a prayer from a row of arches, then
          // tell AWBAH how to call you — a 4-step ladder, a minutes ruler and
          // the iqama — instead of Sakina's per-prayer segmented cards.
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 0, 4, 10),
            child: Text(
              L10n.tr(
                'اختار صلاة، وقول لأوبة تناديك إزاي',
                'Pick a prayer, then tell AWBAH how to call you',
              ),
              style: SK.t(13, c: SK.text2),
            ),
          ),
          Row(
            children: [
              for (final p in _five)
                Expanded(
                  child: Builder(
                    builder: (_) {
                      final a = s.alerts[p.name]!;
                      final on = _sel == p.name;
                      return Semantics(
                        button: true,
                        selected: on,
                        label:
                            '${L10n.prayer(p)}${L10n.sep}${_modes[a.mode].$1}',
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () {
                            Haptics.selectionClick();
                            setState(() => open = p.name);
                          },
                          child: Column(
                            children: [
                              SkyTile(p, on: on, muted: a.mode == 0),
                              const SizedBox(height: 6),
                              Text(
                                L10n.prayer(p),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: SK.t(
                                  12.5,
                                  w: on ? FontWeight.w700 : FontWeight.w400,
                                  c: on ? SK.candle : SK.text2,
                                ),
                              ),
                              Text(
                                a.preMinutes > 0
                                    ? L10n.tr(
                                        'قبلها ${uiDigits(a.preMinutes)}د',
                                        '${a.preMinutes}m early',
                                      )
                                    : _modes[a.mode].$1,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: SK.t(10.5, c: SK.text3),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Builder(
            builder: (_) {
              final p = _five.firstWhere((x) => x.name == _sel);
              final a = s.alerts[p.name]!;
              return Glass(
                radius: 22,
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      L10n.tr(
                        '${prayerNames[p]} — إزاي أوبة تناديك؟',
                        '${L10n.prayer(p)} — how should AWBAH call you?',
                      ),
                      style: SK.t(15.5, w: FontWeight.w600),
                    ),
                    const SizedBox(height: 8),
                    for (var i = 3; i >= 0; i--)
                      _rung(i, a.mode == i, () {
                        setState(() {
                          a.mode = i;
                          _apply();
                        });
                      }),
                    if (a.mode == 3)
                      Semantics(
                        button: true,
                        child: InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => AdhanVoicesScreen(initial: p),
                            ),
                          ).then((_) => mounted ? setState(() {}) : null),
                          child: Padding(
                            padding: const EdgeInsetsDirectional.fromSTEB(
                              40,
                              4,
                              0,
                              8,
                            ),
                            child: Row(
                              children: [
                                Ico('sound', size: 15, color: SK.candle),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    p == Prayer.fajr || s.hasOwnVoice(p)
                                        ? voiceTitle(s.voiceFor(p))
                                        : L10n.tr(
                                            '${voiceTitle(s.voiceFor(p))} · افتراضي',
                                            '${voiceTitle(s.voiceFor(p))} · default',
                                          ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: SK.t(12.5, c: SK.lilac),
                                  ),
                                ),
                                Text(
                                  L10n.tr('غيّر الصوت', 'Change'),
                                  style: SK.t(11.5, c: SK.candle),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    Container(
                      height: 0.7,
                      margin: const EdgeInsets.symmetric(vertical: 8),
                      color: SK.sep,
                    ),
                    Text(
                      L10n.tr('تفكّرك قبلها بـ', 'Remind me before by'),
                      style: SK.t(12.5, c: SK.text3),
                    ),
                    _ruler(
                      [0, 5, 10, 15, 30],
                      a.preMinutes,
                      (m) => setState(() {
                        a.preMinutes = m;
                        _apply();
                      }),
                      custom: () => _custom(
                        'تفكّرك قبل الأذان بـ',
                        'Remind me before the adhan by',
                        a.preMinutes,
                        1,
                        120,
                        (v) => a.preMinutes = v,
                      ),
                    ),
                    _switch(
                      L10n.tr('نداء الإقامة', 'Iqama call'),
                      L10n.tr(
                        'نداء تاني بعد الأذان بـ ${uiDigits(a.iqamaAfter)} دقيقة',
                        'A second call ${a.iqamaAfter} min after the adhan',
                      ),
                      a.iqama,
                      (v) => setState(() {
                        a.iqama = v;
                        _apply();
                      }),
                    ),
                    if (a.iqama)
                      _ruler(
                        [10, 15, 20, 25],
                        a.iqamaAfter,
                        (m) => setState(() {
                          a.iqamaAfter = m;
                          _apply();
                        }),
                        custom: () => _custom(
                          'الإقامة بعد الأذان بـ',
                          'Iqama after the adhan by',
                          a.iqamaAfter,
                          1,
                          90,
                          (v) => a.iqamaAfter = v,
                        ),
                      ),
                  ],
                ),
              );
            },
          ),
          _label(L10n.tr('صوت الأذان', 'Adhan sound'), key: _parts['adhan']),
          _group([
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(
                L10n.tr('أذان الصلوات', 'Prayer adhan'),
                style: SK.t(15),
              ),
              subtitle: Text(s.voicesSummary, style: SK.t(12, c: SK.lilac)),
              trailing: Ico('fwd', size: 16, color: SK.text3),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const AdhanVoicesScreen()),
              ).then((_) => mounted ? setState(() {}) : null),
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(L10n.tr('أذان الفجر', 'Fajr adhan'), style: SK.t(15)),
              subtitle: Text(
                voiceTitle(s.voiceFor(Prayer.fajr)),
                style: SK.t(12, c: SK.lilac),
              ),
              trailing: Ico('fwd', size: 16, color: SK.text3),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const AdhanVoicesScreen(initial: Prayer.fajr),
                ),
              ).then((_) => mounted ? setState(() {}) : null),
            ),
            _switch(
              L10n.tr('الموبايل يهتز وقت الأذان', 'Vibrate with the adhan'),
              L10n.tr(
                'هزّات طويلة وهادية تحسّها على الساعة من غير ما تبصّلها',
                'Long, calm pulses you can recognise on your watch without looking',
              ),
              s.vibrate,
              (v) => setState(() {
                s.vibrate = v;
                _apply();
              }),
            ),
          ]),
          // T-27.3: one sound for the short alerts — before the adhan, the
          // iqama call and «tone» mode. Tapping one plays it.
          _label(L10n.tr('نغمة التنبيهات القصيرة', 'Short alerts sound')),
          _group([
            for (final (key, title, sub) in [
              (
                'system',
                L10n.tr('نغمة موبايلك', 'Your phone’s sound'),
                L10n.tr('زي باقي الإشعارات', 'Like every other notification'),
              ),
              (
                'bell',
                L10n.tr('جرس أوبة', 'AWBAH bell'),
                L10n.tr('ضربة جرس هادية بتطوّل', 'One calm, lingering bell'),
              ),
              (
                'chime',
                L10n.tr('رنّة الفجر', 'Dawn chime'),
                L10n.tr('نغمتين طالعين لفوق', 'Two notes rising'),
              ),
            ])
              Semantics(
                button: true,
                child: InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () async {
                    Haptics.selectionClick();
                    setState(() => s.alertTone = key);
                    _apply();
                    if (key == 'system') {
                      await Notify.preview('pre');
                    } else {
                      await Listen.stop();
                      await QuranRadio.I.stop();
                      await Listen.player.play(
                        AssetSource('sounds/awbah_$key.wav'),
                      );
                    }
                  },
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 58),
                    child: Row(
                      children: [
                        NicheSelect(s.alertTone == key),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                title,
                                style: SK.t(
                                  14.5,
                                  w: s.alertTone == key
                                      ? FontWeight.w600
                                      : FontWeight.w400,
                                ),
                              ),
                              Text(sub, style: SK.t(11.5, c: SK.text3)),
                            ],
                          ),
                        ),
                        Ico('play', size: 14, color: SK.text3),
                      ],
                    ),
                  ),
                ),
              ),
          ]),
          _label(L10n.tr('علو الأذان', 'Adhan volume'), key: _parts['volume']),
          _group([
            _switch(
              L10n.tr(
                'درجة صوت خاصة بالأذان',
                'Separate from the phone\'s volume',
              ),
              s.adhanVolume < 0
                  ? L10n.tr(
                      'دلوقتي بياخد درجة صوت المنبّه بتاع الموبايل',
                      'Currently follows the phone\'s alarm volume',
                    )
                  : L10n.tr(
                      'الأذان هيفضل بالدرجة دي أياً كان صوت الموبايل',
                      'The adhan plays at this level whatever the phone\'s volume',
                    ),
              s.adhanVolume >= 0,
              (v) => setState(() {
                s.adhanVolume = v ? 0.8 : -1;
                _apply();
              }),
            ),
            if (s.adhanVolume >= 0)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  children: [
                    Ico('sound', size: 18, color: SK.text3),
                    Expanded(
                      child: Slider(
                        value: s.adhanVolume.clamp(0.05, 1.0),
                        min: 0.05,
                        divisions: 19,
                        activeColor: SK.candle,
                        inactiveColor: SK.track,
                        label:
                            '${(s.adhanVolume * 100).round()}${L10n.isEn ? '%' : '٪'}',
                        onChanged: (v) => setState(() => s.adhanVolume = v),
                        onChangeEnd: (_) => _apply(),
                      ),
                    ),
                    Text(
                      '${(s.adhanVolume.clamp(0.05, 1.0) * 100).round()}${L10n.isEn ? '%' : '٪'}',
                      style: SK.t(13, c: SK.text2),
                    ),
                  ],
                ),
              ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(
                L10n.tr(
                  'جرّب الأذان بالدرجة دي',
                  'Hear the adhan at this level',
                ),
                style: SK.t(15),
              ),
              subtitle: Text(
                L10n.tr(
                  '٢٠ ثانية، بنفس الطريقة اللي هيجيلك بيها في وقته',
                  '20 seconds, exactly as it will reach you on time',
                ),
                style: SK.t(11.5, c: SK.text3),
              ),
              trailing: Ico('play', size: 20, color: SK.candle),
              onTap: () => AdhanNative.preview(s.adhanVoice, s.adhanVolume),
            ),
            _switch(
              L10n.tr(
                'الأذان يشتغل حتى لو الموبايل صامت',
                'Plays even when the phone is silent',
              ),
              L10n.tr('وحتى في عدم الإزعاج', 'And in Do Not Disturb too'),
              s.adhanLoud,
              (v) => setState(() {
                s.adhanLoud = v;
                _apply();
              }),
            ),
            if (s.adhanLoud)
              FutureBuilder<bool>(
                future: AdhanNative.dndGranted(),
                builder: (_, snap) => snap.data == true
                    ? const SizedBox.shrink()
                    : ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          L10n.tr(
                            'اسمح لأوبة تعدّي وضع عدم الإزعاج',
                            'Let AWBAH pass Do Not Disturb',
                          ),
                          style: SK.t(15),
                        ),
                        subtitle: Text(
                          L10n.tr(
                            'مرة واحدة: فعّل أوبة في الصفحة اللي هتفتح',
                            'Once: turn AWBAH on in the page that opens',
                          ),
                          style: SK.t(11.5, c: SK.text3),
                        ),
                        trailing: Ico('fwd', size: 16, color: SK.lilac),
                        onTap: () async {
                          await AdhanNative.dndAccess();
                          if (mounted) setState(() {});
                        },
                      ),
              ),
          ]),
          // T-58: the owner's ways to silence the adhan while it plays
          _label(
            L10n.tr('تسكيت الأذان وهو شغال', 'Silencing the adhan'),
            key: _parts['silence'],
          ),
          _group([
            for (final w in adhanStopWays)
              _switch(
                w.title(),
                w.hint(),
                w.get(s),
                (v) => setState(() {
                  w.set(s, v);
                  _apply();
                }),
              ),
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(
                adhanStopNote(OS.android),
                style: SK.t(11.5, c: SK.text3),
              ),
            ),
          ]),
          _label(
            L10n.tr('الإشعار الدائم ونمط الصوت', 'Ongoing alert & audio mode'),
          ),
          _group([
            _switch(
              L10n.tr(
                'العدّ للصلاة الجاية في الإشعارات',
                'Next-prayer countdown in notifications',
              ),
              L10n.tr(
                'إشعار هادي ثابت فيه الوقت اللي فاضل على الأذان',
                'A quiet ongoing notification counting down to the adhan',
              ),
              s.ongoingNext,
              (v) => setState(() {
                s.ongoingNext = v;
                _apply();
              }),
            ),
          ]),
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Theme(
              data: Theme.of(context)
                  .copyWith(dividerColor: Colors.transparent),
              child: ExpansionTile(
                tilePadding: const EdgeInsets.symmetric(horizontal: 8),
                iconColor: SK.text3,
                collapsedIconColor: SK.text3,
                title: Text(
                  L10n.tr('إعدادات صوت متقدمة', 'Advanced audio stream'),
                  style: SK.t(13, c: SK.text3),
                ),
                children: [
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(8, 0, 8, 6),
                      child: Text(
                        L10n.tr(
                          'طريقة تشغيل الأذان (غيّرها لو الأذان مابيطلعش صوت)',
                          'Adhan audio mode (change it if the sound doesn\'t play on your phone)',
                        ),
                        style: SK.t(12, c: SK.text3),
                      ),
                    ),
                  ),
                  _seg(
                    [
                      L10n.tr('منبّه', 'Alarm'),
                      L10n.tr('إشعار', 'Notification'),
                      L10n.tr('وسائط', 'Media'),
                    ],
                    s.adhanStream,
                    (i) => setState(() {
                      s.adhanStream = i;
                      _apply();
                    }),
                  ),
                ],
              ),
            ),
          ),
          if (OS.web && WebNotify.supported) ...[
            _label(L10n.tr('إشعارات المتصفح', 'Browser notifications')),
            _group([
              _switch(
                L10n.tr(
                  'الأذان والتذكير في المتصفح',
                  'Adhan & reminders in the browser',
                ),
                WebNotify.permission == 'denied'
                    ? L10n.tr(
                        'المتصفح رافض الإذن — فعّله من إعدادات الموقع',
                        'Blocked by the browser — allow it in the site settings',
                      )
                    : L10n.tr(
                        'بيوصلك طول ما تبويب أوبة مفتوح',
                        'Arrives while an AWBAH tab is open',
                      ),
                WebNotify.permission == 'granted',
                (v) async {
                  if (v && await WebNotify.request()) {
                    await Notify.rescheduleAll();
                  }
                  if (mounted) setState(() {});
                },
              ),
            ]),
          ],
          _label(
            L10n.tr(
              'تذكيرات الأذكار والمناسبات',
              'Adhkar & occasion reminders',
            ),
            key: _parts['reminders'],
          ),
          _group([
            _switch(
              L10n.tr('أذكار الصباح', 'Morning adhkar'),
              L10n.tr(
                'بعد الفجر بحوالي ٢٥ دقيقة · بتختفي لو قريتها',
                'About 25 min after Fajr · disappears once read',
              ),
              s.morningReminder,
              (v) => setState(() {
                s.morningReminder = v;
                _apply();
              }),
            ),
            _switch(
              L10n.tr('أذكار المساء', 'Evening adhkar'),
              L10n.tr(
                'نص ساعة بعد العصر · مابتجيش لو قريتها',
                'Half an hour after Asr · disappears once read',
              ),
              s.eveningReminder,
              (v) => setState(() {
                s.eveningReminder = v;
                _apply();
              }),
            ),
            _switch(
              L10n.tr('سورة الكهف', 'Surat Al-Kahf'),
              L10n.tr(
                'يوم الجمعة، ساعتين قبل الصلاة',
                'Friday, two hours before the prayer',
              ),
              s.kahfReminder,
              (v) => setState(() {
                s.kahfReminder = v;
                _apply();
              }),
            ),
            _switch(
              L10n.tr('آخر ساعة في يوم الجمعة', 'The last hour of Friday'),
              L10n.tr(
                'ساعة الإجابة، قبل المغرب',
                'Before Maghrib, the hour of answered du\'a',
              ),
              s.fridayHour,
              (v) => setState(() {
                s.fridayHour = v;
                _apply();
              }),
            ),
            _switch(
              L10n.tr('وِرد الختمة', 'Khatma portion'),
              L10n.tr(
                'بعد العشاء، لو ورد النهارده لسه ناقص',
                'After Isha, if today\'s portion isn\'t done yet',
              ),
              s.wirdReminder,
              (v) => setState(() {
                s.wirdReminder = v;
                _apply();
              }),
            ),
            // T-86: always on by the owner's choice; only its rhythm is chosen
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    L10n.tr('محاسبة النفس', 'Nightly self-reflection'),
                    style: SK.t(15),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    L10n.tr(
                      'بعد العشاء، وتتكرر لحد ما تخلّصها',
                      'After Isha, repeating until you finish it',
                    ),
                    style: SK.t(11.5, c: SK.text3),
                  ),
                  const SizedBox(height: 10),
                  _seg(
                    [
                      for (final m in Muhasabah.intervals)
                        Notify.formatDhikrInterval(m),
                    ],
                    Muhasabah.intervals.indexOf(s.reflectEvery).clamp(0, 2),
                    (i) => setState(() {
                      s.reflectEvery = Muhasabah.intervals[i];
                      _apply();
                    }),
                  ),
                ],
              ),
            ),
            _switch(
              L10n.tr('المناسبات', 'Occasions'),
              L10n.tr(
                'رمضان وعرفة وعاشوراء والعيد والأيام البيض',
                'Arafah, Ashura, Ramadan, Eid, the White Days',
              ),
              s.occasionReminder,
              (v) => setState(() {
                s.occasionReminder = v;
                _apply();
              }),
            ),
            _switch(
              L10n.tr(
                'أعياد غير المسلمين في بلدك',
                'Non-Muslim feasts near you',
              ),
              L10n.tr(
                'اللي ينصّ عليه الدين فيها، ليلة العيد ويومه',
                'What the religion says about them, the night before and on the day',
              ),
              s.feastNotes,
              (v) => setState(() {
                s.feastNotes = v;
                _apply();
              }),
            ),
            _switch(
              L10n.tr('قيام الليل', 'Night prayer'),
              L10n.tr(
                'تنبيه أول ما يبدأ الثلث الأخير من الليل',
                'As the last third of the night begins',
              ),
              s.nightReminder,
              (v) => setState(() {
                s.nightReminder = v;
                _apply();
              }),
            ),
            _switch(
              L10n.tr('الكسوف والخسوف', 'Eclipses'),
              L10n.tr(
                'تنبيه قبلها بيوم ووقت بدايتها لو ظاهرة في مدينتك',
                'A day before, and when it starts if visible in your city',
              ),
              s.eclipseReminder,
              (v) => setState(() {
                s.eclipseReminder = v;
                _apply();
              }),
            ),
          ]),
          // T-11: a short dhikr every so often — notification by default, floating pill on Android if chosen
          _label(
            L10n.tr('ذكر على مدار اليوم', 'Dhikr through the day'),
            key: _parts['dhikr'],
          ),
          _group([
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    L10n.tr(
                      'ذكّرني بذكر قصير كل',
                      'Remind me of a short dhikr every',
                    ),
                    style: SK.t(15),
                  ),
                  Text(
                    L10n.tr(
                      'من بعد الفجر لحد ساعات الهدوء، وبعيد عن الأذان',
                      'From after Fajr until quiet hours, away from the adhan',
                    ),
                    style: SK.t(11.5, c: SK.text3),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final m in Settings.dhikrIntervals)
                        LiquidGlassPill(
                          label: Notify.formatDhikrInterval(m),
                          selected: s.effectiveDhikrEvery == m,
                          fontSize: 12.5,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 7,
                          ),
                          onTap: () => setState(() {
                            s.setSyncedDhikrEvery(m);
                            _apply();
                          }),
                        ),
                      _customPill(
                        !Settings.dhikrIntervals.contains(
                          s.effectiveDhikrEvery,
                        ),
                        s.effectiveDhikrEvery,
                        () => _custom(
                          'ذكّرني بذكر كل',
                          'Remind me of dhikr every',
                          s.effectiveDhikrEvery == 0
                              ? 30
                              : s.effectiveDhikrEvery,
                          1,
                          Settings.maxEvery,
                          s.setSyncedDhikrEvery,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            if (s.effectiveDhikrEvery > 0)
              _switch(
                L10n.tr(
                  '«نسمة ذكر» على جنب الشاشة بدل الإشعار',
                  '«Dhikr breeze» at the screen edge instead of a notification',
                ),
                OS.android
                    ? L10n.tr(
                        'تظهر ثواني فوق أي تطبيق وتختفي لوحدها · محتاجة إذن «الظهور فوق التطبيقات»',
                        'Shows for a few seconds over any app, then fades · needs "Display over other apps"',
                      )
                    : L10n.tr(
                        'تظهر ثواني على جنب الشاشة أثناء استخدام التطبيق وتختفي لوحدها',
                        'Slides gently at the screen edge for a few seconds then fades',
                      ),
                s.dhikrFloat,
                (v) async {
                  setState(() {
                    s.dhikrFloat = v;
                    _apply();
                  });
                  if (OS.android && v && !await AdhanNative.canDrawOverlays()) {
                    await AdhanNative.overlayAccess();
                  }
                },
              ),
            if (OS.android && s.effectiveDhikrEvery > 0 && s.dhikrFloat)
              FutureBuilder<bool>(
                key: ValueKey('alerts_ov_${Notify.resumeTick.value}'),
                future: AdhanNative.canDrawOverlays(),
                builder: (context, snap) => snap.data == false
                    ? Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: GlassButton(
                          L10n.tr(
                            'اسمح لها تظهر فوق التطبيقات (لحد ما تسمح بتوصل كإشعار)',
                            'Allow display over apps (until then it comes as a notification)',
                          ),
                          onTap: () async {
                            await AdhanNative.overlayAccess();
                            _apply();
                            if (mounted) setState(() {});
                          },
                        ),
                      )
                    : const SizedBox.shrink(),
              ),
            if (s.effectiveDhikrEvery > 0 && s.dhikrFloat)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(
                  children: [
                    Expanded(
                      child: GlassButton(
                        // T-39: full look & timing control
                        L10n.tr('خصّص نسمة الذكر', 'Customize the breeze'),
                        onTap: () => showSideDhikrSheet(
                          context,
                          onChanged: () {
                            _apply();
                            if (mounted) setState(() {});
                          },
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: GlassButton(
                        L10n.tr('جرّب دلوقتي', 'Try now'),
                        onTap: () async {
                          if (OS.android &&
                              !await AdhanNative.canDrawOverlays()) {
                            await AdhanNative.overlayAccess();
                            return;
                          }
                          await AdhanNative.sideDhikr(on: true);
                          await AdhanNative.sideDhikrPreview();
                        },
                      ),
                    ),
                  ],
                ),
              ),
          ]),
          // T-42: a separate «الصلاة على النبي ﷺ» reminder with its own voice
          _label(
            L10n.tr('الصلاة على النبي ﷺ', 'Salawat on the Prophet ﷺ'),
            key: _parts['salawat'],
          ),
          _group([
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    L10n.tr(
                      'ذكّرني أصلّي على النبي ﷺ كل',
                      'Remind me to send blessings on the Prophet ﷺ every',
                    ),
                    style: SK.t(15),
                  ),
                  Text(
                    L10n.tr(
                      'تذكير منفصل عن الأذكار، بصيغ صحيحة وفضلها، وبعيد عن الأذان',
                      'Separate from the dhikr reminder, authentic wordings with their virtue, away from the adhan',
                    ),
                    style: SK.t(11.5, c: SK.text3),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final m in Settings.salawatIntervals)
                        LiquidGlassPill(
                          label: Notify.formatDhikrInterval(m),
                          selected: s.salawatEvery == m,
                          fontSize: 12.5,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 7,
                          ),
                          onTap: () => setState(() {
                            s.salawatEvery = m;
                            _apply();
                          }),
                        ),
                      _customPill(
                        !Settings.salawatIntervals.contains(s.salawatEvery),
                        s.salawatEvery,
                        () => _custom(
                          'ذكّرني أصلّي على النبي ﷺ كل',
                          'Remind me to send blessings every',
                          s.salawatEvery == 0 ? 60 : s.salawatEvery,
                          1,
                          Settings.maxEvery,
                          (v) => s.salawatEvery = v,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            if (s.salawatEvery > 0) ...[
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      L10n.tr('يبتدي من الساعة', 'Starts at'),
                      style: SK.t(14),
                    ),
                    const SizedBox(height: 8),
                    _seg(
                      [for (final h in salawatStartHours) salawatHourLabel(h)],
                      salawatStartHours
                          .indexOf(s.salawatFrom ~/ 60)
                          .clamp(0, salawatStartHours.length - 1),
                      (i) => setState(() {
                        s.salawatFrom = salawatStartHours[i] * 60;
                        _apply();
                      }),
                    ),
                    const SizedBox(height: 12),
                    Text(L10n.tr('ويقف الساعة', 'Stops at'), style: SK.t(14)),
                    Text(
                      L10n.tr(
                        'ولو ساعات الهدوء بدري عن كده بيقف معاها',
                        'Or earlier, when quiet hours begin',
                      ),
                      style: SK.t(11.5, c: SK.text3),
                    ),
                    const SizedBox(height: 8),
                    _seg(
                      [for (final h in salawatEndHours) salawatHourLabel(h)],
                      salawatEndHours
                          .indexOf(s.salawatTo ~/ 60)
                          .clamp(0, salawatEndHours.length - 1),
                      (i) => setState(() {
                        s.salawatTo = salawatEndHours[i] * 60;
                        _apply();
                      }),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      L10n.tr('صوت الإشعار', 'Notification sound'),
                      style: SK.t(14),
                    ),
                    const SizedBox(height: 8),
                    _seg(
                      [
                        L10n.tr('«صلّ على النبي»', '«Salli ʿala an-Nabi»'),
                        L10n.tr('صوت الموبايل', 'Phone sound'),
                        L10n.tr('صامت', 'Silent'),
                      ],
                      Settings.salawatSounds
                          .indexOf(s.salawatSound)
                          .clamp(0, 2),
                      (i) => setState(() {
                        s.salawatSound = Settings.salawatSounds[i];
                        _apply();
                      }),
                    ),
                  ],
                ),
              ),
              _switch(
                L10n.tr('أكتر يوم الجمعة', 'More often on Friday'),
                L10n.tr(
                  'الضعف يوم الجمعة · «أكثروا عليّ من الصلاة يوم الجمعة»',
                  'Twice as often on Friday · “Send many blessings upon me on Friday”',
                ),
                s.salawatFriday,
                (v) => setState(() {
                  s.salawatFriday = v;
                  _apply();
                }),
              ),
            ],
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: GlassButton(
                L10n.tr('جرّب دلوقتي', 'Try now'),
                onTap: () async {
                  await Notify.requestNotifications();
                  await Notify.preview('salawat');
                },
              ),
            ),
          ]),
          _label(
            L10n.tr(
              'أوقات الهدوء ومنع الإزعاج',
              'Quiet hours & Do Not Disturb',
            ),
            key: _parts['quiet'],
          ),
          _group([
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    L10n.tr(
                      'التذكيرات في اليوم بالكتير',
                      'Most reminders per day',
                    ),
                    style: SK.t(15),
                  ),
                  Text(
                    L10n.tr(
                      'الأذان برّه العدد ده وبيوصل كل مرة',
                      'The adhan isn\'t counted and always arrives',
                    ),
                    style: SK.t(11.5, c: SK.text3),
                  ),
                  const SizedBox(height: 10),
                  _seg(
                    [
                      L10n.tr('٢', '2'),
                      L10n.tr('٣', '3'),
                      L10n.tr('٤', '4'),
                      L10n.tr('٦', '6'),
                    ],
                    const [2, 3, 4, 6].indexOf(s.dailyCap).clamp(0, 3),
                    (i) => setState(() {
                      s.dailyCap = const [2, 3, 4, 6][i];
                      _apply();
                    }),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(L10n.tr('ليل هادي', 'Quiet night'), style: SK.t(15)),
                  Text(
                    L10n.tr(
                      'من الساعة دي للفجر، أوبة مش هتنبّهك غير بالنداء',
                      'From this hour until Fajr, AWBAH only calls for prayer',
                    ),
                    style: SK.t(11.5, c: SK.text3),
                  ),
                  const SizedBox(height: 10),
                  _seg(
                    [
                      L10n.tr('٩ م', '9 PM'),
                      L10n.tr('١٠ م', '10 PM'),
                      L10n.tr('١١ م', '11 PM'),
                      L10n.tr('١٢ ص', '12 AM'),
                    ],
                    const [
                      21,
                      22,
                      23,
                      24,
                    ].indexOf(s.quietFrom ~/ 60).clamp(0, 3),
                    (i) => setState(() {
                      s.quietFrom = const [21, 22, 23, 24][i] * 60;
                      _apply();
                    }),
                  ),
                ],
              ),
            ),
            _switch(
              L10n.tr('صامت وقت الصلاة', 'Silent at prayer time'),
              OS.android
                  ? L10n.tr(
                      'الموبايل يبقى صامت أو هزاز بعد الأذان ويرجع زي ما كان لوحده',
                      'The phone goes silent or vibrate after the adhan, then restores itself',
                    )
                  : L10n.tr(
                      'على أندرويد بس: الأيفون والمتصفح مش بيسمحوا لأي تطبيق يغيّر وضع الصامت. على الأيفون استخدم «التركيز» (Focus) بجدول مواعيد الصلاة.',
                      'Android only: iPhone and browsers let no app change the silent mode. On iPhone, use a Focus scheduled for prayer times.',
                    ),
              s.quietDuringPrayer,
              (v) => setState(() {
                s.quietDuringPrayer = v;
                _apply();
              }),
            ),
            if (s.quietDuringPrayer)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _seg(
                      [L10n.tr('صامت', 'Silent'), L10n.tr('هزاز', 'Vibrate')],
                      s.quietPrayerMode.clamp(0, 1),
                      (i) => setState(() {
                        s.quietPrayerMode = i;
                        _apply();
                      }),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      L10n.tr('بعد الأذان بـ', 'Starts after the adhan by'),
                      style: SK.t(12, c: SK.text3),
                    ),
                    const SizedBox(height: 6),
                    _segCustom(
                      const [0, 5, 10, 15],
                      (m) =>
                          m == 0 ? L10n.tr('فوراً', 'Now') : durationLabel(m),
                      s.quietPrayerAfter,
                      (m) => setState(() {
                        s.quietPrayerAfter = m;
                        _apply();
                      }),
                      () => _custom(
                        'الصامت يبدأ بعد الأذان بـ',
                        'Silent starts after the adhan by',
                        s.quietPrayerAfter,
                        Settings.quietAfterMin,
                        Settings.quietAfterMax,
                        (v) => s.quietPrayerAfter = v,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(L10n.tr('لمدة', 'For'), style: SK.t(12, c: SK.text3)),
                    const SizedBox(height: 6),
                    _segCustom(
                      const [15, 20, 30, 45],
                      durationLabel,
                      s.quietPrayerDuration,
                      (m) => setState(() {
                        s.quietPrayerDuration = m;
                        _apply();
                      }),
                      () => _custom(
                        'الصامت لمدة',
                        'Silent for',
                        s.quietPrayerDuration,
                        Settings.quietDurMin,
                        Settings.quietDurMax,
                        (v) => s.quietPrayerDuration = v,
                      ),
                    ),
                    if (s.quietPrayerMode == 0)
                      FutureBuilder<bool>(
                        future: AdhanNative.dndGranted(),
                        builder: (_, snap) => snap.data == true
                            ? const SizedBox.shrink()
                            : ListTile(
                                contentPadding: EdgeInsets.zero,
                                title: Text(
                                  L10n.tr(
                                    'اسمح لأوبة بتفعيل الصامت',
                                    'Allow AWBAH to turn on silent',
                                  ),
                                  style: SK.t(14),
                                ),
                                subtitle: Text(
                                  L10n.tr(
                                    'محتاج إذن عدم الإزعاج، وإلا هيبقى هزاز بس',
                                    'Needs Do Not Disturb access, otherwise it will only vibrate',
                                  ),
                                  style: SK.t(11.5, c: SK.text3),
                                ),
                                trailing: Ico('fwd', size: 15, color: SK.lilac),
                                onTap: () async {
                                  await AdhanNative.dndAccess();
                                  if (mounted) setState(() {});
                                },
                              ),
                      ),
                  ],
                ),
              ),
          ]),
          _label(
            L10n.tr('التطبيق والتحديثات وقناة البيتا', 'App audio & updates'),
            key: _parts['updates'],
          ),
          _group([
            _switch(
              L10n.tr('بسملة على الفتح', 'A basmala as AWBAH opens'),
              L10n.tr(
                'بصوت المنشاوي، ولو الموبايل صامت أو هزاز بتسكت',
                'Recited by Al-Minshawi · silent when the phone is on silent or vibrate',
              ),
              s.openChime,
              (v) => setState(() {
                s.openChime = v;
                s.save();
                if (v) NativeFiles.chime();
              }),
            ),
            _switch(
              L10n.tr('إشعار بالتحديثات', 'Update notifications'),
              L10n.tr(
                'بيفحص آخر نسخة لما تفتح أوبة، وعلى أندرويد كمان كل ٦ ساعات في الخلفية، من غير ما يبعت أي بيانات عنك',
                'Checks for a new version when you open AWBAH, and on Android every 6 hours in the background, without sending any data about you',
              ),
              s.checkUpdates,
              (v) => setState(() {
                s.checkUpdates = v;
                s.save().then((_) => UpdateChecker.syncBackgroundCheck());
              }),
            ),
            if (!UpdateChecker.isLegacyTrack)
              _switch(
                L10n.tr(
                  'قناة التحديثات التجريبية (Beta)',
                  'Beta release channel',
                ),
                L10n.tr(
                  'استقبال نسخ البيتا من GitHub Releases بدلاً من النسخة المستقرة فقط',
                  'Receive Beta prereleases from GitHub Releases in addition to Stable',
                ),
                s.updateChannel == 'beta',
                (v) async {
                  setState(() {
                    s.updateChannel = v ? 'beta' : 'stable';
                    s.updateChannelManual = true;
                    UpdateChecker.resetCache();
                  });
                  await s.save();
                  if (!v) return;
                  final u = await UpdateChecker.check(
                    force: true,
                    notifyUser: false,
                  );
                  if (u != null && context.mounted) {
                    showUpdateSheet(context, u);
                  }
                },
              ),
          ]),
          // T-37: «لو النداء مش بيوصلك» — numbered diamond steps instead of
          // an icon list, then one pearl action and two quiet text links.
          _label(
            L10n.tr('لو النداء مش بيوصلك', 'If the call is not reaching you'),
            key: _parts['help'],
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
            child: Text(
              L10n.tr(
                'بعض الموبايلات بتنيّم التطبيقات عشان البطارية. خمس خطوات وأوبة تفضل صاحية للنداء:',
                'Some phones put apps to sleep to save battery. Five steps keep AWBAH awake for the call:',
              ),
              style: SK.t(12.5, c: SK.text3, h: 1.6),
            ),
          ),
          _group([
            _fixStep(
              1,
              'battery',
              L10n.tr('سيب أوبة صاحية', 'Keep AWBAH awake'),
              L10n.tr(
                'استثنيها من توفير البطارية · Samsung: Never sleeping apps',
                'Exclude it from battery saving · Samsung: Never sleeping apps',
              ),
              Notify.requestBattery,
            ),
            _fixStep(
              2,
              'loop',
              L10n.tr('تصحى مع الموبايل', 'Wake with the phone'),
              L10n.tr(
                'Xiaomi / Oppo / Huawei: فعّل التشغيل التلقائي لأوبة',
                'Xiaomi / Oppo / Huawei: allow AWBAH to start by itself',
              ),
              NativeFiles.openAutostart,
            ),
            _fixStep(
              3,
              'alarm',
              L10n.tr('النداء في ثانيته', 'The call on the second'),
              L10n.tr(
                'إذن المنبّهات الدقيقة · Alarms & reminders',
                'Exact alarms permission · Alarms & reminders',
              ),
              Notify.requestExactAlarms,
            ),
            _fixStep(
              4,
              'mihrab',
              L10n.tr(
                'النداء يملا الشاشة وهي مقفولة',
                'The call fills the locked screen',
              ),
              L10n.tr(
                'إذن الشاشة الكاملة فوق القفل',
                'Full-screen permission over the lock screen',
              ),
              Notify.requestFullScreen,
            ),
            _fixStep(
              5,
              'bell',
              L10n.tr('إذن الإشعارات', 'Notification permission'),
              L10n.tr(
                'من غيره مفيش نداء ولا تذكير',
                'Without it there is no call and no reminder',
              ),
              Notify.requestNotifications,
              last: true,
            ),
          ]),
          const SizedBox(height: 18),
          PearlButton(
            L10n.tr('اسمع النداء دلوقتي', 'Hear the call now'),
            onTap: () async {
              await Notify.testAdhan();
              if (!context.mounted) return;
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const AdhanScreen(prayer: 'maghrib'),
                ),
              );
            },
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: _textLink(
                  L10n.tr('نداء تجريبي بعد دقيقة', 'A test call in one minute'),
                  () async {
                    await Notify.testInOneMinute();
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        backgroundColor: SK.plum,
                        content: Text(
                          L10n.tr(
                            'اقفل الشاشة وادّيها دقيقة',
                            'Lock the screen and wait a minute',
                          ),
                          style: SK.t(13),
                        ),
                      ),
                    );
                  },
                ),
              ),
              Transform.rotate(
                angle: 0.785398,
                child: Container(width: 5, height: 5, color: SK.candle),
              ),
              Expanded(
                child: _textLink(
                  L10n.tr(
                    'اسمع وشوف كل تنبيهات أوبة',
                    'See and hear every AWBAH alert',
                  ),
                  () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const NotifyPreviewScreen(),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
