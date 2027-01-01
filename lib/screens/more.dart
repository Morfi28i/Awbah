import 'dart:math' show max, pi, sin;

import 'package:material_ui/material_ui.dart';

import '../data/days.dart';
import '../data/l10n.dart';
import 'watch_faces.dart';
import 'widgets_gallery.dart';
import '../data/prayer.dart';
import '../data/quran.dart';
import '../data/settings.dart';
import '../theme.dart';
import '../widgets/profile_face.dart';
import '../widgets/google_sign_in_tile.dart';
import '../widgets/header_veil.dart';
import '../widgets/ico.dart';
import '../widgets/living_bg.dart';
import '../widgets/motion.dart';
import '../widgets/mihrab_frame.dart';
import 'features.dart';
import 'home.dart';
import 'profile.dart';
import 'qibla.dart';
import 'quran_radio.dart';
import 'record.dart';
import 'quran_screens.dart';
import 'sunnah_hub.dart';
import 'settings_hub.dart';
import '../services/drive_backup.dart';
import '../services/haptics.dart';
import '../services/qaf.dart';
import '../widgets/pro_list.dart';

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
    if (DriveBackup.available) DriveBackup.I.init();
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
    // T-72: four sections, each thing in one place (see the organisation map)
    final groups = <(String, List<(String, String, String, VoidCallback)>)>[
      (
        L10n.tr('الصلاة', 'Prayer'),
        [
          (
            'qibla',
            L10n.tr('القبلة', 'Qibla'),
            '',
            () => push(const QiblaScreen()),
          ),
          (
            'cal',
            L10n.tr('تقويم المواقيت', 'Prayer calendar'),
            L10n.tr('الشهر كله', 'The whole month'),
            () => push(const MonthlyScreen()),
          ),
          (
            'star',
            L10n.tr('السنن والقيام والنوافل', 'Sunnah, night prayer & extras'),
            L10n.tr('واحة الخير', 'Sunnah Oasis'),
            () => push(const SunnahHubScreen()),
          ),
          (
            'car',
            L10n.tr('وضع السفر', 'Travel mode'),
            L10n.tr('قصر وجمع', 'Shorten · combine'),
            () => push(const TravelerScreen()),
          ),
        ],
      ),
      (
        L10n.tr('سجلّي', 'My record'),
        [
          (
            'check',
            L10n.tr(
              'الطاعات والإنجازات والمحاسبة',
              'Deeds, achievements & reflection',
            ),
            L10n.tr('٣ في شاشة واحدة', '3 in one screen'),
            () => push(const RecordScreen()),
          ),
          (
            'loop',
            L10n.tr('القضاء: صلاة وصيام', 'Qada: prayer & fasting'),
            qada == 0
                ? ''
                : L10n.tr('فاضل ${uiDigits(qada)}', '${uiDigits(qada)} left'),
            () => push(const QadaScreen()),
          ),
        ],
      ),
      (
        L10n.tr('أدوات', 'Tools'),
        [
          (
            'radio',
            L10n.tr('راديو القرآن', 'Qur’an radio'),
            L10n.tr('إذاعات الدول مباشر', 'Live, by country'),
            () => push(const QuranRadioScreen()),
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
            L10n.tr('المواريث', 'Inheritance'),
            L10n.tr('أساسيات الأنصبة', 'Shares, the basics'),
            () => push(const InheritanceBasicsScreen()),
          ),
          (
            'pin',
            L10n.tr('العمرة والحج', 'Umrah & Hajj'),
            L10n.tr('خطوة بخطوة', 'Step by step'),
            () => push(const UmrahHajjScreen()),
          ),
          (
            'info',
            L10n.tr('دليل الصلوات والكفارات', 'Prayer & Kaffarah Guides'),
            L10n.tr('الاستخارة والوتر والكفارات', 'Istikhara, witr, kaffarah'),
            () => push(const FiqhGuidesScreen()),
          ),
        ],
      ),
      (
        L10n.tr('أوبة', 'AWBAH'),
        [
          (
            'gear',
            L10n.tr('الإعدادات', 'Settings'),
            '',
            () => push(const SettingsHub()),
          ),
          (
            'grid',
            L10n.tr('الويدجتس', 'Widgets'),
            L10n.tr('١٣ شكل', '13 designs'),
            () => push(const WidgetsGalleryScreen()),
          ),
          (
            'alarm',
            L10n.tr('واجهات ساعة أوبة', 'AWBAH watch faces'),
            '',
            () => push(const WatchFacesScreen()),
          ),
        ],
      ),
    ];
    return TabPage(
      image: 'assets/bg/isha.jpg',
      sheetTop: 140,
      sheet: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(L10n.tr('المزيد', 'More'), style: SK.t(26, w: FontWeight.w600)),
          Text(
            L10n.tr(
              '٤ أقسام، وكل حاجة ليها مكان واحد',
              '4 sections, one place for everything',
            ),
            style: SK.t(12.5, c: SK.text3),
          ),
          const SizedBox(height: 12),
          // the account comes first: it is what people look for here
          MotionReveal(
            index: 3,
            child: _profileCard(() => push(const ProfileScreen())),
          ),
          const GoogleSignInTile(padding: EdgeInsets.only(top: 10)),
          for (var gi = 0; gi < groups.length; gi++) ...[
            ProLabel(groups[gi].$1),
            MotionReveal(
              index: 4 + gi,
              child: ProGroup(
                children: [for (final it in groups[gi].$2) _listRow(it)],
              ),
            ),
          ],
          const SizedBox(height: 20),
          // three quiet promises as one seal ribbon, knotted by 8-point stars
          MotionReveal(index: 7, child: _promiseSeal()),
          const SizedBox(height: 8),
          Center(
            child: Semantics(
              button: true,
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
                          child: Container(
                            width: 5,
                            height: 5,
                            color: SK.candle,
                          ),
                        ),
                      ),
                    ],
                  ),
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
                    child: Column(
                      children: [
                        Text(
                          L10n.tr(
                            'نص القرآن وخطّه: مجمع الملك فهد لطباعة المصحف الشريف\nالأذان: praytimes.org · aladhan.com · prayertime.live\nالتلاوات: mp3quran.net · everyayah.com · الأذكار: hisnmuslim.com\nأماكن العالم: geonames.org (CC BY 4.0)\nالآيات المتشابهة: Waqar144/Quran_Mutashabihat_Data (CC0)',
                            'Qur\'an text and script: King Fahd Complex for the Printing of the Holy Qur\'an\nPrayer times: praytimes.org · aladhan.com · prayertime.live\nRecitations: mp3quran.net · everyayah.com · Adhkar: hisnmuslim.com\nWorld places: geonames.org (CC BY 4.0)\nLook-alike ayat: Waqar144/Quran_Mutashabihat_Data (CC0)',
                          ),
                          style: SK.t(10, c: SK.text3, h: 1.6),
                          textAlign: TextAlign.center,
                        ),
                        if (!Qaf.onHold) ...[
                          const SizedBox(height: 4),
                          Text(
                            Qaf.rights,
                            style: SK.t(10, c: SK.text3, h: 1.6),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ],
                    ),
                  ),
          ),
          const SizedBox(height: 70),
        ],
      ),
    );
  }

  /// T-72: one row of a More section — icon, name, a quiet note, arrow.
  Widget _listRow((String, String, String, VoidCallback) it) =>
      ProRow(icon: it.$1, title: it.$2, value: it.$3, onTap: it.$4);

  Widget _profileCard(VoidCallback open) {
    final name = Settings.I.name.trim();
    return Semantics(
      button: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: () {
          Haptics.selectionClick();
          open();
        },
        child: Glass(
          radius: 24,
          padding: const EdgeInsets.fromLTRB(12, 12, 16, 12),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: SK.lilac.withValues(alpha: 0.18),
                ),
                clipBehavior: Clip.antiAlias,
                child: ProfileFace(
                  size: 48,
                  letter: SK.t(20, w: FontWeight.w700, c: SK.lilac),
                  empty: Ico('user', size: 20, color: SK.lilac),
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
                    ListenableBuilder(
                      listenable: DriveBackup.I,
                      builder: (context, _) => Text(
                        !DriveBackup.available
                            ? L10n.tr(
                                'البروفايل · بياناتك على الجهاز',
                                'Profile · stored on this device',
                              )
                            : DriveBackup.I.linked
                            ? L10n.tr(
                                'سجلّك متحفظ على حسابك',
                                'Your record is saved to your account',
                              )
                            : L10n.tr(
                                'البروفايل · بياناتك على الجهاز',
                                'Profile · stored on this device',
                              ),
                        style: SK.t(11, c: SK.text3),
                      ),
                    ),
                  ],
                ),
              ),
              Ico('fwd', size: 14, color: SK.text3),
            ],
          ),
        ),
      ),
    );
  }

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
                    L10n.tr('مفيش آيات متعلّمة لسه', 'No saved ayat yet'),
                    style: SK.t(16),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    L10n.tr(
                      'وانت بتقرا، دوس على الآية واختار "احفظ" وهتلاقيها هنا',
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
                                          'اشطب من آياتي',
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
/// T-72: a screen's body on its own (inside «سجلّي»'s tabs) or as a page.
Widget featureOrBody(
  bool embedded, {
  required String title,
  required String image,
  required Widget child,
}) => embedded ? child : FeaturePage(title: title, image: image, child: child);

class FeaturePage extends StatefulWidget {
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
  State<FeaturePage> createState() => _FeaturePageState();
}

class _FeaturePageState extends State<FeaturePage> {
  final sc = ScrollController();

  @override
  void dispose() {
    sc.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    return Scaffold(
      body: Stack(
        children: [
          Positioned.fill(
            child: LivingBackground(
              image: widget.image,
              scroll: sc,
              orbAt: top + 80,
            ),
          ),
          CustomScrollView(
            controller: sc,
            physics: const BouncingScrollPhysics(),
            slivers: [
              SliverToBoxAdapter(child: SizedBox(height: top + 130)),
              SliverToBoxAdapter(
                // At least the rest of the screen, so a short page has no
                // seam where the sheet would end.
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: max(
                      0,
                      MediaQuery.sizeOf(context).height - top - 130,
                    ),
                  ),
                  child: Sheet(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 60),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(widget.title, style: SK.t(24, w: FontWeight.w300)),
                        const SizedBox(height: 12),
                        widget.child,
                      ],
                    ),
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
          PositionedDirectional(
            top: top + 10,
            start: 16,
            child: HeaderChip.back(context),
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
      title: L10n.tr('القضاء: صلاة وصيام', 'Qada: prayer & fasting'),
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
          // T-72: qada of fasting lives here too (was in the Sunnah Oasis)
          const SizedBox(height: 22),
          Padding(
            padding: const EdgeInsets.fromLTRB(6, 0, 6, 8),
            child: Text(
              L10n.tr('قضاء الصيام', 'Missed fasts'),
              style: SK.t(13, w: FontWeight.w700, c: SK.candle),
            ),
          ),
          const FastQadaCard(),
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
    final days = [for (var i = 0; i < 30; i++) today.plusDays(i)];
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
            padding: const EdgeInsetsDirectional.fromSTEB(74, 0, 10, 0),
            child: Row(
              children: [
                for (final p in ps)
                  Expanded(
                    child: Text(
                      uiPrayerLabel(
                        p,
                        now.weekday == DateTime.friday ? now : now.plusDays(1),
                      ),
                      textAlign: TextAlign.center,
                      style: SK.t(10.5, c: SK.text3),
                    ),
                  ),
              ],
            ),
          ),
          for (final (w, week) in weeks.indexed) ...[
            ProLabel(
              w == 0
                  ? L10n.tr('الأسبوع ده', 'This week')
                  : L10n.tr(
                      'من ${uiGregorianLabel(week.first)}',
                      'From ${uiGregorianLabel(week.first)}',
                    ),
            ),
            // T-74: a week is one card; today's row carries a soft tint (and
            // T-30's single breath of light once it has landed)
            MotionReveal(
              index: w,
              child: ProGroup(
                inset: 62,
                padding: const EdgeInsets.symmetric(horizontal: 6),
                children: [
                  for (final d in week)
                    d == today
                        ? _TodayGlow(
                            child: _dayRow(d, true, isFriday(d), ps, t),
                          )
                        : _dayRow(d, false, isFriday(d), ps, t),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _dayRow(
    DateTime d,
    bool isToday,
    bool friday,
    List<Prayer> ps,
    String Function(DateTime) t,
  ) {
    final times = PrayerEngine.forDate(d).times;
    return Container(
      padding: const EdgeInsets.fromLTRB(4, 6, 4, 6),
      margin: const EdgeInsets.symmetric(vertical: 3),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        color: isToday ? SK.lilac.withValues(alpha: 0.16) : null,
      ),
      child: Row(
        children: [
          SizedBox(
            width: 54,
            child: Column(
              children: [
                Text(
                  uiDigits(d.day),
                  style: SK.t(
                    17,
                    w: FontWeight.w600,
                    c: friday ? SK.candle : SK.pearl,
                  ),
                ),
                Text(
                  isToday ? L10n.tr('النهارده', 'Today') : uiWeekday(d),
                  maxLines: 1,
                  style: SK.t(9.5, c: SK.text3),
                ),
              ],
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
          borderRadius: BorderRadius.circular(16),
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
