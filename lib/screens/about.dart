import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/l10n.dart';
import '../data/settings.dart';
import '../services/audio.dart';
import '../services/qaf.dart';
import '../services/updates.dart';
import '../theme.dart';
import '../widgets/ico.dart';
import '../widgets/logo.dart';
import '../widgets/motion.dart';
import 'features.dart';
import 'more.dart';
import '../services/haptics.dart';
import '../widgets/pro_list.dart';

const appVersion = String.fromEnvironment(
  'AWBAH_APP_VERSION',
  // Builds without the define (local runs) report this; CI always passes the real tag.
  defaultValue: '1.2.9.0',
);

/// Lead developer of the redesigned 1.0.0 official edition & Art Director credit.
class Dev {
  static const leadName = 'Morfi';
  static const leadRole = 'Motion Designer, Video Editor & Web Developer';
  static const leadTagline =
      'Raw footage in, stories out — Every frame is a cut, every cut tells a story.';
  static const leadSummaryAr =
      'تطوير الهوية الكاملة للإصدار الرسمي ١.٠.٠ من أَوْبَة بالأسود الدخاني والـ Sage-Teal، واجهات iOS 26 Liquid Glass المتحركة، خطوط المصاحف المعتمدة، مكتبة المؤذنين والقرّاء، ومشاركة المصحف.';
  static const leadSummaryEn =
      'Complete AWBAH 1.0.0 official release: OLED Slate & Misty Sage identity, interactive iOS 26 Liquid Glass UI, authentic Mushaf scripts, expanded muezzin & reciter library, and Mushaf sharing.';
  static const leadSkills = [
    'Motion Graphics',
    'Video Editing',
    'Color Grading',
    'Sound Design',
    'Compositing',
    'Web Development',
    'Motion Design Instruction',
  ];
  static const leadPortfolio = 'https://morfi28i.github.io/portfolio/';
  static const leadGithub = 'https://github.com/Morfi28i';

  static const nameAr = 'أمير محمد';
  static const nameEn = 'Amir Mohamed';
  static const role = 'Art Director';
  static const email = 'amirmhmdart@gmail.com';
  static const instagram = 'https://www.instagram.com/amirmhmdart/';
  static const facebook = 'https://www.facebook.com/AmirMohamedArtX/';
}

Future<void> openLink(BuildContext context, Uri uri) async {
  final ok = await launchUrl(
    uri,
    mode: LaunchMode.externalApplication,
  ).catchError((_) => false);
  if (!ok && context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: SK.plum,
        content: Text(
          L10n.tr('الرابط مارضيش يفتح', 'Could not open link'),
          style: SK.t(13),
        ),
      ),
    );
  }
}

/// A pre-filled email: the subject says what it is, and a bug report carries the details we need.
Uri mailTo(String subject, {bool details = false}) {
  final s = Settings.I;
  final body = details
      ? L10n.tr(
          '\n\n\n— تفاصيل تساعدنا (سيبها زي ما هي) —\nأوبة $appVersion\nالمدينة: ${s.city}\nطريقة الحساب: ${s.method}\nالقارئ: ${reciterById(s.reciter).name}',
          '\n\n\n— Helpful details (keep as-is) —\nAWBAH $appVersion\nCity: ${L10n.city(s.city)}\nMethod: ${s.method}\nReciter: ${reciterById(s.reciter).name}',
        )
      : '\n\n';
  return Uri(
    scheme: 'mailto',
    path: Dev.email,
    query:
        'subject=${Uri.encodeComponent(subject)}&body=${Uri.encodeComponent(body)}',
  );
}

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    Widget row(String icon, String title, String sub, VoidCallback onTap) =>
        Semantics(
          button: true,
          child: InkWell(
            onTap: () {
              Haptics.selectionClick();
              onTap();
            },
            child: SizedBox(
              height: 60,
              child: Row(
                children: [
                  ProIcon(icon),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(title, style: SK.t(15)),
                        Text(
                          sub,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: SK.t(11.5, c: SK.text3),
                        ),
                      ],
                    ),
                  ),
                  Ico('fwd', size: 15, color: SK.text3),
                ],
              ),
            ),
          ),
        );
    Widget group(List<Widget> rows) => LiquidGlassOptionGroup(children: rows);
    Widget social(String icon, String tip, Uri uri) => Tooltip(
      message: tip,
      child: PressScale(
        scale: 0.92,
        onTap: () => openLink(context, uri),
        child: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: SK.surfaceSoft,
            border: Border.all(color: SK.subtleBorder),
          ),
          child: Center(child: Ico(icon, size: 19, color: SK.pearl)),
        ),
      ),
    );

    return FeaturePage(
      title: L10n.tr('حكاية أوبة', 'AWBAH’s story'),
      image: 'assets/bg/isha.jpg',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // App brand header
          MotionReveal(
            index: 0,
            child: Column(
              children: [
                const AwbahWordmark(
                  markSize: 64,
                  fontSize: 36,
                  showLatin: true,
                ),
                const SizedBox(height: 6),
                Text(
                  L10n.tr(
                    'أَوْبَة يعني رجوع — رجعة هادية لربنا كل يوم',
                    'Awbah means returning — a quiet way back, every day',
                  ),
                  style: SK.t(14, c: SK.text2),
                ),
                Text(
                  L10n.tr(
                    'الإصدار ${arabicDigitsStr(appVersion)}',
                    'Version $appVersion',
                  ),
                  style: SK.t(12, c: SK.text3),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),

          // Centerpiece: Morfi (Lead Developer & Redesign)
          Text(
            L10n.tr(
              'المطوّر ومصمّم الهوية الجديدة',
              'Lead Developer & Redesign',
            ),
            style: SK.t(12, c: SK.candle),
          ),
          const SizedBox(height: 8),
          MotionReveal(
            index: 1,
            child: LiquidShimmer(
              radius: 26,
              child: Glass(
                radius: 26,
                blur: 14,
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 66,
                          height: 66,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [SK.candle, SK.lilac],
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: SK.candle.withValues(alpha: 0.30),
                                blurRadius: 18,
                                offset: const Offset(0, 6),
                              ),
                            ],
                          ),
                          child: Center(
                            child: Text(
                              'M',
                              style: SK.t(28, w: FontWeight.w700, c: SK.ink),
                            ),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Text(
                                    Dev.leadName,
                                    style: SK.t(22, w: FontWeight.w700),
                                  ),
                                  const SizedBox(width: 8),
                                  LilacGlass(
                                    radius: 999,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 9,
                                      vertical: 3,
                                    ),
                                    child: Text(
                                      L10n.tr('الإصدار 1.0.0', 'v1.0.0'),
                                      style: SK.t(
                                        10.5,
                                        w: FontWeight.w600,
                                        c: SK.lilacSoft,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 2),
                              Text(
                                Dev.leadRole,
                                style: SK.t(
                                  12.5,
                                  w: FontWeight.w500,
                                  c: SK.candle,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'morfi28i.github.io/portfolio',
                                style: SK.t(11.5, c: SK.text3),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        color: SK.surfaceSoft,
                        border: Border.all(color: SK.glassBorder),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '“${Dev.leadTagline}”',
                            textDirection: TextDirection.ltr,
                            style: SK.t(
                              12.5,
                              w: FontWeight.w500,
                              c: SK.pearl,
                              h: 1.5,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            L10n.tr(Dev.leadSummaryAr, Dev.leadSummaryEn),
                            style: SK.t(12.5, c: SK.text2, h: 1.6),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        for (final skill in Dev.leadSkills)
                          LilacGlass(
                            radius: 999,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 11,
                              vertical: 5,
                            ),
                            child: Text(
                              skill,
                              textDirection: TextDirection.ltr,
                              style: SK.t(11, w: FontWeight.w500, c: SK.pearl),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: PearlButton(
                            L10n.tr('زيارة البورتفوليو', 'Visit Portfolio'),
                            height: 44,
                            onTap: () =>
                                openLink(context, Uri.parse(Dev.leadPortfolio)),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: GlassButton(
                            'GitHub',
                            height: 44,
                            onTap: () =>
                                openLink(context, Uri.parse(Dev.leadGithub)),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Amir Mohamed — clean subtle credit with Art Director job title only
          MotionReveal(
            index: 2,
            child: Glass(
              radius: 22,
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(2),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(colors: [SK.candle, SK.lilac]),
                    ),
                    child: const CircleAvatar(
                      radius: 24,
                      backgroundImage: AssetImage('assets/brand/developer.jpg'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          L10n.tr(Dev.nameAr, Dev.nameEn),
                          style: SK.t(16.5, w: FontWeight.w500),
                        ),
                        Text(Dev.role, style: SK.t(12.5, c: SK.candle)),
                      ],
                    ),
                  ),
                  social('instagram', 'Instagram', Uri.parse(Dev.instagram)),
                  const SizedBox(width: 8),
                  social('facebook', 'Facebook', Uri.parse(Dev.facebook)),
                  const SizedBox(width: 8),
                  social(
                    'mail',
                    'Email',
                    mailTo(L10n.tr('أوبة · رسالة', 'AWBAH · Message')),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),

          Text(
            L10n.tr('صفحة Morfi', 'Morfi’s Portfolio'),
            style: SK.t(12, c: SK.text3),
          ),
          const SizedBox(height: 8),
          MotionReveal(
            index: 3,
            child: Glass(
              radius: 22,
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'morfi28i.github.io/portfolio',
                    textDirection: TextDirection.ltr,
                    style: SK.t(15, w: FontWeight.w600, c: SK.pearl),
                  ),
                  const SizedBox(height: 10),
                  social(
                    'share',
                    L10n.tr('افتح البورتفوليو', 'Open portfolio'),
                    Uri.parse(Dev.leadPortfolio),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),

          // Promise
          MotionReveal(
            index: 4,
            child: Glass(
              radius: 22,
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final (i, t) in [
                    (
                      'shield',
                      L10n.tr(
                        'مفيش إعلانات، ولا هيبقى فيه أبداً',
                        'No ads, ever',
                      ),
                    ),
                    (
                      'lock',
                      L10n.tr(
                        'مفيش تتبّع: مواقيتك وسجلّك فاضلين عندك على الموبايل',
                        'Zero tracking: your data stays on your device',
                      ),
                    ),
                    (
                      'cloud',
                      L10n.tr(
                        'صدّر نسخة محلية وانقل سجلّك وقت ما تحب',
                        'Export a local backup and move your progress when you like',
                      ),
                    ),
                    (
                      'quran',
                      L10n.tr(
                        'نص المصحف وخطوطه المعتمدة من مجمع الملك فهد',
                        'Mushaf text & authentic scripts from King Fahd Complex',
                      ),
                    ),
                  ])
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 5),
                      child: Row(
                        children: [
                          Ico(i, size: 17, color: SK.candle),
                          const SizedBox(width: 10),
                          Expanded(child: Text(t, style: SK.t(13.5))),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),

          Text(L10n.tr('رأيك يفرق', 'Feedback'), style: SK.t(12, c: SK.text3)),
          const SizedBox(height: 8),
          MotionReveal(
            index: 5,
            child: group([
              row(
                'bulb',
                L10n.tr('اقترح فكرة', 'Suggest an idea'),
                L10n.tr(
                  'أي حاجة نفسك تبقى في أوبة',
                  'Tell us what you want next',
                ),
                () => openLink(context, Uri.parse(Dev.leadPortfolio)),
              ),
              row(
                'bug',
                L10n.tr('قولّنا على مشكلة', 'Report a bug'),
                L10n.tr(
                  'صفحة التواصل في البورتفوليو',
                  'Open the portfolio contact page',
                ),
                () => openLink(context, Uri.parse(Dev.leadPortfolio)),
              ),
              if (!UpdateChecker.isLegacyTrack)
                ListenableBuilder(
                  listenable: Settings.I,
                  builder: (ctx, _) {
                    final isBeta = Settings.I.updateChannel == 'beta';
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Row(
                        children: [
                          ProIcon('loop'),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  L10n.tr('قناة التحديثات', 'Update channel'),
                                  style: SK.t(15),
                                ),
                                Text(
                                  isBeta
                                      ? L10n.tr(
                                          'بيتا — تجربة المزايا الجديدة أولاً بأول',
                                          'Beta — early access to new builds',
                                        )
                                      : L10n.tr(
                                          'مستقرة — الإصدارات النهائية فقط',
                                          'Stable — official releases only',
                                        ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: SK.t(11.5, c: SK.text3),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          SizedBox(
                            width: 122,
                            child: LiquidGlassSegment(
                              labels: [
                                L10n.tr('مستقرة', 'Stable'),
                                L10n.tr('بيتا', 'Beta'),
                              ],
                              selected: isBeta ? 1 : 0,
                              height: 34,
                              fontSize: 11.5,
                              onChanged: (idx) async {
                                Haptics.selectionClick();
                                final next = idx == 1 ? 'beta' : 'stable';
                                if (Settings.I.updateChannel == next) return;
                                Settings.I.updateChannel = next;
                                Settings.I.updateChannelManual = true;
                                UpdateChecker.resetCache();
                                await Settings.I.save();
                                final u = await UpdateChecker.check(
                                  force: true,
                                  notifyUser: false,
                                );
                                if (!ctx.mounted) return;
                                if (u != null) {
                                  showUpdateSheet(ctx, u);
                                } else {
                                  ScaffoldMessenger.of(ctx).showSnackBar(
                                    SnackBar(
                                      backgroundColor: SK.plum,
                                      content: Text(
                                        next == 'beta'
                                            ? L10n.tr(
                                                'تم التحويل إلى قناة بيتا ✓',
                                                'Switched to Beta channel ✓',
                                              )
                                            : L10n.tr(
                                                'تم التحويل إلى النسخة المستقرة ✓',
                                                'Switched to Stable channel ✓',
                                              ),
                                        style: SK.t(13),
                                      ),
                                    ),
                                  );
                                }
                              },
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              row(
                'download',
                L10n.tr('تحقق من التحديثات', 'Check for updates'),
                L10n.tr(
                  'الإصدار الحالي ${arabicDigitsStr(appVersion)}',
                  'Current version $appVersion',
                ),
                () async {
                  final u = await UpdateChecker.check(
                    force: true,
                    notifyUser: false,
                  );
                  if (!context.mounted) return;
                  if (u == null) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        backgroundColor: SK.plum,
                        content: Text(
                          L10n.tr(
                            'أنت على آخر نسخة من أوبة (${arabicDigitsStr(appVersion)}) ✓',
                            'You are on the latest version ($appVersion) ✓',
                          ),
                          style: SK.t(13),
                        ),
                      ),
                    );
                  } else {
                    showUpdateSheet(context, u);
                  }
                },
              ),
              row(
                'share',
                L10n.tr('شارك أوبة', 'Share AWBAH'),
                L10n.tr('الدال على الخير كفاعله', 'Share the good with others'),
                shareApp,
              ),
            ]),
          ),
          const SizedBox(height: 18),
          Text(L10n.tr('المصادر', 'Sources'), style: SK.t(12, c: SK.text3)),
          const SizedBox(height: 8),
          MotionReveal(
            index: 6,
            child: group([
              row(
                'quran',
                L10n.tr('نص المصحف وخطّه', 'Qur’an Text & Font'),
                L10n.tr(
                  'مجمع الملك فهد لطباعة المصحف الشريف',
                  'King Fahd Glorious Qur’an Printing Complex',
                ),
                () =>
                    openLink(context, Uri.parse('https://qurancomplex.gov.sa')),
              ),
              row(
                'headphones',
                L10n.tr('التلاوات', 'Recitations'),
                'mp3quran.net · everyayah.com',
                () => openLink(context, Uri.parse('https://mp3quran.net')),
              ),
              row(
                'shield',
                L10n.tr('الأذكار', 'Adhkar'),
                L10n.tr(
                  'حصن المسلم · hisnmuslim.com',
                  'Hisn al-Muslim · hisnmuslim.com',
                ),
                () =>
                    openLink(context, Uri.parse('https://www.hisnmuslim.com')),
              ),
              row(
                'sound',
                L10n.tr('أصوات الأذان', 'Adhan Voices'),
                'praytimes.org · aladhan.com · prayertime.live',
                () => openLink(context, Uri.parse('https://aladhan.com')),
              ),
              row(
                'pin',
                L10n.tr('أماكن العالم', 'World Places'),
                'GeoNames · geonames.org (CC BY 4.0)',
                () => openLink(context, Uri.parse('https://www.geonames.org')),
              ),
              row(
                'info',
                L10n.tr('سياسة الخصوصية', 'Privacy Policy'),
                L10n.tr(
                  'بياناتك: إيه اللي بيتحفظ وفين',
                  'What is stored and where',
                ),
                () => _privacy(context),
              ),
            ]),
          ),
          const SizedBox(height: 18),
          Center(
            child: Text(
              L10n.tr(
                'أوبة ${arabicDigitsStr(appVersion)}، من غير إعلانات، ومن غير تتبّع',
                'AWBAH $appVersion · No ads, no tracking',
              ),
              style: SK.t(11, c: SK.text3),
            ),
          ),
        ],
      ),
    );
  }

  void _privacy(BuildContext context) => showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.8,
      ),
      child: Sheet(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 30),
        child: Flexible(
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  L10n.tr('سياسة الخصوصية', 'Privacy Policy'),
                  style: SK.t(22, w: FontWeight.w300),
                ),
                const SizedBox(height: 12),
                for (final (h, b)
                    in (L10n.isEn
                            ? const [
                                (
                                  'Your data stays on your device',
                                  'Location, prayer times, prayer log, khatma, bookmarks and settings are stored locally on your device. A Google account is optional and only if you choose it.',
                                ),
                                (
                                  'Google account (optional)',
                                  'If you sign in with Google, AWBAH keeps a copy of your record (without your location) in a hidden AWBAH-only folder on your own Google Drive, so you can bring it back on another phone. There is no AWBAH server and no one else can see it. Delete it any time from Profile → “Delete my Drive copy”.',
                                ),
                                (
                                  'Moving to a new device or app',
                                  'From the profile, save a JSON file to a folder you choose, then open the new copy and pick “Restore backup”. Updating the app with the same package id keeps its data automatically; installing an app with a different id does not move Android’s private data by itself.',
                                ),
                                (
                                  'Location',
                                  'Used to work out prayer times and the Qibla on the phone itself. It is never sent to anyone.',
                                ),
                                (
                                  'Audio and the internet',
                                  'Recitations, tafsir and adhan voices are downloaded from their credited sources. No ads and no trackers.',
                                ),
                                (
                                  'Ask Qaf (optional)',
                                  'Qaf is an independent AI service. AWBAH sends it nothing: your question is only copied on your device, and reaches Qaf when you paste it on their page, under their own privacy policy.',
                                ),
                                (
                                  'Contact',
                                  'Portfolio · morfi28i.github.io/portfolio',
                                ),
                              ]
                            : const [
                                (
                                  'بياناتك على جهازك',
                                  'الموقع، والمواقيت، وسجل الصلوات، والختمة، والمحفوظات، والإعدادات محفوظة محليًا على جهازك. حساب Google اختياري، لو إنت عايزه بس.',
                                ),
                                (
                                  'حساب Google (اختياري)',
                                  'لو دخلت بحساب Google، أوبة بتحفظ نسخة من سجلّك (من غير مكانك) في فولدر مخفي خاص بأوبة جوه Drive بتاعك إنت، عشان ترجّعه على موبايل تاني. مفيش سيرفر لأوبة ومحدش غيرك يقدر يشوفها، وتقدر تمسحها في أي وقت من البروفايل ← «مسح نسختي من Drive».',
                                ),
                                (
                                  'نقل بياناتك لجهاز أو تطبيق جديد',
                                  'من البروفايل احفظ ملف JSON في مجلد تختاره، ثم افتح النسخة الجديدة واختر «استرجاع نسخة». تحديث التطبيق بنفس معرّف الحزمة يحتفظ ببياناته تلقائيًا؛ تثبيت التطبيق الجديد بمعرّف مختلف لا ينقل بيانات Android الخاصة تلقائيًا.',
                                ),
                                (
                                  'الموقع',
                                  'المواقيت والقبلة بتتحسب بيه جوه موبايلك، ومابيخرجش منه لأي حد.',
                                ),
                                (
                                  'الصوت والإنترنت',
                                  'التلاوات والتفسير وأصوات الأذان بتنزل من مصادرها المكتوبة هنا، ومفيش إعلانات ولا أي أداة تتبّع.',
                                ),
                                (
                                  'اسأل قاف (اختياري)',
                                  'قاف خدمة ذكاء اصطناعي مستقلة. أوبة مش بتبعتلها حاجة: سؤالك بيتنسخ على جهازك بس، وبيوصل لقاف لما تلصقه في صفحتهم، وساعتها بتمشي عليه سياسة الخصوصية بتاعتهم.',
                                ),
                                (
                                  'تواصل',
                                  'Portfolio · morfi28i.github.io/portfolio',
                                ),
                              ])
                        .where(
                          (e) =>
                              !Qaf.onHold ||
                              !(e.$1.contains('Qaf') || e.$1.contains('قاف')),
                        )) ...[
                  Text(h, style: SK.t(15, c: SK.candle)),
                  const SizedBox(height: 4),
                  Text(b, style: SK.t(13.5, c: SK.text2, h: 1.7)),
                  const SizedBox(height: 12),
                ],
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

String arabicDigitsStr(String s) {
  if (Settings.I.digits == 'latin') return s;
  const d = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];
  return s
      .split('')
      .map((c) => int.tryParse(c) == null ? c : d[int.parse(c)])
      .join();
}
