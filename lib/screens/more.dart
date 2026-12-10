import 'dart:math' show max, pi, sin;

import 'package:material_ui/material_ui.dart';

import '../data/l10n.dart';
import 'watch_faces.dart';
import 'widgets_gallery.dart';
import '../data/prayer.dart';
import '../data/quran.dart';
import '../data/settings.dart';
import '../theme.dart';
import '../widgets/header_veil.dart';
import '../widgets/ico.dart';
import '../widgets/living_bg.dart';
import '../widgets/motion.dart';
import '../widgets/mihrab_frame.dart';
import 'about.dart';
import 'features.dart';
import 'hisn.dart';
import 'home.dart';
import 'profile.dart';
import 'quran_screens.dart';
import 'settings_screen.dart';
import 'sunnah_hub.dart';
import 'customize.dart';
import '../services/haptics.dart';

class MoreTab extends StatefulWidget {
  const MoreTab({super.key});
  @override
  State<MoreTab> createState() => _MoreTabState();
}

/// More: three things up front (khatma with today's wird, saved ayat, qada), then calm lists.
class _MoreTabState extends State<MoreTab> {
  KhatmaPlan? plan;
  int page = 1;
  bool _sources = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    await QuranMeta.load();
    final m = await ReadMark.load();
    final pl = await KhatmaPlan.load();
    final pg = m == null ? 1 : QuranMeta.pageOf(m.s, m.a);
    await pl?.sync(pg);
    if (mounted) {
      setState(() {
        plan = pl;
        page = pg;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    void push(Widget w) => Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => w),
    ).then((_) => _load());
    final s = Settings.I;
    final qada = s.qada.fold(0, (a, b) => a + b);
    final groups = [
      (
        L10n.tr('في رحاب يومك', 'Your day of devotion'),
        [
          (
            'beads',
            L10n.tr('المِسْبَحة', 'Misbaha'),
            L10n.tr('حبّات تعدّ معاك', 'Beads that count with you'),
            () => push(const TasbihScreen()),
          ),
          (
            'hands',
            L10n.tr('أدعية', 'Du’as'),
            L10n.tr('لكل حال دعاء', 'A du’a for every state'),
            () => push(const DuaScreen()),
          ),
          (
            'check',
            L10n.tr('دفتر الطاعات', 'Deeds journal'),
            L10n.tr('صلاة · ورد · ذكر', 'Prayer · wird · dhikr'),
            () => push(const DeedsScreen()),
          ),
          (
            'cal',
            L10n.tr('تقويم المواقيت', 'Prayer calendar'),
            L10n.tr('الشهر كله قدامك', 'The whole month at a glance'),
            () => push(const MonthlyScreen()),
          ),
        ],
      ),
      (
        L10n.tr('عُدّة المسلم', 'Toolkit'),
        [
          (
            'car',
            L10n.tr('وضع السفر', 'Travel mode'),
            L10n.tr('قصر وجمع وقبلة', 'Shorten · combine · qibla'),
            () => push(const TravelerScreen()),
          ),
          (
            'calc',
            L10n.tr('زكاة مالك', 'Your zakat'),
            L10n.tr('احسبها في دقيقة', 'Worked out in a minute'),
            () => push(const ZakatScreen()),
          ),
          (
            'heart',
            L10n.tr('دفتر الصدقة', 'Charity journal'),
            L10n.tr('خيرك محفوظ', 'Your giving, kept'),
            () => push(const SadaqaScreen()),
          ),
          (
            'grid',
            L10n.tr('الويدجتس', 'Widgets'),
            L10n.tr('معاينة أشكال الويدجتس الـ ١٣', 'Preview all 13 widgets'),
            () => push(const WidgetsGalleryScreen()),
          ),
          (
            'alarm',
            L10n.tr('واجهات ساعة أوبة', 'AWBAH watch faces'),
            L10n.tr('لأورايمو وأي ساعة بصورة', 'For oraimo & photo-dial watches'),
            () => push(const WatchFacesScreen()),
          ),
          (
            'star',
            L10n.tr('واحة الخير والسُّنن', 'Sunnah Oasis'),
            L10n.tr('٢٢ أداة ودليل يومي', '22 tools & guides'),
            () => push(const SunnahHubScreen()),
          ),
        ],
      ),
      (
        L10n.tr('الحساب والإعدادات', 'Account & Settings'),
        [
          (
            'user',
            L10n.tr(
              'الملف الشخصي والإعدادات الكاملة',
              'Profile & All Settings',
            ),
            L10n.tr(
              'المواقيت · الأذان · المظهر والخشوع · النسخ الاحتياطي',
              'Times · Adhan · Look & Khushoo · Backup',
            ),
            () => push(const ProfileScreen()),
          ),
          (
            'bell',
            L10n.tr('التنبيهات والتحديثات', 'Alerts & updates'),
            L10n.tr(
              'الأذان · الأذكار · قناة البيتا · الاختبار',
              'Adhan · adhkar · Beta · test',
            ),
            () => push(const AlertsSettings()),
          ),
          (
            'star',
            L10n.tr('تخصيص الواجهة والخشوع', 'Appearance & Khushoo'),
            L10n.tr(
              'الألوان · السماء · الخطوط · الخشوع',
              'Colors, sky, fonts & Khushoo',
            ),
            () => push(const CustomizeScreen()),
          ),
          (
            'info',
            L10n.tr('عن أوبة وقناة التحديثات', 'About & update channel'),
            L10n.tr(
              'الإصدار · سجل المزايا · قناة البيتا',
              'Version · changelog · Beta channel',
            ),
            () => push(const AboutScreen()),
          ),
        ],
      ),
    ];
    // T-26: a «shelf» of small mihrab niches (not twin square tiles)
    Widget niche(String icon, String title, String big, VoidCallback onTap) =>
        Expanded(
          child: PressScale(
            onTap: () {
              Haptics.selectionClick();
              onTap();
            },
            child: SizedBox(
              height: 132,
              child: CustomPaint(
                painter: const MihrabPainter(rise: 30),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(8, 26, 8, 12),
                  child: Column(
                    children: [
                      Ico(icon, size: 19, color: SK.candle),
                      const Spacer(),
                      Text(big, style: SK.t(24, w: FontWeight.w300, h: 1.1)),
                      const SizedBox(height: 2),
                      Text(
                        title,
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: SK.t(12, w: FontWeight.w500, c: SK.text2),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
    // worship & tools as a grid of glass cells with a star when pressed
    Widget cell(
      (String, String, String, VoidCallback) it,
      int i,
    ) => MotionReveal(
      index: 3 + i,
      child: PressScale(
        onTap: () {
          Haptics.selectionClick();
          it.$4();
        },
        child: Glass(
          radius: 18,
          padding: const EdgeInsets.fromLTRB(6, 14, 6, 12),
          child: Column(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: SK.lilac.withValues(alpha: 0.35)),
                  gradient: RadialGradient(
                    colors: [
                      SK.lilac.withValues(alpha: 0.20),
                      Colors.transparent,
                    ],
                  ),
                ),
                child: Center(child: Ico(it.$1, size: 19, color: SK.lilacSoft)),
              ),
              const SizedBox(height: 8),
              Text(
                it.$2,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: SK.t(12.5, w: FontWeight.w500),
              ),
              Text(
                it.$3,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: SK.t(10, c: SK.text3),
              ),
            ],
          ),
        ),
      ),
    );
    return TabPage(
      image: 'assets/bg/isha.jpg',
      sheetTop: 140,
      sheet: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(L10n.tr('المزيد', 'More'), style: SK.t(26, w: FontWeight.w600)),
          const SizedBox(height: 12),
          if (plan != null) ...[
            MotionReveal(
              index: 1,
              child: KhatmaCard(
                plan: plan!,
                page: page,
                onTap: () => push(const KhatmaScreen()),
              ),
            ),
            const SizedBox(height: 10),
          ],
          MotionReveal(
            index: 2,
            child: Row(
              children: [
                if (plan == null) ...[
                  niche(
                    'book',
                    L10n.tr('ختمة جديدة', 'New khatma'),
                    uiDigits(30),
                    () => push(const KhatmaScreen()),
                  ),
                  const SizedBox(width: 8),
                ],
                niche(
                  'bookmark',
                  L10n.tr('آياتي', 'My ayat'),
                  uiDigits(s.ayahBookmarks.length),
                  () => push(const SavedAyatScreen()),
                ),
                const SizedBox(width: 8),
                niche(
                  'loop',
                  L10n.tr('الفوائت', 'Missed prayers'),
                  uiDigits(qada),
                  () => push(const QadaScreen()),
                ),
                if (plan != null) ...[
                  const SizedBox(width: 8),
                  niche(
                    'beads',
                    L10n.tr('المِسْبَحة', 'Misbaha'),
                    '∞',
                    () => push(const TasbihScreen()),
                  ),
                ],
              ],
            ),
          ),
          for (var gi = 0; gi < 2; gi++) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 18, 4, 8),
              child: Row(
                children: [
                  Transform.rotate(
                    angle: 0.7853981633974483,
                    child: Container(width: 5, height: 5, color: SK.candle),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    groups[gi].$1,
                    style: SK.t(13, w: FontWeight.w600, c: SK.lilacSoft),
                  ),
                ],
              ),
            ),
            if (gi == 1)
              // Toolkit: a strip of tall cards you slide through (the full
              // description fits), unlike the devotion grid above it.
              SizedBox(
                height: 132,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  clipBehavior: Clip.none,
                  itemCount: groups[gi].$2.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 10),
                  itemBuilder: (_, i) => _toolCard(groups[gi].$2[i], i),
                ),
              )
            else
              LayoutBuilder(
                builder: (_, box) {
                  final cellW = (box.maxWidth - 24) / 4;
                  return GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    padding: EdgeInsets.zero,
                    itemCount: groups[gi].$2.length,
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 4,
                      mainAxisSpacing: 8,
                      crossAxisSpacing: 8,
                      mainAxisExtent: max(cellW / 0.78, 112),
                    ),
                    itemBuilder: (_, i) => cell(groups[gi].$2[i], i),
                  );
                },
              ),
          ],
          // T-26: settings — a profile header, then a «rail» (thread + diamond
          // nodes, like Today's prayer rail) with each current value at the end.
          for (var gi = 2; gi < groups.length; gi++) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 22, 8, 10),
              child: Text(groups[gi].$1, style: SK.t(12, c: SK.text3)),
            ),
            MotionReveal(
              index: 3 + gi,
              child: _profileCard(groups[gi].$2.first),
            ),
            const SizedBox(height: 6),
            MotionReveal(
              index: 4 + gi,
              child: Stack(
                children: [
                  PositionedDirectional(
                    start: 21.25,
                    top: 18,
                    bottom: 18,
                    child: Container(
                      width: 1.5,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            SK.lilac.withValues(alpha: 0.05),
                            SK.lilac.withValues(alpha: 0.45),
                            SK.lilac.withValues(alpha: 0.05),
                          ],
                        ),
                      ),
                    ),
                  ),
                  Column(
                    children: [
                      for (final it in groups[gi].$2.skip(1)) _railRow(it),
                    ],
                  ),
                ],
              ),
            ),
          ],
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 18, 8, 10),
            child: Text(
              L10n.tr('المظهر واللغة', 'Look & language'),
              style: SK.t(12, c: SK.text3),
            ),
          ),
          MotionReveal(
            index: 6,
            child: Row(
              children: [
                Expanded(
                  child: _capsule(
                    [
                      ('circle', L10n.tr('زي الجهاز', 'System')),
                      ('moon', L10n.tr('داكن', 'Dark')),
                      ('sun', L10n.tr('فاتح', 'Light')),
                    ],
                    const ['system', 'dark', 'light'].indexOf(s.themeMode),
                    (i) => s.themeMode = const ['system', 'dark', 'light'][i],
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _capsule(
                    [
                      ('translate', L10n.tr('زي الجهاز', 'System')),
                      ('ع', 'العربية'),
                      ('EN', 'English'),
                    ],
                    const ['system', 'ar', 'en'].indexOf(s.appLocale),
                    (i) => s.appLocale = const ['system', 'ar', 'en'][i],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          // three quiet promises as one seal ribbon, knotted by 8-point stars
          MotionReveal(index: 7, child: _promiseSeal()),
          const SizedBox(height: 8),
          Center(
            child: InkWell(
              borderRadius: BorderRadius.circular(99),
              onTap: () => setState(() => _sources = !_sources),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      L10n.tr('المصادر والشكر', 'Sources & thanks'),
                      style: SK.t(11.5, c: SK.text3),
                    ),
                    const SizedBox(width: 6),
                    AnimatedRotation(
                      turns: _sources ? 0.5 : 0,
                      duration: const Duration(milliseconds: 240),
                      child: Transform.rotate(
                        angle: 0.785398,
                        child: Container(width: 5, height: 5, color: SK.candle),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 280),
            curve: Curves.easeOutCubic,
            child: !_sources
                ? const SizedBox(width: double.infinity)
                : Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      L10n.tr(
                        'نص القرآن وخطّه: مجمع الملك فهد لطباعة المصحف الشريف\nالأذان: praytimes.org · aladhan.com · prayertime.live\nالتلاوات: mp3quran.net · everyayah.com · الأذكار: hisnmuslim.com\nأماكن العالم: geonames.org (CC BY 4.0)',
                        'Qur\'an text and script: King Fahd Complex for the Printing of the Holy Qur\'an\nPrayer times: praytimes.org · aladhan.com · prayertime.live\nRecitations: mp3quran.net · everyayah.com · Adhkar: hisnmuslim.com\nWorld places: geonames.org (CC BY 4.0)',
                      ),
                      style: SK.t(10, c: SK.text3, h: 1.6),
                      textAlign: TextAlign.center,
                    ),
                  ),
          ),
          const SizedBox(height: 70),
        ],
      ),
    );
  }

  Widget _profileCard((String, String, String, VoidCallback) it) {
    final name = Settings.I.name.trim();
    return InkWell(
      borderRadius: BorderRadius.circular(24),
      onTap: () {
        Haptics.selectionClick();
        it.$4();
      },
      child: Glass(
        radius: 24,
        padding: const EdgeInsets.fromLTRB(12, 12, 16, 12),
        child: Row(
          children: [
            SizedBox(
              width: 48,
              height: 56,
              child: CustomPaint(
                painter: MihrabPainter(rise: 18),
                child: Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Center(
                    child: name.isEmpty
                        ? Ico('user', size: 18, color: SK.lilac)
                        : Text(
                            name.characters.first,
                            style: SK.t(19, w: FontWeight.w700, c: SK.lilac),
                          ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name.isEmpty ? L10n.tr('أهلاً بيك', 'Welcome') : name,
                    style: SK.t(17, w: FontWeight.w600),
                  ),
                  Text(
                    L10n.tr(
                      'البروفايل · بياناتك على الجهاز',
                      'Profile · stored on this device',
                    ),
                    style: SK.t(11, c: SK.text3),
                  ),
                ],
              ),
            ),
            Ico('fwd', size: 14, color: SK.text3),
          ],
        ),
      ),
    );
  }

  Widget _toolCard((String, String, String, VoidCallback) it, int i) =>
      MotionReveal(
        index: 3 + i,
        child: PressScale(
          onTap: () {
            Haptics.selectionClick();
            it.$4();
          },
          child: SizedBox(
            width: 148,
            child: Glass(
              radius: 20,
              padding: const EdgeInsetsDirectional.fromSTEB(14, 14, 12, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Ico(it.$1, size: 20, color: SK.candle),
                      const Spacer(),
                      Text(
                        uiDigits(i + 1).padLeft(2, uiDigits(0)),
                        style: SK.t(11, c: SK.text3),
                      ),
                    ],
                  ),
                  const Spacer(),
                  Text(
                    it.$2,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: SK.t(14, w: FontWeight.w600),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    it.$3,
                    maxLines: 2,
                    style: SK.t(11, c: SK.text2, h: 1.35),
                  ),
                ],
              ),
            ),
          ),
        ),
      );

  Widget _promiseSeal() {
    final items = [
      ('shield', L10n.tr('بلا إعلانات', 'No ads')),
      ('lock', L10n.tr('بلا تتبّع', 'No tracking')),
      ('folder', L10n.tr('بياناتك عندك', 'Your data stays here')),
    ];
    return Glass(
      radius: 999,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < items.length; i++) ...[
              if (i > 0)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  child: SizedBox(
                    width: 10,
                    height: 10,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        for (final a in const [0.0, pi / 4])
                          Transform.rotate(
                            angle: a,
                            child: Container(
                              width: 7,
                              height: 7,
                              color: SK.candle,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              Ico(items[i].$1, size: 15, color: SK.lilacSoft),
              const SizedBox(width: 6),
              Text(items[i].$2, style: SK.t(12, c: SK.text2)),
            ],
          ],
        ),
      ),
    );
  }

  Widget _railRow((String, String, String, VoidCallback) it) => InkWell(
    borderRadius: BorderRadius.circular(16),
    onTap: () {
      Haptics.selectionClick();
      it.$4();
    },
    child: SizedBox(
      height: 54,
      child: Row(
        children: [
          SizedBox(
            width: 44,
            child: Center(
              child: Transform.rotate(
                angle: 0.785398,
                child: Container(
                  width: 26,
                  height: 26,
                  decoration: BoxDecoration(
                    color: SK.isDark
                        ? const Color(0xFF161922)
                        : const Color(0xFFF2F5F5),
                    borderRadius: BorderRadius.circular(7),
                    border: Border.all(color: SK.lilac.withValues(alpha: 0.55)),
                  ),
                  child: Transform.rotate(
                    angle: -0.785398,
                    child: Center(child: Ico(it.$1, size: 13, color: SK.lilac)),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text(it.$2, style: SK.t(14.5)),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              it.$3,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.end,
              style: SK.t(11.5, c: SK.lilac),
            ),
          ),
          const SizedBox(width: 6),
        ],
      ),
    ),
  );

  Widget _capsule(
    List<(String, String)> opts,
    int sel,
    void Function(int) set,
  ) => Glass(
    radius: 999,
    padding: const EdgeInsets.all(3),
    child: Row(
      children: [
        for (var i = 0; i < opts.length; i++)
          Expanded(
            child: Semantics(
              button: true,
              selected: i == sel,
              label: opts[i].$2,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () {
                  Haptics.selectionClick();
                  setState(() => set(i));
                  Settings.I.save();
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOutCubic,
                  height: 40,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(99),
                    color: i == sel
                        ? SK.lilac.withValues(alpha: 0.22)
                        : Colors.transparent,
                    border: Border.all(
                      color: i == sel
                          ? SK.lilac.withValues(alpha: 0.7)
                          : Colors.transparent,
                    ),
                  ),
                  child: Center(
                    child: opts[i].$1.length <= 2
                        ? Text(
                            opts[i].$1,
                            style: SK.t(
                              13,
                              w: FontWeight.w700,
                              c: i == sel ? SK.pearl : SK.text3,
                            ),
                          )
                        : Ico(
                            opts[i].$1,
                            size: 16,
                            color: i == sel ? SK.pearl : SK.text3,
                          ),
                  ),
                ),
              ),
            ),
          ),
      ],
    ),
  );
}

/// Every ayah you saved, in the mushaf hand; tap to open it in place, remove with one tap.
class SavedAyatScreen extends StatefulWidget {
  const SavedAyatScreen({super.key});
  @override
  State<SavedAyatScreen> createState() => _SavedAyatScreenState();
}

class _SavedAyatScreenState extends State<SavedAyatScreen> {
  List<Surah> all = [];

  @override
  void initState() {
    super.initState();
    Quran.load().then((v) => mounted ? setState(() => all = v) : null);
  }

  @override
  Widget build(BuildContext context) {
    final s = Settings.I;
    final keys = s.ayahBookmarks.toList()
      ..sort((x, y) {
        final a = x.split(':').map(int.parse).toList(),
            b = y.split(':').map(int.parse).toList();
        return a[0] != b[0] ? a[0] - b[0] : a[1] - b[1];
      });
    return FeaturePage(
      title: L10n.tr('آياتي المحفوظة', 'My saved ayat'),
      image: 'assets/bg/quran.jpg',
      child: all.isEmpty
          ? const SizedBox(height: 120)
          : keys.isEmpty
          ? Padding(
              padding: const EdgeInsets.symmetric(vertical: 30),
              child: Column(
                children: [
                  Ico('bookmark', size: 30, color: SK.lilac),
                  const SizedBox(height: 12),
                  Text(
                    L10n.tr('لسه مفيش آيات محفوظة', 'No saved ayat yet'),
                    style: SK.t(16),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    L10n.tr(
                      'اضغط على أي آية وانت بتقرا، واختار "احفظ"',
                      'Tap any ayah while reading and choose "Save"',
                    ),
                    style: SK.t(12.5, c: SK.text3),
                  ),
                ],
              ),
            )
          : Column(
              children: [
                for (final k in keys)
                  Builder(
                    builder: (_) {
                      final p = k.split(':').map(int.parse).toList();
                      final su = all[p[0] - 1];
                      // T-30: saved ayat come in one under the other
                      return MotionReveal(
                        index: keys.indexOf(k),
                        child: Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: PressScale(
                            onTap: () => openSurah(context, su.n, ayah: p[1]),
                            child: Glass(
                              radius: 22,
                              padding: const EdgeInsets.fromLTRB(16, 10, 8, 12),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Row(
                                    children: [
                                      Text(
                                        L10n.tr(
                                          'سورة ${su.name} · الآية ${arabicDigits(p[1])}',
                                          'Surah ${su.name} · Ayah ${p[1]}',
                                        ),
                                        style: SK.t(12.5, c: SK.candle),
                                      ),
                                      const Spacer(),
                                      IconButton(
                                        visualDensity: VisualDensity.compact,
                                        tooltip: L10n.tr(
                                          'شيل من المحفوظات',
                                          'Remove from bookmarks',
                                        ),
                                        onPressed: () {
                                          s.ayahBookmarks.remove(k);
                                          s.save();
                                          setState(() {});
                                        },
                                        icon: Ico(
                                          'close',
                                          size: 16,
                                          color: SK.text3,
                                        ),
                                      ),
                                    ],
                                  ),
                                  Text(
                                    su.ayat[p[1] - 1],
                                    maxLines: 3,
                                    overflow: TextOverflow.ellipsis,
                                    textDirection: TextDirection.rtl,
                                    style: SK.q(21, h: 1.9),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
              ],
            ),
    );
  }
}

/// Simple sub-page scaffold used by More's features.
class FeaturePage extends StatelessWidget {
  const FeaturePage({
    super.key,
    required this.title,
    required this.image,
    required this.child,
  });
  final String title;
  final String image;
  final Widget child;
  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    final sc = ScrollController();
    return Scaffold(
      body: Stack(
        children: [
          Positioned.fill(
            child: LivingBackground(image: image, scroll: sc, orbAt: top + 80),
          ),
          CustomScrollView(
            controller: sc,
            physics: const BouncingScrollPhysics(),
            slivers: [
              SliverToBoxAdapter(child: SizedBox(height: top + 130)),
              SliverToBoxAdapter(
                child: Sheet(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 60),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(title, style: SK.t(24, w: FontWeight.w300)),
                      const SizedBox(height: 12),
                      child,
                    ],
                  ),
                ),
              ),
              SliverFillRemaining(
                hasScrollBody: false,
                child: Container(color: SK.sheetFill),
              ),
            ],
          ),
          // T-37: cards slide under a veil (fades in once scrolled)
          HeaderVeil(scroll: sc),
          Positioned(
            top: top + 10,
            right: 16,
            child: HeaderChip(
              onTap: () => Navigator.pop(context),
              child: const Ico('back', size: 18),
            ),
          ),
        ],
      ),
    );
  }
}

class QadaScreen extends StatefulWidget {
  const QadaScreen({super.key});
  @override
  State<QadaScreen> createState() => _QadaScreenState();
}

class _QadaScreenState extends State<QadaScreen> {
  static List<String> get names => [
    L10n.tr('الفجر', 'Fajr'),
    L10n.tr('الظهر', 'Dhuhr'),
    L10n.tr('العصر', 'Asr'),
    L10n.tr('المغرب', 'Maghrib'),
    L10n.tr('العشاء', 'Isha'),
  ];
  @override
  Widget build(BuildContext context) {
    final q = Settings.I.qada;
    final total = q.fold(0, (a, b) => a + b);
    void set(int i, int d) {
      Haptics.selectionClick();
      setState(() => q[i] = (q[i] + d).clamp(0, 99999));
      Settings.I.save();
    }

    // T-37: «قضاء الفوائت» — five niches side by side, each prayer's count
    // inside its arch with a fill showing its share of what's owed; tap the
    // arch to add, the small «قضيت» under it to make one up.
    final most = q.fold(0, (a, b) => a > b ? a : b);
    return FeaturePage(
      title: L10n.tr('قضاء الفوائت', 'Missed prayers'),
      image: 'assets/bg/fajr.jpg',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Column(
              children: [
                total == 0
                    ? Padding(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        child: Ico('check', size: 34, color: SK.candle),
                      )
                    : Text(
                        uiDigits(total),
                        style: SK.t(46, w: FontWeight.w200, c: SK.pearl),
                      ),
                Text(
                  total == 0
                      ? L10n.tr(
                          'مفيش فوائت · ربنا يتقبّل',
                          'Nothing owed · may Allah accept',
                        )
                      : L10n.tr(
                          'فرض فاضل · لو قضيت واحد مع كل صلاة تخلّص في حوالي ${arabicDigits((total / 5).ceil())} يوم',
                          'owed · one with each prayer clears it in about ${(total / 5).ceil()} days',
                        ),
                  textAlign: TextAlign.center,
                  style: SK.t(12.5, c: SK.text2, h: 1.6),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              for (var i = 0; i < 5; i++)
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 3),
                    child: Column(
                      children: [
                        PressScale(
                          scale: 0.94,
                          onTap: () => set(i, 1),
                          child: SizedBox(
                            height: 128,
                            width: double.infinity,
                            // T-30: on opening the five arches fill one by
                            // one (Fajr → Isha); later taps animate in place
                            child: TweenAnimationBuilder<double>(
                              tween: Tween(
                                begin:
                                    MediaQuery.maybeDisableAnimationsOf(
                                          context,
                                        ) ??
                                        false
                                    ? (most == 0 ? 0 : q[i] / most)
                                    : 0,
                                end: most == 0 ? 0 : q[i] / most,
                              ),
                              duration: Duration(milliseconds: 450 + 110 * i),
                              curve: Curves.easeOutCubic,
                              builder: (_, v, _) => CustomPaint(
                                painter: NicheMark(v * 0.85),
                                child: Padding(
                                  padding: const EdgeInsets.only(top: 34),
                                  child: Column(
                                    children: [
                                      Text(
                                        uiDigits(q[i]),
                                        style: SK.t(
                                          18,
                                          c: SK.pearl,
                                          w: FontWeight.w500,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Ico('plus', size: 12, color: SK.text3),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(names[i], style: SK.t(12.5)),
                        const SizedBox(height: 4),
                        PressScale(
                          scale: 0.92,
                          onTap: q[i] == 0 ? null : () => set(i, -1),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: q[i] == 0
                                    ? SK.glassBorder
                                    : SK.candle.withValues(alpha: 0.6),
                              ),
                            ),
                            child: Text(
                              L10n.tr('قضيت', 'Done'),
                              style: SK.t(
                                10.5,
                                c: q[i] == 0 ? SK.text3 : SK.candle,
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
          const SizedBox(height: 14),
          Text(
            L10n.tr(
              'دوس على القوس عشان تزوّد فرض فايت، و«قضيت» لما تصلّيه.',
              'Tap an arch to add a missed prayer, «Done» once you’ve made it up.',
            ),
            textAlign: TextAlign.center,
            style: SK.t(11.5, c: SK.text3, h: 1.6),
          ),
        ],
      ),
    );
  }
}

/// T-37: «تقويم المواقيت» — AWBAH's own month: day cards grouped by week,
/// each with a small arch holding the day number and weekday, the five
/// times beside it, Fridays touched with candle and today ringed in lilac.
class MonthlyScreen extends StatelessWidget {
  const MonthlyScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final days = [for (var i = 0; i < 30; i++) today.add(Duration(days: i))];
    String t(DateTime d) =>
        '${d.hour % 12 == 0 ? 12 : d.hour % 12}:${two(d.minute)}';
    const ps = [
      Prayer.fajr,
      Prayer.dhuhr,
      Prayer.asr,
      Prayer.maghrib,
      Prayer.isha,
    ];
    final weeks = <List<DateTime>>[];
    for (final d in days) {
      if (weeks.isEmpty || d.weekday == DateTime.saturday) weeks.add([]);
      weeks.last.add(d);
    }
    return FeaturePage(
      title: L10n.tr('تقويم المواقيت', 'Prayer calendar'),
      image: 'assets/bg/dhuhr.jpg',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // prayer legend once, aligned with the time columns
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(74, 0, 8, 6),
            child: Row(
              children: [
                for (final p in ps)
                  Expanded(
                    child: Text(
                      uiPrayerLabel(
                        p,
                        now.weekday == DateTime.friday
                            ? now
                            : now.add(const Duration(days: 1)),
                      ),
                      textAlign: TextAlign.center,
                      style: SK.t(10.5, c: SK.text3),
                    ),
                  ),
              ],
            ),
          ),
          for (final (w, week) in weeks.indexed) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 10, 4, 6),
              child: Row(
                children: [
                  Transform.rotate(
                    angle: 0.785398,
                    child: Container(width: 6, height: 6, color: SK.candle),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    w == 0
                        ? L10n.tr('الأسبوع ده', 'This week')
                        : L10n.tr(
                            'من ${uiGregorianLabel(week.first)}',
                            'From ${uiGregorianLabel(week.first)}',
                          ),
                    style: SK.t(12.5, c: SK.text2, w: FontWeight.w600),
                  ),
                ],
              ),
            ),
            // T-30: the days come in one after another; today's card
            // breathes a single soft lilac glow once it has landed
            for (final d in week)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: MotionReveal(
                  index: d.difference(today).inDays.clamp(0, 10),
                  child: d == today
                      ? _TodayGlow(child: _dayCard(d, true, isFriday(d), ps, t))
                      : _dayCard(d, false, isFriday(d), ps, t),
                ),
              ),
          ],
        ],
      ),
    );
  }

  Widget _dayCard(
    DateTime d,
    bool isToday,
    bool friday,
    List<Prayer> ps,
    String Function(DateTime) t,
  ) {
    final times = PrayerEngine.forDate(d).times;
    return Container(
      padding: const EdgeInsets.fromLTRB(8, 8, 10, 8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        color: isToday
            ? SK.lilac.withValues(alpha: 0.12)
            : Colors.white.withValues(alpha: SK.isDark ? 0.025 : 0.5),
        border: Border.all(
          color: isToday
              ? SK.lilac.withValues(alpha: 0.8)
              : friday
              ? SK.candle.withValues(alpha: 0.35)
              : SK.glassBorder,
        ),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 54,
            height: 52,
            child: CustomPaint(
              painter: NicheMark(0),
              child: Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Column(
                  children: [
                    Text(
                      uiDigits(d.day),
                      style: SK.t(
                        16,
                        w: FontWeight.w600,
                        c: friday ? SK.candle : SK.pearl,
                      ),
                    ),
                    Text(
                      isToday ? L10n.tr('النهارده', 'Today') : uiWeekday(d),
                      maxLines: 1,
                      style: SK.t(8.5, c: SK.text3),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          for (final p in ps)
            Expanded(
              child: Text(
                t(times[p]!),
                textAlign: TextAlign.center,
                style: SK.t(12.5, c: isToday ? SK.pearl : SK.text2),
              ),
            ),
        ],
      ),
    );
  }
}

/// One soft lilac glow around today's card in the monthly table (T-30).
class _TodayGlow extends StatelessWidget {
  const _TodayGlow({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) return child;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 1600),
      curve: const Interval(0.25, 1, curve: Curves.easeInOut),
      builder: (_, v, c) => DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              color: SK.lilac.withValues(alpha: 0.45 * sin(pi * v)),
              blurRadius: 18,
            ),
          ],
        ),
        child: c,
      ),
      child: child,
    );
  }
}
