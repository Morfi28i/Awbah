import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'ico.dart';
import '../data/dhikr_kind.dart';
import '../data/l10n.dart';
import '../data/prayer.dart';
import '../data/settings.dart';
import '../data/short_adhkar.dart';
import '../services/khushoo.dart';
import '../services/os.dart';
import '../services/web_notify.dart';
import '../theme.dart';

/// In-app floating «نسمة ذكر» capsule controller for iOS & Web (parity with Android's SideDhikr.kt).
class SideDhikrOverlay extends ChangeNotifier {
  SideDhikrOverlay._();
  static final I = SideDhikrOverlay._();

  ShortDhikr? current;
  bool visible = false;
  int _cursor = 0;
  Timer? _intervalTimer;
  Timer? _hideTimer;

  static int _readMs(String text) {
    final letters = text.runes
        .where((r) => !(r >= 0x064B && r <= 0x065F) && r != 0x0670)
        .length;
    final words = text.trim().split(RegExp(r'\s+')).length;
    return (1800 + letters * 80 + words * 120).clamp(3000, 12000);
  }

  /// Arms or cancels the periodic in-app capsule timer based on Settings.
  void sync() {
    _intervalTimer?.cancel();
    _intervalTimer = null;
    if (OS.android) return;
    final s = Settings.I;
    final every = s.effectiveDhikrEvery;
    if (!s.dhikrFloat || every <= 0) return;
    _intervalTimer = Timer.periodic(
      Duration(minutes: every),
      (_) => showNext(),
    );
  }

  /// Displays the next capsule immediately (used by «جرّب دلوقتي» on iOS/Web).
  void previewNow() => showNext(bypassQuiet: true);

  void showNext({bool bypassQuiet = false}) {
    final s = Settings.I;
    if (!bypassQuiet) {
      if (KhushooMode.I.active) return;
      if (!s.dhikrFloat || s.effectiveDhikrEvery <= 0) return;
      final now = DateTime.now();
      final nowMin = now.hour * 60 + now.minute;
      final fajr = PrayerEngine.forDate(now, s).times[Prayer.fajr];
      final fromMin = fajr == null ? 330 : fajr.hour * 60 + fajr.minute + 30;
      final toMin = s.quietFrom >= 24 * 60 ? 24 * 60 - 1 : s.quietFrom;
      if (nowMin < fromMin || nowMin >= toMin) return;
    }
    final list = sideAdhkarFor(DateTime.now(), adjust: s.hijriAdjust);
    if (list.isEmpty) return;
    final item = list[_cursor % list.length];
    _cursor = (_cursor + 1) % list.length;

    // Web: while AWBAH isn't the page in front (another app, another tab,
    // screen off), the capsule becomes a quiet system notification so it
    // still reaches the phone, not only the web page.
    if (OS.web && WebNotify.pageHidden) {
      WebNotify.show(item.ar, item.sideLine, 'dhikr', silent: true);
      return;
    }

    _hideTimer?.cancel();
    current = item;
    visible = true;
    notifyListeners();

    final stayMs = s.sideSecs > 0
        ? s.sideSecs.clamp(3, 30) * 1000
        : _readMs('${item.ar} ${item.sideLine}');
    _hideTimer = Timer(Duration(milliseconds: stayMs), dismiss);
  }

  void dismiss() {
    _hideTimer?.cancel();
    _hideTimer = null;
    if (!visible && current == null) return;
    visible = false;
    notifyListeners();
    Timer(const Duration(milliseconds: 280), () {
      if (!visible) {
        current = null;
        notifyListeners();
      }
    });
  }
}

/// Hosts the sliding «نسمة ذكر» capsule inside the app viewport on iOS & Web.
class SideDhikrHost extends StatelessWidget {
  const SideDhikrHost({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: SideDhikrOverlay.I,
      builder: (context, _) {
        final ctrl = SideDhikrOverlay.I;
        final item = ctrl.current;
        if (item == null) return child;
        final s = Settings.I;
        final left = s.sideLeft;
        final font = s.sideFont == 'ThmanyahSans' ? SK.ui : s.sideFont;
        // T-66: «حسنه الألباني» (the footnote's words) before the virtue/meaning line
        final meta = [
          item.isnadWord,
          item.sideLine.trim(),
        ].where((x) => x.isNotEmpty).join(L10n.sep);
        final metaRtl = item.meaning == null ? L10n.isRtl : item.meaning!.rtl;
        final maxW = MediaQuery.sizeOf(context).width * 0.68;
        final topFrac = s.sidePos.clamp(0.08, 0.80);

        return Stack(
          fit: StackFit.expand,
          children: [
            child,
            Positioned(
              top: MediaQuery.sizeOf(context).height * topFrac,
              left: left ? 0 : null,
              right: left ? null : 0,
              child: SafeArea(
                bottom: false,
                child: AnimatedSlide(
                  offset: ctrl.visible
                      ? Offset.zero
                      : Offset(left ? -1.1 : 1.1, 0),
                  duration: const Duration(milliseconds: 340),
                  curve: Curves.easeOutCubic,
                  child: AnimatedOpacity(
                    opacity: ctrl.visible ? s.sideOpacity.clamp(0.6, 1.0) : 0.0,
                    duration: const Duration(milliseconds: 240),
                    child: Semantics(
                      button: true,
                      child: GestureDetector(
                        onTap: ctrl.dismiss,
                        child: ConstrainedBox(
                          constraints: BoxConstraints(maxWidth: maxW),
                          child: Material(
                            color: Colors.transparent,
                            child: Container(
                              padding: const EdgeInsets.fromLTRB(14, 9, 14, 9),
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: [
                                    Color(0xFC0E1015),
                                    Color(0xFE06070B),
                                    Tone.black,
                                  ],
                                ),
                                border: Border.all(
                                  color: const Color(0x80AEC0C0),
                                  width: 1,
                                ),
                                borderRadius: left
                                    ? const BorderRadius.horizontal(
                                        right: Radius.circular(22),
                                      )
                                    : const BorderRadius.horizontal(
                                        left: Radius.circular(22),
                                      ),
                                boxShadow: const [
                                  BoxShadow(
                                    color: Color(0x66000000),
                                    blurRadius: 18,
                                    offset: Offset(0, 6),
                                  ),
                                ],
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                textDirection: TextDirection.rtl,
                                children: [
                                  // T-62: the kind (Qur'an / dua / dhikr /
                                  // hadith) as a small glyph in place of the
                                  // old diamond — no extra line in the capsule
                                  Ico(
                                    kindOf(item.ar, source: item.src).icon,
                                    size: 13,
                                    color: Tone.mist,
                                  ),
                                  const SizedBox(width: 8),
                                  Flexible(
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      textDirection: TextDirection.rtl,
                                      children: [
                                        Text(
                                          item.ar,
                                          textDirection: TextDirection.rtl,
                                          maxLines: s.sideLines.clamp(1, 4),
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontFamily: font,
                                            fontFamilyFallback: const [SK.plex],
                                            fontSize: s.sideSize.clamp(
                                              12.0,
                                              22.0,
                                            ),
                                            height: 1.28,
                                            color: Tone.pearl,
                                          ),
                                        ),
                                        if (meta.isNotEmpty) ...[
                                          const SizedBox(height: 3),
                                          Text(
                                            meta,
                                            // T-50: the meaning (or, in Arabic, the virtue) in the app language
                                            textDirection: metaRtl
                                                ? TextDirection.rtl
                                                : TextDirection.ltr,
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontFamily: font,
                                              fontFamilyFallback: const [
                                                SK.plex,
                                              ],
                                              fontSize: (s.sideSize * 0.74)
                                                  .clamp(10.5, 14.0),
                                              height: 1.2,
                                              color: const Color(0xB8AEC0C0),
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
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
