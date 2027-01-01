import 'dart:async' show unawaited;

import 'package:material_ui/material_ui.dart';

import '../data/l10n.dart';
import '../data/places.dart';
import '../data/settings.dart';
import '../services/drive_backup.dart';
import '../services/local_backup.dart';
import '../services/location.dart';
import '../services/notify.dart';
import '../services/updates.dart';
import '../services/web_fonts.dart';
import '../theme.dart';
import '../widgets/language_picker.dart';
import '../widgets/account_dialogs.dart';
import '../widgets/google_badge.dart';
import '../widgets/ico.dart';
import '../widgets/living_bg.dart';
import '../widgets/logo.dart';
import '../widgets/mihrab_frame.dart';
import '../widgets/motion.dart';
import 'home.dart';
import 'showcase.dart';
import '../services/haptics.dart';
import '../services/os.dart';

/// «عتبات أوبة» — 3-threshold onboarding (T-37 redesign; mihrab step marks):
/// 1. Welcome + local backup restore (+ live Arabic/English toggle)
/// 2. City & Prayer Calculation (GPS or searchable city picker)
/// 3. Exact Adhan Alarms & Battery Permissions (+ 1-tap Allow All)
class OnboardingFlow extends StatefulWidget {
  const OnboardingFlow({super.key});
  @override
  State<OnboardingFlow> createState() => _OnboardingFlowState();
}

class _OnboardingFlowState extends State<OnboardingFlow> {
  int step = 0; // 0 = Welcome, 1 = Location, 2 = Permissions
  String? locError;
  bool busy = false;
  final granted = [false, false, false, false, false];
  // T-37: doors passed (opened or skipped) — the call's doors come one at a time
  final passed = [false, false, false, false, false];

  static const imgs = [
    'assets/bg/welcome.jpg',
    'assets/bg/fajr.jpg',
    'assets/bg/isha.jpg',
  ];

  Widget _textLink(String label, VoidCallback onTap) => Center(
    child: Semantics(
      button: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
          child: Text(
            label,
            style: SK
                .t(13.5, c: SK.lilacSoft)
                .copyWith(
                  decoration: TextDecoration.underline,
                  decorationColor: SK.lilac.withValues(alpha: 0.5),
                ),
          ),
        ),
      ),
    ),
  );

  /// A mihrab-shaped choice (the location step's two ways).
  Widget _niche(
    String icon,
    String title,
    String sub, {
    bool lit = false,
    VoidCallback? onTap,
  }) => PressScale(
    onTap: onTap,
    child: CustomPaint(
      painter: const MihrabPainter(rise: 30),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(10, 22, 10, 16),
        child: Column(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: lit
                    ? SK.candle.withValues(alpha: 0.9)
                    : Colors.transparent,
                border: Border.all(color: SK.candle.withValues(alpha: 0.6)),
              ),
              child: Center(
                child: Ico(icon, size: 17, color: lit ? SK.ink : SK.candle),
              ),
            ),
            const Spacer(),
            Text(
              title,
              textAlign: TextAlign.center,
              style: SK.t(15.5, w: FontWeight.w600),
            ),
            const SizedBox(height: 3),
            Text(
              sub,
              textAlign: TextAlign.center,
              style: SK.t(11.5, c: SK.text3),
            ),
          ],
        ),
      ),
    ),
  );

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
    Haptics.mediumImpact();
    Settings.I.onboarded = true;
    await Settings.I.save();
    // Never let alarm scheduling hold the user on this screen (the browser PWA
    // has no exact alarms, and a slow plugin must not block the tour/Home).
    if (!OS.web) {
      try {
        await Notify.rescheduleAll().timeout(const Duration(seconds: 6));
      } catch (_) {}
      unawaited(UpdateChecker.check());
    } else {
      // Web: arm the in-browser adhan/reminder timers now, without waiting.
      unawaited(Notify.rescheduleAll().catchError((_) {}));
    }
    await WebFonts.reader(); // no-op off the web
    if (!mounted) return;
    // The feature tour comes right after registration, then Home.
    final slides = showcaseFor(Settings.I);
    final Widget next = slides == null
        ? const HomeShell()
        : ShowcaseScreen(
            slides: slides,
            next: const HomeShell(),
            whatsNew: !identical(slides, fullTour),
          );
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 520),
        pageBuilder: (_, _, _) => next,
        transitionsBuilder: (_, a, _, c) =>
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
            // on the welcome step the name of AWBAH stands in the middle of the
            // sky, so the Sun / Moon waits aside and comes back after it
            child: TweenAnimationBuilder<double>(
              duration: const Duration(milliseconds: 700),
              curve: Curves.easeInOutCubic,
              tween: Tween(end: step == 0 ? 0.82 : 0.5),
              builder: (_, x, _) => LivingBackground(
                image: imgs[imgIdx],
                orbAt: h * 0.25,
                orbX: x,
              ),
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
                      SK.bg.withValues(alpha: 0.25),
                      SK.bg.withValues(alpha: 0.05),
                      SK.bg.withValues(alpha: 0.86),
                      SK.bg.withValues(alpha: 0.97),
                    ],
                    // in Light the last two steps are written in dark ink right
                    // under the sky, so the mist rises to meet their titles
                    stops: SK.isDark || step == 0
                        ? const [0, .28, .58, 1]
                        : const [0, .17, .31, 1],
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
                        Semantics(
                          button: true,
                          child: GestureDetector(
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
                          ),
                        )
                      else
                        const SizedBox(width: 68),
                      const Spacer(),
                      // T-37: three small mihrab thresholds that fill as you
                      // pass them (not capsule dots)
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          for (var i = 0; i < 3; i++)
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 4,
                              ),
                              child: TweenAnimationBuilder<double>(
                                duration: const Duration(milliseconds: 380),
                                curve: Curves.easeOutCubic,
                                tween: Tween(
                                  end: i < step
                                      ? 1
                                      : i == step
                                      ? 0.55
                                      : 0.0,
                                ),
                                builder: (_, v, _) => SizedBox(
                                  width: 16,
                                  height: 21,
                                  child: CustomPaint(painter: NicheMark(v)),
                                ),
                              ),
                            ),
                        ],
                      ),
                      const Spacer(),
                      // T-74: one capsule with the current language by name
                      LanguageChip(
                        onChanged: () {
                          if (mounted) setState(() {});
                        },
                      ),
                    ],
                  ),
                  Expanded(
                    child: LayoutBuilder(
                      builder: (context, constraints) => SingleChildScrollView(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            minHeight: (constraints.maxHeight - 16).clamp(
                              0.0,
                              double.infinity,
                            ),
                          ),
                          child: Align(
                            alignment: const Alignment(0, 0.25),
                            child: AnimatedSwitcher(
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
                                  constraints: const BoxConstraints(
                                    maxWidth: 440,
                                  ),
                                  child: _content(),
                                ),
                              ),
                            ),
                          ),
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
    );
  }

  Widget _content() {
    switch (step) {
      case 0:
        return WelcomeLocal(
          onDone: () {
            unawaited(WebFonts.reader()); // ready before Home, off this frame
            setState(() => step = 1);
          },
        );
      case 1:
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              L10n.tr(
                'العتبة التانية · مكانك',
                'Second threshold · your place',
              ),
              textAlign: TextAlign.center,
              style: SK.t(12, c: SK.lilacSoft),
            ),
            const SizedBox(height: 8),
            Text(
              L10n.tr('إنت بتصلّي فين؟', 'Where do you pray?'),
              textAlign: TextAlign.center,
              style: SK.t(28, w: FontWeight.w300),
            ),
            const SizedBox(height: 8),
            Text(
              L10n.tr(
                'من مكانك بنحسب المواقيت بالدقيقة واتجاه القبلة.\nوالمكان بيفضل على موبايلك، مش بيروح لأي سيرفر.',
                'Your place sets the times to the minute and the Qibla.\nIt stays on your phone and never goes to a server.',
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
            // T-37: two niches to choose from, not a button over a link
            SizedBox(
              height: 168,
              child: Row(
                children: [
                  Expanded(
                    child: _niche(
                      'pin',
                      busy
                          ? L10n.tr('بندوّر عليك…', 'Finding you…')
                          : L10n.tr('لاقيني', 'Find me'),
                      L10n.tr('بالـGPS مرة واحدة', 'GPS, just once'),
                      lit: true,
                      onTap: busy ? null : _detect,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _niche(
                      'search',
                      L10n.tr('هختار بإيدي', 'I’ll pick it'),
                      L10n.tr(
                        'أكتر من ٣٣ ألف مدينة وقرية',
                        '33,000+ towns and villages',
                      ),
                      onTap: busy
                          ? null
                          : () async {
                              final c = await pickCity(context);
                              if (c != null) {
                                await Loc.setCity(c);
                                if (mounted) setState(() => step = 2);
                              }
                            },
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      default:
        final rows = [
          (
            'bell',
            L10n.tr('إذن الإشعارات', 'Notification permission'),
            L10n.tr(
              'من غيره مفيش نداء ولا تذكير',
              'Without it there is no call and no reminder',
            ),
            Notify.requestNotifications,
          ),
          (
            'alarm',
            L10n.tr('النداء في ثانيته', 'The call on the second'),
            L10n.tr('إذن المنبّهات الدقيقة', 'Exact alarms permission'),
            Notify.requestExactAlarms,
          ),
          (
            'sound',
            L10n.tr(
              'النداء يملا الشاشة وهي مقفولة',
              'The call fills the locked screen',
            ),
            L10n.tr(
              'محراب النداء فوق القفل',
              'The call\'s mihrab over the lock screen',
            ),
            Notify.requestFullScreen,
          ),
          (
            'battery',
            L10n.tr('سيب أوبة صاحية', 'Keep AWBAH awake'),
            L10n.tr(
              'استثنيها من توفير البطارية',
              'Exclude it from battery saving',
            ),
            Notify.requestBattery,
          ),
          (
            'star',
            L10n.tr('نسمة ذكر فوق التطبيقات', 'Dhikr breeze over apps'),
            L10n.tr(
              'كبسولة ذكر هادية ثواني · وبدونه يوصلك إشعار',
              'Calm dhikr capsule for seconds · otherwise as notification',
            ),
            Notify.requestOverlay,
          ),
        ].where((r) => OS.android || r.$1 == 'bell').toList(); // Android-only permissions vs web/iOS notifications
        final cur = [for (var i = 0; i < rows.length; i++) i]
            .firstWhere((i) => !passed[i], orElse: () => -1);
        final done = cur < 0;
        final skipped = [
          for (var i = 0; i < rows.length; i++) passed[i] && !granted[i],
        ].contains(true);
        Future<void> open() async {
          Haptics.selectionClick();
          try {
            await rows[cur].$4();
          } catch (_) {}
          if (mounted) {
            setState(() => granted[cur] = passed[cur] = true);
          }
        }

        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              L10n.tr('العتبة الأخيرة · النداء', 'Last threshold · the call'),
              textAlign: TextAlign.center,
              style: SK.t(12, c: SK.lilacSoft),
            ),
            const SizedBox(height: 6),
            Text(
              L10n.tr('خلّي النداء يوصلك', 'Let the call reach you'),
              textAlign: TextAlign.center,
              style: SK.t(28, w: FontWeight.w300),
            ),
            const SizedBox(height: 14),
            // T-37: the mihrab door — one door at a time, its stones light
            // up as they open (not a list of rows with buttons)
            SizedBox(
              height: 206,
              child: CustomPaint(
                painter: const MihrabPainter(rise: 44),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(22, 26, 22, 16),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          for (var i = 0; i < rows.length; i++)
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                              ),
                              child: TweenAnimationBuilder<double>(
                                duration: const Duration(milliseconds: 360),
                                curve: Curves.easeOutBack,
                                tween: Tween(
                                  end: granted[i]
                                      ? 1
                                      : i == cur
                                      ? 0.5
                                      : 0,
                                ),
                                builder: (_, v, _) => Transform.rotate(
                                  angle: 0.785398,
                                  child: Container(
                                    width: 9 + 3 * v,
                                    height: 9 + 3 * v,
                                    decoration: BoxDecoration(
                                      color: SK.candle.withValues(
                                        alpha: v >= 1 ? 1 : 0.25 * v,
                                      ),
                                      border: Border.all(
                                        color: SK.candle.withValues(
                                          alpha: 0.35 + 0.65 * v,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                      const Spacer(),
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 320),
                        child: done
                            ? Column(
                                key: const ValueKey('done'),
                                children: [
                                  Ico('check', size: 26, color: SK.candle),
                                  const SizedBox(height: 10),
                                  Text(
                                    L10n.tr(
                                      'الأبواب اتفتحت',
                                      'The doors are open',
                                    ),
                                    style: SK.t(17, w: FontWeight.w600),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    skipped
                                        ? L10n.tr(
                                            'اللي عدّيته تفتحه بعدين من «تنبيهات الصلاة»',
                                            'Open the skipped ones later in Prayer alerts',
                                          )
                                        : L10n.tr(
                                            'النداء هيوصلك في ثانيته',
                                            'The call will reach you on time',
                                          ),
                                    textAlign: TextAlign.center,
                                    style: SK.t(12.5, c: SK.text2, h: 1.5),
                                  ),
                                ],
                              )
                            : Column(
                                key: ValueKey(cur),
                                children: [
                                  Ico(rows[cur].$1, size: 26, color: SK.candle),
                                  const SizedBox(height: 10),
                                  Text(
                                    rows[cur].$2,
                                    textAlign: TextAlign.center,
                                    style: SK.t(17, w: FontWeight.w600),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    rows[cur].$3,
                                    textAlign: TextAlign.center,
                                    style: SK.t(12.5, c: SK.text2, h: 1.5),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    L10n.tr(
                                      'الباب ${'١٢٣٤٥'[cur]} من ${'١٢٣٤٥'[rows.length - 1]}',
                                      'Door ${cur + 1} of ${rows.length}',
                                    ),
                                    style: SK.t(11, c: SK.text3),
                                  ),
                                ],
                              ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            PearlButton(
              done
                  ? L10n.tr('ادخل أوبة', 'Enter AWBAH')
                  : L10n.tr('افتح الباب ده', 'Open this door'),
              onTap: done ? _finish : open,
            ),
            if (!done)
              _textLink(
                L10n.tr('عدّيه دلوقتي', 'Skip it for now'),
                () => setState(() => passed[cur] = true),
              ),
            if (!done)
              Center(
                child: TextButton(
                  onPressed: _finish,
                  child: Text(
                    L10n.tr('ادخل من غير الأبواب', 'Enter without them'),
                    style: SK.t(12, c: SK.text3),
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
    List<Place>? world; // T-27.1: the world's towns, loaded on first search
    var loading = false;
    return StatefulBuilder(
      builder: (ctx, setS) {
        if (world == null && !loading) {
          loading = true;
          Places.load().then((w) {
            if (ctx.mounted) setS(() => world = w);
          });
        }
        final filtered = cities
            .where(
              (c) =>
                  q.isEmpty ||
                  Places.fold(c.name).contains(Places.fold(q)) ||
                  Places.fold(L10n.city(c.name)).contains(Places.fold(q)),
            )
            .toList();
        // towns beyond the hand-picked list, minus the ones it already has
        final more = world == null || q.isEmpty
            ? const <Place>[]
            : Places.search(world!, q)
                  .where(
                    (p) => !filtered.any(
                      (c) =>
                          (c.lat - p.lat).abs() < 0.08 &&
                          (c.lng - p.lng).abs() < 0.08,
                    ),
                  )
                  .toList();
        final rows = <(City, String?)>[
          for (final c in filtered) (c, null),
          for (final p in more) (p.toCity(), p.country),
        ];
        final searching = q.isNotEmpty && world == null;
        return AnimatedPadding(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOutCubic,
          padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(ctx).bottom),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(ctx).height * 0.78,
            ),
            child: Sheet(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
              child: Flexible(
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(4, 2, 4, 12),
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
                            'اكتب اسم مدينتك أو قريتك أو دولتك (+٣٣ ألف موقع)…',
                            'Search any city, town, or country (33,000+ places)…',
                          ),
                          hintStyle: SK.t(13.5, c: SK.text3),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Expanded(
                      child: rows.isEmpty
                          ? Center(
                              child: Text(
                                searching
                                    ? L10n.tr(
                                        'بدوّر في مدن العالم…',
                                        'Searching the world’s towns…',
                                      )
                                    : L10n.tr(
                                        'مفيش مدينة بالاسم ده',
                                        'No cities found',
                                      ),
                                style: SK.t(14, c: SK.text3),
                              ),
                            )
                          : ListView.separated(
                              itemCount: rows.length,
                              separatorBuilder: (_, _) =>
                                  Divider(height: 1, color: SK.sep),
                              itemBuilder: (_, i) {
                                final (c, country) = rows[i];
                                final selected = c.name == Settings.I.city;
                                return ListTile(
                                  dense: true,
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                  ),
                                  title: Text(
                                    L10n.city(c.name),
                                    style: SK.t(15.5),
                                  ),
                                  subtitle: country == null
                                      ? null
                                      : Text(
                                          country,
                                          style: SK.t(11.5, c: SK.text3),
                                        ),
                                  trailing: Text(
                                    selected
                                        ? L10n.tr('محددة حاليًا ✓', 'Current ✓')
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
        );
      },
    );
  },
);

/// Welcome & sign-in screen: real Google sign-in is optional; users can always
/// enter locally with an optional display name or restore an existing backup.
class WelcomeLocal extends StatefulWidget {
  const WelcomeLocal({super.key, required this.onDone});
  final VoidCallback onDone;

  @override
  State<WelcomeLocal> createState() => _WelcomeLocalState();
}

class _WelcomeLocalState extends State<WelcomeLocal> {
  late final TextEditingController _name = TextEditingController(
    text: Settings.I.name,
  );

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  /// T-45: every way out of this page counts as «the account was offered».
  Future<void> _finish() async {
    Settings.I.accountPitched = true;
    await Settings.I.save();
    widget.onDone();
  }

  Widget _why(String icon, String text) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 3),
    child: Row(
      children: [
        Ico(icon, size: 14, color: SK.lilacSoft),
        const SizedBox(width: 9),
        Expanded(
          child: Text(text, style: SK.t(12.5, c: SK.text2, h: 1.35)),
        ),
      ],
    ),
  );

  Future<void> _restore(BuildContext context) async {
    final restored = await LocalBackup.I.importFromDevice();
    if (!context.mounted) return;
    if (restored) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: SK.plum,
          content: Text(
            L10n.tr(
                  'اترجّع سجلّك على الجهاز ده. كمّل الإعداد عشان تبدأ.',
                  'Your data is restored on this device. Continue setup to begin.',
                ) +
                LocalBackup.I.voicesNote,
            style: SK.t(13),
          ),
        ),
      );
      await _finish();
    } else if (LocalBackup.I.error != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: SK.plum,
          content: Text(LocalBackup.I.error!, style: SK.t(13)),
        ),
      );
    }
  }

  Future<void> _signInGoogle(BuildContext context) async {
    Haptics.selectionClick();
    final d = DriveBackup.I;
    final ok = await d.signIn(
      restoreIfPresent: true,
      confirmRestore: (at) => askRestoreFromDrive(context, at),
    );
    if (!context.mounted) return;
    if (ok) {
      if (_name.text.trim().isNotEmpty && Settings.I.name.trim().isEmpty) {
        Settings.I.name = _name.text.trim();
        await Settings.I.save();
      } else if (Settings.I.name.isNotEmpty) {
        _name.text = Settings.I.name;
      }
      if (!context.mounted) return;
      final who = Settings.I.name.trim().isNotEmpty
          ? Settings.I.name.trim()
          : d.displayAccount;
      final msg = d.lastRestoreFoundBackup
          ? (who.isNotEmpty
                    ? L10n.tr(
                        'أهلاً $who · تم تسجيل الدخول واسترجاع نسختك ✓',
                        'Welcome $who · Signed in and backup restored ✓',
                      )
                    : L10n.tr(
                        'تم تسجيل الدخول واسترجاع نسختك ✓',
                        'Signed in and backup restored ✓',
                      )) +
                LocalBackup.I.voicesNote
          : (who.isNotEmpty
                ? L10n.tr(
                    'أهلاً $who · تم تسجيل الدخول بـ Google ✓',
                    'Welcome $who · Signed in with Google ✓',
                  )
                : L10n.tr(
                    'تم تسجيل الدخول بحساب Google ✓',
                    'Signed in with Google ✓',
                  ));
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: SK.plum,
          content: Text(msg, style: SK.t(13)),
        ),
      );
      await _finish();
    } else if (d.error != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: SK.plum,
          content: Text(d.error!, style: SK.t(13)),
        ),
      );
    }
  }

  Future<void> _continueLocal() async {
    Haptics.selectionClick();
    final typed = _name.text.trim();
    if (typed.isNotEmpty && typed != Settings.I.name) {
      Settings.I.name = typed;
      await Settings.I.save();
    }
    await _finish();
  }

  @override
  Widget build(BuildContext context) {
    final compact = MediaQuery.sizeOf(context).height < 700;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AwbahWordmark(
          markSize: compact ? 60 : 72,
          fontSize: compact ? 34 : 38,
          showLatin: true,
        ),
        SizedBox(height: compact ? 6 : 8),
        Text(
          L10n.tr(
            'رجوع هادي لربنا، خمس مرات في اليوم.',
            'A quiet return to Allah, five times a day.',
          ),
          textAlign: TextAlign.center,
          // this line sits on the sky itself, which stays dark at night in
          // Light mode too
          style: SK.t(
            compact ? 15 : 16.5,
            w: FontWeight.w300,
            c: LivingBackground.isSkyDarkNow() ? Tone.pearl : SK.pearl,
          ),
        ),
        SizedBox(height: compact ? 12 : 16),
        ListenableBuilder(
          listenable: Listenable.merge([DriveBackup.I, LocalBackup.I]),
          builder: (context, _) {
            final d = DriveBackup.I;
            return Glass(
              radius: 24,
              blur: 18,
              padding: EdgeInsets.all(compact ? 13 : 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Ico('user', size: 17, color: SK.candle),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          L10n.tr(
                            'تسجيل الدخول أو الدخول مباشرة',
                            'Sign in or continue directly',
                          ),
                          style: SK.t(14.5, w: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                  if (DriveBackup.available && !d.linked && !compact) ...[
                    SizedBox(height: compact ? 8 : 10),
                    // T-45: why an (optional) account helps, in three lines.
                    _why(
                      'check',
                      L10n.tr(
                        'صلواتك وسلسلتك وختمتك محفوظين حتى لو غيّرت الموبايل',
                        'Your prayers, streak and khatma stay safe, even on a new phone',
                      ),
                    ),
                    _why(
                      'bookmark',
                      L10n.tr(
                        'مكان ما وقفت في القرآن وآياتك المحفوظة معاك',
                        'Your Qur\u2019an place and saved ayat travel with you',
                      ),
                    ),
                    _why(
                      'lock',
                      L10n.tr(
                        'في فولدر مخفي على Drive بتاعك، مكانك ميطلعش من الجهاز، ومن غير إعلانات أبداً',
                        'In a hidden folder on your own Drive; your location stays on the device; never any ads',
                      ),
                    ),
                  ],
                  if (DriveBackup.available) ...[
                    SizedBox(height: compact ? 10 : 12),
                    Semantics(
                      button: true,
                      label: L10n.tr(
                        'تسجيل الدخول بحساب Google اختياري',
                        'Sign in with Google optional',
                      ),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(16),
                        onTap: d.busy ? null : () => _signInGoogle(context),
                        child: Container(
                          height: 46,
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(16),
                            color: SK.isDark
                                ? SK.pearl.withValues(alpha: 0.08)
                                : SK.surfaceSoft,
                            border: Border.all(
                              color: d.linked
                                  ? SK.candle.withValues(alpha: 0.65)
                                  : SK.lilac.withValues(alpha: 0.38),
                            ),
                          ),
                          child: Row(
                            children: [
                              const GoogleBadge(size: 20),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  d.busy
                                      ? L10n.tr(
                                          'جارٍ الاتصال بـ Google…',
                                          'Signing in with Google…',
                                        )
                                      : d.linked && d.displayAccount.isNotEmpty
                                      ? d.displayAccount
                                      : L10n.tr(
                                          'تسجيل الدخول بحساب Google',
                                          'Sign in with Google',
                                        ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: SK.t(
                                    13.5,
                                    w: FontWeight.w500,
                                    c: SK.pearl,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(999),
                                  color: (d.linked ? SK.candle : SK.lilac)
                                      .withValues(alpha: 0.16),
                                ),
                                child: Text(
                                  d.linked
                                      ? L10n.tr('متصل ✓', 'Linked ✓')
                                      : L10n.tr('اختياري', 'Optional'),
                                  style: SK.t(
                                    10.5,
                                    w: FontWeight.w500,
                                    c: d.linked ? SK.candle : SK.lilacSoft,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    Padding(
                      padding: EdgeInsets.symmetric(vertical: compact ? 8 : 11),
                      child: Row(
                        children: [
                          Expanded(
                            child: Divider(
                              height: 1,
                              color: SK.lilac.withValues(alpha: 0.2),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            child: Text(
                              L10n.tr('أو ابدأ محلياً', 'Or continue locally'),
                              style: SK.t(11.5, c: SK.text3),
                            ),
                          ),
                          Expanded(
                            child: Divider(
                              height: 1,
                              color: SK.lilac.withValues(alpha: 0.2),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ] else
                    SizedBox(height: compact ? 10 : 12),
                  Container(
                    height: 44,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      color: SK.isDark
                          ? SK.pearl.withValues(alpha: 0.04)
                          : SK.glassTint,
                      border: Border.all(
                        color: SK.lilac.withValues(alpha: 0.24),
                      ),
                    ),
                    child: TextField(
                      controller: _name,
                      textInputAction: TextInputAction.done,
                      onSubmitted: (_) => _continueLocal(),
                      style: SK.t(14),
                      decoration: InputDecoration(
                        border: InputBorder.none,
                        isDense: true,
                        contentPadding: const EdgeInsets.symmetric(
                          vertical: 11,
                        ),
                        hintText: L10n.tr(
                          'اسمك على هذا الجهاز (اختياري)',
                          'Your name on this device (optional)',
                        ),
                        hintStyle: SK.t(13, c: SK.text3),
                      ),
                    ),
                  ),
                  SizedBox(height: compact ? 10 : 12),
                  PearlButton(
                    d.linked
                        ? L10n.tr('متابعة', 'Continue')
                        : DriveBackup.available
                        ? L10n.tr(
                            'الدخول بدون حساب Google',
                            'Continue without Google',
                          )
                        : L10n.tr('يلا نبدأ', 'Let\'s begin'),
                    onTap: d.busy ? null : _continueLocal,
                    height: 46,
                  ),
                  SizedBox(height: compact ? 6 : 8),
                  Center(
                    child: TextButton(
                      onPressed: LocalBackup.I.busy
                          ? null
                          : () => _restore(context),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Ico('download', size: 15, color: SK.lilacSoft),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              LocalBackup.I.busy
                                  ? L10n.tr('جارٍ الاسترجاع…', 'Restoring…')
                                  : L10n.tr(
                                      'استرجاع نسخة قديمة',
                                      'Restore local backup',
                                    ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: SK.t(12, c: SK.lilacSoft),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
        SizedBox(height: compact ? 8 : 10),
        Text(
          DriveBackup.available
              ? L10n.tr(
                  'بياناتك تحفظ محلياً في جهازك، وربط Google Drive اختياري لحفظ نسختك الاحتياطية. تقدر تسجّل في أي وقت من البروفايل.',
                  'Your data stays locally on your device; Google Sign-In is optional for Drive backup. You can sign in anytime from your profile.',
                )
              : L10n.tr(
                  'بياناتك تفضل على جهازك بالكامل، وتقدر تصدّر وتسترجع نسخة في أي وقت.',
                  'Your data stays on this device; export or restore a backup anytime.',
                ),
          textAlign: TextAlign.center,
          style: SK.t(11.5, c: SK.text3, h: 1.45),
        ),
      ],
    );
  }
}

/// T-45: shown once to people who already used AWBAH without an account (they
/// finished onboarding before the account page offered its benefits). Same
/// welcome page, on AWBAH's living sky; any choice leads Home and never again.
class AccountPitchScreen extends StatelessWidget {
  const AccountPitchScreen({super.key, required this.next});
  final Widget next;

  @override
  Widget build(BuildContext context) {
    final h = MediaQuery.sizeOf(context).height;
    void go() => Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 500),
        pageBuilder: (_, _, _) => next,
        transitionsBuilder: (_, a, _, c) =>
            FadeTransition(opacity: a, child: c),
      ),
    );
    return Scaffold(
      backgroundColor: SK.bg,
      body: Stack(
        children: [
          Positioned.fill(
            child: LivingBackground(
              image: 'assets/bg/welcome.jpg',
              orbAt: h * 0.25,
              orbX: 0.82, // keep the Sun / Moon clear of the name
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
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 22,
                  vertical: 16,
                ),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 440),
                  child: WelcomeLocal(onDone: go),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
