import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:shared_preferences/shared_preferences.dart';

import 'web_routes.dart';

/// T-110: AWBAH carries on from where it was left. While it is alive in the
/// background nothing starts again; this covers the phone closing it to free
/// memory: the intro does not play again, and the same screen comes back.
abstract final class Resume {
  static const _at = 'awbah.last.at';
  static const _path = 'awbah.last.path';
  static const _tab = 'awbah.last.tab';

  /// The intro plays again only after AWBAH was left for this long.
  static const introAfter = Duration(hours: 4);

  /// After this long it opens on the start tab instead of the last screen.
  static const placeFor = Duration(hours: 1);

  /// Open at once, with no intro and no chime (read by the splash).
  static bool quick = false;

  /// Called whenever AWBAH leaves the screen.
  static Future<void> remember([DateTime? now]) async {
    final sp = await SharedPreferences.getInstance();
    await sp.setString(_path, WebRoutes.place);
    await sp.setInt(_tab, WebRoutes.currentTab);
    await sp.setInt(_at, (now ?? DateTime.now()).millisecondsSinceEpoch);
  }

  /// Before the first frame. [routed]: a notification or a widget already says
  /// which screen to open.
  static Future<void> restore({required bool routed, DateTime? now}) async {
    quick = routed;
    final sp = await SharedPreferences.getInstance();
    final at = sp.getInt(_at);
    if (at == null) return;
    final away = (now ?? DateTime.now()).difference(
      DateTime.fromMillisecondsSinceEpoch(at),
    );
    if (away.isNegative) return; // the clock was moved
    if (away < introAfter) quick = true;
    // on the web the address already says where
    if (routed || kIsWeb || away >= placeFor) return;
    WebRoutes.resumeAt(sp.getString(_path) ?? '/', sp.getInt(_tab) ?? 0);
  }
}
