import 'dart:async';
import 'dart:math' as math;

import 'package:hijri/hijri_calendar.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/days.dart';
import '../data/hisn_takhrij.dart';
import '../data/isnad.dart';
import '../data/adhkar.dart';
import '../data/adhkar_meanings.dart';
import '../data/dhikr_kind.dart';
import '../data/hijri_virtues.dart';
import '../data/short_adhkar.dart';
import '../data/l10n.dart';
import '../data/neighbour_feasts.dart';
import '../data/prayer.dart';
import '../data/quran.dart' show sepAr, uiDigits;
import '../data/settings.dart';
import '../services/achievements.dart';
import '../services/muhasabah.dart';
import '../services/notify.dart';
import 'record.dart' show showMuhasabahSheet;
import '../services/release_notes.dart';
import '../services/updates.dart';
import '../theme.dart';
import '../widgets/duration_picker.dart';
import '../widgets/ico.dart';
import '../widgets/motion.dart';
import '../widgets/neighbour_feast.dart';
import '../widgets/mihrab_frame.dart';
import 'about.dart';
import 'achievements_screen.dart';
import 'features.dart';
import 'hisn.dart';
import 'home.dart';
import 'profile.dart';
import 'quran_screens.dart';
import 'settings_screen.dart';
import 'customize.dart';
import 'qibla.dart';
import '../services/haptics.dart';
import '../widgets/pro_list.dart';

class TodayTab extends StatefulWidget {
  const TodayTab({super.key, required this.onGo});
  final void Function(int tab) onGo;
  @override
  State<TodayTab> createState() => _TodayTabState();
}

class _TodayTabState extends State<TodayTab> with WidgetsBindingObserver {
  Timer? timer;
  DateTime now = PrayerEngine.now();
  int dayOffset = 0; // browse other days with the arrows
  int _virtueShift = 0;
  List<DeliveryIssue> _issues = const [];
  UpdateInfo? update;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _checkReminders();
    _checkUpdate();
    // the page itself only rebuilds once a minute; the seconds tick inside [_Countdown]
    timer = Timer.periodic(const Duration(seconds: 20), (_) {
      final n = PrayerEngine.now();
      if (n.minute != now.minute) {
        Settings.I.newDay();
        setState(() => now = n);
      }
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _checkReminders();
  }

  Future<void> _checkUpdate() async {
    final u = await UpdateChecker.check();
    if (mounted && u != null) setState(() => update = u);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    timer?.cancel();
    super.dispose();
  }

  /// Checks notification, exact alarm, battery optimization, and floating-dhikr permissions.
  Future<void> _checkReminders() async {
    try {
      final issues = await Notify.diagnoseDelivery();
      if (mounted) setState(() => _issues = issues);
    } catch (_) {}
  }

  Future<void> _fixIssue(DeliveryIssue issue) async {
    Haptics.selectionClick();
    await Notify.fixDeliveryIssue(issue.kind);
    await _checkReminders();
    if (issue.kind == DeliveryIssueKind.notifications) {
      UpdateChecker.check();
    }
  }

  void _share(DayTimes day) {
    final s = Settings.I;
    final lines = [
      for (final p in Prayer.values)
        '${uiPrayerLabel(p, day.date)}: ${fmtTime(day.times[p]!)}',
    ];
    SharePlus.instance.share(
      ShareParams(
        text: L10n.tr(
          'مواقيت الصلاة · ${s.city}\n${weekday(day.date)} ${gregorianFull(day.date)} · ${hijriLabel(day.date, adjust: s.hijriAdjust)}\n\n${lines.join('\n')}\n\nمن تطبيق أوبة',
          'Prayer times · ${L10n.city(s.city)}\n${uiWeekday(day.date)}, ${uiGregorianFull(day.date)} · ${uiHijriLabel(day.date, adjust: s.hijriAdjust)}\n\n${lines.join('\n')}\n\nfrom the AWBAH app',
        ),
      ),
    );
  }

  void _push(Widget w) => Navigator.push(
    context,
    MaterialPageRoute(builder: (_) => w),
  ).then((_) => _checkReminders());

  @override
  Widget build(BuildContext context) {
    final s = Settings.I;
    final viewDay = PrayerEngine.todayDate().plusDays(dayOffset);
    final day = PrayerEngine.forDate(viewDay);
    final (next, at) = PrayerEngine.next(now);
    final left = at.difference(now);
    final nearness = 1 - (left.inSeconds.clamp(0, 3600) / 3600);
    final (mid, lastThird) = PrayerEngine.night(viewDay);

    return TabPage(
      image: 'assets/bg/${next.name}.jpg',
      nearness: nearness,
      sheetTop: 190,
      // T-26: city first, then ONE grouped glass capsule holding the quick
      // actions (not three separate round buttons around a chip).
      header: Row(
        children: [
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
                        L10n.city(s.city),
                        overflow: TextOverflow.ellipsis,
                        style: SK.t(13, w: FontWeight.w500),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Glass(
            radius: 16,
            blur: 16,
            tint: SK.chipTint,
            border: SK.glassBorder,
            padding: const EdgeInsets.symmetric(horizontal: 3),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _capBtn(
                  s.muted ? 'bellOff' : 'bell',
                  L10n.tr('كتم الأذان', 'Mute adhan'),
                  () =>
                      showMuteSheet(context)
                          .then((_) => mounted ? setState(() {}) : null),
                  hot: s.muted,
                ),
                _capSep(),
                // T-72: Qibla left the bar — one tap from Today
                _capBtn(
                  'qibla',
                  L10n.tr('القبلة', 'Qibla'),
                  () => _push(const QiblaScreen()),
                ),
                _capSep(),
                _capBtn(
                  'sliders',
                  L10n.tr('تخصيص الواجهة', 'Customize'),
                  () => _push(const CustomizeScreen()),
                ),
                _capSep(),
                _capBtn(
                  'user',
                  L10n.tr('حسابك', 'Profile'),
                  () => _push(const ProfileScreen()),
                ),
              ],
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
                          '${L10n.tr('نسخة جديدة من أوبة', 'New AWBAH version')} (${L10n.isEn ? update!.version : arabicDigitsStr(update!.version)})',
                          style: SK.t(13.5, w: FontWeight.w500),
                        ),
                      ),
                      PressScale(
                        label: L10n.tr('إغلاق', 'Close'),
                        onTap: () {
                          UpdateChecker.dismiss(update!.version);
                          setState(() => update = null);
                        },
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Ico('close', size: 15, color: SK.text3),
                        ),
                      ),
                    ],
                  ),
                  if (userNotes(update!.notes, ar: !L10n.isEn).isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      userNotes(update!.notes, ar: !L10n.isEn),
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: SK.t(12, c: SK.text2, h: 1.5),
                    ),
                  ],
                  const SizedBox(height: 8),
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Semantics(
                      button: true,
                      child: GestureDetector(
                        onTap: () => showUpdateSheet(context, update!),
                        child: Text(
                          L10n.tr(
                            'عرض المميزات وتحميل التحديث ←',
                            'View changelog & download →',
                          ),
                          style: SK.t(12.5, w: FontWeight.w600, c: SK.lilac),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
          ],
          // T-01 direction B «المحراب»: the countdown lives inside a mihrab
          // arch with an 8-point star, plus a quiet rotating dhikr line.
          MotionReveal(
            index: 0,
            child: _MihrabHero(
              label: next == Prayer.dhuhr && isFriday(at)
                  ? L10n.tr('فاضل على الجمعة', 'Jumu’ah in')
                  : L10n.tr('الصلاة القادمة', 'Next Prayer'),
              prayer: uiPrayerLabel(next, at),
              sub:
                  '${L10n.tr('الأذان', 'Adhan')} ${fmtTime(at)} · ${L10n.city(s.city)}',
              countdown: _Countdown(at: at, center: true),
            ),
          ),
          if (s.muted)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                L10n.tr(
                  'الأذان صامت لحد ${gregorianLabel(s.muteUntilTime!)} ${fmtTime(s.muteUntilTime!)}',
                  'Adhan muted until ${uiGregorianLabel(s.muteUntilTime!)} ${fmtTime(s.muteUntilTime!)}',
                ),
                style: SK.t(12, c: SK.candle),
              ),
            ),
          if (_issues.isNotEmpty) ...[
            const SizedBox(height: 10),
            Glass(
              radius: 20,
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
              border: SK.candle.withValues(alpha: 0.45),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Ico('alarm', size: 17, color: SK.candle),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _issues.every(
                                (i) => i.kind == DeliveryIssueKind.backup,
                              )
                              ? L10n.tr(
                                  'نسختك الاحتياطية محتاجاك',
                                  'Your backup needs you',
                                )
                              : L10n.tr(
                                  'مشاكل بتمنع وصول الإشعارات أو نسمة ذكر',
                                  'Issues blocking alerts or floating adhkar',
                                ),
                          style: SK.t(13, w: FontWeight.w600, c: SK.candle),
                        ),
                      ),
                    ],
                  ),
                  for (var i = 0; i < _issues.length; i++) ...[
                    if (i > 0)
                      Container(
                        height: 1,
                        margin: const EdgeInsets.symmetric(vertical: 8),
                        color: SK.sep,
                      )
                    else
                      const SizedBox(height: 8),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _issues[i].title,
                                style: SK.t(13, w: FontWeight.w600),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                _issues[i].detail,
                                style: SK.t(11.5, c: SK.text2, h: 1.4),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        PressScale(
                          onTap: () => _fixIssue(_issues[i]),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 11,
                              vertical: 7,
                            ),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(999),
                              color: SK.candle.withValues(alpha: 0.18),
                              border: Border.all(
                                color: SK.candle.withValues(alpha: 0.48),
                              ),
                            ),
                            child: Text(
                              _issues[i].fixLabel,
                              style: SK.t(
                                11.5,
                                w: FontWeight.w600,
                                c: SK.candle,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
          // T-86: from Isha until it is done, above every card and not hideable
          ListenableBuilder(
            listenable: Muhasabah.I,
            builder: (context, _) => Muhasabah.I.due(now)
                ? Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: PressScale(
                      onTap: () => showMuhasabahSheet(context),
                      child: Glass(
                        radius: 20,
                        padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
                        border: SK.candle.withValues(alpha: 0.45),
                        child: Row(
                          children: [
                            Ico('moon', size: 20, color: SK.candle),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    L10n.tr(
                                      'محاسبة النفس',
                                      'Nightly self-reflection',
                                    ),
                                    style: SK.t(14.5, w: FontWeight.w600),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    L10n.tr(
                                      'راجع يومك قبل ما تنام',
                                      'Look back on your day before you sleep',
                                    ),
                                    style: SK.t(12, c: SK.text2),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              Muhasabah.I.started
                                  ? L10n.tr('كمّل', 'Continue')
                                  : L10n.tr('ابدأ', 'Start'),
                              style: SK.t(
                                13.5,
                                w: FontWeight.w700,
                                c: SK.candle,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  )
                : const SizedBox.shrink(),
          ),
          // Today's cards, in the order chosen in Customize (Settings.todayOrder).
          for (final id in s.todayOrder.where(
            (c) => !s.todayHidden.contains(c),
          ))
            ...switch (id) {
              'date' => [
                const SizedBox(height: 12),
                // date strip with day navigation (Gregorian + Hijri)
                MotionReveal(
                  index: 0,
                  // T-26: Hijri date leads (a crescent mark beside it), the
                  // Gregorian sits under it, and the day arrows are grouped
                  // together on the far side — not «‹ date ›».
                  child: Glass(
                    radius: 18,
                    padding: const EdgeInsets.fromLTRB(14, 8, 8, 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Ico('moon', size: 17, color: SK.candle),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Semantics(
                                button: true,
                                child: GestureDetector(
                                  behavior: HitTestBehavior.opaque,
                                  onTap: () => setState(() => dayOffset = 0),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        uiHijriLabel(
                                          viewDay,
                                          adjust: s.hijriAdjust,
                                        ),
                                        style: SK.t(14.5, w: FontWeight.w600),
                                      ),
                                      Text(
                                        sepAr(
                                          '${uiWeekday(viewDay)} · ${uiGregorianFull(viewDay)}',
                                        ),
                                        style: SK.t(11.5, c: SK.text2),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            if (dayOffset != 0)
                              PressScale(
                                onTap: () => setState(() => dayOffset = 0),
                                child: Container(
                                  margin: const EdgeInsetsDirectional.only(
                                    end: 6,
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 5,
                                  ),
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(10),
                                    color: SK.candle.withValues(alpha: 0.16),
                                  ),
                                  child: Text(
                                    L10n.tr('النهارده', 'Today'),
                                    style: SK.t(
                                      11.5,
                                      w: FontWeight.w600,
                                      c: SK.candle,
                                    ),
                                  ),
                                ),
                              ),
                            Container(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: SK.sep),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  _dayBtn('back', -1),
                                  Container(
                                    width: 1,
                                    height: 18,
                                    color: SK.sep,
                                  ),
                                  _dayBtn('fwd', 1),
                                ],
                              ),
                            ),
                          ],
                        ),
                        if (hijriMonthHighlight(
                              viewDay,
                              adjust: s.hijriAdjust,
                              shift: _virtueShift,
                            )
                            case final hi?) ...[
                          const SizedBox(height: 8),
                          Semantics(
                            button: hi.info.entries.length > 1 ? true : null,
                            child: GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: hi.info.entries.length > 1
                                  ? () {
                                      Haptics.selectionClick();
                                      setState(() => _virtueShift++);
                                    }
                                  : null,
                              child: Container(
                                padding: const EdgeInsets.fromLTRB(
                                  10,
                                  8,
                                  10,
                                  8,
                                ),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(12),
                                  color: SK.candle.withValues(
                                    alpha: hi.isCurrent ? 0.10 : 0.05,
                                  ),
                                  border: Border.all(
                                    color: SK.candle.withValues(
                                      alpha: hi.isCurrent ? 0.28 : 0.14,
                                    ),
                                  ),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Ico('star', size: 12, color: SK.candle),
                                        const SizedBox(width: 6),
                                        Expanded(
                                          child: Text(
                                            hi.isCurrent
                                                ? L10n.tr(
                                                    'فضل شهر ${hi.info.name}',
                                                    'Virtue of ${hi.info.name}',
                                                  )
                                                : L10n.tr(
                                                    'الشهر الفاضل القادم: ${hi.info.name} · ${hijriDaysUntilLabel(hi.daysUntil)}',
                                                    'Next blessed month: ${hi.info.name} · ${hijriDaysUntilLabel(hi.daysUntil)}',
                                                  ),
                                            style: SK.t(
                                              11.5,
                                              w: FontWeight.w600,
                                              c: SK.candle,
                                            ),
                                          ),
                                        ),
                                        if (hi.info.entries.length > 1) ...[
                                          const SizedBox(width: 6),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 6,
                                              vertical: 2,
                                            ),
                                            decoration: BoxDecoration(
                                              borderRadius:
                                                  BorderRadius.circular(999),
                                              color: SK.candle.withValues(
                                                alpha: 0.14,
                                              ),
                                            ),
                                            child: Text(
                                              L10n.tr(
                                                'دليل ${uiDigits(hi.entryIndex + 1)}/${uiDigits(hi.info.entries.length)} ↻',
                                                '${hi.entryIndex + 1}/${hi.info.entries.length} ↻',
                                              ),
                                              style: SK.t(
                                                9.5,
                                                w: FontWeight.w600,
                                                c: SK.candle,
                                              ),
                                            ),
                                          ),
                                        ] else ...[
                                          const SizedBox(width: 6),
                                          Text(
                                            hi.info.badge,
                                            style: SK.t(10.5, c: SK.text3),
                                          ),
                                        ],
                                      ],
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      hi.entry.virtue,
                                      style: SK.t(11.5, c: SK.text2, h: 1.45),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      hi.entry.proof,
                                      style: TextStyle(
                                        fontFamily: Settings.I.dhikrFont,
                                        fontFamilyFallback: const [SK.naskh],
                                        fontSize: 13.5,
                                        height: 1.6,
                                        color: SK.pearl,
                                      ),
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      hi.nextBlessed != null
                                          ? '${hi.entry.source} · ${L10n.tr('الشهر الجاي: ${hi.nextBlessed!.name}', 'Next: ${hi.nextBlessed!.name}')}'
                                          : hi.entry.source,
                                      style: SK.t(10, c: SK.text3),
                                    ),
                                    Builder(
                                      builder: (_) {
                                        final dayList = dayAndTimeVirtues(
                                          viewDay,
                                          adjust: s.hijriAdjust,
                                        );
                                        if (dayList.isEmpty) {
                                          return const SizedBox.shrink();
                                        }
                                        final pick =
                                            dayList[_virtueShift %
                                                dayList.length];
                                        return Padding(
                                          padding: const EdgeInsets.only(
                                            top: 6,
                                          ),
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 8,
                                              vertical: 5,
                                            ),
                                            decoration: BoxDecoration(
                                              borderRadius:
                                                  BorderRadius.circular(9),
                                              color: SK.surfaceSoft,
                                            ),
                                            child: Row(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Ico(
                                                  'khushoo',
                                                  size: 12,
                                                  color: SK.lilac,
                                                ),
                                                const SizedBox(width: 6),
                                                Expanded(
                                                  child: Text(
                                                    '${L10n.tr(pick.tagAr, pick.tagEn)} · ${pick.entry.virtue} (${pick.entry.source})',
                                                    style: SK.t(
                                                      10.5,
                                                      c: SK.text2,
                                                      h: 1.45,
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        );
                                      },
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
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
                    radius: 22,
                    padding: const EdgeInsets.fromLTRB(4, 8, 4, 8),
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
                        label: L10n.tr('مشاركة', 'Share'),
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
                if (s.feastNotes)
                  if (neighbourFeastNear(PrayerEngine.now(), PrayerEngine.zone)
                      case final f?) ...[
                    const SizedBox(height: 10),
                    MotionReveal(index: 3, child: NeighbourFeastCard(f)),
                  ],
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
                // «عِقد» — the daily shortcuts strung as pearls on one thread.
                // Only what the bottom bar doesn't already offer (no Adhkar /
                // Qibla / More twice). Painted once: no tickers, no blur.
                MotionReveal(
                  index: 4,
                  child: Glass(
                    radius: 26,
                    padding: const EdgeInsets.fromLTRB(8, 6, 8, 12),
                    child: _strand([
                      (
                        'quran',
                        L10n.tr('المصحف', 'Mushaf'),
                        () => openMushaf(context),
                      ),
                      (
                        'beads',
                        L10n.tr('السبحة', 'Tasbih'),
                        () => _push(const TasbihScreen()),
                      ),
                      (
                        'hands',
                        L10n.tr('أدعية', 'Du’as'),
                        () => _push(const DuaScreen()),
                      ),
                      (
                        'book',
                        L10n.tr('الختمة', 'Khatma'),
                        () => _push(const KhatmaScreen()),
                      ),
                      (
                        'check',
                        L10n.tr('الطاعات', 'Deeds'),
                        () => _push(const DeedsScreen()),
                      ),
                    ]),
                  ),
                ),
              ],
              'log' => [
                const SizedBox(height: 14),
                MotionReveal(
                  index: 5,
                  child: LogCard(
                    onOpen: () => _push(const ActivityLogScreen()),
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

  Widget _capBtn(
    String ico,
    String label,
    VoidCallback onTap, {
    bool hot = false,
  }) => Semantics(
    label: label,
    child: PressScale(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 11),
        child: Ico(ico, size: 18, color: hot ? SK.candle : SK.lilacSoft),
      ),
    ),
  );

  Widget _dayBtn(String ico, int d) => Semantics(
    label: d < 0
        ? L10n.tr('اليوم اللي فات', 'Previous day')
        : L10n.tr('اليوم اللي جاي', 'Next day'),
    child: PressScale(
      onTap: () => setState(() => dayOffset += d),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        child: Ico(ico, size: 14, color: SK.text2),
      ),
    ),
  );

  Widget _capSep() => Container(width: 1, height: 16, color: SK.sep);

  Widget _nightChip(String label, DateTime t) => Glass(
    radius: 999,
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
    // big text or a small phone: the pair shrinks together, on one line
    child: FittedBox(
      fit: BoxFit.scaleDown,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label, style: SK.t(12, c: SK.text2)),
          const SizedBox(width: 6),
          Text(
            fmtTime(t),
            style: SK.t(12.5, w: FontWeight.w500, c: SK.lilacSoft),
          ),
        ],
      ),
    ),
  );

  /// A thread that sags gently across the card; each shortcut is a glass pearl
  /// resting on it, with tiny beads between — the misbaha, not a grid.
  Widget _strand(List<(String, String, VoidCallback)> items) => LayoutBuilder(
    builder: (context, c) {
      final w = c.maxWidth, n = items.length;
      const pearl = 50.0, sag = 20.0, top = 32.0;
      double yAt(double t) => top + sag * (1 - math.pow(2 * t - 1, 2));
      return SizedBox(
        height: top + sag + pearl / 2 + 34,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned.fill(
              child: CustomPaint(
                painter: _ThreadPainter(
                  top: top,
                  sag: sag,
                  pearls: n,
                  color: SK.lilacSoft,
                  dark: SK.isDark,
                ),
              ),
            ),
            for (var i = 0; i < n; i++)
              Positioned(
                left: (w * (i + .5) / n) - 36,
                top: yAt((i + .5) / n) - pearl / 2,
                width: 72,
                child: _pearl(items[i].$1, items[i].$2, items[i].$3, pearl),
              ),
          ],
        ),
      );
    },
  );

  Widget _pearl(String icon, String label, VoidCallback onTap, double d) =>
      PressScale(
        scale: 0.9,
        onTap: () {
          Haptics.selectionClick();
          onTap();
        },
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: d,
              height: d,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  center: const Alignment(-.35, -.4),
                  radius: .95,
                  colors: SK.isDark
                      ? [
                          Colors.white.withValues(alpha: .16),
                          SK.lilac.withValues(alpha: .10),
                          Colors.black.withValues(alpha: .55),
                        ]
                      : [
                          Colors.white,
                          Colors.white.withValues(alpha: .92),
                          SK.lilac.withValues(alpha: .22),
                        ],
                  stops: const [0, .55, 1],
                ),
                border: Border.all(
                  color: SK.lilacSoft.withValues(alpha: SK.isDark ? .45 : .6),
                  width: 1,
                ),
                boxShadow: [
                  BoxShadow(
                    color: SK.lilac.withValues(alpha: SK.isDark ? .22 : .18),
                    blurRadius: 14,
                    spreadRadius: -2,
                  ),
                ],
              ),
              alignment: Alignment.center,
              child: Ico(
                icon,
                size: 21,
                color: SK.isDark ? SK.pearl : SK.lilacDeep,
              ),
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
    // T-60: earlier days show what was marked then (not «not prayed» for everything)
    final prayed = today
        ? (s.prayedToday[p.name] ?? false)
        : s.prayedOn(Settings.dayKey(day.date), p.name);
    final alert = s.alerts[p.name];

    final mode = alert?.mode ?? 3;
    // Sound mode beside the name (tap cycles: full adhan → short → beep → silent), as in WeMuslim.
    Widget? sound;
    if (!isSunrise && alert != null) {
      const icons = ['bellOff', 'bell', 'sound', 'sound'];
      final tips = [
        L10n.tr('صامت', 'Silent'),
        L10n.tr('تنبيه بس', 'Alert only'),
        L10n.tr('أذان قصير', 'Short adhan'),
        L10n.tr('أذان كامل', 'Full adhan'),
      ];
      sound = Semantics(
        button: true,
        label: '${uiPrayerLabel(p, day.date)}: ${tips[mode]}',
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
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
                  '${uiPrayerLabel(p, day.date)}: ${tips[alert.mode]}',
                  style: SK.t(13),
                ),
              ),
            );
          },
          child: Container(
            height: 46,
            alignment: Alignment.center,
            padding: const EdgeInsetsDirectional.only(start: 8, end: 14),
            child: Opacity(
              opacity: mode == 2 ? 0.6 : 1,
              child: Ico(
                icons[mode],
                size: 16,
                color: mode == 0 ? SK.text3 : (isNext ? SK.candle : SK.lilac),
              ),
            ),
          ),
        ),
      );
    }

    // T-26: AWBAH «rail» — a vertical sage thread with one node per prayer
    // (not a list of icon rows with a trailing check). The node itself is the
    // "I prayed" toggle: filled = prayed, glowing 8-point star = next,
    // ring = passed, faint dot = still to come.
    final can = !isSunrise && today && passed;
    final first = p == Prayer.values.first, last = p == Prayer.values.last;
    final nodeColor = isNext
        ? SK.candle
        : prayed
        ? SK.lilac
        : (passed ? SK.text2 : SK.text3.withValues(alpha: 0.55));
    Widget node = isNext
        ? CustomPaint(size: const Size(16, 16), painter: _RailStar(SK.candle))
        : AnimatedContainer(
            duration: const Duration(milliseconds: 240),
            width: isSunrise ? 7 : (prayed ? 16 : 11),
            height: isSunrise ? 7 : (prayed ? 16 : 11),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: prayed || isSunrise ? nodeColor : SK.bg,
              border: Border.all(color: nodeColor, width: 1.6),
            ),
            child: prayed
                ? Center(child: Ico('check', size: 10, color: SK.ink))
                : null,
          );
    if (!isSunrise) {
      node = Tooltip(
        message: !can
            ? (isNext || !passed
                  ? L10n.tr('وقتها لسه', 'Not time yet')
                  : uiPrayerLabel(p, day.date))
            : (prayed
                  ? L10n.tr('إلغاء: صلّيت', 'Undo: prayed')
                  : L10n.tr('علّم إنك صلّيت', 'Mark as prayed')),
        child: Semantics(
          button: can ? true : null,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: can
                ? () {
                    Haptics.lightImpact();
                    s.markPrayed(p.name, !prayed);
                    setState(() {});
                  }
                : null,
            child: SizedBox(width: 44, height: 46, child: Center(child: node)),
          ),
        ),
      );
    } else {
      node = SizedBox(width: 44, height: 34, child: Center(child: node));
    }
    final thread = SK.lilac.withValues(alpha: 0.28);

    final content = SizedBox(
      height: isSunrise ? 34 : 46,
      child: Stack(
        children: [
          // the thread, broken only at the ends of the day
          PositionedDirectional(
            start: 21.25,
            top: first ? 23 : 0,
            bottom: last ? 23 : 0,
            child: Container(width: 1.5, color: thread),
          ),
          Row(
            children: [
              node,
              Text(
                uiPrayerLabel(p, day.date),
                style: SK.t(
                  isSunrise ? 12.5 : 15.5,
                  w: isNext ? FontWeight.w700 : FontWeight.w400,
                  c: isNext
                      ? SK.pearl
                      : isSunrise
                      ? SK.text3
                      : (passed ? SK.text2 : SK.pearl),
                ),
              ),
              if (sound != null) sound else const SizedBox(width: 10),
              // dotted leader to the time, like an old timetable
              Expanded(
                child: CustomPaint(
                  size: const Size(double.infinity, 2),
                  painter: _Leader(
                    (isNext ? SK.candle : SK.text3).withValues(
                      alpha: isNext ? 0.55 : 0.25,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Text(
                fmtTime(t),
                style: SK.t(
                  isSunrise ? 12.5 : 15.5,
                  w: isNext ? FontWeight.w700 : FontWeight.w400,
                  c: isNext
                      ? SK.candle
                      : (isSunrise ? SK.text3 : (passed ? SK.text2 : SK.pearl)),
                ),
              ),
              const SizedBox(width: 14),
            ],
          ),
        ],
      ),
    );
    if (!(isNext && today)) return content;
    // next prayer: a sage wash that fades from the rail outward (no pill)
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        gradient: LinearGradient(
          begin: AlignmentDirectional.centerStart,
          end: AlignmentDirectional.centerEnd,
          colors: [
            SK.candle.withValues(alpha: 0.18),
            SK.candle.withValues(alpha: 0.04),
          ],
        ),
      ),
      child: content,
    );
  }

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
        L10n.tr('أذكار المساء', 'Evening adhkar'),
        L10n.tr('قبل ما تنام', 'Before you sleep'),
        () => openChapter(context, chapters[1]),
      ),
      Prayer.dhuhr || Prayer.asr when friday => (
        'quran',
        L10n.tr('سورة الكهف', 'Surat Al-Kahf'),
        L10n.tr('الجمعة · 110 آيات', 'Friday · 110 ayat'),
        () => openSurah(context, 18),
      ),
      Prayer.dhuhr || Prayer.asr => (
        'sun',
        L10n.tr('أذكار الصباح', 'Morning adhkar'),
        L10n.tr('لو فاتتك الصبح', 'If you haven\'t read them yet'),
        () => openChapter(context, chapters[0]),
      ),
      _ => (
        'moon',
        L10n.tr('أذكار المساء', 'Evening adhkar'),
        L10n.tr('وقتها دلوقتي', 'It\'s time now'),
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
            ProIcon(icon),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    L10n.tr(
                      'عمل اليوم والليلة · $title',
                      'Day & night deeds · $title',
                    ),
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
  const _Countdown({required this.at, this.center = false});
  final DateTime at;
  final bool center;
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
          mainAxisAlignment: widget.center
              ? MainAxisAlignment.center
              : MainAxisAlignment.end,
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
              L10n.tr('سكون', 'Silence'),
              textAlign: TextAlign.center,
              style: SK.t(24, w: FontWeight.w300),
            ),
            Text(
              L10n.tr(
                'سكّت الأذان شوية، وفي الوقت ده هيجيلك تنبيه هادي مكانه.',
                'Mute the adhan for as long as you choose. A quiet alert reaches you instead.',
              ),
              textAlign: TextAlign.center,
              style: SK.t(13, c: SK.text2, h: 1.6),
            ),
            const SizedBox(height: 16),
            opt(
              L10n.tr('الصلاة الجاية بس', 'Next prayer only'),
              nextAt.add(const Duration(minutes: 1)),
            ),
            opt(
              L10n.tr(
                'كل التنبيهات لحد آخر النهارده',
                'All alerts until the end of today',
              ),
              endOfDay,
            ),
            opt(
              L10n.tr('كل التنبيهات ٣ أيام', 'All alerts for three days'),
              now.add(const Duration(days: 3)),
            ),
            opt(
              L10n.tr('كل التنبيهات ٥ أيام', 'All alerts for five days'),
              now.add(const Duration(days: 5)),
            ),
            // T-48: any length (up to a week)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: GlassButton(
                L10n.tr('مدة مخصصة…', 'Custom length…'),
                onTap: () async {
                  final m = await pickDuration(
                    ctx,
                    titleAr: 'اكتم الأذان لمدة',
                    titleEn: 'Mute the adhan for',
                    initial: 120,
                    min: 10,
                    max: 7 * 24 * 60,
                  );
                  if (m != null) {
                    await pick(DateTime.now().add(Duration(minutes: m)));
                  }
                },
              ),
            ),
            if (s.muted) ...[
              const SizedBox(height: 4),
              PearlButton(
                L10n.tr('شغّل الأذان تاني', 'Bring the adhan back now'),
                onTap: () => pick(null),
              ),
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
    final h = HijriCalendar.fromDate(today.plusDays(d + adjust));
    final name = switch ((h.hMonth, h.hDay)) {
      (9, 1) => L10n.tr('رمضان', 'Ramadan'),
      (10, 1) => L10n.tr('عيد الفطر', 'Eid al-Fitr'),
      (12, 9) => L10n.tr('يوم عرفة', 'Day of Arafah'),
      (12, 10) => L10n.tr('عيد الأضحى', 'Eid al-Adha'),
      (1, 10) => L10n.tr('عاشوراء', 'Ashura'),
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
        ? L10n.tr('النهارده $name', '$name today')
        : (days == 1
              ? L10n.tr('بكره $name', '$name tomorrow')
              : L10n.tr('يوم على $name', 'days to $name'));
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

/// Direction B «المحراب»: a pointed mihrab arch (double outline, specular rim,
/// 8-point star at the apex) holding the next prayer, the countdown and one
/// short authentic dhikr that changes every 15 minutes, on every app open, or on tap.
class _MihrabHero extends StatefulWidget {
  const _MihrabHero({
    required this.label,
    required this.prayer,
    required this.sub,
    required this.countdown,
  });
  final String label;
  final String prayer;
  final String sub;
  final Widget countdown;

  @override
  State<_MihrabHero> createState() => _MihrabHeroState();
}

class _MihrabHeroState extends State<_MihrabHero> {
  static List<ShortDhikr> get _adhkar => shortAdhkar;

  int _shift = 0;

  // A new dhikr on every app open (persisted counter, once per process) and
  // every 15 minutes (Today rebuilds each minute, so the slot change shows).
  static int? _openSeed;

  @override
  void initState() {
    super.initState();
    // T-50: the dhikr's meaning in the app language (Hisn al-Muslim tables)
    AdhkarMeanings.load().then((_) {
      if (mounted) setState(() {});
    });
    // T-63: the book's grading for the home dhikr's isnad word
    HisnTakhrij.load().then((_) {
      if (mounted) setState(() {});
    });
    if (_openSeed == null) {
      _openSeed = 0;
      SharedPreferences.getInstance().then((p) {
        final v = (p.getInt('today.dhikrOpen') ?? 0) + 1;
        p.setInt('today.dhikrOpen', v);
        _openSeed = v;
        if (mounted) setState(() {});
      });
    }
  }

  int get _index {
    final slot = DateTime.now().millisecondsSinceEpoch ~/ (15 * 60 * 1000);
    return (slot + (_openSeed ?? 0) + _shift) % _adhkar.length;
  }

  @override
  Widget build(BuildContext context) {
    final d = _adhkar[_index];
    return LayoutBuilder(
      builder: (context, box) {
        final w = box.maxWidth;
        final rise = (w * 0.30).clamp(80.0, 130.0);
        return Stack(
          children: [
            Positioned.fill(
              child: RepaintBoundary(
                child: CustomPaint(
                  painter: MihrabPainter(rise: rise, arch: true),
                ),
              ),
            ),
            Positioned(
              top: rise * 0.30,
              left: 0,
              right: 0,
              child: Center(
                child: IslamicFiligree(
                  size: rise * 0.62,
                  color: SK.lilacSoft,
                  opacity: 0.16,
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(26, rise * 0.92, 26, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    widget.label,
                    textAlign: TextAlign.center,
                    style: SK.t(12.5, c: SK.text3, ls: 0.4),
                  ),
                  Text(
                    widget.prayer,
                    textAlign: TextAlign.center,
                    style: SK.t(30, w: FontWeight.w600, h: 1.25),
                  ),
                  // big system text: shrink to the arch instead of touching it
                  FittedBox(fit: BoxFit.scaleDown, child: widget.countdown),
                  const SizedBox(height: 4),
                  Text(
                    widget.sub,
                    textAlign: TextAlign.center,
                    style: SK.t(12.5, c: SK.lilacSoft),
                  ),
                  const SizedBox(height: 14),
                  Container(
                    height: 1,
                    margin: const EdgeInsets.symmetric(horizontal: 30),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          SK.lilac.withValues(alpha: 0),
                          SK.lilac.withValues(alpha: 0.45),
                          SK.lilac.withValues(alpha: 0),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Semantics(
                    button: true,
                    label: L10n.tr('ذكر تاني', 'Next dhikr'),
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () {
                        Haptics.selectionClick();
                        setState(() => _shift++);
                      },
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 380),
                        transitionBuilder: (c, a) => FadeTransition(
                          opacity: a,
                          child: SlideTransition(
                            position: Tween(
                              begin: const Offset(0, 0.12),
                              end: Offset.zero,
                            ).animate(a),
                            child: c,
                          ),
                        ),
                        child: Column(
                          key: ValueKey(d.ar),
                          children: [
                            Text(
                              d.ar,
                              textAlign: TextAlign.center,
                              textDirection: TextDirection.rtl,
                              style: TextStyle(
                                fontFamily: SK.dhikr,
                                fontFamilyFallback: [SK.naskh],
                                fontSize: d.ar.length > 40 ? 16.5 : 19,
                                height: 1.8,
                                color: SK.pearl,
                              ),
                            ),
                            if (d.meaning case final m?)
                              Text(
                                m.text,
                                textAlign: TextAlign.center,
                                textDirection: m.rtl
                                    ? TextDirection.rtl
                                    : TextDirection.ltr,
                                style: SK.t(12, c: SK.text2, h: 1.4),
                              ),
                            const SizedBox(height: 2),
                            // T-62: what it is (Qur'an / dua / dhikr…) + its source
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Ico(
                                  kindOf(d.ar, source: d.src).icon,
                                  size: 11,
                                  color: SK.text3,
                                ),
                                const SizedBox(width: 5),
                                Flexible(
                                  child: Text(
                                    // T-66: + «حسنه الألباني» when the book's footnote says so
                                    '${kindOf(d.ar, source: d.src).label}${L10n.sep}${withIsnad(L10n.tr(d.src, d.srcEn), d.src, takhrij: HisnTakhrij.of(d.ar), grading: HisnTakhrij.gradingOf(d.ar))}',
                                    textAlign: TextAlign.center,
                                    style: SK.t(10.5, c: SK.text3),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

/// T-26: 8-point star node for the next prayer on the Today rail.
class _RailStar extends CustomPainter {
  _RailStar(this.color);
  final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final s = size.width * 0.36;
    canvas.drawCircle(
      c,
      size.width * 0.62,
      Paint()
        ..color = color.withValues(alpha: 0.28)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
    );
    final paint = Paint()..color = color;
    for (final a in [0.0, math.pi / 4]) {
      canvas.save();
      canvas.translate(c.dx, c.dy);
      canvas.rotate(a);
      canvas.drawRect(
        Rect.fromCenter(center: Offset.zero, width: s * 2, height: s * 2),
        paint,
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_RailStar old) => old.color != color;
}

/// Dotted leader between a prayer's name and its time.
class _Leader extends CustomPainter {
  _Leader(this.color);
  final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..color = color;
    final y = size.height / 2;
    for (double x = 0; x < size.width; x += 6) {
      canvas.drawCircle(Offset(x + 1, y), 0.9, p);
    }
  }

  @override
  bool shouldRepaint(_Leader old) => old.color != color;
}

/// The thread of the «عِقد»: a soft parabola with small beads between pearls,
/// so the shortcuts read as one strand rather than a grid.
class _ThreadPainter extends CustomPainter {
  const _ThreadPainter({
    required this.top,
    required this.sag,
    required this.pearls,
    required this.color,
    required this.dark,
  });
  final double top, sag;
  final int pearls;
  final Color color;
  final bool dark;

  double _y(double t) => top + sag * (1 - math.pow(2 * t - 1, 2));

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final path = Path()..moveTo(0, _y(0));
    for (var i = 1; i <= 48; i++) {
      final t = i / 48;
      path.lineTo(w * t, _y(t));
    }
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.1
        ..shader = LinearGradient(
          colors: [
            color.withValues(alpha: 0),
            color.withValues(alpha: dark ? .55 : .7),
            color.withValues(alpha: 0),
          ],
        ).createShader(Offset.zero & size),
    );
    final bead = Paint()..color = color.withValues(alpha: dark ? .7 : .85);
    for (var i = 0; i < pearls - 1; i++) {
      for (final f in const [.36, .5, .64]) {
        final t = (i + .5 + f) / pearls;
        canvas.drawCircle(Offset(w * t, _y(t)), f == .5 ? 2.2 : 1.4, bead);
      }
    }
  }

  @override
  bool shouldRepaint(_ThreadPainter o) =>
      o.color != color || o.dark != dark || o.pearls != pearls;
}

/// T-48: «سجلّ العبادات والإنجازات» on the home screen — the current level, three
/// numbers that matter, and the latest entries; tap to open the full log.
class LogCard extends StatefulWidget {
  const LogCard({super.key, required this.onOpen});
  final VoidCallback onOpen;

  @override
  State<LogCard> createState() => _LogCardState();
}

class _LogCardState extends State<LogCard> {
  @override
  void initState() {
    super.initState();
    Achievements.I.addListener(_refresh);
    Achievements.I.ensureLoaded().then((_) => _refresh());
  }

  @override
  void dispose() {
    Achievements.I.removeListener(_refresh);
    super.dispose();
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  Widget _stat(String value, String label) => Expanded(
    child: Column(
      children: [
        Text(
          value,
          style: SK.t(18, w: FontWeight.w600, c: SK.pearl),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          textAlign: TextAlign.center,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: SK.t(10.5, c: SK.text3),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final s = Settings.I;
    final a = Achievements.I;
    final latest = a.entries.take(2).toList();
    return PressScale(
      onTap: () {
        Haptics.selectionClick();
        widget.onOpen();
      },
      child: Glass(
        radius: 24,
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Ico(
                  a.momentumTier >= 4 ? 'crown' : 'star',
                  size: 18,
                  color: SK.candle,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    L10n.tr(
                      'سجلّ العبادات والإنجازات',
                      'Worship & achievement log',
                    ),
                    style: SK.t(14.5, w: FontWeight.w600),
                  ),
                ),
                Ico('fwd', size: 14, color: SK.text3),
              ],
            ),
            const SizedBox(height: 2),
            Text(a.rankTitle, style: SK.t(12, c: SK.lilac)),
            const SizedBox(height: 12),
            Row(
              children: [
                _stat(
                  uiDigits(s.streak),
                  L10n.tr('أيام ورا بعض', 'Day streak'),
                ),
                _stat(
                  uiDigits(s.totalPrayed),
                  L10n.tr('صلاة متسجّلة', 'Prayers logged'),
                ),
                _stat(uiDigits(s.tasbihTotal), L10n.tr('تسبيحة', 'Tasbih')),
              ],
            ),
            if (latest.isEmpty) ...[
              const SizedBox(height: 10),
              Text(
                L10n.tr(
                  'يبدأ سجلّك هنا مع أول صلاة أو ذكر أو تسبيح تسجّله اليوم',
                  'Your log starts here with the first prayer, dhikr or tasbih you mark today',
                ),
                textAlign: TextAlign.center,
                style: SK.t(11.5, c: SK.text3, h: 1.5),
              ),
            ] else ...[
              const SizedBox(height: 10),
              Container(height: 0.7, color: SK.sep),
              for (final e in latest)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Row(
                    children: [
                      Transform.rotate(
                        angle: 0.785398,
                        child: Container(width: 5, height: 5, color: SK.candle),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          e.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: SK.t(12.5, c: SK.text2),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}
