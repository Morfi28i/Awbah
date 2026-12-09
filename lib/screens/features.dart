import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart' show rootBundle;
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/adhkar.dart';
import '../data/l10n.dart';
import '../data/quran.dart';
import '../data/prayer.dart';
import '../data/settings.dart';
import '../theme.dart';
import '../widgets/ico.dart';
import '../widgets/living_bg.dart';
import '../widgets/motion.dart';
import '../widgets/mihrab_frame.dart';
import 'hisn.dart';
import 'home.dart';
import 'more.dart';
import 'quran_screens.dart';
import '../services/haptics.dart';

/// Small JSON store for the feature screens.
class Store {
  static SharedPreferences? _sp;
  static Future<dynamic> get(String k, dynamic def) async {
    _sp ??= await SharedPreferences.getInstance();
    final v = _sp!.getString('sakina.f.$k');
    return v == null ? def : jsonDecode(v);
  }

  static Future<void> put(String k, dynamic v) async {
    _sp ??= await SharedPreferences.getInstance();
    await _sp!.setString('sakina.f.$k', jsonEncode(v));
  }
}

/// Links that always point at the newest Stable (CI attaches fixed-name
/// copies to every Stable release).
const shareAndroidUrl =
    'https://github.com/Morfi28i/Awbah/releases/latest/download/AWBAH-Android.apk';
const shareIphoneUrl =
    'https://github.com/Morfi28i/Awbah/releases/latest/download/AWBAH-iPhone.ipa';
const shareWebUrl = 'https://awbah.pages.dev';

String shareAppText() => L10n.tr(
  'أَوْبَة · AWBAH\n'
  'تطبيق هادئ للصلاة والقرآن والأذكار: مواقيت دقيقة لمدينتك، الأذان بأصوات كبار المؤذنين، المصحف كامل بصوت كبار القرّاء، حصن المسلم، القبلة، وويدجتس للشاشة الرئيسية. مجاني، من غير إعلانات ولا تتبّع ولا حساب إجباري.\n\n'
  '📱 أندرويد (أحدث إصدار): $shareAndroidUrl\n'
  '🍎 آيفون (IPA): $shareIphoneUrl\n'
  '🌐 الويب: $shareWebUrl\n\n'
  '«الدال على الخير كفاعله»',
  'AWBAH · أَوْبَة\n'
  'A calm app for prayer, Qur’an and dhikr: accurate prayer times for your city, the adhan by great muezzins, the full Mushaf with great reciters, Hisn al-Muslim, Qibla and home-screen widgets. Free, with no ads, no tracking and no forced account.\n\n'
  '📱 Android (latest): $shareAndroidUrl\n'
  '🍎 iPhone (IPA): $shareIphoneUrl\n'
  '🌐 Web: $shareWebUrl\n\n'
  '“The one who guides to good is like the one who does it.”',
);

/// Shares the AWBAH card (features at a glance, in the app's language)
/// together with [shareAppText] and its always-latest download links.
Future<void> shareApp() async {
  final text = shareAppText();
  try {
    final name = 'awbah_share_${L10n.isEn ? 'en' : 'ar'}.jpg';
    final bytes = (await rootBundle.load('assets/share/$name'))
        .buffer
        .asUint8List();
    final XFile file;
    if (kIsWeb) {
      file = XFile.fromData(bytes, mimeType: 'image/jpeg', name: name);
    } else {
      final f = File('${(await getTemporaryDirectory()).path}/$name');
      await f.writeAsBytes(bytes, flush: true);
      file = XFile(f.path, mimeType: 'image/jpeg', name: name);
    }
    await SharePlus.instance.share(ShareParams(text: text, files: [file]));
  } catch (_) {
    // No image (or the platform refused files): the text and links alone.
    await SharePlus.instance.share(ShareParams(text: text));
  }
}

/// T-37: «أدعية لكل حال» — AWBAH's own layout: the khatm du'a as a tall
/// mihrab, then each state as a niche tile (arch, icon, title, count) in a
/// two-column grid, including the Qur'anic du'as and ruqyah.
class DuaScreen extends StatelessWidget {
  const DuaScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final khatm = chapters.firstWhere((c) => c.title == 'دعاء ختم القرآن');
    final order = [
      ('أدعية القرآن', groupLabel('أدعية القرآن')),
      ('أدعية', groupLabel('أدعية مشهورة')),
      ('أحوال', groupLabel('أحوال')),
      ('الرقية', groupLabel('الرقية')),
      ('الصلاة', groupLabel('الصلاة')),
    ];
    return FeaturePage(
      title: L10n.tr('أدعية لكل حال', 'Du’as for every state'),
      image: 'assets/bg/adhkar.jpg',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            L10n.tr(
              'اختار حالك دلوقتي، والدعاء المناسب له من القرآن والسنة.',
              'Pick how you are right now — the fitting du’a from the Qur’an and Sunnah.',
            ),
            style: SK.t(13, c: SK.text2, h: 1.6),
          ),
          const SizedBox(height: 12),
          PressScale(
            scale: 0.98,
            onTap: () => openChapter(context, khatm),
            child: SizedBox(
              height: 150,
              child: CustomPaint(
                painter: const MihrabPainter(rise: 34),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 44, 20, 14),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Ico('quran', size: 22, color: SK.candle),
                      const SizedBox(height: 8),
                      Text(
                        chapterTitle(khatm),
                        style: SK.t(17, w: FontWeight.w500),
                      ),
                      Text(
                        L10n.tr(
                          '${arabicDigits(khatm.items.length)} أدعية تختم بيها',
                          '${khatm.items.length} du’as to close a khatma',
                        ),
                        style: SK.t(11.5, c: SK.text3),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          for (final (gi, (g, label)) in order.indexed)
            if (chapters.any((c) => c.group == g && c != khatm)) ...[
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 18, 4, 10),
                child: Row(
                  children: [
                    Transform.rotate(
                      angle: pi / 4,
                      child: Container(width: 6, height: 6, color: SK.candle),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      label,
                      style: SK.t(13, c: SK.text2, w: FontWeight.w600),
                    ),
                  ],
                ),
              ),
              LayoutBuilder(
                builder: (context, box) {
                  final w = (box.maxWidth - 10) / 2;
                  return Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      // T-30: the niches rise in pairs, row after row, like
                      // lamps being lit along the wall
                      for (final (i, c)
                          in chapters
                              .where((c) => c.group == g && c != khatm)
                              .indexed)
                        SizedBox(
                          width: w,
                          child: MotionReveal(
                            index: gi * 2 + i ~/ 2 + 1,
                            offset: 22,
                            child: _DuaNiche(
                              chapter: c,
                              onTap: () => openChapter(context, c),
                            ),
                          ),
                        ),
                    ],
                  );
                },
              ),
            ],
        ],
      ),
    );
  }
}

class _DuaNiche extends StatelessWidget {
  const _DuaNiche({required this.chapter, required this.onTap});
  final Chapter chapter;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => PressScale(
    scale: 0.96,
    onTap: onTap,
    child: SizedBox(
      height: 112,
      child: CustomPaint(
        painter: const MihrabPainter(rise: 16),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 26, 12, 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Ico(chapter.icon, size: 17, color: SK.lilacSoft),
                  const Spacer(),
                  Transform.rotate(
                    angle: pi / 4,
                    child: Container(
                      width: 20,
                      height: 20,
                      decoration: BoxDecoration(
                        border: Border.all(color: SK.glassBorder),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Transform.rotate(
                        angle: -pi / 4,
                        child: Center(
                          child: Text(
                            uiDigits(chapter.items.length),
                            style: SK.t(10, c: SK.text3),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const Spacer(),
              Text(
                chapterTitle(chapter),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: SK.t(14, h: 1.3),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class KhatmaScreen extends StatefulWidget {
  const KhatmaScreen({super.key});
  @override
  State<KhatmaScreen> createState() => _KhatmaScreenState();
}

/// The khatma follows your reading stop by itself: niyyah, today's wird, a night sky of 30 stars
/// (one per juz) that light up as you read, a streak, and the khatmas you finished.
class _KhatmaScreenState extends State<KhatmaScreen> {
  KhatmaPlan? plan;
  int page = 1;
  bool loaded = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    await QuranMeta.load();
    final m = await ReadMark.load();
    final p = await KhatmaPlan.load();
    final pg = m == null ? 1 : QuranMeta.pageOf(m.s, m.a);
    await p?.sync(pg);
    if (mounted) {
      setState(() {
        plan = p;
        page = pg;
        loaded = true;
      });
    }
  }

  Future<void> _start(int days) async {
    final intent = await pickIntent(context, plan?.intent ?? '');
    if (intent == null) return;
    Haptics.mediumImpact();
    await KhatmaPlan.start(days, intent: intent);
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final p = plan;
    final fin = p != null && p.finished(page);
    return FeaturePage(
      title: L10n.tr('الختمة', 'Khatma'),
      image: 'assets/bg/quran.jpg',
      child: !loaded
          ? const SizedBox(height: 200)
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (p == null) ...[
                  KhatmaSky(page: 1, height: 190),
                  const SizedBox(height: 10),
                  Text(
                    L10n.tr(
                      'محراب من تلاتين حجر، حجر لكل جزء. كل ما تقرا البنا بيكمل لوحده، وورد يومك محسوب من مكان ما وقفت.',
                      'A mihrab of thirty stones, one per juz. Each one sets as you read, and today’s wird is measured from where you stopped.',
                    ),
                    textAlign: TextAlign.center,
                    style: SK.t(13.5, c: SK.text2, h: 1.7),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    L10n.tr('اختار إيقاعك', 'Choose your pace'),
                    style: SK.t(14, c: SK.lilac),
                  ),
                  const SizedBox(height: 8),
                  _durations(null),
                ] else ...[
                  KhatmaSky(page: page, height: 200),
                  const SizedBox(height: 12),
                  KhatmaCard(
                    plan: p,
                    page: page,
                    onContinue: fin
                        ? () => _celebrate(p)
                        : () => _continue(context),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: _mini(
                          'flame',
                          p.streak == 0
                              ? L10n.tr('ابدأ سلسلتك', 'Start your streak')
                              : L10n.tr(
                                  '${arabicDigits(p.streak)} ${p.streak == 1 ? 'يوم' : 'أيام'} ورا بعض',
                                  '${p.streak} ${p.streak == 1 ? 'day' : 'days'} in a row',
                                ),
                          L10n.tr('خلّصت فيهم وردك', 'with your wird done'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: GestureDetector(
                          onTap: () async {
                            final v = await pickIntent(context, p.intent);
                            if (v != null) {
                              p.intent = v;
                              await p.save();
                              setState(() {});
                            }
                          },
                          child: _mini(
                            'heart',
                            p.intent.isEmpty
                                ? L10n.tr('نيّة الختمة', 'Khatma intention')
                                : p.intent,
                            p.intent.isEmpty
                                ? L10n.tr(
                                    'اختار نيّتك',
                                    'Choose your intention',
                                  )
                                : L10n.tr('اضغط للتعديل', 'Tap to edit'),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Text(
                    L10n.tr('ختمة جديدة', 'New khatma'),
                    style: SK.t(12, c: SK.text3),
                  ),
                  const SizedBox(height: 8),
                  _durations(fin ? null : p.days),
                  if (p.history.isNotEmpty) ...[
                    const SizedBox(height: 18),
                    Text(
                      L10n.tr(
                        'ختماتك، ${arabicDigits(p.history.length)}',
                        'Your khatmas · ${p.history.length}',
                      ),
                      style: SK.t(12, c: SK.text3),
                    ),
                    const SizedBox(height: 8),
                    for (final h in p.history)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Glass(
                          radius: 18,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          child: Row(
                            children: [
                              Ico('star', size: 16, color: SK.candle),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      (h['intent'] as String? ?? '').isEmpty
                                          ? L10n.tr('ختمة', 'Khatma')
                                          : L10n.tr(
                                              'ختمة ${h['intent']}',
                                              'Khatma · ${h['intent']}',
                                            ),
                                      style: SK.t(14.5),
                                    ),
                                    Text(
                                      L10n.tr(
                                        '${gregorianFull(DateTime.fromMillisecondsSinceEpoch(h['at'] as int))}، في ${arabicDigits(h['days'] as int)} يوم',
                                        '${uiGregorianFull(DateTime.fromMillisecondsSinceEpoch(h['at'] as int))} · in ${h['days']} days',
                                      ),
                                      style: SK.t(11.5, c: SK.text3),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ],
              ],
            ),
    );
  }

  Widget _mini(String icon, String title, String sub) => Glass(
    radius: 20,
    padding: const EdgeInsets.all(14),
    child: Row(
      children: [
        Ico(icon, size: 18, color: SK.candle),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: SK.t(14),
              ),
              Text(
                sub,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: SK.t(11, c: SK.text3),
              ),
            ],
          ),
        ),
      ],
    ),
  );

  Future<void> _celebrate(KhatmaPlan p) async {
    await p.markFinished();
    if (!mounted) return;
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => KhatmaDoneScreen(plan: p)),
    );
    _load();
  }

  void _continue(BuildContext context) {
    final m = ReadMark.notifier.value;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) =>
            MushafReader(page: m == null ? 1 : QuranMeta.pageOf(m.s, m.a)),
      ),
    ).then((_) => _load());
  }

  /// T-37: pace rail — one row per rhythm with pages and minutes a day
  /// (about two minutes a page), the chosen one marked by the niche.
  Widget _durations(int? current) {
    final opts = [
      (7, L10n.tr('في أسبوع', 'In a week'), L10n.tr('همّة عالية', 'Intense')),
      (15, L10n.tr('في نص شهر', 'In half a month'), L10n.tr('ثابت', 'Steady')),
      (
        30,
        L10n.tr('في شهر', 'In a month'),
        L10n.tr('جزء كل يوم', 'A juz a day'),
      ),
      (
        60,
        L10n.tr('في شهرين', 'In two months'),
        L10n.tr('على مهلك', 'Unhurried'),
      ),
    ];
    return Glass(
      radius: 22,
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Column(
        children: [
          for (final (i, (d, l, tone)) in opts.indexed) ...[
            if (i > 0)
              Divider(
                height: 1,
                indent: 16,
                endIndent: 16,
                color: SK.glassBorder,
              ),
            PressScale(
              scale: 0.98,
              onTap: () => _start(d),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 11,
                ),
                child: Row(
                  children: [
                    NicheSelect(current == d),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l,
                            style: SK.t(15, w: FontWeight.w500, c: SK.pearl),
                          ),
                          Text(tone, style: SK.t(11.5, c: SK.text3)),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          L10n.tr(
                            '${arabicDigits((604 / d).ceil())} صفحة',
                            '${(604 / d).ceil()} pages',
                          ),
                          style: SK.t(
                            13,
                            c: current == d ? SK.candle : SK.lilac,
                          ),
                        ),
                        Text(
                          L10n.tr(
                            'حوالي ${arabicDigits((604 / d).ceil() * 2)} دقيقة في اليوم',
                            '~${(604 / d).ceil() * 2} min a day',
                          ),
                          style: SK.t(10.5, c: SK.text3),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Choose the niyyah of a khatma. Returns '' for none, null if dismissed.
Future<String?> pickIntent(BuildContext context, String current) {
  final c = TextEditingController(text: current);
  final presets = L10n.isEn
      ? [
          'For the soul of ',
          'For the healing of ',
          'For my parents',
          'For ease',
          'For memorization',
          'For Allah',
        ]
      : [
          'لروح ',
          'بنية الشفاء لـ',
          'لوالديّ',
          'بنية التيسير',
          'بنية الحفظ',
          'لله',
        ];
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(ctx).bottom),
      child: Sheet(
        padding: const EdgeInsets.fromLTRB(18, 10, 18, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              L10n.tr('نيّة الختمة', 'Khatma intention'),
              style: SK.t(22, w: FontWeight.w300),
            ),
            const SizedBox(height: 4),
            Text(
              L10n.tr(
                'ختمة لروح حد بتحبه، أو بنية شفاء، أو لوالديك. هتفضل ظاهرة لحد ما تختم.',
                'For the soul of someone you love, for healing, or for your parents. It stays visible until you finish.',
              ),
              style: SK.t(12.5, c: SK.text3, h: 1.6),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final pr in presets)
                  LiquidGlassPill(
                    label: pr.trim(),
                    selected: false,
                    accentOutline: true,
                    fontSize: 13,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 13,
                      vertical: 7,
                    ),
                    onTap: () {
                      c.text = pr;
                      c.selection = TextSelection.collapsed(offset: pr.length);
                    },
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Glass(
              radius: 14,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: TextField(
                controller: c,
                autofocus: false,
                style: SK.t(16),
                decoration: InputDecoration(
                  border: InputBorder.none,
                  hintText: L10n.tr(
                    'مثلًا: لروح جدتي',
                    'e.g. for my grandmother’s soul',
                  ),
                  hintStyle: SK.t(15, c: SK.text3),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: GlassButton(
                    L10n.tr('من غير نيّة', 'No intention'),
                    onTap: () => Navigator.pop(ctx, ''),
                    height: 48,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: PearlButton(
                    L10n.tr('ابدأ', 'Start'),
                    onTap: () => Navigator.pop(ctx, c.text.trim()),
                    height: 48,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}

/// T-37: the khatma arch — thirty stones, one per juz: candle when read, lilac where you are, outlined ahead.
class KhatmaSky extends StatelessWidget {
  const KhatmaSky({super.key, required this.page, this.height = 180});
  final int page;
  final double height;
  @override
  Widget build(BuildContext context) {
    final st = _juzState(page);
    final read = st.where((x) => x == 2).length;
    final cur = st.indexOf(1);
    final calm = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    // T-30: the arch is laid stone by stone up to where the reader is
    return SizedBox(
      height: height,
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: calm ? 1 : 0, end: 1),
        duration: Duration(milliseconds: calm ? 0 : 950),
        curve: Curves.easeOutCubic,
        builder: (_, built, child) => CustomPaint(
          painter: _SkyPainter(st, SK.isDark, built),
          child: child,
        ),
        child: Align(
          alignment: const Alignment(0, 0.55),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                uiDigits(cur >= 0 ? cur + 1 : (read == 30 ? 30 : 1)),
                style: SK.t(height * 0.2, w: FontWeight.w300, c: SK.pearl),
              ),
              Text(
                read == 30
                    ? L10n.tr('اكتمل البنا', 'Complete')
                    : L10n.tr('الجزء', 'Juz'),
                style: SK.t(11.5, c: SK.text3),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static List<int> _juzState(int page) => [
    for (var j = 1; j <= 30; j++)
      () {
        if (page >= 604) return 2;
        if (QuranMeta.juzs.length < 30) return 0;
        final js = QuranMeta.pageOf(
          QuranMeta.juzs[j - 1].$1,
          QuranMeta.juzs[j - 1].$2,
        );
        final je = j == 30
            ? 604
            : QuranMeta.pageOf(QuranMeta.juzs[j].$1, QuranMeta.juzs[j].$2) - 1;
        return page > je || page >= 604 ? 2 : (page >= js ? 1 : 0);
      }(),
  ];
}

class _SkyPainter extends CustomPainter {
  _SkyPainter(this.state, this.isDark, [this.built = 1]);
  final List<int> state; // 0 ahead, 1 current, 2 read
  final bool isDark;

  /// 0..1 — how much of the reader's progress is laid so far (entrance).
  final double built;

  /// T-37: AWBAH's khatma mark — a pointed mihrab arch built of thirty
  /// voussoir stones (one per juz) laid from the right foot (juz 1) over the
  /// apex to the left foot (juz 30), as Arabic reads. Read stones are candle,
  /// the current one glows lilac, the rest are hairline outlines.
  @override
  void paint(Canvas canvas, Size s) {
    final h = s.height;
    final w = min(s.width * 0.62, h * 1.05);
    final cx = s.width / 2;
    final base = h - 4;
    final outer = _arch(cx, base, w, h - 10);
    final inner = _arch(cx, base, w - 30, h - 34);
    final mo = outer.computeMetrics().first;
    final mi = inner.computeMetrics().first;
    const gap = 0.006;
    for (var i = 0; i < 30; i++) {
      // path runs left foot → right foot; juz 1 sits at the right foot
      final a = 1 - (i + 1) / 30 + gap, b = 1 - i / 30 - gap;
      Offset po(double t) => mo.getTangentForOffset(mo.length * t)!.position;
      Offset pi_(double t) => mi.getTangentForOffset(mi.length * t)!.position;
      final stone = Path()..moveTo(po(a).dx, po(a).dy);
      for (var k = 1; k <= 4; k++) {
        final t = a + (b - a) * k / 4;
        stone.lineTo(po(t).dx, po(t).dy);
      }
      for (var k = 4; k >= 0; k--) {
        final t = a + (b - a) * k / 4;
        stone.lineTo(pi_(t).dx, pi_(t).dy);
      }
      stone.close();
      // entrance: stones up to the reader's place are laid in order
      final laidUpTo = (state.lastIndexWhere((x) => x > 0) + 1) * built;
      final st = i < laidUpTo ? state[i] : 0;
      if (st == 2) {
        canvas.drawPath(
          stone,
          Paint()
            ..shader = LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [SK.candle, SK.candle.withValues(alpha: 0.72)],
            ).createShader(stone.getBounds()),
        );
      } else if (st == 1) {
        canvas.drawPath(
          stone,
          Paint()
            ..color = SK.lilac.withValues(alpha: 0.45)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
        );
        canvas.drawPath(stone, Paint()..color = SK.lilacSoft);
      } else {
        canvas.drawPath(
          stone,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1
            ..color = (isDark ? SK.pearl : SK.text2).withValues(alpha: 0.22),
        );
      }
    }
    // keystone star at the apex
    final apex = mo.getTangentForOffset(mo.length / 2)!.position;
    _star(canvas, apex.translate(0, -8), 4.5, Paint()..color = SK.candle);
  }

  Path _arch(double cx, double base, double w, double h) {
    final top = base - h;
    final shoulder = base - h * 0.52;
    return Path()
      ..moveTo(cx - w / 2, base)
      ..lineTo(cx - w / 2, shoulder)
      ..cubicTo(cx - w / 2, top + h * 0.16, cx - w * 0.1, top + 4, cx, top)
      ..cubicTo(
        cx + w * 0.1,
        top + 4,
        cx + w / 2,
        top + h * 0.16,
        cx + w / 2,
        shoulder,
      )
      ..lineTo(cx + w / 2, base);
  }

  void _star(Canvas canvas, Offset c, double r, Paint paint) {
    final path = Path();
    for (var k = 0; k < 8; k++) {
      final ang = k * pi / 4 - pi / 2;
      final rr = k.isEven ? r : r * 0.42;
      final pt = Offset(c.dx + rr * cos(ang), c.dy + rr * sin(ang));
      k == 0 ? path.moveTo(pt.dx, pt.dy) : path.lineTo(pt.dx, pt.dy);
    }
    canvas.drawPath(path..close(), paint);
  }

  @override
  bool shouldRepaint(_SkyPainter old) =>
      old.isDark != isDark ||
      old.built != built ||
      old.state.toString() != state.toString();
}

/// The moment you finish: the dawn sky, your niyyah, the khatm duas, and something to share.
class KhatmaDoneScreen extends StatelessWidget {
  const KhatmaDoneScreen({super.key, required this.plan});
  final KhatmaPlan plan;
  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    final days = DateTime.now().difference(plan.started).inDays + 1;
    final (paceTitle, paceNote) = switch (days) {
      <= 7 => (
        L10n.tr(
          'ما شاء الله، ختمة في أسبوع!',
          'Masha’Allah, a khatma in a week!',
        ),
        L10n.tr('إنجاز عظيم بمعدل سريع', 'A great achievement at a fast pace'),
      ),
      <= 15 => (
        L10n.tr('ما شاء الله، ختمة مباركة!', 'Masha’Allah, a blessed khatma!'),
        L10n.tr(
          'أنهيت القرآن في نصف شهر تقريباً',
          'You finished the Qur’an in about half a month',
        ),
      ),
      <= 30 => (
        L10n.tr('ما شاء الله، ختمة كاملة!', 'Masha’Allah, a complete khatma!'),
        L10n.tr('أنهيت وردك بمعدل ثابت', 'You finished at a steady pace'),
      ),
      _ => (
        L10n.tr(
          'ما شاء الله، أتممت الختمة!',
          'Masha’Allah, you completed the khatma!',
        ),
        L10n.tr(
          'كل آية قرأتها خطوة مباركة',
          'Every verse you read was a blessed step',
        ),
      ),
    };
    final khatm = chapters.firstWhere((c) => c.title == 'دعاء ختم القرآن');
    return Scaffold(
      body: Stack(
        children: [
          Positioned.fill(
            child: LivingBackground(
              image: 'assets/bg/fajr.jpg',
              orbAt: top + 220,
              pulse: 1,
            ),
          ),
          if (!SK.isDark)
            Positioned.fill(
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        SK.bg.withValues(alpha: 0),
                        SK.bg.withValues(alpha: 0.88),
                        SK.bg.withValues(alpha: 0.97),
                      ],
                      stops: const [0.38, 0.62, 1.0],
                    ),
                  ),
                ),
              ),
            ),
          Positioned.fill(
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(22, 12, 22, 20),
                child: Column(
                  children: [
                    Align(
                      alignment: AlignmentDirectional.centerEnd,
                      child: HeaderChip(
                        onTap: () => Navigator.pop(context),
                        child: const Ico('close', size: 16),
                      ),
                    ),
                    const Spacer(flex: 5),
                    const KhatmaSky(page: 604, height: 120),
                    const SizedBox(height: 8),
                    Text(
                      paceTitle,
                      textAlign: TextAlign.center,
                      style: SK.q(34, h: 1.4),
                    ),
                    Text(
                      paceNote,
                      textAlign: TextAlign.center,
                      style: SK.t(13, c: SK.candle),
                    ),
                    if (plan.intent.isNotEmpty)
                      Text(
                        L10n.tr(
                          'ختمة ${plan.intent}',
                          'Khatma · ${plan.intent}',
                        ),
                        textAlign: TextAlign.center,
                        style: SK.t(15, c: SK.candle),
                      ),
                    const SizedBox(height: 6),
                    Text(
                      L10n.tr(
                        'في ${arabicDigits(days)} يوم · ختمتك رقم ${arabicDigits(plan.completed)}',
                        'In $days days · khatma no. ${plan.completed}',
                      ),
                      style: SK.t(13, c: SK.text2),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      L10n.tr(
                        '«كان أنس بن مالك إذا ختم القرآن جمع أهله وولده فدعا لهم»',
                        '“When Anas ibn Malik finished the Qur’an, he gathered his family and children and made du’a for them.”',
                      ),
                      textAlign: TextAlign.center,
                      style: SK.t(12.5, c: SK.text2, h: 1.6),
                    ),
                    Text(
                      L10n.tr('رواه الدارمي', 'Narrated by al-Darimi'),
                      style: SK.t(11, c: SK.text3),
                    ),
                    const Spacer(flex: 3),
                    SizedBox(
                      width: double.infinity,
                      child: PearlButton(
                        L10n.tr('ادعُ بدعاء الختم', 'Say the khatm du’a'),
                        onTap: () => openChapter(context, khatm),
                        height: 52,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: GlassButton(
                            L10n.tr('بشّر أهلك', 'Tell your family'),
                            onTap: () => SharePlus.instance.share(
                              ShareParams(
                                text: L10n.tr(
                                  'الحمد لله، ختمت القرآن${plan.intent.isEmpty ? '' : ' ${plan.intent}'} 🤍\nادعولي بالقبول\n\n— أوبة',
                                  'Alhamdulillah, I finished the Qur’an${plan.intent.isEmpty ? '' : ' (${plan.intent})'} 🤍\nPray that it is accepted\n\n— AWBAH',
                                ),
                              ),
                            ),
                            height: 48,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: GlassButton(
                            L10n.tr('ختمة جديدة', 'New khatma'),
                            onTap: () => Navigator.pop(context),
                            height: 48,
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
    );
  }
}

/// Progress ring + today's wird. Used on the Khatma page and on the More tab.
class KhatmaCard extends StatelessWidget {
  const KhatmaCard({
    super.key,
    required this.plan,
    required this.page,
    this.onContinue,
    this.onTap,
  });
  final KhatmaPlan plan;
  final int page;
  final VoidCallback? onContinue;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) {
    final prog = plan.progress(page);
    final left = plan.leftToday(page);
    final read = plan.readToday(page);
    final fin = plan.finished(page);
    return PressScale(
      onTap: onTap,
      child: LiquidShimmer(
        radius: 26,
        child: CustomPaint(
          foregroundPainter: LiquidRimPainter(
            radius: 26,
            dark: SK.isDark,
            accent: true,
          ),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(26),
              gradient: LinearGradient(
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
                colors: [
                  SK.candle.withValues(alpha: 0.14),
                  SK.isDark ? SK.lilac.withValues(alpha: 0.08) : SK.glassTint,
                ],
              ),
            ),
            child: Row(
              children: [
                SizedBox(
                  width: 78,
                  height: 78,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      GlowRing(value: prog),
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            L10n.tr(
                              '${arabicDigits((prog * 100).round())}٪',
                              '${(prog * 100).round()}%',
                            ),
                            style: SK.t(17, w: FontWeight.w500),
                          ),
                          Text(
                            L10n.tr('صفحة ${arabicDigits(page)}', 'Page $page'),
                            style: SK.t(10, c: SK.text3),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        fin
                            ? L10n.tr('ختمت القرآن', 'You finished the Qur’an')
                            : (plan.intent.isEmpty
                                  ? L10n.tr('وردك النهارده', 'Today’s wird')
                                  : L10n.tr(
                                      'ختمة ${plan.intent}',
                                      'Khatma · ${plan.intent}',
                                    )),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: SK.t(12.5, c: SK.candle),
                      ),
                      Text(
                        fin
                            ? L10n.tr(
                                'تقبّل الله منك',
                                'May Allah accept it from you',
                              )
                            : (left == 0
                                  ? L10n.tr('خلّصت وردك ✓', 'Wird done ✓')
                                  : L10n.tr(
                                      'فاضلك ${pagesAr(left)}',
                                      '${left == 1 ? '1 page' : '$left pages'} left',
                                    )),
                        style: SK.t(19),
                      ),
                      Text(
                        fin
                            ? L10n.tr('اضغط واحتفل', 'Tap to celebrate')
                            : L10n.tr(
                                'قريت ${arabicDigits(read)} من ${arabicDigits(plan.dayTarget)}، فاضل ${arabicDigits(plan.daysLeft)} يوم',
                                'Read $read of ${plan.dayTarget} · ${plan.daysLeft} days left',
                              ),
                        style: SK.t(12, c: SK.text3),
                      ),
                      if (onContinue != null) ...[
                        const SizedBox(height: 8),
                        PressScale(
                          scale: 0.95,
                          onTap: onContinue,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 7,
                            ),
                            decoration: BoxDecoration(
                              color: SK.candle,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  fin
                                      ? L10n.tr(
                                          'احتفل وادعُ',
                                          'Celebrate & pray',
                                        )
                                      : L10n.tr(
                                          'كمّل وردك',
                                          'Continue your wird',
                                        ),
                                  style: SK.t(
                                    13,
                                    w: FontWeight.w600,
                                    c: SK.ink,
                                  ),
                                ),
                                const SizedBox(width: 4),
                                Ico('fwd', size: 13, color: SK.ink),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class DeedsScreen extends StatefulWidget {
  const DeedsScreen({super.key});
  @override
  State<DeedsScreen> createState() => _DeedsScreenState();
}

class _DeedsScreenState extends State<DeedsScreen> {
  static const items = [
    ('sun', 'سنة الفجر'),
    ('sun', 'الضحى'),
    ('star', 'السنن الرواتب'),
    ('moon', 'قيام الليل / الوتر'),
    ('quran', 'وِرد القرآن'),
    ('shield', 'أذكار الصباح'),
    ('moon', 'أذكار المساء'),
    ('beads', '100 تسبيحة'),
    ('heart', 'صدقة اليوم'),
    ('cal', 'صيام (الاثنين والخميس / الأيام البيض)'),
  ];
  // English labels; the Arabic label stays the stored key.
  static const _deedsEn = {
    'سنة الفجر': 'Fajr sunnah',
    'الضحى': 'Duha',
    'السنن الرواتب': 'Regular sunnah prayers',
    'قيام الليل / الوتر': 'Night prayer / Witr',
    'وِرد القرآن': 'Qur’an wird',
    'أذكار الصباح': 'Morning adhkar',
    'أذكار المساء': 'Evening adhkar',
    '100 تسبيحة': '100 tasbih',
    'صدقة اليوم': 'Today’s sadaqah',
    'صيام (الاثنين والخميس / الأيام البيض)': 'Fasting (Mon & Thu / White Days)',
  };
  Map<String, dynamic> data = {};
  String get today => DateTime.now().toIso8601String().substring(0, 10);

  @override
  void initState() {
    super.initState();
    Store.get(
      'deeds',
      {},
    ).then((v) => setState(() => data = Map<String, dynamic>.from(v)));
  }

  @override
  Widget build(BuildContext context) {
    final day = Set<String>.from(data[today] ?? []);
    var streak = 0;
    for (var i = 1; i < 60; i++) {
      final d = DateTime.now()
          .subtract(Duration(days: i))
          .toIso8601String()
          .substring(0, 10);
      if ((data[d] as List?)?.isNotEmpty ?? false) {
        streak++;
      } else {
        break;
      }
    }
    // T-37: grouped by the time of day (stored keys unchanged)
    final groups = [
      (L10n.tr('مع الفجر', 'At dawn'), ['سنة الفجر', 'أذكار الصباح']),
      (
        L10n.tr('في النهار', 'Through the day'),
        [
          'الضحى',
          'السنن الرواتب',
          'صدقة اليوم',
          'صيام (الاثنين والخميس / الأيام البيض)',
        ],
      ),
      (L10n.tr('بالليل', 'At night'), ['أذكار المساء', 'قيام الليل / الوتر']),
      (L10n.tr('طول اليوم', 'All day'), ['وِرد القرآن', '100 تسبيحة']),
    ];
    final icons = {for (final it in items) it.$2: it.$1};
    String label(String k) =>
        L10n.isEn ? (_deedsEn[k] ?? k) : k.replaceAll('100', arabicDigits(100));
    void toggle(String k) {
      Haptics.selectionClick();
      day.contains(k) ? day.remove(k) : day.add(k);
      setState(() => data[today] = day.toList());
      Store.put('deeds', data);
    }

    return FeaturePage(
      title: L10n.tr('دفتر طاعات اليوم', 'Today’s deeds journal'),
      image: 'assets/bg/dhuhr.jpg',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: SizedBox(
              width: 190,
              height: 190,
              // T-30: on opening, the beads light up one by one up to today's
              // count (later taps animate from where it is)
              child: TweenAnimationBuilder<double>(
                tween: Tween(
                  begin: MediaQuery.maybeDisableAnimationsOf(context) ?? false
                      ? day.length.toDouble()
                      : 0,
                  end: day.length.toDouble(),
                ),
                duration: Duration(
                  milliseconds: 500 + 70 * day.length.clamp(0, 10),
                ),
                curve: Curves.easeOutCubic,
                builder: (_, v, _) => CustomPaint(
                  painter: _BeadRing(v, items.length, SK.isDark),
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          L10n.tr(
                            '${arabicDigits(day.length)} من ${arabicDigits(items.length)}',
                            '${day.length} of ${items.length}',
                          ),
                          style: SK.t(26, w: FontWeight.w300, c: SK.pearl),
                        ),
                        Text(
                          L10n.tr('النهارده', 'today'),
                          style: SK.t(11.5, c: SK.text3),
                        ),
                        const SizedBox(height: 6),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Ico('flame', size: 13, color: SK.candle),
                            const SizedBox(width: 4),
                            Text(
                              L10n.tr(
                                streak == 0
                                    ? 'ابدأ سلسلتك'
                                    : '${arabicDigits(streak)} يوم ورا بعض',
                                streak == 0
                                    ? 'Start a streak'
                                    : '$streak-day streak',
                              ),
                              style: SK.t(11.5, c: SK.candle),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          for (final (title, keys) in groups) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 14, 4, 8),
              child: Row(
                children: [
                  Transform.rotate(
                    angle: pi / 4,
                    child: Container(width: 6, height: 6, color: SK.candle),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    title,
                    style: SK.t(13, c: SK.text2, w: FontWeight.w600),
                  ),
                  const Spacer(),
                  Text(
                    L10n.tr(
                      '${arabicDigits(keys.where(day.contains).length)} من ${arabicDigits(keys.length)}',
                      '${keys.where(day.contains).length} of ${keys.length}',
                    ),
                    style: SK.t(11.5, c: SK.text3),
                  ),
                ],
              ),
            ),
            Glass(
              radius: 22,
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Column(
                children: [
                  for (final (n, k) in keys.indexed) ...[
                    if (n > 0)
                      Divider(
                        height: 1,
                        indent: 16,
                        endIndent: 16,
                        color: SK.glassBorder,
                      ),
                    PressScale(
                      scale: 0.98,
                      onTap: () => toggle(k),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        child: Row(
                          children: [
                            NicheSelect(day.contains(k)),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                label(k),
                                style: SK.t(
                                  14.5,
                                  c: day.contains(k) ? SK.pearl : SK.text2,
                                ),
                              ),
                            ),
                            Ico(
                              icons[k] ?? 'star',
                              size: 17,
                              color: day.contains(k) ? SK.candle : SK.text3,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// T-37: ten beads on a ring, one per deed, lit candle as they're done.
class _BeadRing extends CustomPainter {
  _BeadRing(this.done, this.n, this.dark);
  final double done;
  final int n;
  final bool dark;
  @override
  void paint(Canvas c, Size s) {
    final ctr = s.center(Offset.zero);
    final r = s.shortestSide / 2 - 22;
    c.drawCircle(
      ctr,
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = (dark ? SK.pearl : SK.text2).withValues(alpha: 0.18),
    );
    for (var i = 0; i < n; i++) {
      final a = -pi / 2 + i * 2 * pi / n;
      final p = ctr + Offset(cos(a), sin(a)) * r;
      final lit = (done - i).clamp(0.0, 1.0);
      if (lit > 0) {
        c.drawCircle(
          p,
          13,
          Paint()
            ..color = SK.candle.withValues(alpha: 0.22 * lit)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7),
        );
      }
      c.drawCircle(
        p,
        9,
        Paint()
          ..shader = RadialGradient(
            center: const Alignment(-0.35, -0.4),
            colors: [
              Color.lerp(
                const Color(0xFF3A3D49),
                const Color(0xFFF6E2B3),
                lit,
              )!,
              Color.lerp(const Color(0xFF14161C), SK.candle, lit)!,
            ],
          ).createShader(Rect.fromCircle(center: p, radius: 9)),
      );
    }
    // imam bead at the top joins the ring
    final top = ctr + Offset(0, -r - 15);
    c.drawPath(
      Path()
        ..moveTo(top.dx, top.dy - 6)
        ..lineTo(top.dx + 5, top.dy)
        ..lineTo(top.dx, top.dy + 6)
        ..lineTo(top.dx - 5, top.dy)
        ..close(),
      Paint()..color = SK.candle.withValues(alpha: 0.8),
    );
  }

  @override
  bool shouldRepaint(_BeadRing o) => o.done != done || o.dark != dark;
}

/// T-37: «وضع السفر» — AWBAH's own layout: a route from home (mihrab) to a
/// star, then today's prayers as a rail showing each one's rak'ahs on the road
/// (4 → 2) and brackets for what may be combined, a khuff note and the dua.
class TravelerScreen extends StatelessWidget {
  const TravelerScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final t = PrayerEngine.today().times;
    final rows = [
      (Prayer.fajr, 2, 2),
      (Prayer.dhuhr, 4, 2),
      (Prayer.asr, 4, 2),
      (Prayer.maghrib, 3, 3),
      (Prayer.isha, 4, 2),
    ];
    final now = DateTime.now();
    return FeaturePage(
      title: L10n.tr('وضع السفر', 'Travel mode'),
      image: 'assets/bg/qibla.jpg',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: 92,
            // T-30: the road is walked from the home niche to the star
            child: TweenAnimationBuilder<double>(
              tween: Tween(
                begin: MediaQuery.maybeDisableAnimationsOf(context) ?? false
                    ? 1
                    : 0,
                end: 1,
              ),
              duration: const Duration(milliseconds: 1100),
              curve: Curves.easeInOutCubic,
              builder: (_, walked, child) =>
                  CustomPaint(painter: _RoutePainter(walked), child: child),
              child: Align(
                alignment: const Alignment(0, 0.95),
                child: Text(
                  L10n.tr(
                    'لما تبعد عن بلدك حوالي ٨٣ كم (عند جمهور العلماء)',
                    'Once you are about 83 km from home (per most scholars)',
                  ),
                  style: SK.t(11.5, c: SK.text3),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Glass(
            radius: 24,
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
            child: Column(
              children: [
                for (final (n, (p, home, road)) in rows.indexed) ...[
                  if (n > 0)
                    Divider(height: 1, indent: 40, color: SK.glassBorder),
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 9),
                    child: Row(
                      children: [
                        // combine brackets: dhuhr+asr, maghrib+isha
                        SizedBox(
                          width: 24,
                          height: 30,
                          child: CustomPaint(
                            painter: _JoinMark(switch (p) {
                              Prayer.dhuhr || Prayer.maghrib => 1,
                              Prayer.asr || Prayer.isha => 2,
                              _ => 0,
                            }),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(uiPrayerLabel(p, now), style: SK.t(15)),
                              Text(
                                fmtTime(t[p]!),
                                style: SK.t(11.5, c: SK.text3),
                              ),
                            ],
                          ),
                        ),
                        if (home != road) ...[
                          Text(
                            uiDigits(home),
                            style: SK
                                .t(15, c: SK.text3)
                                .copyWith(
                                  decoration: TextDecoration.lineThrough,
                                ),
                          ),
                          const SizedBox(width: 6),
                          Ico('back', size: 12, color: SK.text3),
                          const SizedBox(width: 6),
                        ],
                        Container(
                          width: 34,
                          height: 34,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: home != road
                                ? SK.candle.withValues(alpha: 0.16)
                                : Colors.transparent,
                            border: Border.all(
                              color: home != road ? SK.candle : SK.glassBorder,
                            ),
                          ),
                          child: Text(
                            uiDigits(road),
                            style: SK.t(
                              15,
                              c: home != road ? SK.candle : SK.text2,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            L10n.tr(
              'الرقم في الدايرة = ركعات الصلاة وانت مسافر. القوس على الشمال = تقدر تجمعهم مع بعض تقديم أو تأخير.',
              'Circled = rak’ahs while travelling. The bracket = prayers you may combine, early or late.',
            ),
            style: SK.t(11.5, c: SK.text3, h: 1.6),
          ),
          const SizedBox(height: 12),
          Glass(
            radius: 20,
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Ico('shield', size: 18, color: SK.lilac),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    L10n.tr(
                      'المسح على الخفّين: ٣ أيام بلياليها وانت مسافر، ويوم وليلة وانت مقيم.',
                      'Wiping over khuffs: 3 days and nights travelling, one day and night at home.',
                    ),
                    style: SK.t(13, c: SK.text2, h: 1.6),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          PressScale(
            scale: 0.98,
            onTap: () {
              final c = chapters.where((c) => c.title.contains('السفر'));
              if (c.isNotEmpty) openChapter(context, c.first);
            },
            child: SizedBox(
              height: 110,
              child: CustomPaint(
                painter: const MihrabPainter(rise: 26),
                child: Padding(
                  padding: const EdgeInsets.only(top: 36),
                  child: Column(
                    children: [
                      Ico('car', size: 20, color: SK.candle),
                      const SizedBox(height: 6),
                      Text(
                        L10n.tr('دعاء السفر', 'The travel du’a'),
                        style: SK.t(15.5),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Home mihrab (right) → dashed road → destination star (left).
class _RoutePainter extends CustomPainter {
  _RoutePainter([this.walked = 1]);

  /// 0..1 — how much of the road is walked (entrance).
  final double walked;

  @override
  void paint(Canvas c, Size s) {
    final y = s.height * 0.42;
    final a = Offset(s.width - 30, y), b = Offset(30, y);
    final road = Path()
      ..moveTo(a.dx, a.dy)
      ..quadraticBezierTo(s.width / 2, y - 34, b.dx, b.dy);
    final m = road.computeMetrics().first;
    final reach = 14 + (m.length - 28) * walked;
    for (double d = 14; d < reach; d += 9) {
      c.drawPath(
        m.extractPath(d, d + 4.5),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6
          ..strokeCap = StrokeCap.round
          ..color = SK.candle.withValues(alpha: 0.75),
      );
    }
    // home niche
    final h = Path()
      ..moveTo(a.dx - 9, a.dy + 10)
      ..lineTo(a.dx - 9, a.dy - 2)
      ..quadraticBezierTo(a.dx - 9, a.dy - 12, a.dx, a.dy - 15)
      ..quadraticBezierTo(a.dx + 9, a.dy - 12, a.dx + 9, a.dy - 2)
      ..lineTo(a.dx + 9, a.dy + 10)
      ..close();
    c.drawPath(
      h,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..color = const Color(0xFFAEC0C0),
    );
    // destination 8-point star
    final st = Path();
    for (var k = 0; k < 16; k++) {
      final r = k.isEven ? 9.0 : 4.0;
      final ang = -pi / 2 + k * pi / 8;
      final p = b + Offset(cos(ang), sin(ang)) * r;
      k == 0 ? st.moveTo(p.dx, p.dy) : st.lineTo(p.dx, p.dy);
    }
    // the star lights as the road reaches it
    final arrive = ((walked - 0.85) / 0.15).clamp(0.0, 1.0);
    c.drawPath(
      st..close(),
      Paint()..color = SK.candle.withValues(alpha: 0.25 + 0.75 * arrive),
    );
  }

  @override
  bool shouldRepaint(_RoutePainter o) => o.walked != walked;
}

/// Bracket joining two prayers that may be combined (1 = top half, 2 = bottom half).
class _JoinMark extends CustomPainter {
  _JoinMark(this.part);
  final int part;
  @override
  void paint(Canvas c, Size s) {
    final x = s.width / 2;
    final dot = Paint()..color = part == 0 ? SK.text3 : SK.lilac;
    c.drawCircle(Offset(x, s.height / 2), 3, dot);
    if (part == 0) return;
    final line = Paint()
      ..strokeWidth = 1.4
      ..color = SK.lilac.withValues(alpha: 0.7);
    // extend toward the partner row (rows are ~49px apart)
    if (part == 1) {
      c.drawLine(Offset(x, s.height / 2), Offset(x, s.height + 20), line);
    } else {
      c.drawLine(Offset(x, -20), Offset(x, s.height / 2), line);
    }
  }

  @override
  bool shouldRepaint(_JoinMark o) => o.part != part;
}

/// حاسبة الزكاة: 2.5% of zakatable wealth above the nisab (85 g of gold).
class ZakatScreen extends StatefulWidget {
  const ZakatScreen({super.key});
  @override
  State<ZakatScreen> createState() => _ZakatScreenState();
}

class _ZakatScreenState extends State<ZakatScreen> {
  final cash = TextEditingController(),
      gold = TextEditingController(),
      goldPrice = TextEditingController(),
      debts = TextEditingController();
  double v(TextEditingController c) =>
      double.tryParse(c.text.replaceAll(',', '')) ?? 0;

  @override
  Widget build(BuildContext context) {
    final price = v(goldPrice);
    final total = v(cash) + v(gold) * price - v(debts);
    final nisab = 85 * price;
    final due = price > 0 && total >= nisab ? total * 0.025 : 0.0;
    final ratio = nisab > 0 ? (total / nisab).clamp(0.0, 1.0) : 0.0;
    // T-37: numbered steps (diamond badge + question), AWBAH's own flow
    // T-30: the four steps come in one after another under the nisab arch
    Widget step(int n, String q, TextEditingController c, String hint) =>
        MotionReveal(
          index: n + 1,
          child: Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Glass(
              radius: 18,
              padding: const EdgeInsets.fromLTRB(12, 10, 14, 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Transform.rotate(
                      angle: pi / 4,
                      child: Container(
                        width: 24,
                        height: 24,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(5),
                          border: Border.all(
                            color: c.text.isEmpty
                                ? SK.glassBorder
                                : SK.candle.withValues(alpha: 0.8),
                          ),
                        ),
                        child: Transform.rotate(
                          angle: -pi / 4,
                          child: Center(
                            child: Text(
                              uiDigits(n),
                              style: SK.t(
                                11,
                                c: c.text.isEmpty ? SK.text3 : SK.candle,
                              ),
                            ),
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
                        Text(q, style: SK.t(13.5, c: SK.text2)),
                        TextField(
                          controller: c,
                          onChanged: (_) => setState(() {}),
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          style: SK.t(18, c: SK.pearl),
                          decoration: InputDecoration(
                            isDense: true,
                            border: InputBorder.none,
                            hintText: hint,
                            hintStyle: SK.t(15, c: SK.text3),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
    return FeaturePage(
      title: L10n.tr('زكاة مالك', 'Your zakat'),
      image: 'assets/bg/dhuhr.jpg',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // the nisab gauge: an arch that fills toward the nisab line
          SizedBox(
            height: 190,
            child: TweenAnimationBuilder<double>(
              tween: Tween(end: ratio),
              duration: const Duration(milliseconds: 600),
              curve: Curves.easeOutCubic,
              builder: (_, r, _) => CustomPaint(
                painter: _NisabArch(r, reached: price > 0 && total >= nisab),
                child: Padding(
                  padding: const EdgeInsets.only(top: 58),
                  child: Column(
                    children: [
                      Text(
                        price == 0
                            ? '—'
                            : due > 0
                            ? due.toStringAsFixed(2)
                            : L10n.tr('مفيش زكاة', 'None due'),
                        style: SK.t(
                          due > 0 ? 30 : 20,
                          w: FontWeight.w300,
                          c: due > 0 ? SK.candle : SK.pearl,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        price == 0
                            ? L10n.tr(
                                'ابدأ بسعر الدهب',
                                'Start with the gold price',
                              )
                            : L10n.tr(
                                '${arabicDigits((ratio * 100).round())}٪ من النصاب',
                                '${(ratio * 100).round()}% of the nisab',
                              ),
                        style: SK.t(11.5, c: SK.text3),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          step(
            1,
            L10n.tr(
              'جرام الدهب عيار ٢٤ بكام النهارده؟',
              'What does 1 g of 24k gold cost today?',
            ),
            goldPrice,
            L10n.tr('بعملة بلدك', 'in your currency'),
          ),
          step(
            2,
            L10n.tr('فلوسك: كاش وبنك وتجارة', 'Your money: cash, bank, trade'),
            cash,
            '0',
          ),
          step(
            3,
            L10n.tr(
              'دهبك بالجرام (محسوب عيار ٢٤)',
              'Your gold in grams (as 24k)',
            ),
            gold,
            '0',
          ),
          step(4, L10n.tr('ديون حالّة عليك', 'Debts due from you'), debts, '0'),
          const SizedBox(height: 4),
          Text(
            price == 0
                ? L10n.tr(
                    'الزكاة ٢٫٥٪ من مالك لما يعدّي النصاب (قيمة ٨٥ جرام دهب) ويكمل عليه سنة هجرية.',
                    'Zakat is 2.5% of wealth above the nisab (85 g of gold) held for a full Hijri year.',
                  )
                : L10n.tr(
                    'النصاب النهارده ${nisab.toStringAsFixed(0)} · الزكاة ٢٫٥٪ بشرط إن المال يكمل سنة هجرية فوق النصاب.',
                    'Nisab today: ${nisab.toStringAsFixed(0)} · 2.5% once the wealth stays above it for a Hijri year.',
                  ),
            style: SK.t(12, c: SK.text3, h: 1.6),
          ),
        ],
      ),
    );
  }
}

/// T-37: the nisab gauge — a mihrab outline whose inside fills with sage
/// (then candle once the nisab is reached) and a dashed nisab line at the top.
class _NisabArch extends CustomPainter {
  _NisabArch(this.r, {required this.reached});
  final double r;
  final bool reached;
  @override
  void paint(Canvas c, Size s) {
    final w = min(s.width * 0.56, 200.0), h = s.height - 6;
    final cx = s.width / 2, base = s.height - 2, top = base - h;
    final arch = Path()
      ..moveTo(cx - w / 2, base)
      ..lineTo(cx - w / 2, base - h * 0.5)
      ..cubicTo(cx - w / 2, top + h * 0.14, cx - w * 0.1, top + 4, cx, top)
      ..cubicTo(
        cx + w * 0.1,
        top + 4,
        cx + w / 2,
        top + h * 0.14,
        cx + w / 2,
        base - h * 0.5,
      )
      ..lineTo(cx + w / 2, base)
      ..close();
    c.save();
    c.clipPath(arch);
    final fillTop = base - (h - 18) * r;
    c.drawRect(
      Rect.fromLTRB(0, fillTop, s.width, base),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: reached
              ? [
                  SK.candle.withValues(alpha: 0.55),
                  SK.candle.withValues(alpha: 0.12),
                ]
              : [
                  const Color(0xFFAEC0C0).withValues(alpha: 0.35),
                  const Color(0xFF819595).withValues(alpha: 0.08),
                ],
        ).createShader(Rect.fromLTRB(0, fillTop, s.width, base)),
    );
    c.restore();
    c.drawPath(
      arch,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..color = (reached ? SK.candle : const Color(0xFFAEC0C0)).withValues(
          alpha: 0.7,
        ),
    );
    // nisab line near the apex
    final ny = top + 18;
    for (var x = cx - w * 0.22; x < cx + w * 0.22; x += 7) {
      c.drawLine(
        Offset(x, ny),
        Offset(x + 3.5, ny),
        Paint()
          ..strokeWidth = 1
          ..color = SK.candle.withValues(alpha: 0.7),
      );
    }
  }

  @override
  bool shouldRepaint(_NisabArch o) => o.r != r || o.reached != reached;
}

/// بنك الصدقات: a private log of what you gave.
class SadaqaScreen extends StatefulWidget {
  const SadaqaScreen({super.key});
  @override
  State<SadaqaScreen> createState() => _SadaqaScreenState();
}

class _SadaqaScreenState extends State<SadaqaScreen> {
  List<Map<String, dynamic>> log = [];
  final amount = TextEditingController(), note = TextEditingController();

  @override
  void initState() {
    super.initState();
    Store.get('sadaqa', []).then(
      (v) => setState(
        () => log = [for (final e in v) Map<String, dynamic>.from(e)],
      ),
    );
  }

  void _add(double a) {
    Haptics.mediumImpact();
    setState(
      () => log.insert(0, {
        'a': a,
        'n': note.text,
        'd': DateTime.now().toIso8601String().substring(0, 10),
      }),
    );
    amount.clear();
    note.clear();
    Store.put('sadaqa', log);
  }

  /// T-37: «دفتر الصدقة» — AWBAH's own layout: the total inside a mihrab
  /// with the count of gifts, a quick-amount ribbon and one compact entry
  /// row with a round candle «+», then the log as a dated thread.
  @override
  Widget build(BuildContext context) {
    final total = log.fold<double>(0, (a, e) => a + (e['a'] as num).toDouble());
    // whole amounts follow the app's digits (Arabic-Indic in Arabic)
    String num0(num v) => v == v.roundToDouble() ? uiDigits(v.round()) : '$v';
    return FeaturePage(
      title: L10n.tr('دفتر الصدقة', 'Charity journal'),
      image: 'assets/bg/maghrib.jpg',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: 170,
            child: CustomPaint(
              painter: const MihrabPainter(rise: 34),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 46, 20, 12),
                child: Column(
                  children: [
                    // T-30: the total counts up (and on to the new sum)
                    TweenAnimationBuilder<double>(
                      tween: Tween(
                        begin:
                            MediaQuery.maybeDisableAnimationsOf(context) ??
                                false
                            ? total
                            : 0,
                        end: total,
                      ),
                      duration: const Duration(milliseconds: 900),
                      curve: Curves.easeOutCubic,
                      builder: (_, v, _) => Text(
                        num0(v == total ? total : v.roundToDouble()),
                        style: SK.t(34, w: FontWeight.w200, c: SK.candle),
                      ),
                    ),
                    Text(
                      log.isEmpty
                          ? L10n.tr(
                              'أول صدقة تتسجّل هنا',
                              'Your first gift lands here',
                            )
                          : L10n.tr(
                              'في ${arabicDigits(log.length)} مرة',
                              'across ${log.length} gifts',
                            ),
                      style: SK.t(11.5, c: SK.text3),
                    ),
                    const Spacer(),
                    Text(
                      L10n.tr(
                        '«اتّقوا النار ولو بشِقّ تمرة»، متفق عليه',
                        '“Shield yourselves from the Fire, even with half a date” · Bukhari & Muslim',
                      ),
                      style: SK.t(11.5, c: SK.text2),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final q in const [10, 20, 50, 100, 500])
                LiquidGlassPill(
                  label: L10n.tr('+ ${arabicDigits(q)}', '+ $q'),
                  selected: false,
                  fontSize: 12.5,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 7,
                  ),
                  onTap: () => _add(q.toDouble()),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Glass(
            radius: 22,
            padding: const EdgeInsetsDirectional.fromSTEB(14, 4, 6, 4),
            child: Row(
              children: [
                SizedBox(
                  width: 80,
                  child: TextField(
                    controller: amount,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    style: SK.t(16, c: SK.candle),
                    decoration: InputDecoration(
                      border: InputBorder.none,
                      hintText: L10n.tr('كام؟', 'How much?'),
                      hintStyle: SK.t(14, c: SK.text3),
                    ),
                  ),
                ),
                Container(width: 1, height: 24, color: SK.glassBorder),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: note,
                    style: SK.t(15),
                    decoration: InputDecoration(
                      border: InputBorder.none,
                      hintText: L10n.tr(
                        'لمين؟ (اختياري)',
                        'For whom? (optional)',
                      ),
                      hintStyle: SK.t(14, c: SK.text3),
                    ),
                  ),
                ),
                PressScale(
                  scale: 0.9,
                  onTap: () {
                    final a = double.tryParse(amount.text.replaceAll(',', ''));
                    if (a == null || a <= 0) return;
                    _add(a);
                  },
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: SK.candle,
                    ),
                    child: Center(child: Ico('plus', size: 18, color: SK.ink)),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          for (final (k, e) in log.take(50).indexed)
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(
                    width: 22,
                    child: Column(
                      children: [
                        Container(
                          width: 1,
                          height: 12,
                          color: k == 0 ? Colors.transparent : SK.glassBorder,
                        ),
                        Transform.rotate(
                          angle: pi / 4,
                          child: Container(
                            width: 7,
                            height: 7,
                            color: SK.candle,
                          ),
                        ),
                        Expanded(
                          child: Container(
                            width: 1,
                            color: k == min(log.length, 50) - 1
                                ? Colors.transparent
                                : SK.glassBorder,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  (e['n'] as String).isEmpty
                                      ? L10n.tr('صدقة لله', 'For Allah')
                                      : e['n'],
                                  style: SK.t(14.5),
                                ),
                                Text(e['d'], style: SK.t(11, c: SK.text3)),
                              ],
                            ),
                          ),
                          Text(
                            num0(e['a'] as num),
                            style: SK.t(15, c: SK.candle),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// ١ صفحة واحدة · ٢ صفحتين · ٣–١٠ صفحات · ١١+ صفحة
String pagesAr(int n) => switch (n) {
  1 => 'صفحة واحدة',
  2 => 'صفحتين',
  <= 10 => '${arabicDigits(n)} صفحات',
  _ => '${arabicDigits(n)} صفحة',
};

/// Called by the readers when you reach the end of the mushaf: celebrates once per khatma.
Future<void> maybeCelebrateKhatma(BuildContext context) async {
  final p = await KhatmaPlan.load();
  if (p == null || p.celebrated || !context.mounted) return;
  await p.markFinished();
  if (!context.mounted) return;
  Haptics.heavyImpact();
  await Navigator.push(
    context,
    MaterialPageRoute(builder: (_) => KhatmaDoneScreen(plan: p)),
  );
}
