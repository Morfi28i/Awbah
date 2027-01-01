import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../data/adhkar.dart';
import '../screens/about.dart';
import '../screens/qibla.dart';
import '../screens/record.dart';
import '../screens/adhan_voices.dart';
import '../screens/customize.dart';
import '../screens/features.dart';
import '../screens/hisn.dart';
import '../screens/hifz/fade_screen.dart';
import '../screens/hifz/hifz_screen.dart';
import '../screens/hifz/quiz_screen.dart';
import '../screens/home.dart';
import '../screens/more.dart';
import '../screens/profile.dart';
import '../screens/quran_radio.dart';
import '../screens/quran_reader.dart';
import '../screens/settings_screen.dart';
import '../screens/settings_hub.dart';
import '../screens/sunnah_hub.dart';
import '../screens/watch_faces.dart';
import '../screens/widgets_gallery.dart';

/// Web PWA addresses: every screen shows its own path in the browser
/// (`/quran`, `/adhkar`, `/mushaf/25`, `/quran/2`, `/customize`…), refreshing or
/// sharing a link opens the same place, and the browser back button pops.
///
/// The URL is *replaced* (single-entry history), so the browser back button
/// maps to AWBAH's own back navigation instead of fighting the Navigator.
abstract final class WebRoutes {
  static const tabPaths = ['/', '/quran', '/adhkar', '/ask', '/more'];

  /// The path the PWA was opened on (read once at startup).
  static String initialPath = kIsWeb ? _clean(Uri.base.path) : '/';
  static int? _resumeTab;
  static bool _resumed = false;

  /// T-110: the screen showing now, and the tab under it.
  static String get place => _stack.isEmpty ? tabPaths[_tab] : _stack.last;
  static int get currentTab => _tab;

  /// T-110: the phone had closed AWBAH a moment ago: open where it was left.
  static void resumeAt(String path, int tab) {
    initialPath = _clean(path);
    _resumeTab = tab.clamp(0, tabPaths.length - 1);
    _resumed = true;
  }

  static String _clean(String p) {
    final s = p.replaceAll(RegExp(r'/+$'), '');
    return s.isEmpty ? '/' : s;
  }

  static final List<String> _stack = ['/'];
  static int _tab = 0;

  /// Start tab from the address (null when it names no tab).
  static int? get initialTab {
    if (_resumeTab != null) return _resumeTab;
    if (!kIsWeb) return null; // no address: the tab chosen in Customize
    final first =
        '/${initialPath.split('/').where((e) => e.isNotEmpty).firstOrNull ?? ''}';
    if (first == '/mushaf' || first == '/tasmee') return 1;
    final i = tabPaths.indexOf(first == '/' ? '/' : first);
    return i < 0 ? null : i;
  }

  static bool _deepLinkDone = false;

  /// The screen an address opens, or null (a tab, or an unknown address).
  /// T-72 (5): every path [pathFor] writes opens again from here — a
  /// refresh or a shared link never lands on a dead address.
  static Widget? pageFor(String path) {
    final parts = path.split('/').where((e) => e.isNotEmpty).toList();
    if (parts.isEmpty) return null;
    final second = parts.length > 1 ? parts[1] : null;
    final n = second == null ? null : int.tryParse(second);
    return switch (parts.first) {
      'mushaf' => MushafReader(page: (n ?? 1).clamp(1, 604)),
      'quran' when n != null && n >= 1 && n <= 114 => SurahReader(n: n),
      'adhkar' when n != null && n >= 1 && n <= chapters.length => AdhkarReader(
        chapter: chapters[n - 1],
      ),
      'tasbih' => const TasbihScreen(),
      'dua' => const DuaScreen(),
      'khatma' => const KhatmaScreen(),
      'saved' => const SavedAyatScreen(),
      'hifz' => switch (second) {
        'quiz' => const HifzQuizScreen(),
        'words' => const FadeScreen(),
        _ => const HifzScreen(),
      },
      'surah-virtues' => const SurahVirtuesScreen(),
      'radio' => const QuranRadioScreen(),
      'ruqyah' => const RuqyahAndCalmScreen(calmMode: false),
      'calm' => const RuqyahAndCalmScreen(calmMode: true),
      'asma' => const AsmaAlHusnaScreen(),
      'occasion-duas' => const SocialAdabDuasScreen(),
      'deeds' => const RecordScreen(),
      'record' => RecordScreen(
        initial: switch (second) {
          'achievements' => 1,
          'reflection' => 2,
          _ => 0,
        },
      ),
      'qada' => const QadaScreen(),
      'sunnah' => const SunnahHubScreen(),
      'monthly' => const MonthlyScreen(),
      'traveler' => const TravelerScreen(),
      'zakat' => const ZakatScreen(),
      'sadaqa' => const SadaqaScreen(),
      'inheritance' => const InheritanceBasicsScreen(),
      'umrah' => const UmrahHajjScreen(),
      'guides' => const FiqhGuidesScreen(),
      'widgets' => const WidgetsGalleryScreen(),
      'watch-faces' => const WatchFacesScreen(),
      'customize' => const CustomizeScreen(),
      'settings' => switch (second) {
        null => const SettingsHub(),
        'alerts' => const AlertsSettings(),
        'calculation' => const CalcSettings(),
        'location' => const LocationSettings(),
        _ => null,
      },
      'qibla' => const QiblaScreen(),
      'about' => const AboutScreen(),
      'profile' => const ProfileScreen(),
      'adhan-voices' => const AdhanVoicesScreen(),
      _ => null,
    };
  }

  /// Opens the screen the address points to (once, after Home is shown).
  static void openInitialDeepLink(BuildContext context) {
    if (_deepLinkDone || !kIsWeb && !_resumed) return;
    _deepLinkDone = true;
    if (initialPath == '/mushaf' || initialPath == '/tasmee') {
      // T-79: the app icon's shortcuts, at the last page read
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => openMushaf(context, tasmee: initialPath == '/tasmee'),
      );
      return;
    }
    final page = pageFor(initialPath);
    if (page != null) {
      final p = page;
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => Navigator.of(context).push(
          _resumed
              ? _InstantRoute(builder: (_) => p)
              : MaterialPageRoute(builder: (_) => p),
        ),
      );
    }
  }

  /// Path of a pushed screen, or null to keep the current address.
  static String? pathFor(Widget w) => switch (w) {
    HomeShell() => tabPaths[_tab],
    MushafReader(:final page) => '/mushaf/$page',
    SurahReader(:final n) => '/quran/$n',
    AdhkarReader(:final chapter) => '/adhkar/${chapters.indexOf(chapter) + 1}',
    TasbihScreen() => '/tasbih',
    DuaScreen() => '/dua',
    KhatmaScreen() => '/khatma',
    RecordScreen(:final initial) => switch (initial) {
      1 => '/record/achievements',
      2 => '/record/reflection',
      _ => '/deeds',
    },
    SavedAyatScreen() => '/saved',
    HifzScreen() => '/hifz',
    HifzQuizScreen() => '/hifz/quiz',
    FadeScreen() => '/hifz/words',
    SurahVirtuesScreen() => '/surah-virtues',
    QuranRadioScreen() => '/radio',
    RuqyahAndCalmScreen(:final calmMode) => calmMode ? '/calm' : '/ruqyah',
    AsmaAlHusnaScreen() => '/asma',
    SocialAdabDuasScreen() => '/occasion-duas',
    SunnahHubScreen() => '/sunnah',
    InheritanceBasicsScreen() => '/inheritance',
    UmrahHajjScreen() => '/umrah',
    FiqhGuidesScreen() => '/guides',
    WidgetsGalleryScreen() => '/widgets',
    WatchFacesScreen() => '/watch-faces',
    TravelerScreen() => '/traveler',
    ZakatScreen() => '/zakat',
    SadaqaScreen() => '/sadaqa',
    CustomizeScreen() => '/customize',
    SettingsHub() => '/settings',
    QiblaScreen() => '/qibla',
    AboutScreen() => '/about',
    ProfileScreen() => '/profile',
    AdhanVoicesScreen() => '/adhan-voices',
    QadaScreen() => '/qada',
    MonthlyScreen() => '/monthly',
    AlertsSettings() => '/settings/alerts',
    CalcSettings() => '/settings/calculation',
    LocationSettings() => '/settings/location',
    _ => null,
  };

  static void _show(String path) {
    if (!kIsWeb) return;
    SystemNavigator.routeInformationUpdated(
      uri: Uri.parse(path),
      replace: true,
    );
  }

  /// The dock tab changed.
  static void tab(int i) {
    _tab = i;
    if (_stack.length <= 1) {
      _stack
        ..clear()
        ..add(tabPaths[i]);
      _show(tabPaths[i]);
    }
  }

  /// The Mushaf turned to another page.
  static void mushafPage(int page) {
    if (_stack.isNotEmpty && _stack.last.startsWith('/mushaf')) {
      _stack[_stack.length - 1] = '/mushaf/$page';
      _show(_stack.last);
    }
  }

  static void _top() => _show(_stack.isEmpty ? tabPaths[_tab] : _stack.last);

  static String? _routePath(Route<dynamic> route, BuildContext? ctx) {
    if (route is MaterialPageRoute && ctx != null) {
      try {
        return pathFor(route.builder(ctx));
      } catch (_) {}
    }
    if (route is PageRouteBuilder && ctx != null) {
      try {
        return pathFor(
          route.pageBuilder(
            ctx,
            kAlwaysCompleteAnimation,
            kAlwaysCompleteAnimation,
          ),
        );
      } catch (_) {}
    }
    return null;
  }

  /// Keeps the address in sync with the Navigator (pages only; sheets and
  /// dialogs keep the address of the page under them).
  static final observer = _WebRouteObserver();
}

/// Already there when AWBAH opens; goes back like any other page.
class _InstantRoute extends MaterialPageRoute<void> {
  _InstantRoute({required super.builder});
  @override
  Duration get transitionDuration => Duration.zero;
  @override
  Duration get reverseTransitionDuration => const Duration(milliseconds: 300);
}

class _WebRouteObserver extends NavigatorObserver {
  final _paths = <Route<dynamic>, String>{};

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (route is! PageRoute) return;
    final path = WebRoutes._routePath(route, navigator?.context);
    if (path == null) return;
    if (route.isFirst ||
        path == WebRoutes.tabPaths[WebRoutes._tab] &&
            route.settings.name == '/') {
      WebRoutes._stack
        ..clear()
        ..add(path);
    } else {
      WebRoutes._stack.add(path);
    }
    _paths[route] = path;
    WebRoutes._top();
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    if (oldRoute != null) {
      final old = _paths.remove(oldRoute);
      if (old != null) WebRoutes._stack.remove(old);
    }
    if (newRoute is PageRoute) {
      final path = WebRoutes._routePath(newRoute, navigator?.context);
      if (path != null) {
        // Splash/onboarding → Home replaces the whole flow: start a fresh stack.
        if (newRoute.isFirst) WebRoutes._stack.clear();
        WebRoutes._stack.add(path);
        _paths[newRoute] = path;
      }
    }
    WebRoutes._top();
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _drop(route);

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _drop(route);

  void _drop(Route<dynamic> route) {
    final p = _paths.remove(route);
    if (p == null) return;
    final i = WebRoutes._stack.lastIndexOf(p);
    if (i >= 0) WebRoutes._stack.removeAt(i);
    WebRoutes._top();
  }
}
