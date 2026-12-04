import 'dart:async';
import 'dart:ui' show FontFeature;

import 'package:flutter/services.dart';
import 'package:hijri/hijri_calendar.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../data/adhkar.dart';
import '../data/l10n.dart';
import '../data/prayer.dart';
import '../data/settings.dart';
import '../services/os.dart';
import '../services/notify.dart';
import '../services/updates.dart';
import '../theme.dart';
import '../widgets/ico.dart';
import '../widgets/motion.dart';
import 'about.dart';
import 'features.dart';
import 'hisn.dart';
import 'home.dart';
import 'profile.dart';
import 'quran_screens.dart';
import 'settings_screen.dart';
import 'customize.dart';
import '../services/haptics.dart';

class TodayTab extends StatefulWidget {
  const TodayTab({super.key, required this.onGo});
  final void Function(int tab) onGo;
  @override
  State<TodayTab> createState() => _TodayTabState();
}

class _TodayTabState extends State<TodayTab> {
  Timer? timer;
  DateTime now = PrayerEngine.now();
  int dayOffset = 0; // browse other days with the arrows
  bool remindersOk = true;
  UpdateInfo? update;

  @override
  void initState() {
    super.initState();
    _checkReminders();
    _checkUpdate();
    // the page itself only rebuilds once a minute; the seconds tick inside [_Countdown]
    timer = Timer.periodic(const Duration(seconds: 20), (_) {
      final n = PrayerEngine.now();
      if (n.minute != now.minute) setState(() => now = n);
    });
  }

  Future<void> _checkUpdate() async {
    final u = await UpdateChecker.check();
    if (mounted && u != null) setState(() => update = u);
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  /// Like WeMuslim's "fix problems for prayer reminder": warn when Android may delay the adhan.
  Future<void> _checkReminders() async {
    if (!OS.android) return; // battery/exact-alarm limits exist only on Android
    try {
      final ok = await Notify.batteryOk() && await Notify.exactOk();
      if (mounted) setState(() => remindersOk = ok);
    } catch (_) {}
  }

  Future<void> _fixReminders() async {
    await Notify.requestBattery();
    await _checkReminders();
    if (!remindersOk && mounted) _push(const AlertsSettings());
  }

  void _share(DayTimes day) {
    final s = Settings.I;
    final lines = [
      for (final p in Prayer.values)
        '${prayerLabel(p, day.date)}: ${fmtTime(day.times[p]!)}',
    ];
    SharePlus.instance.share(
      ShareParams(
        text:
            'مواقيت الصلاة · ${s.city}\n${weekday(day.date)} ${gregorianFull(day.date)} · ${hijriLabel(day.date, adjust: s.hijriAdjust)}\n\n${lines.join('\n')}\n\nمن تطبيق أوبة',
      ),
    );
  }

  void _push(Widget w) =>
      Navigator.push(context, MaterialPageRoute(builder: (_) => w));

  @override
  Widget build(BuildContext context) {
    final s = Settings.I;
    final viewDay = PrayerEngine.todayDate().add(Duration(days: dayOffset));
    final day = PrayerEngine.forDate(viewDay);
    final (next, at) = PrayerEngine.next(now);
    final left = at.difference(now);
    final nearness = 1 - (left.inSeconds.clamp(0, 3600) / 3600);
    final (mid, lastThird) = PrayerEngine.night(viewDay);

    return TabPage(
      image: 'assets/bg/${next.name}.jpg',
      nearness: nearness,
      sheetTop: 190,
      header: Row(
        children: [
          PressScale(
            onTap: () => _push(const ProfileScreen()),
            child: Glass(
              radius: 999,
              blur: 16,
              tint: SK.chipTint,
              border: SK.glassBorder,
              padding: const EdgeInsets.all(8),
              child: Ico('user', size: 18, color: SK.lilacSoft),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: HeaderChip(
                onTap: () => _push(const LocationSettings()),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Ico('pin', size: 15, color: SK.lilac),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        s.city,
                        overflow: TextOverflow.ellipsis,
                        style: SK.t(13, w: FontWeight.w500),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          PressScale(
            onTap: () => _push(const CustomizeScreen()),
            child: Glass(
              radius: 999,
              blur: 16,
              tint: SK.chipTint,
              border: SK.glassBorder,
              padding: const EdgeInsets.all(8),
              child: Semantics(
                label: L10n.tr('تخصيص الواجهة', 'Customize'),
                child: Ico('sliders', size: 18, color: SK.lilacSoft),
              ),
            ),
          ),
          const SizedBox(width: 8),
          PressScale(
            onTap: () => showMuteSheet(context).then((_) => setState(() {})),
            child: Glass(
              radius: 999,
              blur: 16,
              tint: s.muted ? SK.lilac.withValues(alpha: 0.25) : SK.chipTint,
              border: SK.glassBorder,
              padding: const EdgeInsets.all(8),
              child: Ico(
                s.muted ? 'bellOff' : 'bell',
                size: 18,
                color: s.muted ? SK.candle : SK.lilacSoft,
              ),
            ),
          ),
        ],
      ),
      sheet: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (update != null) ...[
            Glass(
              radius: 20,
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Ico('download', size: 17, color: SK.candle),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          L10n.tr('نسخة جديدة من أوبة', 'New AWBAH version') +
                              ' (${arabicDigitsStr(update!.version)})',
                          style: SK.t(13.5, w: FontWeight.w500),
                        ),
                      ),
                      GestureDetector(
                        onTap: () {
                          UpdateChecker.dismiss(update!.version);
                          setState(() => update = null);
                        },
                        child: Padding(
                          padding: EdgeInsets.all(4),
                          child: Ico('close', size: 15, color: SK.text3),
                        ),
                      ),
                    ],
                  ),
                  if (update!.notes.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      update!.notes,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: SK.t(12, c: SK.text2, h: 1.5),
                    ),
                  ],
                  const SizedBox(height: 8),
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: GestureDetector(
                      onTap: () => showUpdateSheet(context, update!),
                      child: Text(
                        L10n.tr(
                          'عرض المميزات وتحميل التحديث ←',
                          'View changelog & download ←',
                        ),
                        style: SK.t(12.5, w: FontWeight.w600, c: SK.lilac),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
          ],
          MotionReveal(
            index: 0,
            child: LiquidShimmer(
              radius: 26,
              child: Glass(
                radius: 26,
                blur: 14,
                glow: SK.candle,
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                next == Prayer.dhuhr && isFriday(at)
                                    ? L10n.tr('صلاة الجمعة بعد', 'Jumu’ah in')
                                    : L10n.tr('الصلاة القادمة', 'Next Prayer'),
                                style: SK.t(12.5, c: SK.text3),
                              ),
                              Text(
                                L10n.isEn
                                    ? L10n.prayer(next)
                                    : prayerLabel(next, at),
                                style: SK.t(26, w: FontWeight.w300, h: 1.3),
                              ),
                            ],
                          ),
                        ),
                        LilacGlass(
                          radius: 999,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          child: Text(
                            '${L10n.tr('الأذان', 'Adhan')} ${fmtTime(at)}',
                            style: SK.t(12.5, c: SK.lilacSoft),
                          ),
                        ),
                      ],
                    ),
                    _Countdown(at: at),
                  ],
                ),
              ),
            ),
          ),
          if (s.muted)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                'الأذان صامت لحد ${gregorianLabel(s.muteUntilTime!)} ${fmtTime(s.muteUntilTime!)}',
                style: SK.t(12, c: SK.candle),
              ),
            ),
          if (!remindersOk) ...[
            const SizedBox(height: 10),
            GestureDetector(
              onTap: _fixReminders,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 11,
                ),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(18),
                  color: SK.candle.withValues(alpha: 0.10),
                  border: Border.all(color: SK.candle.withValues(alpha: 0.4)),
                ),
                child: Row(
                  children: [
                    Ico('alarm', size: 18, color: SK.candle),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        L10n.tr(
                          'الأذان ممكن يتأخر على موبايلك',
                          'The adhan may be late on your phone',
                        ),
                        style: SK.t(13.5, c: SK.pearl),
                      ),
                    ),
                    Text(
                      L10n.tr('ظبّطها', 'Fix it'),
                      style: SK.t(13, w: FontWeight.w600, c: SK.candle),
                    ),
                  ],
                ),
              ),
            ),
          ],
          // Today's cards, in the order chosen in Customize (Settings.todayOrder).
          for (final id in s.todayOrder)
            ...switch (id) {
              'date' => [
                const SizedBox(height: 12),
                // date strip with day navigation (Gregorian + Hijri)
                MotionReveal(
                  index: 0,
                  child: Glass(
                    radius: 18,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 2,
                    ),
                    child: Row(
                      children: [
                        IconButton(
                          onPressed: () => setState(() => dayOffset--),
                          icon: Ico('back', size: 16, color: SK.text2),
                        ),
                        Expanded(
                          child: GestureDetector(
                            onTap: () => setState(() => dayOffset = 0),
                            child: Column(
                              children: [
                                Text(
                                  '${weekday(viewDay)} · ${gregorianFull(viewDay)}',
                                  style: SK.t(13, w: FontWeight.w500),
                                ),
                                Text(
                                  hijriLabel(viewDay, adjust: s.hijriAdjust),
                                  style: SK.t(
                                    11.5,
                                    c: dayOffset == 0 ? SK.lilac : SK.candle,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        IconButton(
                          onPressed: () => setState(() => dayOffset++),
                          icon: Ico('fwd', size: 16, color: SK.text2),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
              'prayers' => [
                const SizedBox(height: 10),
                MotionReveal(
                  index: 1,
                  child: Glass(
                    radius: 26,
                    padding: const EdgeInsets.all(6),
                    child: Column(
                      children: [
                        for (final p in Prayer.values) _row(p, day, next, at),
                      ],
                    ),
                  ),
                ),
              ],
              'night' => [
                const SizedBox(height: 10),
                MotionReveal(
                  index: 2,
                  child: Row(
                    children: [
                      Expanded(
                        child: _nightChip(
                          L10n.tr('منتصف الليل', 'Midnight'),
                          mid,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _nightChip(
                          L10n.tr('الثلث الأخير', 'Last Third'),
                          lastThird,
                        ),
                      ),
                      const SizedBox(width: 8),
                      PressScale(
                        onTap: () => _share(day),
                        child: Glass(
                          radius: 999,
                          padding: const EdgeInsets.all(10),
                          child: Ico('share', size: 16, color: SK.lilacSoft),
                        ),
                      ),
                    ],
                  ),
                ),
                if (nextOccasion(now, s.hijriAdjust) case final o?) ...[
                  const SizedBox(height: 10),
                  MotionReveal(index: 3, child: OccasionChip(o)),
                ],
              ],
              'context' => [
                const SizedBox(height: 14),
                MotionReveal(index: 3, child: _context(context, next)),
              ],
              'features' => [
                const SizedBox(height: 14),
                // AlMosaly-style feature grid, in Sakina's glass
                MotionReveal(
                  index: 4,
                  child: Glass(
                    radius: 26,
                    padding: const EdgeInsets.fromLTRB(6, 12, 6, 6),
                    child: GridView.count(
                      crossAxisCount: 4,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      childAspectRatio: 0.86,
                      children: [
                        _feat(
                          'quran',
                          L10n.tr('المصحف', 'Mushaf'),
                          () => openMushaf(context),
                        ),
                        _feat(
                          'shield',
                          L10n.tr('الأذكار', 'Adhkar'),
                          () => widget.onGo(2),
                        ),
                        _feat(
                          'beads',
                          L10n.tr('السبحة', 'Tasbih'),
                          () => _push(const TasbihScreen()),
                        ),
                        _feat(
                          'qibla',
                          L10n.tr('القبلة', 'Qibla'),
                          () => widget.onGo(3),
                        ),
                        _feat(
                          'hands',
                          L10n.tr('الدعاء', 'Du’a'),
                          () => _push(const DuaScreen()),
                        ),
                        _feat(
                          'book',
                          L10n.tr('الختمة', 'Khatma'),
                          () => _push(const KhatmaScreen()),
                        ),
                        _feat(
                          'check',
                          L10n.tr('طاعاتك', 'Deeds'),
                          () => _push(const DeedsScreen()),
                        ),
                        _feat(
                          'grid',
                          L10n.tr('المزيد', 'More'),
                          () => widget.onGo(4),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
              'ayah' => [
                const SizedBox(height: 14),
                MotionReveal(
                  index: 5,
                  child: Glass(
                    radius: 24,
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          L10n.tr('آية اليوم', 'Ayah of the Day'),
                          style: SK.t(12, c: SK.lilac),
                        ),
                        const SizedBox(height: 6),
                        Center(
                          child: Text(
                            'أَلَا بِذِكۡرِ ٱللَّهِ تَطۡمَئِنُّ ٱلۡقُلُوبُ',
                            style: TextStyle(
                              fontFamily: SK.quran,
                              fontSize: 24,
                              height: 2,
                              color: SK.pearl,
                            ),
                          ),
                        ),
                        Text(
                          L10n.tr('سورة الرعد · 28', 'Surah Ar-Ra’d · 28'),
                          style: SK.t(12, c: SK.text3),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
              _ => const <Widget>[],
            },
        ],
      ),
    );
  }

  Widget _nightChip(String label, DateTime t) => Glass(
    radius: 999,
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(label, style: SK.t(12, c: SK.text2)),
        const SizedBox(width: 6),
        Text(
          fmtTime(t),
          style: SK.t(12.5, w: FontWeight.w500, c: SK.lilacSoft),
        ),
      ],
    ),
  );

  Widget _feat(String icon, String label, VoidCallback onTap) => PressScale(
    scale: 0.94,
    onTap: () {
      Haptics.selectionClick();
      onTap();
    },
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        LilacGlass(
          radius: 16,
          padding: const EdgeInsets.all(12),
          child: Ico(icon, size: 22, color: SK.lilacSoft),
        ),
        const SizedBox(height: 6),
        Text(
          label,
          textAlign: TextAlign.center,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: SK.t(11.5),
        ),
      ],
    ),
  );

  Widget _row(Prayer p, DayTimes day, Prayer next, DateTime nextAt) {
    final s = Settings.I;
    final t = day.times[p]!;
    final isNext = p == next && t == nextAt;
    final passed = t.isBefore(now) && !isNext;
    final isSunrise = p == Prayer.sunrise;
    final today = dayOffset == 0;
    final prayed = today && (s.prayedToday[p.name] ?? false);
    final alert = s.alerts[p.name];

    final mode = alert?.mode ?? 3;
    // Sound mode beside the name (tap cycles: full adhan → short → beep → silent), as in WeMuslim.
    Widget? sound;
    if (!isSunrise && alert != null) {
      const icons = ['bellOff', 'bell', 'sound', 'sound'];
      const tips = ['صامت', 'تنبيه بس', 'أذان قصير', 'أذان كامل'];
      sound = GestureDetector(
        onTap: () {
          Haptics.selectionClick();
          alert.mode = (mode + 3) % 4; // 3 → 2 → 1 → 0 → 3
          s.save();
          Notify.rescheduleAll();
          setState(() {});
          ScaffoldMessenger.of(context).hideCurrentSnackBar();
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              duration: const Duration(milliseconds: 1400),
              backgroundColor: SK.plum,
              content: Text(
                '${prayerLabel(p, day.date)}: ${tips[alert.mode]}',
                style: SK.t(13),
              ),
            ),
          );
        },
        child: Padding(
          padding: const EdgeInsetsDirectional.only(start: 8, end: 4),
          child: Opacity(
            opacity: mode == 2 ? 0.6 : 1,
            child: Ico(
              icons[mode],
              size: 16,
              color: mode == 0 ? SK.text3 : (isNext ? SK.candle : SK.lilac),
            ),
          ),
        ),
      );
    }

    // "I prayed" check, always visible like WeMuslim; enabled once the time has come (today only).
    Widget? action;
    if (!isSunrise) {
      final can = today && passed;
      action = IconButton(
        tooltip: !can
            ? 'لسه وقتها مجاش'
            : (prayed ? 'إلغاء: صلّيت' : 'سجّل إنك صلّيت'),
        onPressed: can
            ? () {
                Haptics.lightImpact();
                s.markPrayed(p.name, !prayed);
                setState(() {});
              }
            : null,
        icon: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          width: 22,
          height: 22,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: prayed ? SK.lilac : Colors.transparent,
            border: Border.all(
              color: prayed
                  ? SK.lilac
                  : (can ? SK.text2 : SK.text3.withValues(alpha: 0.35)),
              width: 1.6,
            ),
          ),
          child: prayed
              ? Center(child: Ico('check', size: 13, color: SK.ink))
              : null,
        ),
      );
    }

    final content = SizedBox(
      height: isSunrise ? 38 : 46,
      child: Row(
        children: [
          const SizedBox(width: 10),
          SizedBox(
            width: 26,
            child: Ico(
              _icon(p),
              size: 18,
              color: isNext ? SK.candle : SK.text3,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            L10n.isEn ? L10n.prayer(p) : prayerLabel(p, day.date),
            style: SK.t(
              isSunrise ? 13.5 : 15,
              w: isNext ? FontWeight.w500 : FontWeight.w400,
              c: isSunrise ? SK.text3 : (passed ? SK.text2 : SK.pearl),
            ),
          ),
          ?sound,
          const Spacer(),
          Text(
            fmtTime(t),
            style: SK.t(
              isSunrise ? 13.5 : 15,
              w: isNext ? FontWeight.w500 : FontWeight.w400,
              c: isNext
                  ? SK.candle
                  : (isSunrise ? SK.text3 : (passed ? SK.text2 : SK.pearl)),
            ),
          ),
          SizedBox(width: 44, child: action),
        ],
      ),
    );
    return isNext && today
        ? LiquidShimmer(
            radius: 20,
            child: LilacGlass(radius: 20, child: content),
          )
        : content;
  }

  String _icon(Prayer p) => switch (p) {
    Prayer.fajr => 'dawn',
    Prayer.sunrise => 'sunrise',
    Prayer.dhuhr => 'sun',
    Prayer.asr => 'cloudSun',
    Prayer.maghrib => 'sunset',
    Prayer.isha => 'moon',
  };

  Widget _context(BuildContext context, Prayer next) {
    final friday = isFriday(now);
    final (
      String icon,
      String title,
      String sub,
      VoidCallback go,
    ) = switch (next) {
      Prayer.fajr => (
        'moon',
        'أذكار المساء',
        'قبل ما تنام',
        () => openChapter(context, chapters[1]),
      ),
      Prayer.dhuhr || Prayer.asr when friday => (
        'quran',
        'سورة الكهف',
        'الجمعة · 110 آيات',
        () => openSurah(context, 18),
      ),
      Prayer.dhuhr || Prayer.asr => (
        'sun',
        'أذكار الصباح',
        'لو لسه ما قريتهاش',
        () => openChapter(context, chapters[0]),
      ),
      _ => (
        'moon',
        'أذكار المساء',
        'وقتها دلوقتي',
        () => openChapter(context, chapters[1]),
      ),
    };
    return PressScale(
      onTap: go,
      child: Glass(
        radius: 24,
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            LilacGlass(
              radius: 14,
              padding: const EdgeInsets.all(11),
              child: Ico(icon, size: 20, color: SK.lilacSoft),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'عمل اليوم والليلة · $title',
                    style: SK.t(15, w: FontWeight.w500),
                  ),
                  Text(sub, style: SK.t(12.5, c: SK.text3)),
                ],
              ),
            ),
            Ico('fwd', size: 18, color: SK.text3),
          ],
        ),
      ),
    );
  }
}

/// The ticking countdown, isolated so only these digits rebuild every second.
class _Countdown extends StatefulWidget {
  const _Countdown({required this.at});
  final DateTime at;
  @override
  State<_Countdown> createState() => _CountdownState();
}

class _CountdownState extends State<_Countdown> {
  late Timer t;
  @override
  void initState() {
    super.initState();
    t = Timer.periodic(const Duration(seconds: 1), (_) => setState(() {}));
  }

  @override
  void dispose() {
    t.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    var left = widget.at.difference(DateTime.now());
    if (left.isNegative) left = Duration.zero;
    final hm = '${two(left.inHours)}:${two(left.inMinutes % 60)}';
    final ss = two(left.inSeconds % 60);
    const tab = [FontFeature.tabularFigures()];
    return RepaintBoundary(
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.end,
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Text(
              hm,
              style: SK
                  .t(56, w: FontWeight.w200, h: 1.05, ls: -1.5)
                  .copyWith(fontFeatures: tab),
            ),
            Text(
              ':',
              style: SK.t(56, w: FontWeight.w200, c: SK.text3, h: 1.05),
            ),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 220),
              transitionBuilder: (c, a) => FadeTransition(
                opacity: a,
                child: SlideTransition(
                  position: Tween(
                    begin: const Offset(0, -0.15),
                    end: Offset.zero,
                  ).animate(a),
                  child: c,
                ),
              ),
              child: Text(
                ss,
                key: ValueKey(ss),
                style: SK
                    .t(
                      56,
                      w: FontWeight.w200,
                      c: SK.candle.withValues(alpha: 0.85),
                      h: 1.05,
                    )
                    .copyWith(fontFeatures: tab),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// AlMosaly's "سكون": silence the adhan for a while, the way you choose.
Future<void> showMuteSheet(BuildContext context) {
  final s = Settings.I;
  return showModalBottomSheet(
    context: context,
    backgroundColor: Colors.transparent,
    builder: (ctx) {
      Future<void> pick(DateTime? until) async {
        Haptics.mediumImpact();
        await Notify.muteUntil(until);
        if (ctx.mounted) Navigator.pop(ctx);
      }

      final now = DateTime.now();
      final (_, nextAt) = PrayerEngine.next(now);
      final endOfDay = DateTime(now.year, now.month, now.day, 23, 59);
      Widget opt(String label, DateTime? until) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: GlassButton(label, onTap: () => pick(until)),
      );
      return Sheet(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 30),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(child: Ico('bellOff', size: 30, color: SK.lilac)),
            const SizedBox(height: 8),
            Text(
              'سكون',
              textAlign: TextAlign.center,
              style: SK.t(24, w: FontWeight.w300),
            ),
            Text(
              'اكتم صوت الأذان للمدة اللي تختارها. هيوصلك تنبيه هادي بدل الأذان.',
              textAlign: TextAlign.center,
              style: SK.t(13, c: SK.text2, h: 1.6),
            ),
            const SizedBox(height: 16),
            opt('الصلاة القادمة فقط', nextAt.add(const Duration(minutes: 1))),
            opt('كل التنبيهات لنهاية اليوم', endOfDay),
            opt('كل التنبيهات لثلاثة أيام', now.add(const Duration(days: 3))),
            opt('كل التنبيهات لخمسة أيام', now.add(const Duration(days: 5))),
            if (s.muted) ...[
              const SizedBox(height: 4),
              PearlButton('رجّع الأذان دلوقتي', onTap: () => pick(null)),
            ],
          ],
        ),
      );
    },
  );
}

/// The next occasion worth counting down to (Ramadan, Eid, Arafah, Ashura), within 120 days.
(String, int)? nextOccasion(DateTime now, int adjust) {
  final today = DateTime(now.year, now.month, now.day);
  for (var d = 0; d <= 120; d++) {
    final h = HijriCalendar.fromDate(today.add(Duration(days: d + adjust)));
    final name = switch ((h.hMonth, h.hDay)) {
      (9, 1) => 'رمضان',
      (10, 1) => 'عيد الفطر',
      (12, 9) => 'يوم عرفة',
      (12, 10) => 'عيد الأضحى',
      (1, 10) => 'عاشوراء',
      _ => null,
    };
    if (name != null) return (name, d);
  }
  return null;
}

class OccasionChip extends StatelessWidget {
  const OccasionChip(this.o, {super.key});
  final (String, int) o;
  @override
  Widget build(BuildContext context) {
    final (name, days) = o;
    final label = days == 0
        ? 'النهارده $name'
        : (days == 1 ? 'بكره $name' : 'يوم على $name');
    return Container(
      padding: const EdgeInsets.fromLTRB(8, 8, 16, 8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(999),
        gradient: LinearGradient(
          colors: [
            SK.candle.withValues(alpha: 0.14),
            SK.isDark ? SK.pearl.withValues(alpha: 0.03) : SK.glassTint,
          ],
        ),
        border: Border.all(color: SK.candle.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          if (days > 1)
            Container(
              width: 40,
              height: 40,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: SK.candle,
              ),
              child: Text(
                '$days',
                style: SK.t(15, w: FontWeight.w600, c: SK.ink),
              ),
            )
          else
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: SK.candle,
              ),
              child: Center(child: Ico('moon', size: 18, color: SK.ink)),
            ),
          const SizedBox(width: 12),
          Expanded(child: Text(label, style: SK.t(14))),
          Ico('moon', size: 16, color: SK.candle),
        ],
      ),
    );
  }
}
