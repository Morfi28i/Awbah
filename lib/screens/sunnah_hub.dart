import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:hijri/hijri_calendar.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/l10n.dart';
import '../data/prayer.dart';
import '../data/quran.dart' show uiDigits;
import '../data/settings.dart';
import '../data/sunnah_data.dart';
import '../services/achievements.dart';
import '../services/haptics.dart';
import '../theme.dart';
import '../widgets/ico.dart';
import '../widgets/motion.dart';
import 'more.dart';
import 'quran_screens.dart';

/// Unified Oasis of Goodness & Sunan («واحة الخير والسُّنن») delivering 22+
/// authentic Islamic, personal-growth, and community-benefit tools cleanly.
class SunnahHubScreen extends StatefulWidget {
  const SunnahHubScreen({super.key});

  @override
  State<SunnahHubScreen> createState() => _SunnahHubScreenState();
}

class _SunnahHubScreenState extends State<SunnahHubScreen> {
  Map<String, bool> _rawatib = {};
  Map<String, bool> _fridayDone = {};
  Map<String, bool> _muhasabahDone = {};
  int _qadaFastDays = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final sp = await SharedPreferences.getInstance();
    final day = Settings.dayKey();
    Map<String, bool> readMap(String key) {
      final raw = sp.getString(key);
      if (raw == null) return {};
      try {
        final d = jsonDecode(raw) as Map<String, dynamic>;
        if (d['day'] != day) return {};
        return Map<String, bool>.from(d['items'] ?? {});
      } catch (_) {
        return {};
      }
    }

    if (!mounted) return;
    setState(() {
      _rawatib = readMap('sakina.f.rawatib.v1');
      _fridayDone = readMap('sakina.f.friday.v1');
      _muhasabahDone = readMap('sakina.f.muhasabah.v1');
      _qadaFastDays = sp.getInt('sakina.f.fastQada.v1') ?? 0;
    });
  }

  Future<void> _saveMap(String key, Map<String, bool> m) async {
    final sp = await SharedPreferences.getInstance();
    await sp.setString(
      key,
      jsonEncode({'day': Settings.dayKey(), 'items': m}),
    );
  }

  int get _rawatibCount => rawatibPrayers
      .where((r) => _rawatib[r.id] == true)
      .fold(0, (a, r) => a + r.rakahs);

  @override
  Widget build(BuildContext context) {
    final s = Settings.I;
    final now = PrayerEngine.now();
    final today = PrayerEngine.forDate(now, s).times;
    final tomorrowFajr = PrayerEngine.forDate(
      now.add(const Duration(days: 1)),
      s,
    ).times[Prayer.fajr]!;
    final sunrise = today[Prayer.sunrise]!;
    final dhuhr = today[Prayer.dhuhr]!;
    final asr = today[Prayer.asr]!;
    final maghrib = today[Prayer.maghrib]!;
    final nightSplit = PrayerEngine.night(now);
    final duhaStart = sunrise.add(const Duration(minutes: 15));
    final duhaEnd = dhuhr.subtract(const Duration(minutes: 10));

    Future<void> push(Widget page) => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => page),
        ).then((_) => _load());

    return FeaturePage(
      title: L10n.tr('واحة الخير والسُّنن', 'Oasis of Sunnah & Good'),
      image: 'assets/bg/isha.jpg',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Feature 1, 3, 9, 22: Exact city calculation of Duha, Qiyam thirds, and Forbidden times
          _sectionTitle(
            L10n.tr(
              'أوقات النوافل والقيام والنهي اليوم',
              'Today’s Duha, Night Thirds & Prohibited Times',
            ),
          ),
          Glass(
            radius: 20,
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
            child: Column(
              children: [
                _timeRow(
                  'sunrise',
                  L10n.tr('صلاة الضحى (الأوابين)', 'Duha prayer window'),
                  '${fmtTime(duhaStart)} → ${fmtTime(duhaEnd)}',
                ),
                _sep(),
                _timeRow(
                  'moon',
                  L10n.tr('منتصف الليل الشرعي', 'Islamic Midnight'),
                  fmtTime(nightSplit.$1),
                ),
                _sep(),
                _timeRow(
                  'star',
                  L10n.tr(
                    'الثلث الأخير من الليل (القيام والدعاء)',
                    'Last Third of the Night (Tahajjud)',
                  ),
                  '${fmtTime(nightSplit.$2)} → ${fmtTime(tomorrowFajr)}',
                ),
                _sep(),
                _timeRow(
                  'alarm',
                  L10n.tr(
                    'أوقات النهي عن النافلة المطلقة',
                    'Times prohibited for unprompted Sunnah',
                  ),
                  '${fmtTime(today[Prayer.fajr]!)}–${fmtTime(duhaStart)} · ${fmtTime(duhaEnd)}–${fmtTime(dhuhr)} · ${fmtTime(asr)}–${fmtTime(maghrib)}',
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // Feature 4: Interactive 12-Rakah Sunan Rawatib Tracker
          _sectionTitle(
            L10n.tr(
              'السنن الرواتب (١٢ ركعة = بيت في الجنة)',
              '12 Daily Sunnah Rawatib (House in Paradise)',
            ),
          ),
          Glass(
            radius: 20,
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        L10n.tr(
                          'مجموع اليوم: ${uiDigits(_rawatibCount)} من ١٢ ركعة',
                          'Today: $_rawatibCount of 12 rak‘ahs',
                        ),
                        style: SK.t(13, w: FontWeight.w700, c: SK.candle),
                      ),
                    ),
                    if (_rawatibCount >= 12)
                      Ico('crown', size: 16, color: SK.candle),
                  ],
                ),
                const SizedBox(height: 6),
                for (var idx = 0; idx < rawatibPrayers.length; idx++) ...[
                  if (idx > 0) _sep(),
                  _checkItem(
                    rawatibPrayers[idx].name,
                    rawatibPrayers[idx].whenLabel,
                    _rawatib[rawatibPrayers[idx].id] == true,
                    (v) {
                      setState(() => _rawatib[rawatibPrayers[idx].id] = v);
                      _saveMap('sakina.f.rawatib.v1', _rawatib);
                      if (v && _rawatibCount >= 12) {
                        Achievements.I
                            .recordAdhkar(
                              'rawatib_12_${Settings.dayKey()}',
                              'أتممت ١٢ ركعة سنن رواتب اليوم',
                              'Completed all 12 Sunnah Rawatib',
                            )
                            .catchError((_) {});
                      }
                    },
                  ),
                ],
              ],
            ),
          ),

          const SizedBox(height: 16),

          // Feature 8: Friday / Sunnah Prep Checklist
          _sectionTitle(
            L10n.tr(
              'سُنن يوم الجمعة وآداب المسجد',
              'Friday Checklist & Mosque Etiquette',
            ),
          ),
          Glass(
            radius: 20,
            padding: const EdgeInsets.fromLTRB(14, 8, 14, 8),
            child: Column(
              children: [
                for (var idx = 0; idx < fridaySunan.length; idx++) ...[
                  if (idx > 0) _sep(),
                  _checkItem(
                    L10n.tr(fridaySunan[idx].$2, fridaySunan[idx].$3),
                    '',
                    _fridayDone[fridaySunan[idx].$1] == true,
                    (v) {
                      setState(() => _fridayDone[fridaySunan[idx].$1] = v);
                      _saveMap('sakina.f.friday.v1', _fridayDone);
                    },
                  ),
                ],
              ],
            ),
          ),

          const SizedBox(height: 16),

          // Feature 11: Nightly Muhasabah (Self-reflection checklist)
          _sectionTitle(
            L10n.tr(
              'محاسبة النفس المسائية الهادئة',
              'Calm Nightly Self-Reflection (Muhasabah)',
            ),
          ),
          Glass(
            radius: 20,
            padding: const EdgeInsets.fromLTRB(14, 8, 14, 8),
            child: Column(
              children: [
                for (var idx = 0; idx < muhasabahChecks.length; idx++) ...[
                  if (idx > 0) _sep(),
                  _checkItem(
                    L10n.tr(muhasabahChecks[idx].$2, muhasabahChecks[idx].$3),
                    '',
                    _muhasabahDone[muhasabahChecks[idx].$1] == true,
                    (v) {
                      setState(
                        () => _muhasabahDone[muhasabahChecks[idx].$1] = v,
                      );
                      _saveMap('sakina.f.muhasabah.v1', _muhasabahDone);
                    },
                  ),
                ],
              ],
            ),
          ),

          const SizedBox(height: 16),

          // Feature 18: Voluntary & Qada Fasting Tracker
          _sectionTitle(
            L10n.tr(
              'متابعة صيام القضاء والتطوّع',
              'Fasting Make-Up (Qada) & Voluntary Tracker',
            ),
          ),
          Glass(
            radius: 20,
            padding: const EdgeInsets.all(14),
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
                          'أيام صيام القضاء المتبقية',
                          'Remaining Qada fasting days',
                        ),
                        style: SK.t(14, w: FontWeight.w600),
                      ),
                      Text(
                        L10n.tr(
                          'يُستحب الإثنين والخميس والأيام البيض ١٣–١٥',
                          'Ideal on Mon/Thu & White Days 13–15',
                        ),
                        style: SK.t(11.5, c: SK.text3),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: _qadaFastDays > 0
                      ? () async {
                          Haptics.selectionClick();
                          setState(() => _qadaFastDays--);
                          final sp = await SharedPreferences.getInstance();
                          await sp.setInt('sakina.f.fastQada.v1', _qadaFastDays);
                        }
                      : null,
                  icon: Ico('minus', size: 17, color: SK.candle),
                ),
                Text(
                  uiDigits(_qadaFastDays),
                  style: SK.t(18, w: FontWeight.w700, c: SK.candle),
                ),
                IconButton(
                  onPressed: () async {
                    Haptics.selectionClick();
                    setState(() => _qadaFastDays++);
                    final sp = await SharedPreferences.getInstance();
                    await sp.setInt('sakina.f.fastQada.v1', _qadaFastDays);
                  },
                  icon: Ico('plus', size: 17, color: SK.lilac),
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // Feature Grid opening rich dedicated sub-tools (Features 2, 5, 6, 7, 10, 12, 13, 14, 15, 16, 17, 21)
          _sectionTitle(
            L10n.tr(
              'نوافذ العلم والذكر والنفع العام',
              'Knowledge, Ruqyah, Community Ethics & Planners',
            ),
          ),
          Glass(
            radius: 22,
            padding: const EdgeInsets.fromLTRB(12, 6, 12, 6),
            child: Column(
              children: [
                _toolLink(
                  'star',
                  L10n.tr('أسماء الله الحسنى الـ ٩٩', '99 Names of Allah'),
                  L10n.tr('معاني ميسّرة وبحث فوري وتأمّل', 'Concise meanings & instant search'),
                  () => push(const _AsmaAlHusnaScreen()),
                ),
                _sep(),
                _toolLink(
                  'cal',
                  L10n.tr('تقويم صيام التطوّع الشهري', 'Monthly Sunnah Fasting Calendar'),
                  L10n.tr('الإثنين والخميس والأيام البيض للشهر الهجري', 'Mon/Thu & White Days for this Hijri month'),
                  () => push(const _FastingCalendarScreen()),
                ),
                _sep(),
                _toolLink(
                  'shield',
                  L10n.tr('الرقية الشرعية الكاملة', 'Authentic Shariah Ruqyah'),
                  L10n.tr('من القرآن وصحيح السنة بدون خرافات', 'From Qur’an & Sahih Sunnah only'),
                  () => push(const _RuqyahAndCalmScreen(calmMode: false)),
                ),
                _sep(),
                _toolLink(
                  'khushoo',
                  L10n.tr('أدعية السَّكينة والكرب والقلق', 'Du’as for Peace, Distress & Grief'),
                  L10n.tr('مختارات نبوية للطمأنينة النفسية والأرق', 'Prophetic prayers in sorrow & sleeplessness'),
                  () => push(const _RuqyahAndCalmScreen(calmMode: true)),
                ),
                _sep(),
                _toolLink(
                  'quran',
                  L10n.tr('حاسبة خطة حفظ القرآن والمراجعة', 'Qur’an Memorization Planner'),
                  L10n.tr('احسب موعد ختمك للحفظ حسب وردك اليومي', 'Calculate completion based on daily lines/pages'),
                  () => push(const _HifzPlannerScreen()),
                ),
                _sep(),
                _toolLink(
                  'mihrab',
                  L10n.tr('دليل الاستخارة والوتر والكفارات', 'Istikharah, Witr, Repentance & Kaffarah'),
                  L10n.tr('أدلة ميسّرة مع الدعاء الكامل والمقادير', 'Verified steps & full Istikharah du’a'),
                  () => push(const _FiqhGuidesScreen()),
                ),
                _sep(),
                _toolLink(
                  'heart',
                  L10n.tr('أبواب الخير والصالح العام والحقوق', 'Public Good, Parents, Neighbors & Ethics'),
                  L10n.tr('إماطة الأذى · جبر الخواطر · الصدقة الجارية', 'Community care, integrity & ongoing charity'),
                  () => push(const _CommunityEthicsScreen()),
                ),
                _sep(),
                _toolLink(
                  'bulb',
                  L10n.tr('دفتر الشكر والنعم اليومي', 'Daily Gratitude Journal (Shukr)'),
                  L10n.tr('سجّل ٣ نعم يومياً على جهازك ﴿لئن شكرتم لأزيدنكم﴾', 'Note 3 daily blessings locally'),
                  () => push(const _GratitudeScreen()),
                ),
                _sep(),
                _toolLink(
                  'book',
                  L10n.tr('فضائل السُّور الثابتة (افتح في المصحف)', 'Virtuous Surahs (Open in Mushaf)'),
                  L10n.tr('البقرة · الكهف · المُلك · الإخلاص والمعوذتان', 'Open each virtuous surah in 1 tap'),
                  () => push(const _SurahVirtuesScreen()),
                ),
                _sep(),
                _toolLink(
                  'loop',
                  L10n.tr('تحزيب الصحابة «فمي بشوق» (ختمة ٧ أيام)', '7-Day Qur’an Hizb Plan'),
                  L10n.tr('تقسيم الصحابة الأسبوعي مع فتح بداية كل حزب', 'Weekly Sahabah plan with direct jump'),
                  () => push(const _Sahabah7DayScreen()),
                ),
                _sep(),
                _toolLink(
                  'user',
                  L10n.tr('مُتابِع صلة الرحم الأسبوعي', 'Family & Kinship Tracker (Silah)'),
                  L10n.tr('سجّل أهلك وأقاربك وتاريخ آخر تواصل وزيارة', 'Remember relatives & track last visit/call'),
                  () => push(const _SilatAlRahimScreen()),
                ),
                _sep(),
                _toolLink(
                  'alarm',
                  L10n.tr('العد التنازلي للمواسم الإيمانية', 'Countdown to Blessed Seasons'),
                  L10n.tr('رمضان · عرفة · عاشوراء · ذو الحجة · الأيام البيض', 'Exact Hijri days remaining ahead'),
                  () => push(const _SeasonsCountdownScreen()),
                ),
                _sep(),
                _toolLink(
                  'pin',
                  L10n.tr('دليل مناسك الحج والعمرة خطوة بخطوة', 'Step-by-Step ‘Umrah & Hajj Guide'),
                  L10n.tr('الإحرام · الطواف · السعي · عرفة بأدعيتها الصحيحة', 'Authentic rites & Talbiyah/Du’as'),
                  () => push(const _UmrahHajjScreen()),
                ),
                _sep(),
                _toolLink(
                  'hands',
                  L10n.tr('أدعية المناسبات والآداب النبوية اليومية', 'Social Occasion Du’as & Daily Etiquette'),
                  L10n.tr('السفر · الإفطار · الزواج · العيادة · الطعام والطريق', 'Travel · Iftar · Marriage · Sick visit · Adab'),
                  () => push(const _SocialAdabDuasScreen()),
                ),
                _sep(),
                _toolLink(
                  'calc',
                  L10n.tr('حاسبة أنصبة المواريث الشرعية الأساسية', 'Basic Islamic Inheritance Estimator'),
                  L10n.tr('تقدير الأنصبة القرآنية (الزوجان، الأبوان، الأبناء)', 'Quick Qur’anic Faraid share helper'),
                  () => push(const _InheritanceBasicsScreen()),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionTitle(String title) => Padding(
        padding: const EdgeInsets.fromLTRB(6, 0, 6, 8),
        child: Text(
          title,
          style: SK.t(13, w: FontWeight.w700, c: SK.candle),
        ),
      );

  Widget _sep() => Container(height: 1, color: SK.sep);

  Widget _timeRow(String ico, String title, String value) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 9),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Ico(ico, size: 16, color: SK.lilacSoft),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: SK.t(13.5, w: FontWeight.w600)),
                  const SizedBox(height: 2),
                  Text(value, style: SK.t(11.5, c: SK.text2)),
                ],
              ),
            ),
          ],
        ),
      );

  Widget _checkItem(
    String title,
    String sub,
    bool val,
    ValueChanged<bool> onChanged,
  ) =>
      InkWell(
        onTap: () {
          Haptics.selectionClick();
          onChanged(!val);
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Row(
            children: [
              Ico(
                val ? 'check' : 'circle',
                size: 19,
                color: val ? SK.candle : SK.text3,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: SK.t(
                        13.5,
                        w: val ? FontWeight.w600 : FontWeight.w400,
                        c: val ? SK.candle : SK.pearl,
                      ),
                    ),
                    if (sub.isNotEmpty)
                      Text(sub, style: SK.t(11, c: SK.text3)),
                  ],
                ),
              ),
            ],
          ),
        ),
      );

  Widget _toolLink(String ico, String title, String sub, VoidCallback onTap) =>
      InkWell(
        onTap: () {
          Haptics.selectionClick();
          onTap();
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 11),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: SK.lilac.withValues(alpha: 0.14),
                ),
                child: Center(child: Ico(ico, size: 17, color: SK.lilacSoft)),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: SK.t(14, w: FontWeight.w600)),
                    Text(sub, style: SK.t(11, c: SK.text3)),
                  ],
                ),
              ),
              Ico('fwd', size: 16, color: SK.text3),
            ],
          ),
        ),
      );
}

class _AsmaAlHusnaScreen extends StatefulWidget {
  const _AsmaAlHusnaScreen();
  @override
  State<_AsmaAlHusnaScreen> createState() => _AsmaAlHusnaScreenState();
}

class _AsmaAlHusnaScreenState extends State<_AsmaAlHusnaScreen> {
  String q = '';

  @override
  Widget build(BuildContext context) {
    final list = q.isEmpty
        ? asmaAlHusna
        : asmaAlHusna
              .where(
                (e) =>
                    e.$1.contains(q) ||
                    e.$2.toLowerCase().contains(q.toLowerCase()) ||
                    e.$3.contains(q) ||
                    e.$4.toLowerCase().contains(q.toLowerCase()),
              )
              .toList();
    return FeaturePage(
      title: L10n.tr('أسماء الله الحسنى', '99 Names of Allah'),
      image: 'assets/bg/isha.jpg',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Glass(
            radius: 16,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: TextField(
              onChanged: (v) => setState(() => q = v.trim()),
              style: SK.t(14.5),
              decoration: InputDecoration(
                border: InputBorder.none,
                hintText: L10n.tr('ابحث عن اسم أو معنى…', 'Search a name or meaning…'),
                hintStyle: SK.t(13, c: SK.text3),
              ),
            ),
          ),
          const SizedBox(height: 12),
          for (var i = 0; i < list.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Glass(
                radius: 18,
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          list[i].$1,
                          style: SK.q(22, c: SK.candle, h: 1.4),
                        ),
                        const SizedBox(width: 8),
                        Text(list[i].$2, style: SK.t(12.5, c: SK.text3)),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      L10n.tr(list[i].$3, list[i].$4),
                      style: SK.t(12.5, c: SK.text2, h: 1.5),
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

class _FastingCalendarScreen extends StatelessWidget {
  const _FastingCalendarScreen();

  @override
  Widget build(BuildContext context) {
    final now = PrayerEngine.now();
    final adj = Settings.I.hijriAdjust;
    final items = <({DateTime g, HijriCalendar h, String reason})>[];
    for (var i = 0; i < 32; i++) {
      final d = now.add(Duration(days: i));
      final h = HijriCalendar.fromDate(d.add(Duration(days: adj)));
      final reasons = <String>[];
      if (d.weekday == DateTime.monday) {
        reasons.add(L10n.tr('الإثنين', 'Monday'));
      } else if (d.weekday == DateTime.thursday) {
        reasons.add(L10n.tr('الخميس', 'Thursday'));
      }
      if (h.hDay >= 13 && h.hDay <= 15 && h.hMonth != 9 && !(h.hMonth == 12 && h.hDay == 13)) {
        reasons.add(L10n.tr('الأيام البيض', 'White Days'));
      }
      if (h.hMonth == 1 && (h.hDay == 9 || h.hDay == 10)) {
        reasons.add(L10n.tr('تاسوعاء / عاشوراء', 'Tasu’a / Ashura'));
      }
      if (h.hMonth == 12 && h.hDay >= 1 && h.hDay <= 9) {
        reasons.add(h.hDay == 9 ? L10n.tr('يوم عرفة', 'Day of ‘Arafah') : L10n.tr('العشر من ذي الحجة', '10 Days of Dhul-Hijjah'));
      }
      if (reasons.isNotEmpty) {
        items.add((g: d, h: h, reason: reasons.join(' · ')));
      }
    }
    return FeaturePage(
      title: L10n.tr('تقويم صيام التطوّع', 'Sunnah Fasting Calendar'),
      image: 'assets/bg/isha.jpg',
      child: Column(
        children: [
          for (final it in items)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Glass(
                radius: 18,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                child: Row(
                  children: [
                    Ico('cal', size: 17, color: SK.candle),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(uiGregorianLabel(it.g), style: SK.t(13.5, w: FontWeight.w600)),
                          Text(uiHijriLabel(it.g, adjust: adj), style: SK.t(11.5, c: SK.text3)),
                        ],
                      ),
                    ),
                    Text(it.reason, style: SK.t(12, w: FontWeight.w600, c: SK.candle)),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _RuqyahAndCalmScreen extends StatelessWidget {
  const _RuqyahAndCalmScreen({required this.calmMode});
  final bool calmMode;

  @override
  Widget build(BuildContext context) {
    final title = calmMode
        ? L10n.tr('أدعية السَّكينة والكرب', 'Du’as for Peace & Distress')
        : L10n.tr('الرقية الشرعية الموثّقة', 'Verified Shariah Ruqyah');
    return FeaturePage(
      title: title,
      image: 'assets/bg/adhkar.jpg',
      child: Column(
        children: [
          if (!calmMode)
            for (final it in ruqyahItems)
              _card(context, it.$1, it.$2, it.$3, it.$4, L10n.tr(it.$5, it.$6))
          else
            for (final it in calmDuas)
              _card(context, it.$1, it.$2, it.$3, it.$4, it.$5),
        ],
      ),
    );
  }

  Widget _card(
    BuildContext context,
    String titleAr,
    String titleEn,
    String ar,
    String en,
    String src,
  ) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Glass(
          radius: 20,
          padding: const EdgeInsets.all(15),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      L10n.tr(titleAr, titleEn),
                      style: SK.t(14, w: FontWeight.w700, c: SK.candle),
                    ),
                  ),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: '$ar\n— $src'));
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          backgroundColor: SK.plum,
                          content: Text(L10n.tr('تم النسخ', 'Copied')),
                        ),
                      );
                    },
                    icon: Ico('bookmark', size: 15, color: SK.text3),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                ar,
                textDirection: TextDirection.rtl,
                style: TextStyle(
                  fontFamily: Settings.I.dhikrFont,
                  fontFamilyFallback: const [SK.naskh],
                  fontSize: 18,
                  height: 1.85,
                  color: SK.pearl,
                ),
              ),
              if (L10n.isEn) ...[
                const SizedBox(height: 6),
                Text(en, style: SK.t(12.5, c: SK.text2)),
              ],
              const SizedBox(height: 6),
              Text(src, style: SK.t(11, c: SK.text3)),
            ],
          ),
        ),
      );
}

class _HifzPlannerScreen extends StatefulWidget {
  const _HifzPlannerScreen();
  @override
  State<_HifzPlannerScreen> createState() => _HifzPlannerScreenState();
}

class _HifzPlannerScreenState extends State<_HifzPlannerScreen> {
  double pagesPerDay = 1.0;

  @override
  Widget build(BuildContext context) {
    final days = (604 / pagesPerDay).ceil();
    final finishDate = DateTime.now().add(Duration(days: days));
    return FeaturePage(
      title: L10n.tr('حاسبة خطة حفظ القرآن', 'Qur’an Memorization Planner'),
      image: 'assets/bg/quran.jpg',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Glass(
            radius: 22,
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  L10n.tr(
                    'المقدار اليومي: ${pagesPerDay == pagesPerDay.roundToDouble() ? uiDigits(pagesPerDay.round()) : digitsStyled(pagesPerDay.toStringAsFixed(1))} صفحة / يوم',
                    'Daily target: $pagesPerDay page(s) / day',
                  ),
                  style: SK.t(15, w: FontWeight.w700, c: SK.candle),
                ),
                Slider(
                  value: pagesPerDay,
                  min: 0.5,
                  max: 5.0,
                  divisions: 9,
                  activeColor: SK.candle,
                  inactiveColor: SK.glassBorder,
                  onChanged: (x) => setState(() => pagesPerDay = x),
                ),
                const SizedBox(height: 8),
                Text(
                  L10n.tr(
                    'تُتمّ حفظ المصحف كاملاً (٦٠٤ صفحات) في ${uiDigits(days)} يوماً إن شاء الله · تقريباً ${uiGregorianFull(finishDate)}',
                    'Full Qur’an (604 pages) finished in $days days · around ${uiGregorianFull(finishDate)}',
                  ),
                  style: SK.t(13.5, c: SK.pearl, h: 1.6),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Glass(
            radius: 20,
            padding: const EdgeInsets.all(15),
            child: Text(
              L10n.tr(
                'قاعدة ذهبية للمراجعة: اجعل مراجعة الماضي يومياً ضعف مقدار الحفظ الجديد (الماضي القريب: آخر ٥ صفحات + الماضي البعيد: جزء يومياً) ليثبت في قلبك.',
                'Golden rule: review twice as much old material as new memorization each day so it stays anchored.',
              ),
              style: SK.t(13, c: SK.text2, h: 1.6),
            ),
          ),
        ],
      ),
    );
  }
}

class _FiqhGuidesScreen extends StatelessWidget {
  const _FiqhGuidesScreen();

  @override
  Widget build(BuildContext context) {
    return FeaturePage(
      title: L10n.tr('دليل الصلوات والكفارات', 'Prayer & Kaffarah Guides'),
      image: 'assets/bg/isha.jpg',
      child: Column(
        children: [
          for (final g in prayerGuides)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Glass(
                radius: 20,
                padding: const EdgeInsets.all(15),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      L10n.tr(g.$1, g.$2),
                      style: SK.t(14.5, w: FontWeight.w700, c: SK.candle),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      L10n.tr(g.$3, g.$4),
                      style: SK.t(13, c: SK.pearl, h: 1.7),
                    ),
                    const SizedBox(height: 6),
                    Text(g.$5, style: SK.t(11, c: SK.text3)),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _CommunityEthicsScreen extends StatelessWidget {
  const _CommunityEthicsScreen();

  @override
  Widget build(BuildContext context) {
    return FeaturePage(
      title: L10n.tr('أبواب الخير والصالح العام', 'Public Good & Social Ethics'),
      image: 'assets/bg/isha.jpg',
      child: Column(
        children: [
          for (final t in communityGoodTopics)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Glass(
                radius: 20,
                padding: const EdgeInsets.all(15),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            L10n.tr(t.$1, t.$2),
                            style: SK.t(14.5, w: FontWeight.w700, c: SK.candle),
                          ),
                        ),
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          onPressed: () => SharePlus.instance.share(
                            ShareParams(
                              text: '${L10n.tr(t.$1, t.$2)}\n${t.$5}\n— ${t.$6}',
                            ),
                          ),
                          icon: Ico('share', size: 15, color: SK.text3),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      L10n.tr(t.$3, t.$4),
                      style: SK.t(12.5, c: SK.text2, h: 1.55),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      t.$5,
                      style: TextStyle(
                        fontFamily: Settings.I.dhikrFont,
                        fontFamilyFallback: const [SK.naskh],
                        fontSize: 15.5,
                        height: 1.7,
                        color: SK.pearl,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(t.$6, style: SK.t(11, c: SK.text3)),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _GratitudeScreen extends StatefulWidget {
  const _GratitudeScreen();
  @override
  State<_GratitudeScreen> createState() => _GratitudeScreenState();
}

class _GratitudeScreenState extends State<_GratitudeScreen> {
  final _ctl = TextEditingController();
  List<Map<String, dynamic>> _entries = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _ctl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final sp = await SharedPreferences.getInstance();
    final raw = sp.getString('sakina.f.gratitude.v1');
    if (raw == null || !mounted) return;
    try {
      final list = jsonDecode(raw) as List;
      setState(() {
        _entries = [for (final m in list) Map<String, dynamic>.from(m as Map)];
      });
    } catch (_) {}
  }

  Future<void> _add() async {
    final txt = _ctl.text.trim();
    if (txt.isEmpty) return;
    Haptics.selectionClick();
    _ctl.clear();
    setState(() {
      _entries.insert(0, {
        't': txt,
        'd': Settings.dayKey(),
      });
      if (_entries.length > 100) _entries.removeLast();
    });
    final sp = await SharedPreferences.getInstance();
    await sp.setString('sakina.f.gratitude.v1', jsonEncode(_entries));
  }

  @override
  Widget build(BuildContext context) {
    return FeaturePage(
      title: L10n.tr('دفتر الشكر والنعم', 'Daily Gratitude Journal'),
      image: 'assets/bg/isha.jpg',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Glass(
            radius: 18,
            padding: const EdgeInsets.fromLTRB(14, 10, 10, 10),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _ctl,
                    style: SK.t(14),
                    decoration: InputDecoration(
                      border: InputBorder.none,
                      hintText: L10n.tr(
                        'احمد الله اليوم على نعمة في حياتك…',
                        'Note a blessing you thank Allah for today…',
                      ),
                      hintStyle: SK.t(12.5, c: SK.text3),
                    ),
                  ),
                ),
                PressScale(
                  onTap: _add,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(999),
                      color: SK.candle.withValues(alpha: 0.2),
                    ),
                    child: Text(
                      L10n.tr('حفظ', 'Save'),
                      style: SK.t(12, w: FontWeight.w700, c: SK.candle),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          for (final e in _entries)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Glass(
                radius: 16,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                child: Row(
                  children: [
                    Ico('heart', size: 15, color: SK.candle),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        (e['t'] as String?) ?? '',
                        style: SK.t(13.5, h: 1.5),
                      ),
                    ),
                    Text(
                      (e['d'] as String?) ?? '',
                      style: SK.t(10.5, c: SK.text3),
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

class _SurahVirtuesScreen extends StatelessWidget {
  const _SurahVirtuesScreen();

  @override
  Widget build(BuildContext context) {
    return FeaturePage(
      title: L10n.tr('فضائل السُّور الثابتة', 'Virtuous Surahs'),
      image: 'assets/bg/quran.jpg',
      child: Column(
        children: [
          for (final s in surahVirtues)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: PressScale(
                onTap: () => openSurah(context, s.$1),
                child: Glass(
                  radius: 20,
                  padding: const EdgeInsets.all(15),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              L10n.tr(s.$2, s.$3),
                              style: SK.t(15, w: FontWeight.w700, c: SK.candle),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(999),
                              color: SK.candle.withValues(alpha: 0.16),
                            ),
                            child: Text(
                              L10n.tr('اقرأ في المصحف', 'Open Mushaf'),
                              style: SK.t(11, w: FontWeight.w600, c: SK.candle),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        L10n.tr(s.$4, s.$5),
                        style: SK.t(13, c: SK.pearl, h: 1.65),
                      ),
                      const SizedBox(height: 4),
                      Text(s.$6, style: SK.t(11, c: SK.text3)),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _Sahabah7DayScreen extends StatelessWidget {
  const _Sahabah7DayScreen();

  @override
  Widget build(BuildContext context) {
    return FeaturePage(
      title: L10n.tr('تحزيب الصحابة «فمي بشوق»', '7-Day Companions’ Hizb Plan'),
      image: 'assets/bg/quran.jpg',
      child: Column(
        children: [
          for (final h in sahabah7DayHizbs)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: PressScale(
                onTap: () => openSurah(context, h.$4),
                child: Glass(
                  radius: 18,
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: SK.candle.withValues(alpha: 0.16),
                        ),
                        child: Center(
                          child: Text(
                            uiDigits(h.$1),
                            style: SK.t(14, w: FontWeight.w700, c: SK.candle),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              L10n.tr(h.$2, h.$3),
                              style: SK.t(14, w: FontWeight.w600),
                            ),
                            Text(h.$5, style: SK.t(11.5, c: SK.text3)),
                          ],
                        ),
                      ),
                      Ico('fwd', size: 16, color: SK.candle),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _SilatAlRahimScreen extends StatefulWidget {
  const _SilatAlRahimScreen();
  @override
  State<_SilatAlRahimScreen> createState() => _SilatAlRahimScreenState();
}

class _SilatAlRahimScreenState extends State<_SilatAlRahimScreen> {
  final _ctl = TextEditingController();
  List<Map<String, dynamic>> _kin = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _ctl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final sp = await SharedPreferences.getInstance();
    final raw = sp.getString('sakina.f.silat.v1');
    if (raw == null || !mounted) return;
    try {
      final list = jsonDecode(raw) as List;
      setState(() {
        _kin = [for (final m in list) Map<String, dynamic>.from(m as Map)];
      });
    } catch (_) {}
  }

  Future<void> _persist() async {
    final sp = await SharedPreferences.getInstance();
    await sp.setString('sakina.f.silat.v1', jsonEncode(_kin));
  }

  @override
  Widget build(BuildContext context) {
    return FeaturePage(
      title: L10n.tr('مُتابِع صلة الرحم', 'Kinship & Family Tracker'),
      image: 'assets/bg/isha.jpg',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Glass(
            radius: 18,
            padding: const EdgeInsets.fromLTRB(14, 8, 10, 8),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _ctl,
                    style: SK.t(14),
                    decoration: InputDecoration(
                      border: InputBorder.none,
                      hintText: L10n.tr(
                        'أضف اسماً من أهلك أو أرحامك (أمي، أخي، خالي)…',
                        'Add a relative or loved one to stay connected with…',
                      ),
                      hintStyle: SK.t(12.5, c: SK.text3),
                    ),
                  ),
                ),
                PressScale(
                  onTap: () {
                    final n = _ctl.text.trim();
                    if (n.isEmpty) return;
                    Haptics.selectionClick();
                    _ctl.clear();
                    setState(() {
                      _kin.insert(0, {'n': n, 'd': Settings.dayKey()});
                    });
                    _persist();
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(999),
                      color: SK.candle.withValues(alpha: 0.18),
                    ),
                    child: Text(
                      L10n.tr('إضافة', 'Add'),
                      style: SK.t(12, w: FontWeight.w700, c: SK.candle),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          for (var i = 0; i < _kin.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Glass(
                radius: 18,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                child: Row(
                  children: [
                    Ico('user', size: 17, color: SK.lilacSoft),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            (_kin[i]['n'] as String?) ?? '',
                            style: SK.t(14, w: FontWeight.w600),
                          ),
                          Text(
                            L10n.tr(
                              'آخر تواصل: ${_kin[i]['d']}',
                              'Last contact: ${_kin[i]['d']}',
                            ),
                            style: SK.t(11, c: SK.text3),
                          ),
                        ],
                      ),
                    ),
                    PressScale(
                      onTap: () {
                        Haptics.selectionClick();
                        setState(() => _kin[i]['d'] = Settings.dayKey());
                        _persist();
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(999),
                          color: SK.candle.withValues(alpha: 0.16),
                        ),
                        child: Text(
                          L10n.tr('تواصلت اليوم ✓', 'Reached today ✓'),
                          style: SK.t(11, w: FontWeight.w600, c: SK.candle),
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

class _SeasonsCountdownScreen extends StatelessWidget {
  const _SeasonsCountdownScreen();

  int _daysUntil(int targetMonth, int targetDay, int adj) {
    final now = DateTime.now();
    for (var d = 0; d < 360; d++) {
      final h = HijriCalendar.fromDate(now.add(Duration(days: d + adj)));
      if (h.hMonth == targetMonth && h.hDay == targetDay) return d;
    }
    return 0;
  }

  @override
  Widget build(BuildContext context) {
    final adj = Settings.I.hijriAdjust;
    final seasons = <(String ar, String en, int m, int d)>[
      ('شهر رمضان المبارك', 'Ramadan', 9, 1),
      ('العشر الأواخر وليلة القدر', 'Last 10 Nights of Ramadan', 9, 21),
      ('عيد الفطر المبارك', 'Eid al-Fitr', 10, 1),
      ('عشر ذي الحجة', 'Ten Days of Dhul-Hijjah', 12, 1),
      ('يوم عرفة', 'Day of ‘Arafah', 12, 9),
      ('عيد الأضحى المبارك', 'Eid al-Adha', 12, 10),
      ('عاشوراء (١٠ محرّم)', 'Day of Ashura (10 Muharram)', 1, 10),
    ];
    return FeaturePage(
      title: L10n.tr('العد التنازلي للمواسم', 'Blessed Seasons Countdown'),
      image: 'assets/bg/isha.jpg',
      child: Column(
        children: [
          for (final s in seasons) ...[
            Builder(
              builder: (_) {
                final left = _daysUntil(s.$3, s.$4, adj);
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Glass(
                    radius: 18,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 13,
                    ),
                    child: Row(
                      children: [
                        Ico('star', size: 18, color: SK.candle),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            L10n.tr(s.$1, s.$2),
                            style: SK.t(14, w: FontWeight.w600),
                          ),
                        ),
                        Text(
                          left == 0
                              ? L10n.tr('اليوم!', 'Today!')
                              : L10n.tr(
                                  'بعد ${uiDigits(left)} يوماً',
                                  'in $left d',
                                ),
                          style: SK.t(13, w: FontWeight.w700, c: SK.candle),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ],
        ],
      ),
    );
  }
}

class _UmrahHajjScreen extends StatelessWidget {
  const _UmrahHajjScreen();

  @override
  Widget build(BuildContext context) {
    return FeaturePage(
      title: L10n.tr('مناسك العمرة والحج', '‘Umrah & Hajj Guide'),
      image: 'assets/bg/isha.jpg',
      child: Column(
        children: [
          for (final s in umrahHajjSteps)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Glass(
                radius: 20,
                padding: const EdgeInsets.all(15),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      L10n.tr(s.$1, s.$2),
                      style: SK.t(14.5, w: FontWeight.w700, c: SK.candle),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      L10n.tr(s.$3, s.$4),
                      style: SK.t(13, c: SK.text2, h: 1.6),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      s.$5,
                      textDirection: TextDirection.rtl,
                      style: TextStyle(
                        fontFamily: Settings.I.dhikrFont,
                        fontFamilyFallback: const [SK.naskh],
                        fontSize: 15,
                        height: 1.75,
                        color: SK.pearl,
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

class _SocialAdabDuasScreen extends StatelessWidget {
  const _SocialAdabDuasScreen();

  @override
  Widget build(BuildContext context) {
    return FeaturePage(
      title: L10n.tr('الأدعية والآداب اليومية', 'Social Du’as & Daily Adab'),
      image: 'assets/bg/adhkar.jpg',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final d in socialOccasionDuas)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Glass(
                radius: 20,
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            L10n.tr(d.$1, d.$2),
                            style: SK.t(14, w: FontWeight.w700, c: SK.candle),
                          ),
                        ),
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          onPressed: () => SharePlus.instance.share(
                            ShareParams(
                              text: '${L10n.tr(d.$1, d.$2)}\n${d.$3}\n— ${d.$5}',
                            ),
                          ),
                          icon: Ico('share', size: 15, color: SK.text3),
                        ),
                      ],
                    ),
                    Text(
                      d.$3,
                      textDirection: TextDirection.rtl,
                      style: TextStyle(
                        fontFamily: Settings.I.dhikrFont,
                        fontFamilyFallback: const [SK.naskh],
                        fontSize: 16.5,
                        height: 1.8,
                        color: SK.pearl,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(d.$5, style: SK.t(11, c: SK.text3)),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 8),
          for (final a in dailySunnahAdab)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Glass(
                radius: 18,
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      L10n.tr(a.$1, a.$2),
                      style: SK.t(14, w: FontWeight.w700, c: SK.lilac),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      L10n.tr(a.$3, a.$4),
                      style: SK.t(12.5, c: SK.text2, h: 1.55),
                    ),
                    const SizedBox(height: 4),
                    Text(a.$5, style: SK.t(10.5, c: SK.text3)),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _InheritanceBasicsScreen extends StatefulWidget {
  const _InheritanceBasicsScreen();
  @override
  State<_InheritanceBasicsScreen> createState() =>
      _InheritanceBasicsScreenState();
}

class _InheritanceBasicsScreenState extends State<_InheritanceBasicsScreen> {
  final _estateCtl = TextEditingController(text: '100000');
  bool hasChildren = true;
  bool isHusbandSpouse = false; // false = wife surviving, true = husband surviving
  bool hasMother = false;
  bool hasFather = false;
  int sons = 1;
  int daughters = 1;

  @override
  void dispose() {
    _estateCtl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final total = double.tryParse(_estateCtl.text.trim()) ?? 0;
    final hasDescendants = hasChildren && (sons > 0 || daughters > 0);
    final spouseRate = isHusbandSpouse
        ? (hasDescendants ? 0.25 : 0.5)
        : (hasDescendants ? 0.125 : 0.25);
    final motherRate = hasMother ? (hasDescendants ? 1 / 6 : 1 / 3) : 0.0;
    final fatherFard = (hasFather && hasDescendants) ? 1 / 6 : 0.0;
    final fixed = spouseRate + motherRate + fatherFard;
    final remRate = (1.0 - fixed).clamp(0.0, 1.0);

    final shares = <String, double>{};
    shares[isHusbandSpouse ? L10n.tr('الزوج', 'Husband') : L10n.tr('الزوجة', 'Wife')] =
        total * spouseRate;
    if (hasMother) shares[L10n.tr('الأم', 'Mother')] = total * motherRate;
    if (hasFather && !hasDescendants) {
      shares[L10n.tr('الأب (بالفرض والتعصيب)', 'Father (Residuary)')] =
          total * (fatherFard + remRate);
    } else {
      if (hasFather) shares[L10n.tr('الأب (السدس)', 'Father (1/6)')] = total * fatherFard;
      if (hasDescendants) {
        final parts = sons * 2 + daughters;
        if (parts > 0) {
          final perPart = (total * remRate) / parts;
          if (sons > 0) {
            shares[L10n.tr('الأبناء الذكور ($sons)', 'Sons ($sons)')] =
                perPart * 2 * sons;
          }
          if (daughters > 0) {
            shares[L10n.tr('البنات ($daughters)', 'Daughters ($daughters)')] =
                perPart * daughters;
          }
        }
      }
    }

    return FeaturePage(
      title: L10n.tr('حاسبة أنصبة المواريث', 'Islamic Inheritance Helper'),
      image: 'assets/bg/isha.jpg',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Glass(
            radius: 18,
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  L10n.tr('قيمة التركة الصافية (بعد الديون والوصية):', 'Net Estate (after debts & bequest):'),
                  style: SK.t(12.5, c: SK.text2),
                ),
                TextField(
                  controller: _estateCtl,
                  keyboardType: TextInputType.number,
                  onChanged: (_) => setState(() {}),
                  style: SK.t(18, w: FontWeight.w700, c: SK.candle),
                  decoration: const InputDecoration(border: InputBorder.none),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _chip(L10n.tr('الوارث: زوجة', 'Spouse: Wife'), !isHusbandSpouse, () => setState(() => isHusbandSpouse = false)),
                    _chip(L10n.tr('الوارث: زوج', 'Spouse: Husband'), isHusbandSpouse, () => setState(() => isHusbandSpouse = true)),
                    _chip(L10n.tr('أم على قيد الحياة', 'Mother alive'), hasMother, () => setState(() => hasMother = !hasMother)),
                    _chip(L10n.tr('أب على قيد الحياة', 'Father alive'), hasFather, () => setState(() => hasFather = !hasFather)),
                    _chip(L10n.tr('يوجد أبناء/بنات', 'Has children'), hasChildren, () => setState(() => hasChildren = !hasChildren)),
                  ],
                ),
                if (hasChildren) ...[
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Text(L10n.tr('الأبناء: $sons', 'Sons: $sons'), style: SK.t(13)),
                      IconButton(
                        onPressed: sons > 0 ? () => setState(() => sons--) : null,
                        icon: const Ico('minus', size: 15),
                      ),
                      IconButton(
                        onPressed: () => setState(() => sons++),
                        icon: Ico('plus', size: 15, color: SK.candle),
                      ),
                      const SizedBox(width: 8),
                      Text(L10n.tr('البنات: $daughters', 'Daughters: $daughters'), style: SK.t(13)),
                      IconButton(
                        onPressed: daughters > 0 ? () => setState(() => daughters--) : null,
                        icon: const Ico('minus', size: 15),
                      ),
                      IconButton(
                        onPressed: () => setState(() => daughters++),
                        icon: Ico('plus', size: 15, color: SK.candle),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 12),
          Glass(
            radius: 18,
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  L10n.tr('التوزيع الشرعي المبدئي (سورة النساء):', 'Estimated Qur’anic Shares:'),
                  style: SK.t(13.5, w: FontWeight.w700, c: SK.candle),
                ),
                const SizedBox(height: 8),
                for (final e in shares.entries)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      children: [
                        Expanded(child: Text(e.key, style: SK.t(13.5))),
                        Text(
                          e.value.toStringAsFixed(0),
                          style: SK.t(14, w: FontWeight.w700, c: SK.candle),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 8),
                Text(
                  L10n.tr(
                    'تنبيه شرعي: هذه الحاسبة استرشادية للحالات المباشرة، ويُرجع دائماً للمحكمة الشرعية أو دار الإفتاء في حالات العول والرد والحجب المركبة.',
                    'Note: Consult an Islamic scholar/court for complex estate rulings.',
                  ),
                  style: SK.t(11, c: SK.text3, h: 1.5),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _chip(String label, bool on, VoidCallback tap) => GestureDetector(
        onTap: tap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            color: on ? SK.candle.withValues(alpha: 0.18) : SK.surfaceSoft,
            border: Border.all(
              color: on ? SK.candle.withValues(alpha: 0.55) : SK.glassBorder,
            ),
          ),
          child: Text(
            label,
            style: SK.t(11.5, c: on ? SK.candle : SK.text2, w: on ? FontWeight.w600 : FontWeight.w400),
          ),
        ),
      );
}

