import 'services/auto_backup.dart';
import 'services/perf_harness.dart';

import 'dart:async';
import 'dart:ui' show PlatformDispatcher;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart';
import 'package:flutter_web_plugins/url_strategy.dart';
import 'package:material_ui/material_ui.dart';

import 'data/adhkar.dart';
import 'data/l10n.dart';
import 'data/latin_names.dart';
import 'data/quran.dart';
import 'data/native_text.dart';
import 'data/settings.dart';
import 'services/achievements.dart';
import 'services/khushoo.dart';
import 'screens/adhan_screen.dart';
import 'screens/features.dart';
import 'screens/hisn.dart';
import 'screens/home.dart';
import 'screens/qibla.dart';
import 'screens/quran_radio.dart';
import 'screens/quran_reader.dart';
import 'screens/splash.dart';
import 'services/local_backup.dart';
import 'services/audio.dart';
import 'services/muhasabah.dart';
import 'services/notify.dart';
import 'services/resume.dart';
import 'screens/record.dart' show showMuhasabahSheet;
import 'services/updates.dart';
import 'services/wear.dart';
import 'theme.dart';
import 'widgets/awbah_scrollbar.dart';
import 'widgets/celebration_overlay.dart';
import 'widgets/side_dhikr_overlay.dart';
import 'services/web_fonts.dart';
import 'services/web_routes.dart';
import 'services/web_notify.dart';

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
      systemNavigationBarContrastEnforced: false,
      statusBarIconBrightness: Brightness.light,
    ),
  );
  usePathUrlStrategy(); // web: real paths (/quran, /mushaf/25) instead of /#/
  WebRoutes
      .initialPath; // read the opened address before the Navigator rewrites it
  await Settings.I.load();
  if (!Settings.I.prayedLogSeeded) {
    // T-60: days marked before the per-day log existed come back from the activity feed (once)
    try {
      await Achievements.I.ensureLoaded();
      Settings.I.seedPrayedLog(Achievements.I.prayerMarks());
    } catch (_) {}
  }
  L10n.sync(
    L10n.resolve(
      Settings.I.appLocale,
      PlatformDispatcher.instance.locale,
      preferred: PlatformDispatcher.instance.locales,
    ),
  );
  await L10n.load(); // T-50: the chosen language's table before the first frame
  await WebFonts.interface(L10n.lang); // no-op off the web
  NativeText.publish();
  await LocalBackup.I.init();
  await AutoBackup.I.load();
  await Notify.init();
  // T-67: a Khushoo session from a force-closed run gives the phone back
  unawaited(KhushooMode.recover());
  KhushooMode.onChange = Notify.rescheduleAll;
  await Muhasabah.I.load();
  Muhasabah.autoOpen = true;
  Muhasabah.onDone = Notify.reflectionDone;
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
  await Resume.restore(routed: Notify.launchPayload?.isNotEmpty ?? false);
  WidgetsBinding.instance.addObserver(_Life());
  runApp(const AwbahApp());
  unawaited(PerfHarness.maybeRun()); // no-op unless AWBAH_PERF or adb flag file
  // a breath of sound on opening; never for an adhan launch, never in silent or vibrate mode
  if (Settings.I.openChime &&
      !Resume.quick &&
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
    // T-103: once the first screen is up
    Timer(const Duration(seconds: 6), AutoBackup.I.maybeRun);
  }
}

class _Life extends WidgetsBindingObserver {
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      Settings.I.newDay(); // left open since yesterday: a fresh set of ticks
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
    } else if (state == AppLifecycleState.hidden) {
      unawaited(Resume.remember());
    } else if (state == AppLifecycleState.paused) {
      unawaited(AutoBackup.I.maybeRun()); // with what was done just now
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
    // T-02: home-screen widgets open a tab directly.
    final tabIndex = int.tryParse(payload.substring(4));
    if (tabIndex == null || tabIndex < 0 || tabIndex > 4) return;
    nav.popUntil((r) => r.isFirst);
    if (tabIndex == 3) {
      // T-72: the Qibla widget still sends `tab:3`; Qibla is a page now.
      nav.push(MaterialPageRoute(builder: (_) => const QiblaScreen()));
      return;
    }
    HomeShell.tabRequest.value = tabIndex;
    return;
  }
  if (payload == 'mushaf' || payload == 'tasmee' || payload == 'adhkar') {
    // T-79: the shortcuts on AWBAH's icon (Qibla uses `tab:3`)
    if (!Settings.I.onboarded) return;
    nav.popUntil((r) => r.isFirst);
    if (payload == 'adhkar') {
      HomeShell.tabRequest.value = 2;
    } else {
      openMushaf(nav.context, tasmee: payload == 'tasmee');
    }
    return;
  }
  if (payload.startsWith('adhan:')) {
    final prayer = payload.substring(6);
    if (!Prayer.values.any((e) => e.name == prayer && e != Prayer.sunrise)) {
      return;
    }
    nav.push(MaterialPageRoute(builder: (_) => AdhanScreen(prayer: prayer)));
  } else if (payload == 'adhkar:morning') {
    nav.push(
      MaterialPageRoute(builder: (_) => AdhkarReader(chapter: chapters[0])),
    );
  } else if (payload == 'adhkar:evening') {
    nav.push(
      MaterialPageRoute(builder: (_) => AdhkarReader(chapter: chapters[1])),
    );
  } else if (payload.startsWith('chapter:')) {
    // T-61: a dhikr reminder opens the chapter it came from
    final i = int.tryParse(payload.substring(8));
    if (i == null || i < 0 || i >= chapters.length) return;
    nav.push(
      MaterialPageRoute(builder: (_) => AdhkarReader(chapter: chapters[i])),
    );
  } else if (payload == 'radio') {
    // T-75: the radio's notification; it may already be on screen
    nav.popUntil((r) => r.isFirst);
    nav.push(MaterialPageRoute(builder: (_) => const QuranRadioScreen()));
  } else if (payload == 'muhasabah') {
    // T-86: over whatever tab is open; the answers save as they are given
    if (!Settings.I.onboarded) return;
    nav.popUntil((r) => r.isFirst);
    showMuhasabahSheet(nav.context);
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
            builder: (_) =>
                MushafReader(page: pg, highlightSurah: s, highlightAyah: a),
          ),
        );
      } else {
        nav.push(
          MaterialPageRoute(
            builder: (_) => SurahReader(n: s, ayah: a),
          ),
        );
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
    final who = properName(splitReciter(g.$1).$1);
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

  String? _lastLang;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Settings.I,
      builder: (_, _) {
        final effectiveLocale = L10n.resolve(
          Settings.I.appLocale,
          PlatformDispatcher.instance.locale,
          preferred: PlatformDispatcher.instance.locales,
        );
        L10n.sync(effectiveLocale);
        final lang = L10n.lang;
        // T-50: a newly picked language loads its table, then the app redraws in it.
        if (!L10n.ready) {
          L10n.load(lang).then((_) => WebFonts.interface(lang)).then((_) {
            if (mounted && L10n.lang == lang) setState(() {});
          });
        }
        if (kIsWeb) {
          // After the frame: the web engine writes the browser locale into <html lang> on start.
          final rtl = L10n.isRtl;
          WidgetsBinding.instance.addPostFrameCallback(
            (_) => WebNotify.setDocumentLocale(lang, rtl),
          );
        }
        // Scheduled notifications carry their text: re-issue them in the new
        // language once its table is in (only then do they read translated).
        if (_lastLang != null && _lastLang != lang && L10n.ready) {
          WidgetsBinding.instance.addPostFrameCallback(
            (_) => Notify.rescheduleAll(),
          );
        }
        if (L10n.ready) _lastLang = lang;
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
            SK.repaintOnFlip();
            // Customization hub: overall text size and the calm-motion switch.
            final mq = MediaQuery.of(context);
            // Web on tablets/desktops: AWBAH keeps its phone-shaped layout in a
            // centred column on OLED black instead of stretching edge to edge.
            final wide = kIsWeb && mq.size.width > _webMaxWidth + 40;
            // A phone on its side has the camera or the back buttons at the edge:
            // every screen starts after them (none of them pads its own sides).
            final side = wide
                ? EdgeInsets.zero
                : EdgeInsets.only(
                    left: mq.padding.left,
                    right: mq.padding.right,
                  );
            final app = MediaQuery(
              data: mq.copyWith(
                size: wide
                    ? Size(_webMaxWidth, mq.size.height)
                    : Size(mq.size.width - side.horizontal, mq.size.height),
                padding: mq.padding.copyWith(left: 0, right: 0),
                viewPadding: mq.viewPadding.copyWith(left: 0, right: 0),
                textScaler: TextScaler.linear(
                  mq.textScaler.scale(1) * Settings.I.uiScale,
                ),
                disableAnimations:
                    mq.disableAnimations || Settings.I.reduceMotion,
              ),
              child: AnnotatedRegion<SystemUiOverlayStyle>(
                // where nothing nearer says otherwise (a sky, a sheet)
                value: SK.bars(),
                child: Directionality(
                  textDirection: L10n.direction,
                  child: SideDhikrHost(
                    child: CelebrationHost(navigatorKey: navKey, child: child!),
                  ),
                ),
              ),
            );
            if (!wide) {
              return side.horizontal == 0
                  ? app
                  : ColoredBox(
                      color: SK.bg,
                      child: Padding(padding: side, child: app),
                    );
            }
            return ColoredBox(
              color: Tone.black,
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
