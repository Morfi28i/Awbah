import 'package:audioplayers/audioplayers.dart' show AssetSource;
import 'package:material_ui/material_ui.dart';

import '../data/l10n.dart';
import '../data/prayer.dart';
import '../data/quran.dart' show uiDigits;
import '../data/salawat.dart';
import '../data/settings.dart';
import '../services/audio.dart';
import '../services/location.dart';
import '../services/notify.dart';
import '../theme.dart';
import '../widgets/duration_picker.dart';
import '../widgets/mihrab_frame.dart';
import '../widgets/ico.dart';
import 'adhan_screen.dart';
import 'adhan_voices.dart';
import 'more.dart';
import 'onboarding.dart';
import 'side_dhikr_sheet.dart';
import '../services/haptics.dart';
import '../services/os.dart';
import '../services/updates.dart';
import '../services/web_notify.dart';

Future<void> _apply() async {
  await Settings.I.save();
  try {
    await Notify.rescheduleAll();
  } catch (_) {}
}

Widget _group(List<Widget> rows) => LiquidGlassOptionGroup(children: rows);

Widget _label(String t) => Padding(
  padding: const EdgeInsets.fromLTRB(8, 14, 8, 6),
  child: Text(t, style: SK.t(12, c: SK.text3)),
);

Widget _switch(String title, String sub, bool v, ValueChanged<bool> on) =>
    SizedBox(
      height: 62,
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(title, style: SK.t(15)),
                if (sub.isNotEmpty) Text(sub, style: SK.t(11.5, c: SK.text3)),
              ],
            ),
          ),
          Switch(
            value: v,
            onChanged: (x) {
              Haptics.selectionClick();
              on(x);
            },
            activeTrackColor: SK.lilacDeep,
            activeThumbColor: Colors.white,
          ),
        ],
      ),
    );

Widget _seg(List<String> labels, int sel, ValueChanged<int> on) =>
    LiquidGlassSegment(
      labels: labels,
      selected: sel,
      height: 36,
      radius: 14,
      onChanged: (i) {
        Haptics.selectionClick();
        on(i);
      },
    );

/// Adhan & iqama per prayer, reminders, voices: the depth of AlMosaly's alert settings, organised.
class AlertsSettings extends StatefulWidget {
  const AlertsSettings({super.key});
  @override
  State<AlertsSettings> createState() => _AlertsSettingsState();
}

class _AlertsSettingsState extends State<AlertsSettings> {
  String open = 'fajr';

  @override
  void initState() {
    super.initState();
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
    label: title,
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

  Widget _textLink(String label, VoidCallback onTap) => InkWell(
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
  );

  Widget _rung(int i, bool on, VoidCallback onTap) => Semantics(
    button: true,
    selected: on,
    label: _modes[i].$1,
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
                        label: '${prayerNames[p]} · ${_modes[a.mode].$1}',
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () {
                            Haptics.selectionClick();
                            setState(() => open = p.name);
                          },
                          child: Column(
                            children: [
                              SizedBox(
                                width: 50,
                                height: 70,
                                child: CustomPaint(
                                  painter: NicheMark(on ? 1 : 0),
                                  child: Padding(
                                    padding: const EdgeInsets.only(top: 24),
                                    child: Center(
                                      child: Ico(
                                        _modes[a.mode].$3,
                                        size: 17,
                                        color: on
                                            ? SK.ink
                                            : (a.mode == 0
                                                  ? SK.text3
                                                  : SK.lilacSoft),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                prayerNames[p]!,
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
                                    : ' ',
                                style: SK.t(10, c: SK.text3),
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
                      InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => AdhanVoicesScreen(initial: p),
                          ),
                        ).then((_) => setState(() {})),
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
          _label(L10n.tr('صوت الأذان', 'Adhan sound')),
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
              ).then((_) => setState(() {})),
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
              ).then((_) => setState(() {})),
            ),
            _switch(
              L10n.tr('اهتزاز مع الأذان', 'Vibrate with the adhan'),
              L10n.tr(
                'نبضات طويلة هادية، تعرفها على الساعة من غير ما تبص',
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
              InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () async {
                  Haptics.selectionClick();
                  setState(() => s.alertTone = key);
                  _apply();
                  if (key == 'system') {
                    await Notify.preview('pre');
                  } else {
                    await Listen.stop();
                    await Listen.player.play(
                      AssetSource('sounds/awbah_$key.wav'),
                    );
                  }
                },
                child: SizedBox(
                  height: 58,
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
          ]),
          _label(L10n.tr('علو الأذان', 'Adhan volume')),
          _group([
            _switch(
              L10n.tr(
                'صوت مستقل عن صوت الموبايل',
                'Separate from the phone\'s volume',
              ),
              s.adhanVolume < 0
                  ? L10n.tr(
                      'دلوقتي ماشي على صوت المنبّه في الموبايل',
                      'Currently follows the phone\'s alarm volume',
                    )
                  : L10n.tr(
                      'الأذان بيطلع بالدرجة دي مهما كان صوت الموبايل',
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
                  'اسمع الأذان بالدرجة دي',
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
                'يأذّن حتى والموبايل صامت',
                'Plays even when the phone is silent',
              ),
              L10n.tr('وفي وضع عدم الإزعاج كمان', 'And in Do Not Disturb too'),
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
                          setState(() {});
                        },
                      ),
              ),
          ]),
          _label(
            L10n.tr('الإشعار الدائم ونمط الصوت', 'Ongoing alert & audio mode'),
          ),
          _group([
            _switch(
              L10n.tr(
                'عدّاد الصلاة القادمة في الإشعارات',
                'Next-prayer countdown in notifications',
              ),
              L10n.tr(
                'إشعار ثابت هادي بيعد لحد الأذان',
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
                          'نمط صوت الأذان (لو الصوت مش طالع على موبايلك غيّره)',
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
                'بعد العصر بنص ساعة · بتختفي لو قريتها',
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
                'الجمعة، قبل الصلاة بساعتين',
                'Friday, two hours before the prayer',
              ),
              s.kahfReminder,
              (v) => setState(() {
                s.kahfReminder = v;
                _apply();
              }),
            ),
            _switch(
              L10n.tr('آخر ساعة من الجمعة', 'The last hour of Friday'),
              L10n.tr(
                'قبل المغرب، ساعة الإجابة',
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
                'بعد العشاء، لو لسه مخلّصتش ورد النهارده',
                'After Isha, if today\'s portion isn\'t done yet',
              ),
              s.wirdReminder,
              (v) => setState(() {
                s.wirdReminder = v;
                _apply();
              }),
            ),
            _switch(
              L10n.tr('المناسبات', 'Occasions'),
              L10n.tr(
                'عرفة، عاشوراء، رمضان، العيد، الأيام البيض',
                'Arafah, Ashura, Ramadan, Eid, the White Days',
              ),
              s.occasionReminder,
              (v) => setState(() {
                s.occasionReminder = v;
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
          _label(L10n.tr('ذكر على مدار اليوم', 'Dhikr through the day')),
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
          _label(L10n.tr('الصلاة على النبي ﷺ', 'Salawat on the Prophet ﷺ')),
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
          ),
          _group([
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    L10n.tr(
                      'أقصى عدد تذكيرات في اليوم',
                      'Most reminders per day',
                    ),
                    style: SK.t(15),
                  ),
                  Text(
                    L10n.tr(
                      'الأذان مش محسوب، وبيوصل دايمًا',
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
              L10n.tr(
                'الموبايل يبقى صامت أو هزاز بعد الأذان ويرجع زي ما كان لوحده',
                'The phone goes silent or vibrate after the adhan, then restores itself',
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
                      L10n.tr(
                        'يبدأ بعد الأذان بـ',
                        'Starts after the adhan by',
                      ),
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
                        0,
                        60,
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
                        5,
                        240,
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
                            'اقفل الشاشة واستنى دقيقة',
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

class CalcSettings extends StatefulWidget {
  const CalcSettings({super.key});
  @override
  State<CalcSettings> createState() => _CalcSettingsState();
}

class _CalcSettingsState extends State<CalcSettings> {
  Widget _stepper(
    String title,
    double? v,
    double min,
    double max,
    void Function(double?) set,
  ) => SizedBox(
    height: 54,
    child: Row(
      children: [
        Expanded(child: Text(title, style: SK.t(14.5))),
        IconButton(
          onPressed: () => setState(() {
            final n = ((v ?? (min + max) / 2) - 0.5);
            set(n < min ? null : n);
            _apply();
          }),
          icon: const Ico('minus', size: 16),
        ),
        SizedBox(
          width: 64,
          child: Text(
            v == null
                ? L10n.tr('الطريقة', 'Method')
                : '${v.toStringAsFixed(1)}°',
            textAlign: TextAlign.center,
            style: SK.t(14),
          ),
        ),
        IconButton(
          onPressed: () => setState(() {
            set(((v ?? (min + max) / 2) + 0.5).clamp(min, max));
            _apply();
          }),
          icon: Ico('plus', size: 16, color: SK.lilac),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final s = Settings.I;
    final t = PrayerEngine.today().times;
    final zoneOffset = PrayerEngine.utcOffset();
    return FeaturePage(
      title: L10n.tr('ضبط المواقيت', 'Tune the times'),
      image: 'assets/bg/dhuhr.jpg',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Glass(
            radius: 22,
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  L10n.tr(
                    'مواقيت النهارده على ${s.city}',
                    'Today\'s times for ${L10n.city(s.city)}',
                  ),
                  style: SK.t(12, c: SK.lilac),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 14,
                  runSpacing: 4,
                  children: [
                    for (final p in Prayer.values)
                      Text(
                        '${prayerNames[p]} ${fmtTime(t[p]!)}',
                        style: SK.t(12.5, c: SK.text2),
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  '${s.lat.toStringAsFixed(4)}, ${s.lng.toStringAsFixed(4)} · ${L10n.tr('توقيت', 'time')} ${L10n.city(s.city)} UTC${zoneOffset.isNegative ? '-' : '+'}${zoneOffset.inHours.abs()}${zoneOffset.inMinutes % 60 == 0 ? '' : ':${two(zoneOffset.inMinutes.abs() % 60)}'}',
                  style: SK.t(11, c: SK.text3),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          GlassButton(
            L10n.tr(
              'اختار الطريقة المعتمدة في بلدي تلقائي',
              'Pick my country\'s official method automatically',
            ),
            onTap: () => setState(() {
              s.method = methodFor(s.lat, s.lng);
              s.automaticMethod = true;
              _apply();
            }),
          ),
          _label(L10n.tr('طريقة الحساب', 'Calculation method')),
          _group([
            for (final e in methods.entries)
              InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () => setState(() {
                  s.method = e.key;
                  s.automaticMethod = false;
                  _apply();
                }),
                child: SizedBox(
                  height: 52,
                  child: Row(
                    children: [
                      NicheSelect(s.method == e.key),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Text(
                          e.value,
                          style: SK.t(
                            14.5,
                            w: s.method == e.key
                                ? FontWeight.w600
                                : FontWeight.w400,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ]),
          _label(L10n.tr('العصر', 'Asr')),
          _seg(
            [
              L10n.tr('الجمهور (شافعي)', 'Majority (Shafi\'i)'),
              L10n.tr('حنفي', 'Hanafi'),
            ],
            s.hanafiAsr ? 1 : 0,
            (i) => setState(() {
              s.hanafiAsr = i == 1;
              _apply();
            }),
          ),
          _label(
            L10n.tr(
              'تعديل يدوي بالدقيقة (عشان يطابق مسجدك)',
              'Manual minute adjustments (to match your mosque)',
            ),
          ),
          _group([
            for (final p in [
              Prayer.fajr,
              Prayer.sunrise,
              Prayer.dhuhr,
              Prayer.asr,
              Prayer.maghrib,
              Prayer.isha,
            ])
              SizedBox(
                height: 54,
                child: Row(
                  children: [
                    SizedBox(
                      width: 70,
                      child: Text(prayerNames[p]!, style: SK.t(15)),
                    ),
                    Text(fmtTime(t[p]!), style: SK.t(12.5, c: SK.text3)),
                    const Spacer(),
                    IconButton(
                      onPressed: () => setState(() {
                        s.offsets[p.name] = (s.offsets[p.name] ?? 0) - 1;
                        _apply();
                      }),
                      icon: const Ico('minus', size: 16),
                    ),
                    SizedBox(
                      width: 34,
                      child: Text(
                        '${s.offsets[p.name] ?? 0}',
                        textAlign: TextAlign.center,
                        style: SK.t(15),
                      ),
                    ),
                    IconButton(
                      onPressed: () => setState(() {
                        s.offsets[p.name] = (s.offsets[p.name] ?? 0) + 1;
                        _apply();
                      }),
                      icon: Ico('plus', size: 16, color: SK.lilac),
                    ),
                  ],
                ),
              ),
          ]),
          _label(
            L10n.tr(
              'التوقيت الصيفي (لو ساعة موبايلك مش متظبطة لوحدها)',
              'Daylight saving (if your phone\'s clock doesn\'t adjust itself)',
            ),
          ),
          _seg(
            [
              L10n.tr('-1 ساعة', '-1 h'),
              L10n.tr('تلقائي', 'Auto'),
              L10n.tr('+1 ساعة', '+1 h'),
            ],
            s.dstShift + 1,
            (i) => setState(() {
              s.dstShift = i - 1;
              _apply();
            }),
          ),
          _label(
            L10n.tr(
              'طريقة حساب الأماكن القطبية (فوق خط عرض 48)',
              'High-latitude method (above 48°)',
            ),
          ),
          _seg(
            highLatNames.values.toList(),
            highLatNames.keys.toList().indexOf(s.highLat).clamp(0, 3),
            (i) => setState(() {
              s.highLat = highLatNames.keys.elementAt(i);
              _apply();
            }),
          ),
          _label(
            L10n.tr(
              'زوايا متقدمة (سيبها فاضية عشان تتبع الطريقة)',
              'Advanced angles (leave empty to follow the method)',
            ),
          ),
          _group([
            _stepper(
              L10n.tr('زاوية الفجر', 'Fajr angle'),
              s.fajrAngle,
              15,
              20,
              (v) => s.fajrAngle = v,
            ),
            _stepper(
              L10n.tr('زاوية العشاء', 'Isha angle'),
              s.ishaAngle,
              14,
              19,
              (v) => s.ishaAngle = v,
            ),
            SizedBox(
              height: 54,
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      L10n.tr('العشاء بعد المغرب بـ', 'Isha after Maghrib by'),
                      style: SK.t(14.5),
                    ),
                  ),
                  IconButton(
                    onPressed: () => setState(() {
                      s.ishaInterval = (s.ishaInterval - 15).clamp(0, 150);
                      _apply();
                    }),
                    icon: const Ico('minus', size: 16),
                  ),
                  SizedBox(
                    width: 64,
                    child: Text(
                      s.ishaInterval == 0
                          ? L10n.tr('بالزاوية', 'By angle')
                          : L10n.tr(
                              '${s.ishaInterval} د',
                              '${s.ishaInterval}m',
                            ),
                      textAlign: TextAlign.center,
                      style: SK.t(14),
                    ),
                  ),
                  IconButton(
                    onPressed: () => setState(() {
                      s.ishaInterval = (s.ishaInterval + 15).clamp(0, 150);
                      _apply();
                    }),
                    icon: Ico('plus', size: 16, color: SK.lilac),
                  ),
                ],
              ),
            ),
            if (s.method == 'umm_al_qura')
              _switch(
                L10n.tr(
                  'عشاء رمضان بعد المغرب بساعتين',
                  'Ramadan Isha two hours after Maghrib',
                ),
                L10n.tr('أم القرى', 'Umm al-Qura'),
                s.ramadanIsha,
                (v) => setState(() {
                  s.ramadanIsha = v;
                  _apply();
                }),
              ),
          ]),
          _label(
            L10n.tr(
              'التاريخ الهجري: ${hijriLabel(DateTime.now(), adjust: s.hijriAdjust)}',
              'Hijri date: ${uiHijriLabel(DateTime.now(), adjust: s.hijriAdjust)}',
            ),
          ),
          _seg(
            ['-2', '-1', '0', '+1', '+2'],
            s.hijriAdjust + 2,
            (i) => setState(() {
              s.hijriAdjust = i - 2;
              _apply();
            }),
          ),
          const SizedBox(height: 16),
          GlassButton(
            L10n.tr(
              'رجّع الإعدادات الافتراضية للصلاة',
              'Reset prayer settings to default',
            ),
            onTap: () => setState(() {
              s.resetCalculation();
              _apply();
            }),
          ),
        ],
      ),
    );
  }
}

class LocationSettings extends StatefulWidget {
  const LocationSettings({super.key});
  @override
  State<LocationSettings> createState() => _LocationSettingsState();
}

class _LocationSettingsState extends State<LocationSettings> {
  String? msg;
  bool choosingCity = false;
  final lat = TextEditingController(), lng = TextEditingController();

  @override
  void initState() {
    super.initState();
    lat.text = Settings.I.lat.toStringAsFixed(4);
    lng.text = Settings.I.lng.toStringAsFixed(4);
  }

  @override
  void dispose() {
    lat.dispose();
    lng.dispose();
    super.dispose();
  }

  bool manualOpen = false;

  Future<void> _locate() async {
    final e = await Loc.detect();
    await Notify.rescheduleAll();
    if (!mounted) return;
    lat.text = Settings.I.lat.toStringAsFixed(4);
    lng.text = Settings.I.lng.toStringAsFixed(4);
    setState(() => msg = e ?? L10n.tr('تم تحديث الموقع', 'Location updated'));
  }

  Future<void> _chooseCity() async {
    if (choosingCity) return;
    final c = await pickCity(context);
    if (c == null || !mounted) return;
    setState(() => choosingCity = true);
    try {
      await Loc.setCity(c);
      lat.text = c.lat.toStringAsFixed(4);
      lng.text = c.lng.toStringAsFixed(4);
      try {
        await Notify.rescheduleAll();
      } catch (_) {
        // A notification scheduling issue must not undo city selection.
      }
      if (mounted) {
        setState(
          () => msg = L10n.tr(
            'تم اختيار ${c.name} وحساب مواقيتها حسب موقعها وإعداداتك',
            '${L10n.city(c.name)} chosen; its times follow its location and your settings',
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => msg = L10n.tr(
            'تعذر حفظ المدينة، حاول مرة تانية',
            'Couldn\'t save the city, please try again',
          ),
        );
      }
    } finally {
      if (mounted) setState(() => choosingCity = false);
    }
  }

  Future<void> _saveCoords() async {
    final s = Settings.I;
    final a = double.tryParse(lat.text), b = double.tryParse(lng.text);
    if (a == null || b == null || a.abs() > 90 || b.abs() > 180) {
      setState(
        () => msg = L10n.tr(
          'الإحداثيات مش صحيحة',
          'Those coordinates aren\'t valid',
        ),
      );
      return;
    }
    s.lat = a;
    s.lng = b;
    s.city = L10n.tr('إحداثيات يدوي', 'Manual coordinates');
    s.manualLocation = true;
    s.timeZoneId = null;
    if (s.automaticMethod) s.method = methodFor(a, b);
    await _apply();
    setState(
      () => msg = L10n.tr(
        'تم حفظ الإحداثيات وإعادة حساب المواقيت على توقيت الجهاز',
        'Coordinates saved; times recalculated on the device\'s time zone',
      ),
    );
  }

  /// «30.044° ش» — the number stays an LTR run, the hemisphere letter after it.
  Widget _deg(double v, bool isLat) {
    final h = isLat
        ? (v >= 0 ? L10n.tr('ش', 'N') : L10n.tr('ج', 'S'))
        : (v >= 0 ? L10n.tr('ق', 'E') : L10n.tr('غ', 'W'));
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          '${v.abs().toStringAsFixed(3)}°',
          textDirection: TextDirection.ltr,
          style: SK.t(12, c: SK.text3),
        ),
        const SizedBox(width: 3),
        Text(h, style: SK.t(12, c: SK.lilacSoft)),
      ],
    );
  }

  Widget _way(
    String icon,
    String title,
    String sub,
    VoidCallback onTap, {
    bool lead = false,
  }) => Semantics(
    button: true,
    label: title,
    child: InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: () {
        Haptics.selectionClick();
        onTap();
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 4),
        child: Row(
          children: [
            Transform.rotate(
              angle: 0.785398,
              child: Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(6),
                  color: lead ? SK.candle : Colors.transparent,
                  border: Border.all(
                    color: lead ? SK.candle : SK.lilac.withValues(alpha: 0.5),
                  ),
                ),
                child: Transform.rotate(
                  angle: -0.785398,
                  child: Center(
                    child: Ico(
                      icon,
                      size: 15,
                      color: lead ? SK.ink : SK.lilacSoft,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: SK.t(15.5, w: FontWeight.w600)),
                  Text(sub, style: SK.t(12, c: SK.text3)),
                ],
              ),
            ),
            Ico('back', size: 14, color: SK.text3),
          ],
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final s = Settings.I;
    InputDecoration dec(String l) => InputDecoration(
      labelText: l,
      labelStyle: SK.t(12, c: SK.text3),
      isDense: true,
      enabledBorder: UnderlineInputBorder(
        borderSide: BorderSide(color: SK.lilac.withValues(alpha: 0.35)),
      ),
      focusedBorder: UnderlineInputBorder(
        borderSide: BorderSide(color: SK.candle, width: 1.4),
      ),
    );
    final hair = Container(
      height: 0.7,
      margin: const EdgeInsetsDirectional.only(start: 50),
      color: SK.sep,
    );
    return FeaturePage(
      title: L10n.tr('مكانك', 'Your place'),
      image: 'assets/bg/fajr.jpg',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // T-37: the place lives inside a mihrab — city, then its bearings.
          SizedBox(
            height: 200,
            child: CustomPaint(
              painter: const MihrabPainter(rise: 34),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 58, 20, 18),
                child: Column(
                  children: [
                    Ico('pin', size: 22, color: SK.candle),
                    const SizedBox(height: 8),
                    Text(
                      L10n.city(s.city),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: SK.t(26, w: FontWeight.w300),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _deg(s.lat, true),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          child: Text('◆', style: SK.t(8, c: SK.candle)),
                        ),
                        _deg(s.lng, false),
                      ],
                    ),
                    const Spacer(),
                    Text(
                      s.manualLocation
                          ? L10n.tr('محدّد بإيدك', 'Set by hand')
                          : L10n.tr(
                              'المواقيت والقبلة محسوبين من هنا',
                              'Times and qibla are reckoned from here',
                            ),
                      style: SK.t(11.5, c: SK.lilacSoft),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (msg != null)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Text(
                msg!,
                textAlign: TextAlign.center,
                style: SK.t(13, c: SK.candle),
              ),
            ),
          const SizedBox(height: 10),
          _way(
            'pin',
            L10n.tr('خلّي الموبايل يلاقيني', 'Let the phone find me'),
            L10n.tr(
              'بالـGPS، مرة واحدة ومش بيتبعك',
              'Via GPS, once — no tracking',
            ),
            _locate,
            lead: true,
          ),
          hair,
          _way(
            'search',
            choosingCity
                ? L10n.tr('بنحفظ المدينة…', 'Saving the city…')
                : L10n.tr('دوّر على مدينتك', 'Find your city'),
            L10n.tr('من غير ما تفتح اللوكيشن', 'Without turning location on'),
            _chooseCity,
          ),
          hair,
          _way(
            'sliders',
            L10n.tr('عندك الإحداثيات بالظبط؟', 'Know the exact coordinates?'),
            L10n.tr('اكتبها بإيدك', 'Type them in'),
            () => setState(() => manualOpen = !manualOpen),
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 260),
            curve: Curves.easeOutCubic,
            child: !manualOpen
                ? const SizedBox(width: double.infinity)
                : Padding(
                    padding: const EdgeInsetsDirectional.fromSTEB(50, 0, 4, 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: lat,
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                      decimal: true,
                                      signed: true,
                                    ),
                                style: SK.t(15),
                                decoration: dec(
                                  L10n.tr('خط العرض', 'Latitude'),
                                ),
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: TextField(
                                controller: lng,
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                      decimal: true,
                                      signed: true,
                                    ),
                                style: SK.t(15),
                                decoration: dec(
                                  L10n.tr('خط الطول', 'Longitude'),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Align(
                          alignment: AlignmentDirectional.centerEnd,
                          child: TextButton.icon(
                            onPressed: _saveCoords,
                            icon: Ico('check', size: 14, color: SK.candle),
                            label: Text(
                              L10n.tr(
                                'احفظ واحسب المواقيت',
                                'Save & recalculate',
                              ),
                              style: SK.t(
                                13.5,
                                w: FontWeight.w600,
                                c: SK.candle,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

/// «جرّب الإشعارات»: fire any of AWBAH's notifications now, to see and hear exactly how it comes
/// (on the phone and on the watch).
/// «يوم في أوبة» — every AWBAH alert laid out as stops on one day's
/// timeline (T-37: replaces a grouped icon list). Tapping a stop sends that
/// alert right now, exactly as it will arrive on time, and lights its diamond.
class NotifyPreviewScreen extends StatefulWidget {
  const NotifyPreviewScreen({super.key});

  /// (id, when-of-day label, name, what it looks like, icon)
  static List<(String, String, String, String, String)> get stops => [
    (
      'chime',
      L10n.tr('أول ما تفتح أوبة', 'As AWBAH opens'),
      L10n.tr('بسملة على الفتح', 'Opening basmala'),
      L10n.tr(
        'بصوت المنشاوي، وبتسكت لو الموبايل صامت',
        'Al-Minshawi, quiet when the phone is silent',
      ),
      'sound',
    ),
    (
      'pre',
      L10n.tr('قبل الفجر بشوية', 'Shortly before Fajr'),
      L10n.tr('تنبيه قبل النداء', 'Before the call'),
      L10n.tr('سطر هادي يجهّزك للصلاة', 'A quiet line to get you ready'),
      'alarm',
    ),
    (
      'adhan',
      L10n.tr('وقت الصلاة', 'Prayer time'),
      L10n.tr('النداء', 'The call'),
      L10n.tr(
        'إشعار عائم بصوت المؤذن، واسحبه يسكت',
        'A floating call in the muezzin\'s voice; swipe to silence',
      ),
      'mihrab',
    ),
    (
      'tone',
      L10n.tr('وقت الصلاة', 'Prayer time'),
      L10n.tr('نغمة بدل النداء', 'A tone instead'),
      L10n.tr(
        'للصلوات اللي اخترت لها نغمة بس',
        'For prayers you set to a tone only',
      ),
      'bell',
    ),
    (
      'iqama',
      L10n.tr('بعد النداء', 'After the call'),
      L10n.tr('نداء الإقامة', 'The iqama'),
      L10n.tr(
        'بعد المدة اللي اخترتها، وفيه «صلّيتها»',
        'After the time you chose, with «Prayed it»',
      ),
      'check',
    ),
    (
      'morning',
      L10n.tr('بعد الشروق', 'After sunrise'),
      L10n.tr('أذكار الصباح', 'Morning adhkar'),
      L10n.tr(
        'الأذكار كلها جوّه الإشعار، وزرار «قريتها»',
        'All of them inside the alert, with «Read them»',
      ),
      'sun',
    ),
    (
      'kahf',
      L10n.tr('ضحى الجمعة', 'Friday morning'),
      L10n.tr('سورة الكهف', 'Surat Al-Kahf'),
      L10n.tr('قبل صلاة الجمعة', 'Before Jumu\'ah'),
      'quran',
    ),
    (
      'evening',
      L10n.tr('بعد العصر', 'After Asr'),
      L10n.tr('أذكار المساء', 'Evening adhkar'),
      L10n.tr(
        'الأذكار كلها جوّه الإشعار، وزرار «قريتها»',
        'All of them inside the alert, with «Read them»',
      ),
      'moon',
    ),
    (
      'wird',
      L10n.tr('بالليل', 'At night'),
      L10n.tr('وِرد الختمة', 'Khatma portion'),
      L10n.tr(
        'بس لو وِرد النهارده لسه ما خلصش',
        'Only if today\'s portion is still open',
      ),
      'book',
    ),
    (
      'occasion',
      L10n.tr('ليلة المناسبة', 'The night before'),
      L10n.tr('مناسبة جاية', 'An occasion ahead'),
      L10n.tr(
        'زي «بكرة عرفة، صيامه بيكفّر سنتين»',
        'Like «Arafah is tomorrow»',
      ),
      'star',
    ),
  ];

  @override
  State<NotifyPreviewScreen> createState() => _NotifyPreviewScreenState();
}

class _NotifyPreviewScreenState extends State<NotifyPreviewScreen> {
  final Set<String> _sent = {};

  Future<void> _send(String id, String name) async {
    Haptics.selectionClick();
    await Notify.preview(id);
    if (!mounted) return;
    setState(() => _sent.add(id));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: SK.plum,
        duration: const Duration(seconds: 2),
        content: Text(
          L10n.tr('وصلك دلوقتي: $name', 'Sent now: $name'),
          style: SK.t(13),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final stops = NotifyPreviewScreen.stops;
    return FeaturePage(
      title: L10n.tr('يوم في أوبة', 'A day with AWBAH'),
      image: 'assets/bg/fajr.jpg',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            L10n.tr(
              'كل تنبيه في مكانه من اليوم. لمسة على أي محطة تبعتهولك دلوقتي، بشكله وصوته وأزراره، ولو الساعة متوصلة هيظهر عليها كمان.',
              'Every alert at its place in the day. Tap a stop and it arrives now, with its look, sound and buttons — and on your watch too if it\'s connected.',
            ),
            style: SK.t(13, c: SK.text2, h: 1.7),
          ),
          const SizedBox(height: 18),
          for (var i = 0; i < stops.length; i++)
            _stop(stops[i], first: i == 0, last: i == stops.length - 1),
        ],
      ),
    );
  }

  Widget _stop(
    (String, String, String, String, String) st, {
    required bool first,
    required bool last,
  }) {
    final (id, at, name, sub, icon) = st;
    final on = _sent.contains(id);
    return Semantics(
      button: true,
      label: name,
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => _send(id, name),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // the day's rail: hairline + a diamond per stop
              SizedBox(
                width: 34,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Positioned(
                      top: first ? 30 : 0,
                      bottom: last ? null : 0,
                      height: last ? 30 : null,
                      child: Container(
                        width: 0.8,
                        color: SK.lilac.withValues(alpha: 0.3),
                      ),
                    ),
                    Positioned(
                      top: 20,
                      child: Transform.rotate(
                        angle: 0.785398,
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 300),
                          width: 20,
                          height: 20,
                          decoration: BoxDecoration(
                            color: on ? SK.candle : SK.bg,
                            borderRadius: BorderRadius.circular(4),
                            border: Border.all(
                              color: on
                                  ? SK.candle
                                  : SK.lilac.withValues(alpha: 0.55),
                            ),
                            boxShadow: on
                                ? [
                                    BoxShadow(
                                      color: SK.candle.withValues(alpha: 0.5),
                                      blurRadius: 12,
                                    ),
                                  ]
                                : null,
                          ),
                          child: Transform.rotate(
                            angle: -0.785398,
                            child: Center(
                              child: Ico(
                                icon,
                                size: 11,
                                color: on ? SK.ink : SK.lilacSoft,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(at, style: SK.t(11, c: SK.candle, ls: 0.4)),
                      const SizedBox(height: 2),
                      Text(name, style: SK.t(16, w: FontWeight.w600)),
                      Text(sub, style: SK.t(12, c: SK.text3, h: 1.5)),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(top: 22),
                child: Text(
                  on ? L10n.tr('وصل', 'Sent') : L10n.tr('ابعته', 'Send'),
                  style: SK
                      .t(12, c: on ? SK.candle : SK.lilacSoft)
                      .copyWith(
                        decoration: on ? null : TextDecoration.underline,
                        decorationColor: SK.lilac.withValues(alpha: 0.5),
                      ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
