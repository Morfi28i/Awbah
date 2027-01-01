import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart' show rootBundle;
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/days.dart';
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
import '../widgets/pro_list.dart';
import 'hisn.dart';
import 'home.dart';
import 'more.dart';
import 'quran_screens.dart';
import '../services/day_log.dart';
import '../services/haptics.dart';

part 'features/khatma.dart';
part 'features/deeds.dart';
part 'features/travel.dart';
part 'features/giving.dart';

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
    final bytes = (await rootBundle.load('assets/share/$name')).buffer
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
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 120),
              child: CustomPaint(
                painter: const MihrabPainter(rise: 34),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 14, 20, 14),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    mainAxisSize: MainAxisSize.min,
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
              ProLabel(label),
              LayoutBuilder(
                builder: (context, box) {
                  final w = (box.maxWidth - 10) / 2;
                  final duas = chapters
                      .where((c) => c.group == g && c != khatm)
                      .toList();
                  return Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      // T-30: the niches rise in pairs, row after row, like
                      // lamps being lit along the wall
                      for (final (i, c) in duas.indexed)
                        SizedBox(
                          // an odd last one takes the whole row
                          width: i.isEven && i == duas.length - 1
                              ? box.maxWidth
                              : w,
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
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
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
