import 'services/perf_harness.dart';

import 'dart:async';
import 'dart:ui' show PlatformDispatcher;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart';
import 'package:flutter_web_plugins/url_strategy.dart';
import 'package:material_ui/material_ui.dart';

import 'data/adhkar.dart';
import 'data/l10n.dart';
import 'data/quran.dart';
import 'data/settings.dart';
import 'screens/adhan_screen.dart';
import 'screens/features.dart';
import 'screens/hisn.dart';
import 'screens/home.dart';
import 'screens/quran_reader.dart';
import 'screens/splash.dart';
import 'services/local_backup.dart';
import 'services/audio.dart';
import 'services/notify.dart';
import 'services/updates.dart';
import 'services/wear.dart';
import 'theme.dart';
import 'widgets/awbah_scrollbar.dart';
import 'widgets/celebration_overlay.dart';
import 'widgets/side_dhikr_overlay.dart';
import 'services/web_routes.dart';

final navKey = GlobalKey<NavigatorState>();
final messengerKey = GlobalKey<ScaffoldMessengerState>();
Timer? _resumeScheduleTimer;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      systemNavigationBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
    ),
  );
  usePathUrlStrategy(); // web: real paths (/quran, /mushaf/25) instead of /#/
  WebRoutes
      .initialPath; // read the opened address before the Navigator rewrites it
  await Settings.I.load();
  L10n.sync(
    L10n.resolve(Settings.I.appLocale, PlatformDispatcher.instance.locale),
  );
  await LocalBackup.I.init();
  await Notify.init();
  Notify.onOpen = _route;
  // tapped the floating adhan notification: open on the adhan screen
  Notify.launchPayload =
      await AdhanNative.launchRoute() ?? Notify.launchPayload;
  AdhanNative.onRoute(_route);
  Settings.onPrayed = () {
    Wear.sync();
    Notify.refreshWidgets();
  };
  await Inbox.drain(); // «صلّيت» / «قريت ✓» pressed on the phone or watch while the app was closed
  Wear.listen(() {});
  WidgetsBinding.instance.addObserver(_Life());
  runApp(const AwbahApp());
  unawaited(PerfHarness.maybeRun()); // no-op unless AWBAH_PERF or adb flag file
  // a breath of sound on opening; never for an adhan launch, never in silent or vibrate mode
  if (Settings.I.openChime &&
      Settings.I.onboarded &&
      !(Notify.launchPayload?.startsWith('adhan:') ?? false)) {
    NativeFiles.chime();
  }
  if (Settings.I.onboarded) {
    try {
      await Notify.rescheduleAll();
    } catch (_) {}
    // Automatically check for new releases on launch & notify user when an update drops
    UpdateChecker.check();
  }
}

class _Life extends WidgetsBindingObserver {
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      Notify.resumeTick.value++;
      Inbox.drain().then((changed) {
        if (changed) Wear.sync();
      });
      if (Settings.I.onboarded) {
        _resumeScheduleTimer?.cancel();
        _resumeScheduleTimer = Timer(const Duration(milliseconds: 300), () {
          if (Settings.I.onboarded) Notify.rescheduleAll().catchError((_) {});
        });
        UpdateChecker.check();
      }
    }
  }
}

/// Where a tapped notification takes you.
void _route(String payload) {
  final nav = navKey.currentState;
  if (nav == null || payload.isEmpty || payload.length > 64) return;
  if (payload == 'update') {
    UpdateChecker.check(force: true, notifyUser: false).then((u) {
      final ctx = navKey.currentContext;
      if (u != null && ctx != null && ctx.mounted) showUpdateSheet(ctx, u);
    });
    return;
  }
  if (payload.startsWith('tab:')) {
    // T-02: home-screen widgets open a tab directly (tab:3 = Qibla).
    final tabIndex = int.tryParse(payload.substring(4));
    if (tabIndex == null || tabIndex < 0 || tabIndex > 4) return;
    nav.popUntil((r) => r.isFirst);
    HomeShell.tabRequest.value = tabIndex;
    return;
  }
  if (payload.startsWith('adhan:')) {
    final prayer = payload.substring(6);
    if (!Prayer.values.any((e) => e.name == prayer && e != Prayer.sunrise)) {
      return;
    }
    nav.push(
      MaterialPageRoute(
        builder: (_) => AdhanScreen(prayer: prayer),
      ),
    );
  } else if (payload == 'adhkar:morning') {
    nav.push(
      MaterialPageRoute(builder: (_) => AdhkarReader(chapter: chapters[0])),
    );
  } else if (payload == 'adhkar:evening') {
    nav.push(
      MaterialPageRoute(builder: (_) => AdhkarReader(chapter: chapters[1])),
    );
  } else if (payload == 'khatma') {
    nav.push(MaterialPageRoute(builder: (_) => const KhatmaScreen()));
  } else if (payload == 'dua') {
    nav.push(MaterialPageRoute(builder: (_) => const DuaScreen()));
  } else if (payload.startsWith('quran:')) {
    final parts = payload.substring(6).split(':');
    if (parts.length > 2) return;
    final s = int.tryParse(parts.first);
    if (s == null || s < 1 || s > 114) return;
    final a = parts.length == 2 ? int.tryParse(parts[1]) : null;
    if (parts.length == 2 && (a == null || a < 1 || a > 286)) return;
    QuranMeta.load().then((_) {
      if (Settings.I.quranMushafMode) {
        final pg = QuranMeta.pageOf(s, a ?? 1);
        nav.push(
          MaterialPageRoute(
            builder: (_) => MushafReader(
              page: pg,
              highlightSurah: s,
              highlightAyah: a,
            ),
          ),
        );
      } else {
        nav.push(MaterialPageRoute(builder: (_) => SurahReader(n: s, ayah: a)));
      }
    });
  }
}

class AwbahApp extends StatefulWidget {
  const AwbahApp({super.key});

  @override
  State<AwbahApp> createState() => _AwbahAppState();
}

class _AwbahAppState extends State<AwbahApp> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    Recitation.I.gap.addListener(_onReciterGap);
  }

  /// T-36: a play request hit a surah the reciter never recorded — say so.
  void _onReciterGap() {
    final g = Recitation.I.gap.value;
    if (g == null) return;
    Recitation.I.gap.value = null;
    final (who, _) = splitReciter(g.$1);
    messengerKey.currentState
      ?..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          backgroundColor: SK.plum,
          content: Text(
            L10n.tr(
              '$who مقرأش السورة دي، فمش هتشتغل بصوته. اختار قارئ تاني.',
              '$who has no recording of this surah. Choose another reciter.',
            ),
            style: SK.t(13),
          ),
        ),
      );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    Recitation.I.gap.removeListener(_onReciterGap);
    super.dispose();
  }

  @override
  void didChangeLocales(List<Locale>? locales) {
    if (Settings.I.appLocale == 'system' && mounted) {
      setState(() {});
    }
  }

  ThemeMode _mode(String m) => switch (m) {
    'light' => ThemeMode.light,
    'dark' => ThemeMode.dark,
    _ => ThemeMode.system,
  };

  bool? _lastEn;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Settings.I,
      builder: (_, _) {
        final effectiveLocale = L10n.resolve(
          Settings.I.appLocale,
          PlatformDispatcher.instance.locale,
        );
        L10n.sync(effectiveLocale);
        // Scheduled notifications carry their text: re-issue them in the new language.
        if (_lastEn != null && _lastEn != L10n.isEn) {
          WidgetsBinding.instance.addPostFrameCallback(
            (_) => Notify.rescheduleAll(),
          );
        }
        _lastEn = L10n.isEn;
        return MaterialApp(
          navigatorKey: navKey,
          scaffoldMessengerKey: messengerKey,
          navigatorObservers: [WebRoutes.observer],
          // The web address is read by WebRoutes (deep links); the Navigator
          // itself always starts at the splash, whatever path the PWA opened on.
          onGenerateInitialRoutes: (_) => [
            MaterialPageRoute(
              builder: (_) => SplashScreen(launchPayload: Notify.launchPayload),
            ),
          ],
          // Any unknown named route (e.g. a browser path) falls back to the splash.
          onGenerateRoute: (_) => MaterialPageRoute(
            builder: (_) => SplashScreen(launchPayload: Notify.launchPayload),
          ),
          title: L10n.tr('أوبة', 'AWBAH'),
          debugShowCheckedModeBanner: false,
          // T-41: browser scrollbar pinned right + AWBAH glass styling
          scrollBehavior: const AwbahScrollBehavior(),
          theme: SK.theme(Brightness.light),
          darkTheme: SK.theme(Brightness.dark),
          themeMode: _mode(Settings.I.themeMode),
          themeAnimationDuration: const Duration(milliseconds: 350),
          themeAnimationCurve: Curves.easeOutCubic,
          locale: effectiveLocale,
          builder: (context, child) {
            final b = Theme.of(context).brightness;
            SK.sync(b);
            SystemChrome.setSystemUIOverlayStyle(
              SystemUiOverlayStyle(
                statusBarColor: Colors.transparent,
                systemNavigationBarColor: Colors.transparent,
                statusBarIconBrightness: b == Brightness.dark
                    ? Brightness.light
                    : Brightness.dark,
              ),
            );
            // Customization hub: overall text size and the calm-motion switch.
            final mq = MediaQuery.of(context);
            // Web on tablets/desktops: AWBAH keeps its phone-shaped layout in a
            // centred column on OLED black instead of stretching edge to edge.
            final wide = kIsWeb && mq.size.width > _webMaxWidth + 40;
            final app = MediaQuery(
              data: mq.copyWith(
                size: wide ? Size(_webMaxWidth, mq.size.height) : mq.size,
                textScaler: TextScaler.linear(
                  mq.textScaler.scale(1) * Settings.I.uiScale,
                ),
                disableAnimations:
                    mq.disableAnimations || Settings.I.reduceMotion,
              ),
              child: Directionality(
                textDirection: effectiveLocale.languageCode == 'ar'
                    ? TextDirection.rtl
                    : TextDirection.ltr,
                child: SideDhikrHost(
                  child: CelebrationHost(navigatorKey: navKey, child: child!),
                ),
              ),
            );
            if (!wide) return app;
            return ColoredBox(
              color: const Color(0xFF000000),
              child: Center(
                child: SizedBox(
                  width: _webMaxWidth,
                  child: DecoratedBox(
                    position: DecorationPosition.foreground,
                    decoration: const BoxDecoration(
                      border: Border.symmetric(
                        vertical: BorderSide(color: Color(0x33696773)),
                      ),
                    ),
                    child: ClipRect(child: app),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}

/// Width of AWBAH's column on wide browser windows.
const double _webMaxWidth = 520;
