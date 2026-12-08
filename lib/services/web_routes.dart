import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../data/adhkar.dart';
import '../screens/about.dart';
import '../screens/adhan_voices.dart';
import '../screens/customize.dart';
import '../screens/features.dart';
import '../screens/hisn.dart';
import '../screens/home.dart';
import '../screens/more.dart';
import '../screens/profile.dart';
import '../screens/quran_reader.dart';
import '../screens/settings_screen.dart';

/// Web PWA addresses: every screen shows its own path in the browser
/// (`/quran`, `/adhkar`, `/mushaf/25`, `/quran/2`, `/customize`…), refreshing or
/// sharing a link opens the same place, and the browser back button pops.
///
/// The URL is *replaced* (single-entry history), so the browser back button
/// maps to AWBAH's own back navigation instead of fighting the Navigator.
abstract final class WebRoutes {
  static const tabPaths = ['/', '/quran', '/adhkar', '/qibla', '/more'];

  /// The path the PWA was opened on (read once at startup).
  static final String initialPath = kIsWeb ? _clean(Uri.base.path) : '/';

  static String _clean(String p) {
    final s = p.replaceAll(RegExp(r'/+$'), '');
    return s.isEmpty ? '/' : s;
  }

  static final List<String> _stack = ['/'];
  static int _tab = 0;

  /// Start tab from the address (null when it names no tab).
  static int? get initialTab {
    final first =
        '/${initialPath.split('/').where((e) => e.isNotEmpty).firstOrNull ?? ''}';
    if (first == '/mushaf') return 1;
    final i = tabPaths.indexOf(first == '/' ? '/' : first);
    return i < 0 ? null : i;
  }

  static bool _deepLinkDone = false;

  /// Opens the screen the address points to (once, after Home is shown).
  static void openInitialDeepLink(BuildContext context) {
    if (!kIsWeb || _deepLinkDone) return;
    _deepLinkDone = true;
    final parts = initialPath.split('/').where((e) => e.isNotEmpty).toList();
    if (parts.isEmpty) return;
    Widget? page;
    final n = parts.length > 1 ? int.tryParse(parts[1]) : null;
    switch (parts.first) {
      case 'mushaf':
        page = MushafReader(page: (n ?? 1).clamp(1, 604));
      case 'quran' when n != null && n >= 1 && n <= 114:
        page = SurahReader(n: n);
      case 'adhkar' when n != null && n >= 1 && n <= chapters.length:
        page = AdhkarReader(chapter: chapters[n - 1]);
      case 'tasbih':
        page = const TasbihScreen();
      case 'dua':
        page = const DuaScreen();
      case 'khatma':
        page = const KhatmaScreen();
      case 'deeds':
        page = const DeedsScreen();
      case 'customize':
        page = const CustomizeScreen();
      case 'about':
        page = const AboutScreen();
      case 'profile':
        page = const ProfileScreen();
      case 'adhan-voices':
        page = const AdhanVoicesScreen();
    }
    if (page != null) {
      final p = page;
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => Navigator.of(context).push(MaterialPageRoute(builder: (_) => p)),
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
    DeedsScreen() => '/deeds',
    TravelerScreen() => '/traveler',
    ZakatScreen() => '/zakat',
    SadaqaScreen() => '/sadaqa',
    CustomizeScreen() => '/customize',
    AboutScreen() => '/about',
    ProfileScreen() => '/profile',
    AdhanVoicesScreen() => '/adhan-voices',
    SavedAyatScreen() => '/saved',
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

class _WebRouteObserver extends NavigatorObserver {
  final _paths = <Route<dynamic>, String>{};

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (!kIsWeb || route is! PageRoute) return;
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
    if (!kIsWeb) return;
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
    if (!kIsWeb) return;
    final p = _paths.remove(route);
    if (p == null) return;
    final i = WebRoutes._stack.lastIndexOf(p);
    if (i >= 0) WebRoutes._stack.removeAt(i);
    WebRoutes._top();
  }
}
