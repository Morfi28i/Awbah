import 'dart:ui' show ImageFilter;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../data/l10n.dart';
import '../data/settings.dart';
import '../services/account.dart';
import '../services/location.dart';
import '../services/notify.dart';
import '../theme.dart';
import '../widgets/ico.dart';
import '../widgets/living_bg.dart';
import '../widgets/logo.dart';
import 'auth.dart';
import 'home.dart';

/// Polished 3-step Liquid Glass Intro & Onboarding:
/// 1. Welcome + Google Account / Restore Backup / Guest (+ live Arabic/English toggle)
/// 2. City & Prayer Calculation (GPS or searchable city picker)
/// 3. Exact Adhan Alarms & Battery Permissions (+ 1-tap Allow All)
class OnboardingFlow extends StatefulWidget {
  const OnboardingFlow({super.key});
  @override
  State<OnboardingFlow> createState() => _OnboardingFlowState();
}

class _OnboardingFlowState extends State<OnboardingFlow> {
  int step = 0; // 0 = Welcome & Account, 1 = Location, 2 = Permissions
  String? locError;
  bool busy = false;
  final granted = [false, false, false, false];

  static const imgs = [
    'assets/bg/welcome.jpg',
    'assets/bg/fajr.jpg',
    'assets/bg/isha.jpg',
  ];

  Future<void> _detect() async {
    setState(() => busy = true);
    final e = await Loc.detect();
    if (!mounted) return;
    setState(() {
      busy = false;
      locError = e;
      if (e == null) step = 2;
    });
  }

  Future<void> _finish() async {
    HapticFeedback.mediumImpact();
    Settings.I.onboarded = true;
    await Settings.I.save();
    try {
      await Notify.rescheduleAll();
    } catch (_) {}
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 520),
        pageBuilder: (_, __, ___) => const HomeShell(),
        transitionsBuilder: (_, a, __, c) =>
            FadeTransition(opacity: a, child: c),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final h = MediaQuery.sizeOf(context).height;
    final imgIdx = step.clamp(0, imgs.length - 1);
    return Scaffold(
      backgroundColor: SK.bg,
      body: Stack(
        children: [
          Positioned.fill(
            child: LivingBackground(image: imgs[imgIdx], orbAt: h * 0.25),
          ),
          Positioned.fill(
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      SK.bg.withValues(alpha: 0.25),
                      SK.bg.withValues(alpha: 0.05),
                      SK.bg.withValues(alpha: 0.86),
                      SK.bg.withValues(alpha: 0.97),
                    ],
                    stops: const [0, .28, .58, 1],
                  ),
                ),
              ),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 22),
              child: Column(
                children: [
                  const SizedBox(height: 10),
                  // Top Liquid Glass navigation + step capsules + live language switcher
                  Row(
                    children: [
                      if (step > 0)
                        GestureDetector(
                          onTap: () => setState(() => step--),
                          child: Glass(
                            radius: 18,
                            blur: 14,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 7,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Ico('back', size: 15, color: SK.pearl),
                                const SizedBox(width: 6),
                                Text(
                                  L10n.tr('رجوع', 'Back'),
                                  style: SK.t(12.5, w: FontWeight.w500),
                                ),
                              ],
                            ),
                          ),
                        )
                      else
                        const SizedBox(width: 68),
                      const Spacer(),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          for (var i = 0; i < 3; i++)
                            AnimatedContainer(
                              duration: const Duration(milliseconds: 260),
                              curve: Curves.easeOutCubic,
                              width: i == step ? 26 : 8,
                              height: 6,
                              margin: const EdgeInsets.symmetric(horizontal: 3),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(6),
                                color: i <= step ? SK.lilac : SK.subtleBorder,
                              ),
                            ),
                        ],
                      ),
                      const Spacer(),
                      SizedBox(
                        width: 96,
                        child: LiquidGlassSegment(
                          labels: const ['عربي', 'EN'],
                          selected: L10n.isEn ? 1 : 0,
                          height: 34,
                          fontSize: 11.5,
                          onChanged: (index) async {
                            Settings.I.appLocale = index == 1 ? 'en' : 'ar';
                            await Settings.I.save();
                            if (mounted) setState(() {});
                          },
                        ),
                      ),
                    ],
                  ),
                  const Spacer(flex: 6),
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 340),
                    switchInCurve: Curves.easeOutCubic,
                    switchOutCurve: Curves.easeIn,
                    transitionBuilder: (c, a) => FadeTransition(
                      opacity: a,
                      child: SlideTransition(
                        position: Tween(
                          begin: const Offset(0, 0.04),
                          end: Offset.zero,
                        ).animate(a),
                        child: c,
                      ),
                    ),
                    child: KeyedSubtree(
                      key: ValueKey('${step}_${L10n.isEn}'),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 440),
                        child: _content(),
                      ),
                    ),
                  ),
                  const Spacer(flex: 2),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _content() {
    switch (step) {
      case 0:
        return WelcomeAccount(onDone: () => setState(() => step = 1));
      case 1:
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              L10n.tr(
                'الخطوة ٢ من ٣ · الموقع والمواقيت',
                'Step 2 of 3 · Location',
              ),
              textAlign: TextAlign.center,
              style: SK.t(12, c: SK.lilacSoft),
            ),
            const SizedBox(height: 8),
            Text(
              L10n.tr('خلّينا نعرف مدينتك', 'Where are you praying?'),
              textAlign: TextAlign.center,
              style: SK.t(28, w: FontWeight.w300),
            ),
            const SizedBox(height: 8),
            Text(
              L10n.tr(
                'عشان مواقيت الصلاة واتجاه القبلة يتظبطوا بالدقيقة على مكانك.\nموقعك بيتحفظ على جهازك بس ومش بيتبعت لأي سيرفر.',
                'For minute-accurate prayer times and Qibla direction.\nYour coordinates stay strictly on your device.',
              ),
              textAlign: TextAlign.center,
              style: SK.t(13.5, c: SK.text2, h: 1.65),
            ),
            if (locError != null) ...[
              const SizedBox(height: 10),
              Glass(
                radius: 16,
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                child: Text(
                  locError!,
                  textAlign: TextAlign.center,
                  style: SK.t(12.5, c: SK.candle),
                ),
              ),
            ],
            const SizedBox(height: 24),
            PearlButton(
              busy
                  ? L10n.tr('بنحدد موقعك…', 'Locating…')
                  : L10n.tr('تحديد موقعي تلقائيًا', 'Use Current Location'),
              onTap: busy ? null : _detect,
            ),
            const SizedBox(height: 10),
            GlassButton(
              L10n.tr('اختار المدينة يدويًا', 'Choose City Manually'),
              onTap: () async {
                final c = await pickCity(context);
                if (c != null) {
                  await Loc.setCity(c);
                  if (mounted) setState(() => step = 2);
                }
              },
            ),
          ],
        );
      default:
        final rows = [
          (
            'bell',
            L10n.tr('الإشعارات', 'Notifications'),
            L10n.tr(
              'عشان الأذان والأذكار والتحديثات يوصلوك',
              'Adhan, Adhkar & release alerts',
            ),
            Notify.requestNotifications,
          ),
          (
            'alarm',
            L10n.tr('منبّه في الثانية', 'Exact Alarms'),
            L10n.tr(
              'الأذان يرن في وقته بالظبط',
              'Rings on the exact prayer minute',
            ),
            Notify.requestExactAlarms,
          ),
          (
            'sound',
            L10n.tr('شاشة الأذان', 'Full-Screen Adhan'),
            L10n.tr(
              'تظهر بهدوء فوق شاشة القفل',
              'Shows calmly over lock screen',
            ),
            Notify.requestFullScreen,
          ),
          (
            'battery',
            L10n.tr('من غير توفير بطارية', 'Unrestricted Battery'),
            L10n.tr(
              'يمنع النظام من إيقاف منبّه الصلاة',
              'Prevents OS from delaying alarms',
            ),
            Notify.requestBattery,
          ),
        ];
        final allGranted = granted.every((v) => v);
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              L10n.tr(
                'الخطوة ٣ من ٣ · تنبيهات الأذان',
                'Step 3 of 3 · Adhan Reliability',
              ),
              textAlign: TextAlign.center,
              style: SK.t(12, c: SK.lilacSoft),
            ),
            const SizedBox(height: 6),
            Text(
              L10n.tr('عشان الأذان ميفوتكش', 'Never miss an Adhan'),
              textAlign: TextAlign.center,
              style: SK.t(28, w: FontWeight.w300),
            ),
            const SizedBox(height: 6),
            Text(
              L10n.tr(
                'الأذونات دي بتضمن إن الأذان يشتغل في وقته بالثانية حتى والموبايل مقفول.',
                'These permissions ensure the Adhan rings on time even when your phone is locked.',
              ),
              textAlign: TextAlign.center,
              style: SK.t(13, c: SK.text2, h: 1.6),
            ),
            const SizedBox(height: 14),
            Glass(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Column(
                children: [
                  for (var i = 0; i < rows.length; i++)
                    Container(
                      constraints: const BoxConstraints(minHeight: 58),
                      decoration: BoxDecoration(
                        border: i < rows.length - 1
                            ? Border(bottom: BorderSide(color: SK.sep))
                            : null,
                      ),
                      child: Row(
                        children: [
                          LilacGlass(
                            radius: 12,
                            padding: const EdgeInsets.all(8),
                            child: Ico(
                              rows[i].$1,
                              size: 18,
                              color: SK.lilacSoft,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  rows[i].$2,
                                  style: SK.t(13.5, w: FontWeight.w600),
                                ),
                                Text(
                                  rows[i].$3,
                                  style: SK.t(11.5, c: SK.text3),
                                ),
                              ],
                            ),
                          ),
                          SizedBox(
                            height: 33,
                            child: FilledButton(
                              style: FilledButton.styleFrom(
                                backgroundColor: granted[i]
                                    ? SK.lilac.withValues(alpha: 0.24)
                                    : SK.pearl,
                                foregroundColor: granted[i]
                                    ? SK.lilacSoft
                                    : SK.ink,
                                shape: const StadiumBorder(),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                ),
                              ),
                              onPressed: granted[i]
                                  ? null
                                  : () async {
                                      await rows[i].$4();
                                      if (mounted)
                                        setState(() => granted[i] = true);
                                    },
                              child: Text(
                                granted[i]
                                    ? L10n.tr('تم ✓', 'Done ✓')
                                    : L10n.tr('اسمح', 'Allow'),
                                style: SK.t(
                                  12.5,
                                  w: FontWeight.w600,
                                  c: granted[i] ? SK.lilacSoft : SK.ink,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            PearlButton(
              allGranted
                  ? L10n.tr('ابدأ في أَوْبَة', 'Enter AWBAH')
                  : L10n.tr('تفعيل الأذونات والبدء', 'Allow & Start'),
              onTap: () async {
                for (var i = 0; i < rows.length; i++) {
                  if (!granted[i]) {
                    try {
                      await rows[i].$4();
                    } catch (_) {}
                    if (mounted) setState(() => granted[i] = true);
                  }
                }
                await _finish();
              },
            ),
            const SizedBox(height: 4),
            Center(
              child: TextButton(
                onPressed: _finish,
                child: Text(
                  L10n.tr('تخطي دلوقتي', 'Skip for now'),
                  style: SK.t(12.5, c: SK.text3),
                ),
              ),
            ),
          ],
        );
    }
  }
}

Future<City?> pickCity(BuildContext context) => showModalBottomSheet<City>(
  context: context,
  backgroundColor: Colors.transparent,
  isScrollControlled: true,
  useSafeArea: true,
  builder: (_) {
    String q = '';
    return StatefulBuilder(
      builder: (ctx, setS) {
        final filtered = cities
            .where(
              (c) =>
                  q.isEmpty || c.name.toLowerCase().contains(q.toLowerCase()),
            )
            .toList();
        return AnimatedPadding(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOutCubic,
          padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(ctx).bottom),
          child: SizedBox(
            height: MediaQuery.sizeOf(ctx).height * 0.78,
            child: ClipRRect(
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(36),
              ),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
                child: Container(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                  decoration: BoxDecoration(
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(36),
                    ),
                    border: Border(
                      top: BorderSide(
                        color: SK.isDark
                            ? SK.candle.withValues(alpha: 0.55)
                            : Colors.white.withValues(alpha: 0.94),
                        width: 1.3,
                      ),
                    ),
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [SK.sheetTop, SK.sheetBottom],
                      stops: const [0, 0.3],
                    ),
                  ),
                  child: Column(
                    children: [
                      Center(
                        child: Container(
                          width: 44,
                          height: 4.5,
                          margin: const EdgeInsets.only(bottom: 8),
                          decoration: BoxDecoration(
                            color: SK.candle.withValues(alpha: 0.7),
                            borderRadius: BorderRadius.circular(99),
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(4, 5, 4, 12),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                L10n.tr('اختار مدينتك', 'Choose your city'),
                                style: SK.t(18, w: FontWeight.w600),
                              ),
                            ),
                            IconButton(
                              tooltip: L10n.tr('إغلاق', 'Close'),
                              onPressed: () => Navigator.of(ctx).pop(),
                              icon: Ico('close', size: 18, color: SK.text2),
                            ),
                          ],
                        ),
                      ),
                      Glass(
                        radius: 16,
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        child: TextField(
                          onChanged: (v) => setS(() => q = v.trim()),
                          style: SK.t(14.5),
                          decoration: InputDecoration(
                            border: InputBorder.none,
                            hintText: L10n.tr(
                              'ابحث عن مدينتك…',
                              'Search city…',
                            ),
                            hintStyle: SK.t(13.5, c: SK.text3),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Expanded(
                        child: filtered.isEmpty
                            ? Center(
                                child: Text(
                                  L10n.tr(
                                    'مفيش مدينة بالاسم ده',
                                    'No cities found',
                                  ),
                                  style: SK.t(14, c: SK.text3),
                                ),
                              )
                            : ListView.separated(
                                itemCount: filtered.length,
                                separatorBuilder: (_, _) =>
                                    Divider(height: 1, color: SK.sep),
                                itemBuilder: (_, i) {
                                  final c = filtered[i];
                                  final selected = c.name == Settings.I.city;
                                  return ListTile(
                                    dense: true,
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                    ),
                                    title: Text(c.name, style: SK.t(15.5)),
                                    trailing: Text(
                                      selected
                                          ? L10n.tr(
                                              'محددة حاليًا ✓',
                                              'Current ✓',
                                            )
                                          : '${c.lat.toStringAsFixed(2)}, ${c.lng.toStringAsFixed(2)}',
                                      style: SK.t(
                                        11,
                                        c: selected ? SK.lilac : SK.text3,
                                      ),
                                    ),
                                    onTap: () => Navigator.of(ctx).pop(c),
                                  );
                                },
                              ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  },
);

/// Welcome and Google account in one calm Liquid Glass card.
class WelcomeAccount extends StatelessWidget {
  const WelcomeAccount({super.key, required this.onDone});
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    Widget why(String icon, String text) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 5.5),
      child: Row(
        children: [
          LilacGlass(
            radius: 11,
            padding: const EdgeInsets.all(7),
            child: Ico(icon, size: 15, color: SK.lilacSoft),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(text, style: SK.t(13.5, c: SK.text2, h: 1.45)),
          ),
        ],
      ),
    );
    return ListenableBuilder(
      listenable: Account.I,
      builder: (_, __) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const AwbahWordmark(markSize: 82, fontSize: 42, showLatin: true),
          const SizedBox(height: 8),
          Text(
            L10n.tr(
              'الصلاة والقرآن والأذكار، بهدوء.',
              'Prayer, Qur’an & Adhkar, in peace.',
            ),
            textAlign: TextAlign.center,
            style: SK.t(17, w: FontWeight.w300, c: SK.pearl),
          ),
          const SizedBox(height: 16),
          Glass(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
            child: Column(
              children: [
                why(
                  'check',
                  L10n.tr(
                    'صلواتك وختمتك ومحفوظاتك تنتقل معاك لأي جهاز بحساب Google',
                    'Keep prayers, Khatma & bookmarks synced with Google',
                  ),
                ),
                why(
                  'headphones',
                  L10n.tr(
                    'أي صوت أذان أو تلاوة تسمعه بيتحمّل تلقائيًا أول مرة ليشتغل بدون نت',
                    'Every recitation or Adhan you play auto-caches on first listen',
                  ),
                ),
                why(
                  'lock',
                  L10n.tr(
                    'مجاني بالكامل · صفر إعلانات وصفر تتبّع للأبد',
                    '100% free · Zero ads and zero tracking forever',
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          GoogleButton(
            busy: Account.I.busy,
            onTap: () async {
              if (await signInFlow(context)) onDone();
            },
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              TextButton(
                onPressed: () async {
                  Settings.I.guest = true;
                  Settings.I.accountPitched = true;
                  await Settings.I.save();
                  onDone();
                },
                child: Text(
                  L10n.tr('ادخل كزائر', 'Continue as Guest'),
                  style: SK.t(14.5, w: FontWeight.w600, c: SK.lilacSoft),
                ),
              ),
              Text('·', style: SK.t(14, c: SK.text3)),
              TextButton(
                onPressed: () async {
                  final ok = await Account.I.importBackupFile();
                  if (ok) onDone();
                },
                child: Text(
                  L10n.tr('استرجاع نسخة سابقة', 'Restore Backup'),
                  style: SK.t(13.5, c: SK.text2),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Shown once to people upgrading as guests.
class AccountPitchScreen extends StatelessWidget {
  const AccountPitchScreen({super.key});
  @override
  Widget build(BuildContext context) {
    void done() {
      Settings.I.accountPitched = true;
      Settings.I.save();
      Navigator.of(context).pushReplacement(
        PageRouteBuilder(
          transitionDuration: const Duration(milliseconds: 500),
          pageBuilder: (_, __, ___) => const HomeShell(),
          transitionsBuilder: (_, a, __, c) =>
              FadeTransition(opacity: a, child: c),
        ),
      );
    }

    final h = MediaQuery.sizeOf(context).height;
    return Scaffold(
      backgroundColor: SK.bg,
      body: Stack(
        children: [
          Positioned.fill(
            child: LivingBackground(
              image: 'assets/bg/welcome.jpg',
              orbAt: h * 0.26,
            ),
          ),
          Positioned.fill(
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      SK.bg.withValues(alpha: 0),
                      SK.bg.withValues(alpha: 0),
                      SK.bg.withValues(alpha: 0.85),
                      SK.bg.withValues(alpha: 0.95),
                    ],
                    stops: const [0, .32, .6, 1],
                  ),
                ),
              ),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                children: [
                  const Spacer(flex: 6),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 440),
                    child: WelcomeAccount(onDone: done),
                  ),
                  const Spacer(flex: 2),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
