import 'dart:math' as math;
import 'dart:ui' show PlatformDispatcher;

import 'package:material_ui/material_ui.dart';

import '../data/l10n.dart';
import '../data/settings.dart';
import '../services/haptics.dart';
import '../theme.dart';
import 'ico.dart';

/// T-50 / T-74: the app-language sheet. A wide «like the phone» tile on top
/// (it names the language the phone resolves to), then every language as a
/// glass tile in a two-column grid: its own name large, its English name
/// small. The chosen tile is lit and carries AWBAH's 8-point star.
///
/// Picking one applies at once (the sheet redraws in that language so the
/// change is felt), then the sheet closes. The Qur'an text never changes.
Future<void> pickLanguage(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (ctx) => const _LanguageSheet(),
  );
}

/// English names, for the small line under each native name.
const _english = {
  'ar': 'Arabic',
  'en': 'English',
  'fr': 'French',
  'es': 'Spanish',
  'de': 'German',
  'tr': 'Turkish',
  'ru': 'Russian',
  'id': 'Indonesian',
  'ms': 'Malay',
  'ur': 'Urdu',
  'fa': 'Persian',
  'bn': 'Bengali',
  'sw': 'Swahili',
};

String _nativeName(String code) => L10n.languages
    .firstWhere((l) => l.$1 == code, orElse: () => L10n.languages.first)
    .$2;

/// The language «System» gives on this phone, by its own name: the active
/// language while System is chosen, else what the phone would resolve to.
String _systemName() => Settings.I.appLocale == 'system'
    ? _nativeName(L10n.lang)
    : _nativeName(
        L10n.resolve(
          'system',
          PlatformDispatcher.instance.locale,
          preferred: PlatformDispatcher.instance.locales,
        ).languageCode,
      );

/// The current choice as people read it: «زي الجهاز · العربية» or a name.
String currentLanguageLabel() {
  final c = Settings.I.appLocale;
  if (c == 'system') {
    return '${L10n.tr('زي الجهاز', 'System')} ${L10n.sep} ${_systemName()}';
  }
  return _nativeName(c);
}

class _LanguageSheet extends StatefulWidget {
  const _LanguageSheet();
  @override
  State<_LanguageSheet> createState() => _LanguageSheetState();
}

class _LanguageSheetState extends State<_LanguageSheet> {
  bool _closing = false;

  Future<void> _pick(String code) async {
    if (_closing) return; // rapid taps: the first one wins
    Haptics.selectionClick();
    if (Settings.I.appLocale != code) {
      Settings.I.appLocale = code;
      await Settings.I.save();
    }
    _closing = true;
    if (!mounted) return;
    setState(() {});
    await Future<void>.delayed(const Duration(milliseconds: 260));
    if (mounted) Navigator.of(context).maybePop();
  }

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    return ListenableBuilder(
      listenable: Settings.I,
      builder: (context, _) => Sheet(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 20),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: mq.size.height * 0.8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                L10n.tr('لغة أوبة', 'AWBAH’s language'),
                textAlign: TextAlign.center,
                style: SK.t(18, w: FontWeight.w600),
              ),
              const SizedBox(height: 4),
              Text(
                L10n.tr(
                  'القرآن بيفضل بخطّه العربي في كل اللغات.',
                  'The Qur’an stays in its Arabic script in every language.',
                ),
                textAlign: TextAlign.center,
                style: SK.t(12, c: SK.text3),
              ),
              const SizedBox(height: 14),
              Flexible(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _Tile(
                        key: const ValueKey('lang-system'),
                        code: 'system',
                        name: L10n.tr('زي الجهاز', 'Like the phone'),
                        sub: _systemName(),
                        icon: 'translate',
                        on: Settings.I.appLocale == 'system',
                        onTap: () => _pick('system'),
                      ),
                      const SizedBox(height: 10),
                      LayoutBuilder(
                        builder: (context, box) {
                          // two columns; one on very narrow screens / huge text
                          final cols =
                              box.maxWidth < 300 || mq.textScaler.scale(1) > 1.6
                              ? 1
                              : 2;
                          const gap = 8.0;
                          final w = (box.maxWidth - gap * (cols - 1)) / cols;
                          return Wrap(
                            spacing: gap,
                            runSpacing: gap,
                            children: [
                              for (final (code, name) in L10n.languages)
                                SizedBox(
                                  width: w,
                                  child: _Tile(
                                    key: ValueKey('lang-$code'),
                                    code: code,
                                    name: name,
                                    sub: _english[code] ?? code.toUpperCase(),
                                    on: Settings.I.appLocale == code,
                                    onTap: () => _pick(code),
                                  ),
                                ),
                            ],
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({
    super.key,
    required this.code,
    required this.name,
    required this.sub,
    required this.on,
    required this.onTap,
    this.icon,
  });
  final String code, name, sub;
  final bool on;
  final VoidCallback onTap;
  final String? icon;

  @override
  Widget build(BuildContext context) {
    final dark = SK.isDark;
    // each name is set in its own direction, whatever the app's direction
    final rtl = const {'ar', 'ur', 'fa'}.contains(code);
    final lit = SK.lilac;
    return Semantics(
      button: true,
      selected: on,
      label: '$name, $sub',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: ExcludeSemantics(
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 240),
            curve: Curves.easeOutCubic,
            constraints: const BoxConstraints(minHeight: 64),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: on
                    ? [
                        lit.withValues(alpha: dark ? 0.30 : 0.26),
                        lit.withValues(alpha: dark ? 0.12 : 0.10),
                      ]
                    : dark
                    ? [
                        Colors.white.withValues(alpha: 0.06),
                        Colors.white.withValues(alpha: 0.02),
                      ]
                    : [
                        Colors.white.withValues(alpha: 0.94),
                        Colors.white.withValues(alpha: 0.80),
                      ],
              ),
              border: Border.all(
                color: on
                    ? lit.withValues(alpha: 0.75)
                    : (dark
                          ? Colors.white.withValues(alpha: 0.10)
                          : Tone.smoke.withValues(alpha: 0.18)),
                width: on ? 1.2 : 0.8,
              ),
              boxShadow: on
                  ? [
                      BoxShadow(
                        color: lit.withValues(alpha: dark ? 0.28 : 0.18),
                        blurRadius: 18,
                        spreadRadius: -6,
                      ),
                    ]
                  : null,
            ),
            child: Row(
              children: [
                if (icon != null) ...[
                  Ico(icon!, size: 20, color: on ? SK.pearl : SK.text2),
                  const SizedBox(width: 12),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        name,
                        textDirection: icon != null
                            ? null
                            : (rtl ? TextDirection.rtl : TextDirection.ltr),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: SK.t(
                          16,
                          w: on ? FontWeight.w700 : FontWeight.w500,
                          c: SK.pearl,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        sub,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: SK.t(11.5, c: SK.text3),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                AnimatedScale(
                  scale: on ? 1 : 0.6,
                  duration: const Duration(milliseconds: 260),
                  curve: Curves.easeOutBack,
                  child: AnimatedOpacity(
                    opacity: on ? 1 : 0.35,
                    duration: const Duration(milliseconds: 200),
                    child: CustomPaint(
                      size: const Size(18, 18),
                      painter: _Star(on ? lit : SK.text3, filled: on),
                    ),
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

/// AWBAH's 8-point star: two squares, one turned 45°.
class _Star extends CustomPainter {
  _Star(this.color, {required this.filled});
  final Color color;
  final bool filled;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2 * 0.82;
    final p = Path();
    for (var k = 0; k < 16; k++) {
      final a = -math.pi / 2 + k * math.pi / 8;
      final rr = k.isEven ? r : r * 0.62;
      final o = c + Offset(math.cos(a) * rr, math.sin(a) * rr);
      k == 0 ? p.moveTo(o.dx, o.dy) : p.lineTo(o.dx, o.dy);
    }
    p.close();
    canvas.drawPath(
      p,
      Paint()
        ..color = color
        ..style = filled ? PaintingStyle.fill : PaintingStyle.stroke
        ..strokeWidth = 1.1,
    );
  }

  @override
  bool shouldRepaint(_Star old) => old.color != color || old.filled != filled;
}

/// T-74: the language control used on the welcome screen and in Settings —
/// one glass capsule with the current language by name; tap opens the sheet.
class LanguageChip extends StatelessWidget {
  const LanguageChip({super.key, this.onChanged, this.height = 36});
  final VoidCallback? onChanged;
  final double height;

  @override
  Widget build(BuildContext context) {
    final c = Settings.I.appLocale;
    final label = c == 'system' ? _systemName() : _nativeName(c);
    return Semantics(
      button: true,
      label: '${L10n.tr('اللغة', 'Language')}: $label',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () async {
          Haptics.selectionClick();
          await pickLanguage(context);
          onChanged?.call();
        },
        child: ExcludeSemantics(
          child: Glass(
            radius: 999,
            padding: EdgeInsets.symmetric(
              horizontal: 12,
              vertical: (height - 22) / 2,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Ico('translate', size: 15, color: SK.text2),
                const SizedBox(width: 7),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 120),
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: SK.t(12.5, w: FontWeight.w600, c: SK.pearl),
                  ),
                ),
                const SizedBox(width: 4),
                CustomPaint(
                  size: const Size(10, 10),
                  painter: _Chevron(SK.text3),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A small down chevron, drawn (no icon font needed).
class _Chevron extends CustomPainter {
  _Chevron(this.color);
  final Color color;
  @override
  void paint(Canvas canvas, Size s) {
    final p = Path()
      ..moveTo(s.width * 0.15, s.height * 0.35)
      ..lineTo(s.width * 0.5, s.height * 0.7)
      ..lineTo(s.width * 0.85, s.height * 0.35);
    canvas.drawPath(
      p,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_Chevron old) => old.color != color;
}
