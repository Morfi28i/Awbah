import 'package:material_ui/material_ui.dart';

import '../data/l10n.dart';
import '../data/prayer.dart';
import '../data/adhan_stop.dart';
import '../data/salawat.dart';
import '../data/quran_radio.dart';
import '../data/settings.dart';
import '../services/radio.dart';
import '../services/audio.dart';
import '../services/muhasabah.dart';
import '../services/notify.dart';
import '../theme.dart';
import '../widgets/duration_picker.dart';
import '../widgets/header_veil.dart';
import '../widgets/ico.dart';
import '../widgets/living_bg.dart';
import 'home.dart';
import 'quran_radio.dart';
import 'side_dhikr_sheet.dart';
import '../services/os.dart';
import '../services/haptics.dart';

/// «تخصيص الواجهة» — one calm place to shape AWBAH's look and feel, with a live
/// preview that updates as you tap. Everything is stored in [Settings] (so it is
/// included in the local JSON backup) and can be reset to AWBAH's defaults.
class CustomizeScreen extends StatefulWidget {
  const CustomizeScreen({super.key});
  @override
  State<CustomizeScreen> createState() => _CustomizeScreenState();
}

class _CustomizeScreenState extends State<CustomizeScreen> {
  final s = Settings.I;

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

  void _set(VoidCallback change) {
    Haptics.selectionClick();
    final accent0 = s.accent;
    setState(change);
    s.save(); // notifies → the whole app (theme, sky, dock) updates live
    // the home-screen widgets wear the same accent as the app
    if (s.accent != accent0) Notify.refreshWidgets();
  }

  void _reset() {
    _set(() {
      s.themeMode = 'system';
      s.accent = 'sage';
      s.skyStyle = 'living';
      s.glassLevel = 2;
      s.uiScale = 1.0;
      s.startTab = 0;
      s.dockLabels = true;
      s.reduceMotion = false;
      s.autoKhushoo = false;
      s.khushooRinger = 0;
      s.khushooDnd = false;
      s.khushooCalls = true;
      s.khushooMinutes = 0;
      s.khushooHold = true;
      s.widgetTheme = 0;
      s.digits = 'auto';
      s.haptics = true;
      s.todayOrder = List.of(Settings.todayCards);
      s.todayHidden = {};
    });
    NativeFiles.widgetTheme(0);
  }

  /// T-39: enable the floating capsule and open Android's overlay permission if missing.
  void _sideOn() async {
    _set(() {
      s.dhikrFloat = true;
      if (s.effectiveDhikrEvery == 0) s.setSyncedDhikrEvery(30);
    });
    Notify.rescheduleAll();
    if (OS.android && !await AdhanNative.canDrawOverlays()) {
      await AdhanNative.overlayAccess();
    }
  }

  /// T-48: «مخصص…» chip for an interval — opens the shared duration picker.
  Widget _customChip(
    List<int> presets,
    int value,
    String ar,
    String en,
    ValueChanged<int> save, {
    int min = 1,
    int max = Settings.maxEvery,
  }) {
    final custom = value > 0 && !presets.contains(value);
    return LiquidGlassPill(
      label: custom
          ? '${L10n.tr('مخصص', 'Custom')} · ${durationLabel(value)}'
          : L10n.tr('مخصص…', 'Custom…'),
      selected: custom,
      fontSize: 12.5,
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
      onTap: () async {
        final m = await pickDuration(
          context,
          titleAr: ar,
          titleEn: en,
          initial: value > 0 ? value : 30,
          min: min,
          max: max,
        );
        if (m == null || !mounted) return;
        _set(() => save(m));
        Notify.rescheduleAll();
      },
    );
  }

  Widget _chip(String label, bool on, VoidCallback onTap, {Color? dot}) =>
      LiquidGlassPill(
        label: label,
        selected: on,
        fontSize: 12.5,
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
        leading: dot == null
            ? null
            : Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(shape: BoxShape.circle, color: dot),
              ),
        onTap: () => _set(onTap),
      );

  /// A full-width caption that starts a new row of chips inside a section.
  Widget _subLabel(String text) => SizedBox(
    width: double.infinity,
    child: text.isEmpty
        ? const SizedBox.shrink()
        : Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(text, style: SK.t(11.5, c: SK.text3)),
          ),
  );

  Widget _section(String icon, String title, String hint, List<Widget> chips) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Glass(
          radius: 22,
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Ico(icon, size: 18, color: SK.lilac),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(title, style: SK.t(15, w: FontWeight.w600)),
                  ),
                ],
              ),
              const SizedBox(height: 2),
              Text(hint, style: SK.t(12, c: SK.text3)),
              const SizedBox(height: 10),
              Wrap(spacing: 6, runSpacing: 6, children: chips),
            ],
          ),
        ),
      );

  String _cardName(String id) => switch (id) {
    'date' => L10n.tr('التاريخ الهجري والميلادي', 'Hijri & Gregorian date'),
    'prayers' => L10n.tr('مواقيت الصلاة', 'Prayer times'),
    'night' => L10n.tr('منتصف الليل والثلث الأخير', 'Midnight & last third'),
    'context' => L10n.tr('ذكر الوقت', 'Dhikr of the moment'),
    'features' => L10n.tr('اختصارات الميزات', 'Feature shortcuts'),
    'log' => L10n.tr('سجلّ العبادات والإنجازات', 'Worship & achievement log'),
    'ayah' => L10n.tr('آية اليوم', 'Ayah of the day'),
    _ => id,
  };

  /// Drag to reorder the cards under the hero on Today.
  /// T-67: Khushoo for the whole phone — the same [Settings] fields the
  /// readers use, nothing changes on the device until picked here.
  Widget _khushoo() => _section(
    'khushoo',
    L10n.tr('وضع الخشوع', 'Khushoo mode'),
    L10n.tr(
      'في القرآن والأذكار والتسبيح: الأشرطة بتستخبى والشاشة بتفضل منوّرة. واختار اللي يحصل للموبايل نفسه.',
      'In Qur’an, Adhkar and Tasbih: the bars hide and the screen stays on. Choose what happens to the phone too.',
    ),
    [
      _subLabel(L10n.tr('بيبدأ', 'Starts')),
      _chip(
        L10n.tr('يدوي من الشريط', 'Manual toggle'),
        !s.autoKhushoo,
        () => s.autoKhushoo = false,
      ),
      _chip(
        L10n.tr('تلقائي دائماً', 'Auto-enter'),
        s.autoKhushoo,
        () => s.autoKhushoo = true,
      ),
      _subLabel(L10n.tr('المدة', 'How long')),
      _chip(
        L10n.tr('لحد ما أخرج', 'Until I leave'),
        s.khushooMinutes == 0,
        () => s.khushooMinutes = 0,
      ),
      for (final m in const [10, 20, 30])
        _chip(
          durationLabel(m),
          s.khushooMinutes == m,
          () => s.khushooMinutes = m,
        ),
      _customChip(
        const [0, 10, 20, 30],
        s.khushooMinutes,
        'مدة وضع الخشوع',
        'Khushoo mode lasts',
        (m) => s.khushooMinutes = m,
        min: Settings.khushooMin,
        max: Settings.khushooMax,
      ),
      if (OS.android) ...[
        _subLabel(L10n.tr('الرنّة', 'Ringer')),
        _chip(
          L10n.tr('زي ما هي', 'As it is'),
          s.khushooRinger == 0,
          () => s.khushooRinger = 0,
        ),
        _chip(
          L10n.tr('هزّاز', 'Vibrate'),
          s.khushooRinger == 1,
          () => s.khushooRinger = 1,
        ),
        _chip(
          L10n.tr('صامت', 'Silent'),
          s.khushooRinger == 2,
          () => s.khushooRinger = 2,
        ),
        _subLabel(L10n.tr('عدم الإزعاج', 'Do not disturb')),
        _chip(L10n.tr('لأ', 'Off'), !s.khushooDnd, () => s.khushooDnd = false),
        _chip(L10n.tr('شغّال', 'On'), s.khushooDnd, () => s.khushooDnd = true),
        if (s.khushooDnd) ...[
          _subLabel(
            L10n.tr(
              'المكالمات المتكررة وجهات الاتصال المفضّلة',
              'Repeat callers and starred contacts',
            ),
          ),
          _chip(
            L10n.tr('يعدّوا', 'Ring through'),
            s.khushooCalls,
            () => s.khushooCalls = true,
          ),
          _chip(
            L10n.tr('لأ', 'Off'),
            !s.khushooCalls,
            () => s.khushooCalls = false,
          ),
        ],
        if (s.khushooDnd || s.khushooRinger == 2)
          FutureBuilder<bool>(
            future: AdhanNative.dndGranted(),
            builder: (_, snap) => snap.data != false
                ? const SizedBox.shrink()
                : SizedBox(
                    width: double.infinity,
                    child: Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: LiquidGlassPill(
                        key: const ValueKey('khushoo-dnd-access'),
                        label: L10n.tr(
                          'اسمح لأوبة بعدم الإزعاج (من غيره: هزّاز بس)',
                          'Allow AWBAH «Do not disturb» (without it: vibrate only)',
                        ),
                        selected: false,
                        fontSize: 12.5,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 13,
                          vertical: 9,
                        ),
                        onTap: AdhanNative.dndAccess,
                      ),
                    ),
                  ),
          ),
        _subLabel(
          L10n.tr(
            'الأذان والتلاوة بيفضلوا مسموعين، والمنبّهات بتشتغل. وكل حاجة بترجع زي ما كانت لما تخرج.',
            'The adhan and recitation stay audible and alarms still ring. Everything goes back as it was when you leave.',
          ),
        ),
      ] else
        _subLabel(
          L10n.tr(
            'الأيفون والمتصفح مش بيسمحوا لأي تطبيق يكتم الموبايل. لو عايز، شغّل «التركيز» (Focus) من مركز التحكم.',
            'iPhone and browsers let no app silence the phone. If you like, turn on a Focus from Control Center.',
          ),
        ),
      _subLabel(L10n.tr('تذكيرات أوبة', 'AWBAH’s reminders')),
      _chip(
        L10n.tr('تستنى لحد ما أخرج', 'Wait until I leave'),
        s.khushooHold,
        () => s.khushooHold = true,
      ),
      _chip(
        L10n.tr('عادي', 'As usual'),
        !s.khushooHold,
        () => s.khushooHold = false,
      ),
    ],
  );

  Widget _order() => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Glass(
      radius: 22,
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Ico('today', size: 18, color: SK.lilac),
              const SizedBox(width: 8),
              Text(
                L10n.tr('بطاقات اليوم', 'Today’s cards'),
                style: SK.t(15, w: FontWeight.w600),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            L10n.tr(
              'اسحب البطاقة لفوق أو لتحت، والمفتاح يخفيها أو يظهرها',
              'Drag to reorder; the switch hides or shows a card',
            ),
            style: SK.t(12, c: SK.text3),
          ),
          const SizedBox(height: 6),
          ReorderableListView(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            buildDefaultDragHandles: false,
            proxyDecorator: (child, _, _) =>
                Material(color: Colors.transparent, child: child),
            onReorderItem: (from, to) => _set(() {
              final o = List.of(s.todayOrder);
              o.insert(to, o.removeAt(from));
              s.todayOrder = o;
            }),
            children: [
              for (final (i, id) in s.todayOrder.indexed)
                ReorderableDragStartListener(
                  key: ValueKey(id),
                  index: i,
                  child: Container(
                    margin: const EdgeInsets.symmetric(vertical: 3),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      color: SK.lilac.withValues(alpha: 0.10),
                      border: Border.all(
                        color: SK.lilac.withValues(alpha: 0.22),
                      ),
                    ),
                    child: Row(
                      children: [
                        Text(
                          '${i + 1}',
                          style: SK.t(13, c: SK.candle, w: FontWeight.w600),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            _cardName(id),
                            style: SK.t(
                              13.5,
                              c: s.todayHidden.contains(id) ? SK.text3 : null,
                            ),
                          ),
                        ),
                        // T-10: show / hide this card on Today.
                        Semantics(
                          label: L10n.tr(
                            'إظهار ${_cardName(id)}',
                            'Show ${_cardName(id)}',
                          ),
                          child: Transform.scale(
                            scale: 0.78,
                            child: Switch.adaptive(
                              value: !s.todayHidden.contains(id),
                              activeTrackColor: SK.lilac,
                              onChanged: (on) => _set(() {
                                final h = Set.of(s.todayHidden);
                                on ? h.remove(id) : h.add(id);
                                s.todayHidden = h;
                              }),
                            ),
                          ),
                        ),
                        Ico('grid', size: 15, color: SK.text3),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    ),
  );

  /// A miniature of the Today card + dock, rendered with the live settings.
  Widget _preview() {
    // the real next prayer and time left (falls back to a sample if times are unavailable)
    var name = L10n.tr('العصر', 'Asr');
    var left = '02:14';
    try {
      final (p, at) = Notify.upcoming(1).first;
      final d = at.difference(DateTime.now());
      name = uiPrayerLabel(p, at);
      left =
          '${d.inHours.toString().padLeft(2, '0')}:${(d.inMinutes % 60).toString().padLeft(2, '0')}';
    } catch (_) {}
    return SizedBox(
      height: 200,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(26),
        child: Stack(
          children: [
            const Positioned.fill(
              child: LivingBackground(image: 'assets/bg/isha.jpg', orbAt: 70),
            ),
            Positioned(
              left: 14,
              right: 14,
              top: 96,
              child: Glass(
                radius: 20,
                glow: SK.candle,
                padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
                child: Row(
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          L10n.tr('الصلاة القادمة', 'Next prayer'),
                          style: SK.t(11, c: SK.text3),
                        ),
                        Text(name, style: SK.t(20, w: FontWeight.w600)),
                      ],
                    ),
                    const Spacer(),
                    Text(left, style: SK.t(28, w: FontWeight.w200)),
                  ],
                ),
              ),
            ),
            Positioned(
              left: 34,
              right: 34,
              bottom: 10,
              child: Glass(
                radius: 999,
                padding: const EdgeInsets.symmetric(
                  vertical: 7,
                  horizontal: 10,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    for (final (i, ic) in const [
                      (0, 'today'),
                      (1, 'quran'),
                      (2, 'shield'),
                      (3, 'search'),
                      (4, 'grid'),
                    ])
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: i == 0
                            ? BoxDecoration(
                                borderRadius: BorderRadius.circular(999),
                                color: SK.lilac.withValues(alpha: 0.30),
                              )
                            : null,
                        child: Ico(
                          ic,
                          size: 16,
                          color: i == 0 ? SK.candle : SK.text3,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    final tabs = [
      L10n.tr('اليوم', 'Today'),
      L10n.tr('القرآن', 'Qur’an'),
      L10n.tr('الأذكار', 'Adhkar'),
      L10n.tr('اسأل أوبة', 'Ask AWBAH'),
      L10n.tr('المزيد', 'More'),
    ];
    final accents = <(String, String, Color)>[
      ('sage', L10n.tr('ساج أوبة', 'AWBAH Sage'), Tone.sage),
      (
        'emerald',
        L10n.tr('زمرّدي ذهبي', 'Emerald Gold'),
        const Color(0xFF5FA88A),
      ),
      ('sky', L10n.tr('سماء عميقة', 'Deep Sky'), const Color(0xFF7FA6C9)),
      ('sand', L10n.tr('رملي', 'Desert Sand'), const Color(0xFFC2A27A)),
      ('mono', L10n.tr('أحادي', 'Monochrome'), Tone.mist),
    ];
    return Scaffold(
      backgroundColor: SK.bg,
      body: Stack(
        children: [
          Positioned.fill(child: ColoredBox(color: SK.bg)),
          ListView(
            padding: EdgeInsets.fromLTRB(16, top + 64, 16, 40),
            children: [
              _preview(),
              const SizedBox(height: 14),
              _section(
                'sun',
                L10n.tr('المظهر', 'Appearance'),
                L10n.tr(
                  'داكن، فاتح، أو حسب الموبايل',
                  'Dark, light, or follow the phone',
                ),
                [
                  _chip(
                    L10n.tr('حسب الموبايل', 'System'),
                    s.themeMode == 'system',
                    () => s.themeMode = 'system',
                  ),
                  _chip(
                    L10n.tr('داكن OLED', 'Dark OLED'),
                    s.themeMode == 'dark',
                    () => s.themeMode = 'dark',
                  ),
                  _chip(
                    L10n.tr('فاتح', 'Light'),
                    s.themeMode == 'light',
                    () => s.themeMode = 'light',
                  ),
                ],
              ),
              _section(
                'star',
                L10n.tr('لون الهوية', 'Accent'),
                L10n.tr(
                  'ساج أوبة هو الأصل، وفيه ألوان هادية متناسقة',
                  'AWBAH Sage by default, plus calm matching palettes',
                ),
                [
                  for (final (id, label, c) in accents)
                    _chip(label, s.accent == id, () => s.accent = id, dot: c),
                ],
              ),
              _section(
                'moon',
                L10n.tr('السماء', 'Sky'),
                L10n.tr(
                  'السماء الحية بتتحرك بهدوء؛ الأسود الصافي أوفر للبطارية',
                  'The living sky drifts gently; pure black saves the most battery',
                ),
                [
                  _chip(
                    L10n.tr('سماء حية', 'Living sky'),
                    s.skyStyle == 'living',
                    () => s.skyStyle = 'living',
                  ),
                  _chip(
                    L10n.tr('سماء ثابتة', 'Still sky'),
                    s.skyStyle == 'calm',
                    () => s.skyStyle = 'calm',
                  ),
                  _chip(
                    L10n.tr('أسود OLED صافي', 'Pure OLED black'),
                    s.skyStyle == 'oled',
                    () => s.skyStyle = 'oled',
                  ),
                ],
              ),
              _section(
                'bulb',
                L10n.tr('الزجاج السائل', 'Liquid Glass'),
                L10n.tr(
                  'درجة الضبابية الحية خلف الكروت',
                  'How much live blur sits behind the cards',
                ),
                [
                  _chip(
                    L10n.tr('زجاج كامل', 'Full glass'),
                    s.glassLevel == 2,
                    () => s.glassLevel = 2,
                  ),
                  _chip(
                    L10n.tr('متوازن', 'Balanced'),
                    s.glassLevel == 1,
                    () => s.glassLevel = 1,
                  ),
                  _chip(
                    L10n.tr('موفّر للطاقة', 'Battery saver'),
                    s.glassLevel == 0,
                    () => s.glassLevel = 0,
                  ),
                ],
              ),
              _section(
                'type',
                L10n.tr('حجم الخط', 'Text size'),
                L10n.tr(
                  'فوق حجم خط الموبايل نفسه',
                  'On top of the phone’s own text size',
                ),
                [
                  for (final (v, label) in [
                    (0.9, L10n.tr('أصغر', 'Smaller')),
                    (1.0, L10n.tr('عادي', 'Default')),
                    (1.1, L10n.tr('أكبر', 'Larger')),
                    (1.2, L10n.tr('كبير', 'Large')),
                  ])
                    _chip(
                      label,
                      (s.uiScale - v).abs() < 0.01,
                      () => s.uiScale = v,
                    ),
                ],
              ),
              _section(
                'grid',
                L10n.tr('الشريط السفلي', 'Bottom bar'),
                L10n.tr(
                  'الشاشة اللي يفتح عليها التطبيق، وإظهار الأسماء',
                  'The tab the app opens on, and the labels',
                ),
                [
                  for (var i = 0; i < tabs.length; i++)
                    _chip(tabs[i], s.startTab == i, () => s.startTab = i),
                  _chip(
                    L10n.tr('أسماء تحت الأيقونات', 'Show labels'),
                    s.dockLabels,
                    () => s.dockLabels = !s.dockLabels,
                  ),
                ],
              ),
              _section(
                'grid',
                L10n.tr('ثيم الويدجتس', 'Widget theme'),
                L10n.tr(
                  'لكل ويدجتس أوبة على الشاشة الرئيسية — وتقدر تغيّر ويدجت لوحدها من اللانشر',
                  'For all AWBAH home-screen widgets — or change one from the launcher',
                ),
                [
                  for (final (i, label) in [
                    (0, L10n.tr('أسود OLED', 'OLED black')),
                    (1, L10n.tr('زجاج نهاري', 'Crystal light')),
                    (2, L10n.tr('شفاف', 'Clear')),
                    (3, L10n.tr('سماء ليلية', 'Night sky')),
                  ])
                    _chip(label, s.widgetTheme == i, () {
                      s.widgetTheme = i;
                      NativeFiles.widgetTheme(i);
                    }),
                ],
              ),
              // T-39: the side-screen dhikr capsule — synced with Alert Settings (Android, iOS & Web)
              _section(
                'star',
                L10n.tr('نسمة ذكر على جنب الشاشة', 'Dhikr breeze at the edge'),
                OS.android
                    ? L10n.tr(
                        'كبسولة ذكر بتظهر ثواني فوق أي تطبيق — الفترة متزامنة مع إعدادات التنبيهات',
                        'A dhikr capsule over any app for a few seconds — interval stays synced with Alerts',
                      )
                    : L10n.tr(
                        'كبسولة ذكر هادية بتظهر ثواني على جنب الشاشة — الفترة متزامنة مع إعدادات التنبيهات',
                        'A calm dhikr capsule sliding at the edge — interval stays synced with Alerts',
                      ),
                [
                  _chip(
                    L10n.tr('شغّالة', 'On'),
                    s.dhikrFloat && s.effectiveDhikrEvery > 0,
                    _sideOn,
                  ),
                  _chip(L10n.tr('مقفولة', 'Off'), !s.dhikrFloat, () {
                    s.dhikrFloat = false;
                    Notify.rescheduleAll();
                  }),
                  if (OS.android && s.dhikrFloat && s.effectiveDhikrEvery > 0)
                    FutureBuilder<bool>(
                      key: ValueKey('cust_ov_${Notify.resumeTick.value}'),
                      future: AdhanNative.canDrawOverlays(),
                      builder: (_, snap) => snap.data == false
                          ? _chip(
                              L10n.tr(
                                'اسمح لها تظهر فوق التطبيقات',
                                'Allow display over apps',
                              ),
                              false,
                              () async {
                                await AdhanNative.overlayAccess();
                                Notify.rescheduleAll();
                              },
                            )
                          : const SizedBox.shrink(),
                    ),
                  for (final m in Settings.dhikrIntervals.where((m) => m > 0))
                    _chip(
                      Notify.formatDhikrInterval(m),
                      s.effectiveDhikrEvery == m,
                      () {
                        s.setSyncedDhikrEvery(m);
                        if (!s.dhikrFloat) s.dhikrFloat = true;
                        Notify.rescheduleAll();
                      },
                    ),
                  _customChip(
                    Settings.dhikrIntervals,
                    s.effectiveDhikrEvery,
                    'الوقت بين كل ذكر والتاني',
                    'Time between each dhikr',
                    (m) {
                      s.setSyncedDhikrEvery(m);
                      s.dhikrFloat = true;
                    },
                  ),
                  if (s.dhikrFloat && s.effectiveDhikrEvery > 0) ...[
                    _chip(
                      L10n.tr('خصّص شكلها ووقتها', 'Look & timing'),
                      false,
                      () {
                        showSideDhikrSheet(
                          context,
                          onChanged: () {
                            Notify.rescheduleAll();
                            if (mounted) setState(() {});
                          },
                        );
                      },
                    ),
                    _chip(L10n.tr('جرّب دلوقتي', 'Try now'), false, () async {
                      if (OS.android && !await AdhanNative.canDrawOverlays()) {
                        await AdhanNative.overlayAccess();
                        return;
                      }
                      await AdhanNative.sideDhikr(on: true);
                      await AdhanNative.sideDhikrPreview();
                    }),
                  ],
                ],
              ),
              // T-75: the live radio, same fields as its own screen
              ListenableBuilder(
                listenable: QuranRadio.I,
                builder: (_, _) => _section(
                  'radio',
                  L10n.tr('راديو القرآن', 'Qur’an radio'),
                  L10n.tr(
                    'إذاعات الدول مباشر، وبتسكت لوحدها مع الأذان',
                    'Live stations by country; they go quiet for the adhan',
                  ),
                  [
                    _chip(
                      QuranRadio.I.on
                          ? L10n.tr('وقّف الراديو', 'Stop the radio')
                          : L10n.tr('شغّل الراديو', 'Play the radio'),
                      QuranRadio.I.on,
                      () => QuranRadio.I.on
                          ? QuranRadio.I.stop()
                          : QuranRadio.I.play(
                              radioById(s.radioLast) ??
                                  radioNearest(s.lat, s.lng).first,
                            ),
                    ),
                    _chip(
                      L10n.tr('ترجع بعد الأذان', 'Come back after the adhan'),
                      s.radioAfterAdhan,
                      () => s.radioAfterAdhan = !s.radioAfterAdhan,
                    ),
                    _chip(
                      L10n.tr(
                        'تشتغل أول ما أفتح الراديو',
                        'Play as soon as I open it',
                      ),
                      s.radioAutoplay,
                      () => s.radioAutoplay = !s.radioAutoplay,
                    ),
                    _chip(
                      L10n.tr('كل الإذاعات', 'All stations'),
                      false,
                      () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const QuranRadioScreen(),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              // T-46: the «صلِّ على النبي ﷺ» reminder, fully tunable from the hub
              // (same Settings as Alerts → stays in sync both ways).
              _section(
                'heart',
                L10n.tr('الصلاة على النبي ﷺ', 'Salawat on the Prophet ﷺ'),
                L10n.tr(
                  'تذكير منفصل بصوت «صلّ على النبي» — مبيجيش جنب الأذان ولا في وقت الهدوء',
                  'A separate reminder in its own voice — never next to the adhan or in quiet hours',
                ),
                [
                  _chip(L10n.tr('مقفول', 'Off'), s.salawatEvery == 0, () {
                    s.salawatEvery = 0;
                    Notify.rescheduleAll();
                  }),
                  for (final m in Settings.salawatIntervals.where((m) => m > 0))
                    _chip(
                      Notify.formatDhikrInterval(m),
                      s.salawatEvery == m,
                      () {
                        s.salawatEvery = m;
                        Notify.rescheduleAll();
                      },
                    ),
                  _customChip(
                    Settings.salawatIntervals,
                    s.salawatEvery,
                    'ذكّرني أصلّي على النبي ﷺ كل',
                    'Remind me to send blessings every',
                    (m) => s.salawatEvery = m,
                  ),
                  if (s.salawatEvery > 0) ...[
                    _subLabel(L10n.tr('من الساعة', 'From')),
                    for (final h in salawatStartHours)
                      _chip(salawatHourLabel(h), s.salawatFrom == h * 60, () {
                        s.salawatFrom = h * 60;
                        Notify.rescheduleAll();
                      }),
                    _subLabel(L10n.tr('لحد الساعة', 'Until')),
                    for (final h in salawatEndHours)
                      _chip(salawatHourLabel(h), s.salawatTo == h * 60, () {
                        s.salawatTo = h * 60;
                        Notify.rescheduleAll();
                      }),
                    _subLabel(L10n.tr('الصوت', 'Sound')),
                    for (final (k, ar, en) in const [
                      ('voice', 'صلّ على النبي', 'Salli ala an-Nabi'),
                      ('system', 'صوت الموبايل', 'Phone sound'),
                      ('silent', 'صامت', 'Silent'),
                    ])
                      _chip(L10n.tr(ar, en), s.salawatSound == k, () {
                        s.salawatSound = k;
                        Notify.rescheduleAll();
                      }),
                    _subLabel(''),
                    _chip(
                      L10n.tr('الجمعة الضعف', 'Twice on Friday'),
                      s.salawatFriday,
                      () {
                        s.salawatFriday = !s.salawatFriday;
                        Notify.rescheduleAll();
                      },
                    ),
                    _chip(L10n.tr('جرّب دلوقتي', 'Try now'), false, () async {
                      await Notify.requestNotifications();
                      await Notify.preview('salawat');
                    }),
                  ],
                ],
              ),
              // T-111: same Settings field as Alerts (AGENTS.md §9)
              _section(
                'info',
                L10n.tr(
                  'أعياد غير المسلمين في بلدك',
                  'Non-Muslim feasts near you',
                ),
                L10n.tr(
                  'اللي ينصّ عليه الدين فيها، ليلة العيد ويومه',
                  'What the religion says about them, the night before and on the day',
                ),
                [
                  _chip(L10n.tr('مقفول', 'Off'), !s.feastNotes, () {
                    s.feastNotes = false;
                    Notify.rescheduleAll();
                  }),
                  _chip(L10n.tr('مفعّل', 'On'), s.feastNotes, () {
                    s.feastNotes = true;
                    Notify.rescheduleAll();
                  }),
                ],
              ),
              // T-79: same Settings field as Alerts (AGENTS.md §9)
              _section(
                'moon',
                L10n.tr('قيام الليل', 'Night prayer'),
                L10n.tr(
                  'تنبيه أول ما يبدأ الثلث الأخير من الليل',
                  'As the last third of the night begins',
                ),
                [
                  _chip(L10n.tr('مقفول', 'Off'), !s.nightReminder, () {
                    s.nightReminder = false;
                    Notify.rescheduleAll();
                  }),
                  _chip(L10n.tr('مفعّل', 'On'), s.nightReminder, () async {
                    s.nightReminder = true;
                    await Notify.requestNotifications();
                    await Notify.rescheduleAll();
                  }),
                ],
              ),
              // T-86: same Settings field as Alerts (AGENTS.md §9)
              _section(
                'moon',
                L10n.tr('محاسبة النفس', 'Nightly self-reflection'),
                L10n.tr(
                  'بعد العشاء، وتتكرر لحد ما تخلّصها',
                  'After Isha, repeating until you finish it',
                ),
                [
                  for (final m in Muhasabah.intervals)
                    _chip(
                      Notify.formatDhikrInterval(m),
                      s.reflectEvery == m,
                      () {
                        s.reflectEvery = m;
                        Notify.rescheduleAll();
                      },
                    ),
                ],
              ),
              // T-58: same Settings fields as Alerts (AGENTS.md §9)
              _section(
                'sound',
                L10n.tr('تسكيت الأذان', 'Silencing the adhan'),
                OS.android
                    ? L10n.tr(
                        'اختار الطرق اللي تسكّت بيها الأذان وهو شغال',
                        'Choose how you silence the adhan while it plays',
                      )
                    : adhanStopNote(false),
                [
                  for (final w in adhanStopWays)
                    _chip(w.title(), w.get(s), () {
                      w.set(s, !w.get(s));
                      Notify.rescheduleAll();
                    }),
                ],
              ),
              _section(
                'type',
                L10n.tr('الأرقام', 'Digits'),
                L10n.tr(
                  'شكل الأرقام في المواقيت والعدّادات',
                  'How numbers look in times and counters',
                ),
                [
                  _chip(
                    L10n.tr('تلقائي', 'Auto'),
                    s.digits == 'auto',
                    () => s.digits = 'auto',
                  ),
                  _chip(
                    '١٢:٣٠ ${L10n.tr('عربي', 'Arabic')}',
                    s.digits == 'arabic',
                    () => s.digits = 'arabic',
                  ),
                  _chip(
                    '12:30 ${L10n.tr('إنجليزي', 'Latin')}',
                    s.digits == 'latin',
                    () => s.digits = 'latin',
                  ),
                ],
              ),
              _section(
                'bell',
                L10n.tr('الاهتزاز', 'Haptics'),
                L10n.tr(
                  'اهتزاز خفيف مع اللمس والتسبيح',
                  'A gentle tap feel on touches and tasbih',
                ),
                [
                  _chip(
                    L10n.tr('مفعّل', 'On'),
                    s.haptics,
                    () => s.haptics = true,
                  ),
                  _chip(
                    L10n.tr('مقفول', 'Off'),
                    !s.haptics,
                    () => s.haptics = false,
                  ),
                ],
              ),
              _section(
                'loop',
                L10n.tr('الحركة', 'Motion'),
                L10n.tr(
                  'تهدئة الحركة واللمعان والانتقالات',
                  'Calm the drift, shimmer and transitions',
                ),
                [
                  _chip(
                    L10n.tr('حركة كاملة', 'Full motion'),
                    !s.reduceMotion,
                    () => s.reduceMotion = false,
                  ),
                  _chip(
                    L10n.tr('حركة أقل', 'Reduce motion'),
                    s.reduceMotion,
                    () => s.reduceMotion = true,
                  ),
                ],
              ),
              _khushoo(),
              _order(),
              const SizedBox(height: 6),
              GlassButton(
                L10n.tr('رجوع للإعدادات الأصلية', 'Reset to AWBAH defaults'),
                onTap: _reset,
                height: 48,
              ),
            ],
          ),
          // T-37 (phone): cards pass under a frosted veil, not the title
          const HeaderVeil(),
          Positioned(
            top: top + 10,
            left: 16,
            right: 16,
            child: Row(
              children: [
                HeaderChip.back(context),
                const SizedBox(width: 12),
                Text(
                  L10n.tr('تخصيص الواجهة', 'Customize'),
                  style: SK.t(20, w: FontWeight.w400),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
