import 'package:flutter/rendering.dart';

import 'widgets/living_bg.dart';

import 'dart:ui';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart' show listEquals;

import 'package:material_ui/material_ui.dart';

import 'data/settings.dart';
import 'widgets/motion.dart';
import 'widgets/awbah_transitions.dart';

/// Awbah brand system: **OLED Obsidian, Charcoal Slate & Misty Sage-Teal — iOS 26 Liquid Glass**
/// Dark Palette: `#000000` (Pure Black) · `#363946` (Charcoal Slate) · `#696773` (Smoky Slate) · `#819595` (Misty Sage-Teal)
/// Supports Dark, Light, and System (شبه الجهاز) modes seamlessly.
class SK {
  static bool _dark = true;
  static bool get isDark => _dark;

  /// Called at the root of Awbah whenever the active ThemeMode / platform brightness changes.
  static void sync(Brightness b) => _dark = b == Brightness.dark;

  // --- Core surface & ink palette (adaptive Dark / Light) ---
  static Color get bg =>
      _dark ? const Color(0xFF000000) : const Color(0xFFF3F5F5);
  static Color get plum => _dark
      ? const Color(0xFF363946)
      : const Color(0xFFE5E9E9); // elevated Charcoal Slate surface
  static Color get pearl => _dark
      ? const Color(0xFFF2F5F5)
      : const Color(0xFF101218); // crisp primary text / foreground
  static Color get ink => _dark
      ? const Color(0xFF000000)
      : const Color(0xFFFFFFFF); // text on primary filled buttons
  /// Accent presets from the customization hub: (accent, soft, deep, highlight)
  /// for dark, then light. Sage-Teal `#819595` stays AWBAH's default identity.
  static const _accents = <String, List<int>>{
    'sage': [
      0xFF819595,
      0xFFAEC0C0,
      0xFF5C7070,
      0xFF819595,
      0xFF435B5B,
      0xFF536E6E,
      0xFF314545,
      0xFF4F6666,
    ],
    'emerald': [
      0xFF5FA88A,
      0xFF9CCFB8,
      0xFF3E7A62,
      0xFFC9A86A,
      0xFF2F6B54,
      0xFF3D7D64,
      0xFF1F4E3C,
      0xFF8A6A2E,
    ],
    'sky': [
      0xFF7FA6C9,
      0xFFB3CCE3,
      0xFF51779A,
      0xFF7FA6C9,
      0xFF3A5F80,
      0xFF4A7093,
      0xFF27445F,
      0xFF365A7A,
    ],
    'sand': [
      0xFFC2A27A,
      0xFFDCC6A6,
      0xFF8E7450,
      0xFFC2A27A,
      0xFF7A5F3E,
      0xFF8C704B,
      0xFF5A452B,
      0xFF735838,
    ],
    'mono': [
      0xFFB8BCC4,
      0xFFDADCE1,
      0xFF7E828B,
      0xFFB8BCC4,
      0xFF3F424A,
      0xFF52555E,
      0xFF2A2C32,
      0xFF3F424A,
    ],
  };
  static Color _acc(int i) {
    final p = _accents[Settings.I.accent] ?? _accents['sage']!;
    return Color(p[_dark ? i : i + 4]);
  }

  static Color get lilac => _acc(0); // accent
  static Color get lilacSoft => _acc(1);
  static Color get lilacDeep => _acc(2);
  static Color get candle => _acc(3); // highlight

  /// Live-blur multiplier from the hub's Liquid Glass level (0 = no BackdropFilter).
  /// Perf harness only (T-08): drop card / sheet drop-shadows to measure them.
  static bool debugNoShadows = false;

  /// Perf harness only (T-08): switch single costs off in memory to measure
  /// them on a real phone. Never set by the app itself.
  static bool debugNoSheetClip = false,
      debugNoSheetBlur = false,
      debugNoGlassBlur = false,
      debugNoDockBlur = false,
      // perf harness / AWBAH_NOSKYFROST (dev only): sheets use the old live
      // BackdropFilter instead of the published sky (T-08 P1 A/B)
      debugNoSkyFrost = const bool.fromEnvironment(
        'AWBAH_NOSKYFROST',
      ),
      // AWBAH_NOSHARE (dev only): header takes its own capture, for A/B checks
      debugNoCaptureShare = const bool.fromEnvironment(
        'AWBAH_NOSHARE',
      );

  static double get blurScale => switch (Settings.I.glassLevel) {
    0 => 0.0,
    1 => 0.55,
    _ => 1.0,
  };
  static Color get text2 =>
      _dark ? const Color(0xDEF2F5F5) : const Color(0xE0101218);
  static Color get text3 => _dark
      ? const Color(0xFF9C9AA6)
      : const Color(
          0xFF55535F,
        ); // Smoky Slate subtext (deeper for daylight contrast)
  static Color get sep =>
      _dark ? const Color(0x3D696773) : const Color(0x26696773);

  // Semantic helpers for Liquid Glass surfaces (iOS 26 translucent crystal: 0.22–0.36 Dark, 0.55–0.74 Light)
  static Color get sheetTop =>
      _dark ? const Color(0x4D343949) : const Color(0xA8FFFFFF);
  static Color get sheetBottom =>
      _dark ? const Color(0x5C0B0D14) : const Color(0xB8EAF0F0);
  static Color get sheetFill =>
      _dark ? const Color(0x5C0B0D14) : const Color(0xB8EAF0F0);
  static Color get dockBg =>
      _dark ? const Color(0x472B2F3E) : const Color(0xA3FFFFFF);
  static Color get chipTint =>
      _dark ? const Color(0x4D363946) : const Color(0xADFFFFFF);
  static Color get glassTint =>
      _dark ? const Color(0x47404554) : const Color(0xA6FFFFFF);
  static Color get glassBorder =>
      _dark ? const Color(0x99C4D6D6) : const Color(0x7A101218);
  static Color get track =>
      _dark ? const Color(0x47696773) : const Color(0x29696773);
  static Color get surfaceSoft =>
      _dark ? const Color(0x47363946) : const Color(0x94FFFFFF);
  static Color get subtleBorder =>
      _dark ? const Color(0x73AEC4C4) : const Color(0x4D101218);
  static Color get danger =>
      _dark ? const Color(0xFFFF8A8A) : const Color(0xFFC62828);

  // Fonts
  static const ui = 'ThmanyahSans';
  static const dhikr = 'ThmanyahSans';
  static const quran = 'Hafs';
  static const uthman = 'UthmanTN';
  static const kitab = 'Kitab';
  static const qalam = 'Qalam';
  static const naskh = 'Naskh';
  static const amiri = 'AmiriQuran';
  static const plex = 'Plex';

  /// Authentic Mushaf editions selectable by the name of the Mushaf itself.
  static const quranFonts = <(String id, String name, String sampleNote)>[
    (
      'Hafs',
      'مصحف المدينة النبوية',
      'مجمع الملك فهد · الرسم العثماني لرواية حفص',
    ),
    (
      'AmiriQuran',
      'المصحف الأميري (طبعة بولاق)',
      'الطبعة الملكية المصرية الأصيلة بالقاهرة',
    ),
    ('Kitab', 'مصحف نُقَية (مصحف كتاب)', 'تحقيق خطي متقن واضح التشكيل والضبط'),
    (
      'Qalam',
      'نسخ زخرفي',
      'نسخ قرآني انسيابي بتشكيل واضح، بديل لامتدادات السواش',
    ),
    (
      'UthmanTN',
      'مصحف الحرمين الميسّر',
      'خط انسيابي هادئ ومريح للقراءة الطويلة',
    ),
    ('Naskh', 'نسخ نوتو', 'خط نسخي واضح ومناسب لقراءة الآيات'),
    (
      'Shamarly',
      'مصحف الشمرلي',
      'تنزيل خط الصفحة حسب ترتيب المصحف، ٢٣٨ صفحة متاحة حاليًا',
    ),
  ];

  /// Short Mushaf badge label shown in the Qur'an reader header pill.
  static String mushafShortName([String? id]) =>
      switch (id ?? Settings.I.quranFont) {
        'AmiriQuran' => 'المصحف الأميري',
        'Kitab' => 'مصحف نُقَية',
        'Qalam' => 'نسخ زخرفي',
        'UthmanTN' => 'مصحف الحرمين',
        'Naskh' => 'نوتو نسخ',
        'Shamarly' => 'مصحف الشمرلي',
        _ => 'مصحف المدينة',
      };

  /// Qur'an text style honoring the user's selected Mushaf font (`Settings.I.quranFont`).
  static TextStyle q(double size, {Color? c, double h = 2.05, String? font}) {
    final requestedFont = font ?? Settings.I.quranFont;
    final f = requestedFont == 'Shamarly' ? quran : requestedFont;
    return TextStyle(
      fontFamily: f,
      fontFamilyFallback: const [amiri, kitab, qalam, uthman, naskh],
      fontSize: size,
      height: h,
      color: c ?? pearl,
    );
  }

  static ThemeData theme([Brightness brightness = Brightness.dark]) {
    final dark = brightness == Brightness.dark;
    final bgC = dark ? const Color(0xFF000000) : const Color(0xFFF3F5F5);
    final surfC = dark ? const Color(0xFF363946) : const Color(0xFFFFFFFF);
    final fgC = dark ? const Color(0xFFF2F5F5) : const Color(0xFF181A20);
    final priC = dark ? const Color(0xFF819595) : const Color(0xFF435B5B);
    final priDeep = dark ? const Color(0xFF5C7070) : const Color(0xFF314545);
    final secC = dark ? const Color(0xFF819595) : const Color(0xFF4F6666);

    final base = ThemeData(
      brightness: brightness,
      useMaterial3: true,
      fontFamily: ui,
      scaffoldBackgroundColor: bgC,
      colorScheme: dark
          ? ColorScheme.dark(
              primary: priC,
              secondary: secC,
              surface: surfC,
              onSurface: fgC,
            )
          : ColorScheme.light(
              primary: priC,
              secondary: secC,
              surface: surfC,
              onSurface: fgC,
            ),
      splashFactory: InkSparkle.splashFactory,
      snackBarTheme: SnackBarThemeData(
        backgroundColor: dark
            ? const Color(0xFF363946)
            : const Color(0xFFE5E9E9),
        contentTextStyle: TextStyle(
          fontFamily: ui,
          fontFamilyFallback: const [plex],
          fontSize: 13,
          color: fgC,
        ),
        actionTextColor: priC,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(
            color: dark
                ? const Color(0x4DAEC4C4)
                : const Color(0x2E101218),
          ),
        ),
      ),
      // T-26: AWBAH liquid-glass sheet for every pushed page (all platforms)
      pageTransitionsTheme: PageTransitionsTheme(
        builders: {
          for (final p in TargetPlatform.values)
            p: const AwbahGlassTransitionsBuilder(),
        },
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected)
              ? Colors.white
              : (dark ? const Color(0xFFD6E0E0) : const Color(0xFF696773)),
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected)
              ? priDeep
              : (dark ? const Color(0x52696773) : const Color(0x29696773)),
        ),
        trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
      ),
    );
    return base.copyWith(
      textTheme: base.textTheme.apply(
        bodyColor: fgC,
        displayColor: fgC,
        fontFamily: ui,
      ),
    );
  }

  static TextStyle t(
    double size, {
    FontWeight w = FontWeight.w400,
    Color? c,
    double? h,
    double ls = 0,
  }) => TextStyle(
    fontFamily: ui,
    fontFamilyFallback: const [plex],
    fontSize: size,
    fontWeight: w,
    color: c ?? pearl,
    height: h,
    letterSpacing: ls,
  );
}

/// Specular refractive rim & upper-curve sheen painter for iOS 26 Liquid Glass:
/// crisp `1.6px` prismatic outer specular rim (`Colors.white` 0.72 top-left -> `#AEC0C0` -> `#696773` -> `#819595` caustic reflection),
/// `1.1px` top inner crystal lip (`Colors.white` 0.36), and a soft diagonal specular sheen wash across the upper curve.
class LiquidRimPainter extends CustomPainter {
  const LiquidRimPainter({
    required this.radius,
    required this.dark,
    this.accent = false,
    this.border,
  });
  final double radius;
  final bool dark;
  final bool accent;
  final Color? border;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty || size.shortestSide < 4) return;
    final rect = Offset.zero & size;
    final r = radius.clamp(0.0, size.shortestSide / 2);
    final outerRRect = RRect.fromRectAndRadius(
      rect.deflate(0.8),
      Radius.circular((r - 0.8).clamp(0.0, r)),
    );

    // 1. Soft diagonal specular sheen wash across the upper curve + subtle bottom-right caustic glow
    canvas.save();
    canvas.clipRRect(outerRRect);

    final curveDepth = (size.height * 0.48).clamp(10.0, 96.0);
    final upperSheenPath = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width, curveDepth * 0.16)
      ..cubicTo(
        size.width * 0.68,
        curveDepth * 0.24,
        size.width * 0.34,
        curveDepth * 0.68,
        0,
        curveDepth,
      )
      ..close();

    final upperSheenPaint = Paint()
      ..style = PaintingStyle.fill
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: const Alignment(0.55, 0.45),
        colors: dark
            ? [
                Colors.white.withValues(alpha: accent ? 0.17 : 0.13),
                const Color(0xFFAEC0C0).withValues(alpha: accent ? 0.08 : 0.05),
                Colors.transparent,
              ]
            : [
                Colors.white.withValues(alpha: accent ? 0.46 : 0.36),
                Colors.white.withValues(alpha: 0.14),
                Colors.transparent,
              ],
        stops: const [0.0, 0.50, 1.0],
      ).createShader(rect);
    canvas.drawPath(upperSheenPath, upperSheenPaint);

    final causticPaint = Paint()
      ..style = PaintingStyle.fill
      ..shader = RadialGradient(
        center: Alignment.bottomRight,
        radius: 0.85,
        colors: [
          const Color(0xFF819595).withValues(
            alpha: dark ? (accent ? 0.14 : 0.09) : (accent ? 0.12 : 0.07),
          ),
          Colors.transparent,
        ],
      ).createShader(rect);
    canvas.drawRect(rect, causticPaint);
    canvas.restore();

    // 2. Crisp 1.6px prismatic outer specular rim (White 0.72 -> #AEC0C0 -> #696773 -> #819595 caustic reflection)
    final midSlate = border ?? const Color(0xFF696773);
    final outerColors = dark
        ? [
            Colors.white.withValues(alpha: accent ? 0.90 : 0.82),
            const Color(0xFFDCEAEA).withValues(alpha: accent ? 0.64 : 0.52),
            midSlate.withValues(alpha: accent ? 0.44 : 0.36),
            const Color(0xFF819595).withValues(alpha: accent ? 0.72 : 0.58),
          ]
        : [
            Colors.white.withValues(alpha: 0.96),
            const Color(0xFF819595).withValues(alpha: accent ? 0.70 : 0.56),
            (border ?? const Color(0xFF101218)).withValues(
              alpha: accent ? 0.40 : 0.30,
            ),
            const Color(0xFF2A2C36).withValues(alpha: accent ? 0.52 : 0.40),
          ];

    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = accent ? 1.75 : 1.6
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: outerColors,
        stops: const [0.0, 0.32, 0.68, 1.0],
      ).createShader(rect);
    canvas.drawRRect(outerRRect, stroke);

    // 3. 1.1px top inner crystal lip (Colors.white alpha 0.36 in Dark, luminous in Light)
    final inner = RRect.fromRectAndRadius(
      rect.deflate(2.0),
      Radius.circular((r - 2.0).clamp(0.0, r)),
    );
    final sheen = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Colors.white.withValues(alpha: dark ? 0.46 : 0.84),
          Colors.white.withValues(alpha: dark ? 0.08 : 0.22),
          Colors.transparent,
          const Color(0xFFAEC0C0).withValues(alpha: dark ? 0.16 : 0.20),
        ],
        stops: const [0.0, 0.28, 0.72, 1.0],
      ).createShader(rect);
    canvas.drawRRect(inner, sheen);
  }

  @override
  bool shouldRepaint(covariant LiquidRimPainter old) =>
      old.radius != radius ||
      old.dark != dark ||
      old.accent != accent ||
      old.border != border;
}

/// iOS 26 Liquid Glass surface — translucent Charcoal-Slate/Sage crystal (`0.22–0.36`) in Dark,
/// crisp refractive Alabaster crystal (`0.55–0.74`) in Light, with real `BackdropFilter` blur.
class Glass extends StatelessWidget {
  const Glass({
    super.key,
    required this.child,
    this.radius = 24,
    this.padding = EdgeInsets.zero,
    this.tint,
    this.border,
    this.blur = 22,
    this.glow,
  });
  final Widget child;
  final double radius;
  final EdgeInsetsGeometry padding;
  final Color? tint;
  final Color? border;
  final double blur;

  /// Optional soft halo (e.g. the next-prayer card). A static shadow: no ticker,
  /// so it adds no frames — it only re-renders when something else changes.
  final Color? glow;

  @override
  Widget build(BuildContext context) {
    final dark = SK.isDark;
    final t = tint ?? SK.glassTint;
    final body = CustomPaint(
      foregroundPainter: LiquidRimPainter(
        radius: radius,
        dark: dark,
        border: border,
      ),
      child: Container(
        padding: padding,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(radius),
          gradient: tint != null
              ? LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Color.alphaBlend(
                      Colors.white.withValues(alpha: dark ? 0.10 : 0.28),
                      t,
                    ),
                    t,
                  ],
                )
              : (dark
                    ? LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          const Color(0xFF434858).withValues(alpha: 0.35),
                          const Color(0xFF363946).withValues(alpha: 0.25),
                          const Color(0xFF819595).withValues(alpha: 0.22),
                        ],
                        stops: const [0.0, 0.56, 1.0],
                      )
                    : LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          Colors.white.withValues(alpha: 0.72),
                          const Color(0xFFF3F8F8).withValues(alpha: 0.62),
                          const Color(0xFFDFECEC).withValues(alpha: 0.56),
                        ],
                        stops: const [0.0, 0.55, 1.0],
                      )),
        ),
        // Glass surfaces nested inside this card share one backdrop capture
        // (see [BackdropGroup]) instead of each snapshotting the screen.
        child: Material(
          type: MaterialType.transparency,
          child: BackdropGroup(child: child),
        ),
      ),
    );

    // T-08: inside an already-frosted sheet a second live blur is invisible
    // but doubles the GPU work of every frame — keep the tint, skip the blur.
    final b = FrostedAbove.of(context) || SK.debugNoGlassBlur
        ? 0.0
        : blur * SK.blurScale;
    final surface = b > 0
        ? ClipRRect(
            borderRadius: BorderRadius.circular(radius),
            child: BackdropFilter.grouped(
              filter: ImageFilter.blur(sigmaX: b, sigmaY: b),
              child: body,
            ),
          )
        : body;

    return CachedShadow(
      radius: radius,
      shadows: SK.debugNoShadows
          ? const []
          : dark
          ? [
              if (glow != null)
                BoxShadow(
                  color: glow!.withValues(alpha: 0.30),
                  blurRadius: 34,
                  spreadRadius: -6,
                ),
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.38),
                blurRadius: 24,
                offset: const Offset(0, 8),
              ),
              BoxShadow(
                color: const Color(0xFF819595).withValues(alpha: 0.08),
                blurRadius: 16,
                offset: const Offset(0, 2),
              ),
            ]
          : [
              if (glow != null)
                BoxShadow(
                  color: glow!.withValues(alpha: 0.22),
                  blurRadius: 30,
                  spreadRadius: -6,
                ),
              BoxShadow(
                color: const Color(0xFF363946).withValues(alpha: 0.09),
                blurRadius: 22,
                offset: const Offset(0, 8),
              ),
              BoxShadow(
                color: Colors.white.withValues(alpha: 0.68),
                blurRadius: 5,
                offset: const Offset(0, -1),
              ),
            ],
      child: surface,
    );
  }
}

/// Progress ring with a soft Sage glow that grows with progress (tasbih, adhkar,
/// khatma). Purely static: the halo is a shadow painted with the ring, no ticker.
class GlowRing extends StatelessWidget {
  const GlowRing({
    super.key,
    required this.value,
    this.size,
    this.strokeWidth = 5,
  });
  final double value;
  final double? size;
  final double strokeWidth;

  @override
  Widget build(BuildContext context) {
    final v = value.clamp(0.0, 1.0);
    final ring = Container(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        boxShadow: SK.debugNoShadows
            ? null
            : [
                BoxShadow(
                  color: SK.candle.withValues(
                    alpha: (SK.isDark ? 0.10 : 0.06) + 0.26 * v,
                  ),
                  blurRadius: 18 + 16 * v,
                  spreadRadius: -2,
                ),
              ],
      ),
      child: CircularProgressIndicator(
        value: v,
        strokeWidth: strokeWidth,
        color: SK.candle,
        backgroundColor: SK.track,
        strokeCap: StrokeCap.round,
      ),
    );
    return size == null
        ? SizedBox.expand(child: ring)
        : SizedBox(width: size, height: size, child: ring);
  }
}

/// Highlighted Misty Sage-Teal `#819595` Liquid Glass capsule / lens.
class LilacGlass extends StatelessWidget {
  const LilacGlass({
    super.key,
    required this.child,
    this.radius = 22,
    this.padding = EdgeInsets.zero,
    this.blur = 20,
  });
  final Widget child;
  final double radius;
  final EdgeInsetsGeometry padding;
  final double blur;

  @override
  Widget build(BuildContext context) {
    final dark = SK.isDark;
    final core = CustomPaint(
      foregroundPainter: LiquidRimPainter(
        radius: radius,
        dark: dark,
        accent: true,
      ),
      child: Container(
        padding: padding,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(radius),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: dark
                ? [
                    const Color(0xFFAEC0C0).withValues(alpha: 0.36),
                    const Color(0xFF819595).withValues(alpha: 0.27),
                    const Color(0xFF363946).withValues(alpha: 0.23),
                  ]
                : [
                    Colors.white.withValues(alpha: 0.74),
                    const Color(0xFFDCE9E9).withValues(alpha: 0.63),
                    const Color(0xFFC8DCDC).withValues(alpha: 0.56),
                  ],
            stops: const [0.0, 0.52, 1.0],
          ),
        ),
        child: BackdropGroup(child: child),
      ),
    );
    // T-08: inside an already-frosted sheet a second live blur is invisible
    // but doubles the GPU work of every frame — keep the tint, skip the blur.
    final b = FrostedAbove.of(context) || SK.debugNoGlassBlur
        ? 0.0
        : blur * SK.blurScale;
    final clipped = b > 0
        ? ClipRRect(
            borderRadius: BorderRadius.circular(radius),
            child: BackdropFilter.grouped(
              filter: ImageFilter.blur(sigmaX: b, sigmaY: b),
              child: core,
            ),
          )
        : core;
    return CachedShadow(
      radius: radius,
      shadows: SK.debugNoShadows
          ? const []
          : [
              BoxShadow(
                color: const Color(0xFF819595)
                    .withValues(alpha: dark ? 0.22 : 0.16),
                blurRadius: 18,
                offset: const Offset(0, 6),
              ),
            ],
      child: clipped,
    );
  }
}

/// Bottom sheet surface with frosted iOS 26 Liquid Glass backdrop blur, specular rim, and `#819595` grabber.
/// Marks a subtree that already sits on a live-blurred surface (the sheet).
class FrostedAbove extends InheritedWidget {
  const FrostedAbove({super.key, required this.frosted, required super.child});
  final bool frosted;

  static bool of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<FrostedAbove>()?.frosted ??
      false;

  @override
  bool updateShouldNotify(FrostedAbove old) => old.frosted != frosted;
}

/// The sheet's live frost, applied only to the band of the sheet that sits
/// over the sky's detailed part (stars, Moon / Sun, hill crest). Below
/// [LivingBackground.frostLimitY] the backdrop is a smooth gradient whose blur
/// is itself, so skipping it there changes no pixel but saves most of the
/// GPU blur work on every frame (T-08: Redmi 9 / Mali-G52 measured ~25 ms).
class _BandBackdrop extends SingleChildRenderObjectWidget {
  const _BandBackdrop({
    required this.sigma,
    this.backdropKey,
    this.frost,
    this.bandOnly = true,
    super.child,
  });
  final double sigma;
  final BackdropKey? backdropKey;
  final SkyFrostSource? frost;
  final bool bandOnly;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderBandBackdrop(sigma)
        ..backdropKey = backdropKey
        ..frost = frost
        ..bandOnly = bandOnly;

  @override
  void updateRenderObject(BuildContext context, _RenderBandBackdrop r) => r
    ..sigma = sigma
    ..backdropKey = backdropKey
    ..frost = frost
    ..bandOnly = bandOnly;
}

class _RenderBandBackdrop extends RenderProxyBox {
  _RenderBandBackdrop(this._sigma);
  double _sigma;
  bool _bandOnly = true;
  set bandOnly(bool v) {
    if (v == _bandOnly) return;
    _bandOnly = v;
    markNeedsPaint();
  }

  /// Shared with the page header's glass pills while the sheet is far below
  /// them (see TabPage): one screen capture serves both.
  BackdropKey? backdropKey;

  /// T-08 P1: when the sky under the sheet publishes itself, the frost is
  /// that sky drawn blurred (no screen capture). Repaints on every sky frame;
  /// the sheet's content sits in its own RepaintBoundary, so only this one
  /// image draw is redone.
  SkyFrostSource? _frost;
  set frost(SkyFrostSource? v) {
    if (v == _frost) return;
    if (attached) {
      _frost?.removeListener(markNeedsPaint);
      v?.addListener(markNeedsPaint);
    }
    _frost = v;
    markNeedsPaint();
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _frost?.addListener(markNeedsPaint);
  }

  @override
  void detach() {
    _frost?.removeListener(markNeedsPaint);
    super.detach();
  }

  @override
  bool get isRepaintBoundary => true;

  set sigma(double v) {
    if (v == _sigma) return;
    _sigma = v;
    markNeedsPaint();
  }

  @override
  bool get alwaysNeedsCompositing => true;

  @override
  void paint(PaintingContext context, Offset offset) {
    if (_sigma > 0) {
      final top = localToGlobal(Offset.zero).dy;
      final limit = LivingBackground.frostLimitY;
      // no sky measured yet → frost the whole sheet (the old behaviour)
      // AWBAH_FULLFROST (dev only): the old full-sheet blur, for A/B pixel checks
      const full = bool.fromEnvironment('AWBAH_FULLFROST');
      final h = full || !_bandOnly || limit <= 0
          ? size.height
          : (limit - top).clamp(0.0, size.height);
      final f = _frost;
      final img = f != null && !SK.debugNoSkyFrost ? f.blurred(_sigma) : null;
      if (h > 0 && img != null) {
        // the sky lives at the screen's origin; draw its blurred copy there
        final g = localToGlobal(Offset.zero);
        final canvas = context.canvas
          ..save()
          ..clipRect(offset & Size(size.width, h));
        canvas.drawImageRect(
          img,
          Offset.zero & Size(img.width.toDouble(), img.height.toDouble()),
          (offset - g) & f!.size,
          Paint()..filterQuality = FilterQuality.medium,
        );
        canvas.restore();
      } else if (h > 0) {
        context.pushClipRect(
          true,
          offset,
          Rect.fromLTWH(0, 0, size.width, h),
          (ctx, o) => ctx.pushLayer(
            BackdropFilterLayer(
              filter: ImageFilter.blur(sigmaX: _sigma, sigmaY: _sigma),
            )..backdropKey = backdropKey,
            (_, _) {},
            o,
          ),
        );
      }
    }
    if (child != null) context.paintChild(child!, offset);
  }
}

class Sheet extends StatelessWidget {
  const Sheet({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.fromLTRB(16, 6, 16, 120),
    this.backdropKey,
  });
  final Widget child;
  final EdgeInsetsGeometry padding;

  /// Optional screen capture shared with glass above the sheet (TabPage).
  final BackdropKey? backdropKey;

  @override
  Widget build(BuildContext context) {
    final dark = SK.isDark;
    final frost = SkyFrostScope.of(context);
    final isModal = backdropKey == null && frost == null;
    final modalFallback = SK.blurScale == 0;
    // T-26: the sheet's top edge rises into a shallow mihrab crown with an
    // 8-point star at its apex (no rounded card + grab-pill).
    return ClipPath(
      clipper: const _CrownClipper(),
      clipBehavior: SK.debugNoSheetClip ? Clip.none : Clip.antiAlias,
      child: _BandBackdrop(
        sigma: SK.debugNoSheetBlur ? 0 : 26 * SK.blurScale,
        backdropKey: backdropKey,
        frost: frost,
        bandOnly: !isModal,
        child: RepaintBoundary(
          child: FrostedAbove(
            frosted: SK.blurScale > 0,
            child: CustomPaint(
              foregroundPainter: _CrownRimPainter(dark),
              child: Container(
                padding: padding,
                decoration: BoxDecoration(
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(36),
                  ),
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: isModal
                        ? (dark
                              ? [
                                  Color(
                                    0xFF282B36,
                                  ).withValues(alpha: modalFallback ? 0.94 : 0.62),
                                  Color(
                                    0xFF1A1D26,
                                  ).withValues(alpha: modalFallback ? 0.96 : 0.72),
                                  Color(
                                    0xFF0B0D14,
                                  ).withValues(alpha: modalFallback ? 0.98 : 0.80),
                                ]
                              : [
                                  Colors.white.withValues(
                                    alpha: modalFallback ? 0.95 : 0.80,
                                  ),
                                  const Color(
                                    0xFFF3F6F6,
                                  ).withValues(alpha: modalFallback ? 0.96 : 0.78),
                                  const Color(
                                    0xFFE4EBEB,
                                  ).withValues(alpha: modalFallback ? 0.97 : 0.84),
                                ])
                        : (dark
                              ? [
                                  const Color(0xFF363946).withValues(alpha: 0.34),
                                  SK.sheetTop,
                                  SK.sheetBottom,
                                ]
                              : [
                                  Colors.white.withValues(alpha: 0.72),
                                  SK.sheetTop,
                                  SK.sheetBottom,
                                ]),
                    stops: const [0.0, 0.38, 1.0],
                  ),
                  boxShadow: SK.debugNoShadows
                      ? null
                      : dark
                      ? [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.48),
                            blurRadius: 32,
                            offset: const Offset(0, -8),
                          ),
                        ]
                      : [
                          BoxShadow(
                            color: const Color(0xFF363946)
                                .withValues(alpha: 0.10),
                            blurRadius: 30,
                            offset: const Offset(0, -8),
                          ),
                        ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: CustomPaint(
                          size: const Size(9, 9),
                          painter: _CrownStar(SK.candle.withValues(alpha: 0.9)),
                        ),
                      ),
                    ),
                    // sibling glass cards on this sheet share one backdrop capture
                    // and, with equal sigma, a single blur pass.
                    BackdropGroup(child: child),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Reusable iOS 26 Liquid Glass option chip/pill with specular rim, `#819595` active capsule, and tactile spring press.
class LiquidGlassPill extends StatelessWidget {
  const LiquidGlassPill({
    super.key,
    required this.label,
    required this.selected,
    this.onTap,
    this.leading,
    this.padding = const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
    this.fontSize = 12,
    this.accentOutline = false,
  });

  final String label;
  final bool selected;
  final VoidCallback? onTap;
  final Widget? leading;
  final EdgeInsetsGeometry padding;
  final double fontSize;
  final bool accentOutline;

  @override
  Widget build(BuildContext context) {
    final dark = SK.isDark;
    final core = CustomPaint(
      foregroundPainter: LiquidRimPainter(
        radius: 999,
        dark: dark,
        accent: selected || accentOutline,
      ),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        padding: padding,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(999),
          gradient: selected
              ? LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: dark
                      ? [
                          const Color(0xFFA8BABA).withValues(alpha: 0.90),
                          const Color(0xFF819595).withValues(alpha: 0.84),
                          const Color(0xFF687C7C).withValues(alpha: 0.88),
                        ]
                      : [
                          const Color(0xFF5D7676).withValues(alpha: 0.92),
                          const Color(0xFF4F6666).withValues(alpha: 0.88),
                          const Color(0xFF3A4E4E).withValues(alpha: 0.92),
                        ],
                )
              : LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: dark
                      ? [
                          const Color(0xFF434858).withValues(alpha: 0.35),
                          const Color(0xFF363946).withValues(alpha: 0.24),
                        ]
                      : [
                          Colors.white.withValues(alpha: 0.72),
                          const Color(0xFFE6F0F0).withValues(alpha: 0.58),
                        ],
                ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (leading != null) ...[leading!, const SizedBox(width: 5)],
            Text(
              label,
              style: SK.t(
                fontSize,
                w: selected || accentOutline
                    ? FontWeight.w600
                    : FontWeight.w400,
                c: selected
                    ? SK.ink
                    : (accentOutline ? SK.lilacSoft : SK.pearl),
              ),
            ),
          ],
        ),
      ),
    );
    final pill = Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(999),
        boxShadow: selected
            ? [
                BoxShadow(
                  color: const Color(0xFF819595)
                      .withValues(alpha: dark ? 0.32 : 0.26),
                  blurRadius: 14,
                  offset: const Offset(0, 4),
                ),
              ]
            : [
                if (!dark)
                  BoxShadow(
                    color: const Color(0xFF363946).withValues(alpha: 0.06),
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  ),
              ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(999),
        child: BackdropFilter.grouped(
          enabled: SK.blurScale > 0 && !SK.debugNoGlassBlur,
          filter: ImageFilter.blur(
            sigmaX: 18 * SK.blurScale,
            sigmaY: 18 * SK.blurScale,
          ),
          child: core,
        ),
      ),
    );
    return onTap == null
        ? pill
        : PressScale(scale: 0.94, onTap: onTap, child: pill);
  }
}

/// Reusable iOS 26 interactive draggable & sliding Liquid Glass segmented control.
/// Supports both tap-to-glide spring physics AND live horizontal finger/mouse dragging.
class LiquidGlassSegment extends StatefulWidget {
  const LiquidGlassSegment({
    super.key,
    required this.labels,
    required this.selected,
    required this.onChanged,
    this.height = 38,
    this.radius = 16,
    this.fontSize = 12.5,
  });

  final List<String> labels;
  final int selected;
  final ValueChanged<int> onChanged;
  final double height;
  final double radius;
  final double fontSize;

  @override
  State<LiquidGlassSegment> createState() => _LiquidGlassSegmentState();
}

class _LiquidGlassSegmentState extends State<LiquidGlassSegment> {
  double? _dragStart;
  bool _dragging = false;

  @override
  Widget build(BuildContext context) {
    final dark = SK.isDark;
    final count = widget.labels.length;
    final idx = widget.selected.clamp(0, count - 1);
    final isRtl = Directionality.of(context) == TextDirection.rtl;

    return Glass(
      radius: widget.radius,
      blur: 22,
      tint: dark
          ? const Color(0xFF363946).withValues(alpha: 0.26)
          : Colors.white.withValues(alpha: 0.60),
      padding: const EdgeInsets.all(3.5),
      child: LayoutBuilder(
        builder: (context, cons) {
          final segW = cons.maxWidth / count;
          final maxStart = (cons.maxWidth - segW).clamp(0.0, cons.maxWidth);
          final pos = _dragStart ?? (segW * idx);
          final previewIdx = (pos / segW).round().clamp(0, count - 1);

          void finishDrag() {
            if (!_dragging) return;
            final target = ((_dragStart ?? segW * idx) / segW).round().clamp(
              0,
              count - 1,
            );
            setState(() {
              _dragging = false;
              _dragStart = null;
            });
            if (target != idx) widget.onChanged(target);
          }

          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onHorizontalDragStart: (d) {
              final raw = isRtl
                  ? cons.maxWidth - d.localPosition.dx
                  : d.localPosition.dx;
              setState(() {
                _dragging = true;
                _dragStart = (raw - segW / 2).clamp(0.0, maxStart);
              });
            },
            onHorizontalDragUpdate: (d) {
              final delta = isRtl ? -d.delta.dx : d.delta.dx;
              setState(() {
                _dragStart = ((_dragStart ?? segW * idx) + delta).clamp(
                  0.0,
                  maxStart,
                );
              });
            },
            onHorizontalDragEnd: (_) => finishDrag(),
            onHorizontalDragCancel: finishDrag,
            child: SizedBox(
              height: widget.height,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  AnimatedPositionedDirectional(
                    duration: _dragging
                        ? Duration.zero
                        : const Duration(milliseconds: 300),
                    curve: Curves.easeOutCubic,
                    start: pos,
                    top: 0,
                    bottom: 0,
                    width: segW,
                    child: AnimatedScale(
                      scale: _dragging ? 1.045 : 1.0,
                      duration: const Duration(milliseconds: 180),
                      curve: Curves.easeOutCubic,
                      child: CustomPaint(
                        foregroundPainter: LiquidRimPainter(
                          radius: widget.radius - 3,
                          dark: dark,
                          accent: true,
                        ),
                        child: Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(
                              widget.radius - 3,
                            ),
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: dark
                                  ? [
                                      const Color(0xFF9EB0B0),
                                      const Color(0xFF819595),
                                      const Color(0xFF687C7C),
                                    ]
                                  : [
                                      const Color(0xFF5D7676),
                                      const Color(0xFF4F6666),
                                      const Color(0xFF3A4E4E),
                                    ],
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: const Color(0xFF819595).withValues(
                                  alpha: _dragging
                                      ? 0.45
                                      : (dark ? 0.30 : 0.24),
                                ),
                                blurRadius: _dragging ? 18 : 12,
                                offset: const Offset(0, 3),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  Row(
                    children: [
                      for (var i = 0; i < count; i++)
                        Expanded(
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () => widget.onChanged(i),
                            child: Center(
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 4,
                                ),
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                    widget.labels[i],
                                    style: SK.t(
                                      widget.fontSize,
                                      w: previewIdx == i
                                          ? FontWeight.w600
                                          : FontWeight.w400,
                                      c: previewIdx == i ? SK.ink : SK.pearl,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Reusable iOS 26 Liquid Glass container for grouped option rows & lists with refractive separators.
class LiquidGlassOptionGroup extends StatelessWidget {
  const LiquidGlassOptionGroup({
    super.key,
    required this.children,
    this.radius = 22,
    this.blur = 22,
    this.padding = const EdgeInsets.symmetric(horizontal: 14),
  });

  final List<Widget> children;
  final double radius;
  final double blur;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) => Glass(
    radius: radius,
    blur: blur,
    padding: padding,
    child: Column(
      children: [
        for (var i = 0; i < children.length; i++)
          Container(
            decoration: BoxDecoration(
              border: i < children.length - 1
                  ? Border(bottom: BorderSide(color: SK.sep))
                  : null,
            ),
            child: children[i],
          ),
      ],
    ),
  );
}

class PearlButton extends StatelessWidget {
  const PearlButton(
    this.label, {
    super.key,
    required this.onTap,
    this.height = 54,
  });
  final String label;
  final VoidCallback? onTap;
  final double height;

  @override
  Widget build(BuildContext context) {
    final dark = SK.isDark;
    return PressScale(
      scale: 0.965,
      onTap: onTap,
      child: Opacity(
        opacity: onTap == null ? 0.52 : 1.0,
        child: Container(
          height: height,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: dark
                  ? [
                      const Color(0xFF9EB0B0),
                      const Color(0xFF819595),
                      const Color(0xFF687C7C),
                    ]
                  : [
                      const Color(0xFF5D7676),
                      const Color(0xFF4F6666),
                      const Color(0xFF3A4E4E),
                    ],
            ),
            border: Border.all(
              color: Colors.white.withValues(alpha: dark ? 0.38 : 0.32),
              width: 1,
            ),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF819595)
                    .withValues(alpha: dark ? 0.32 : 0.26),
                blurRadius: 18,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Text(
            label,
            style: SK.t(15.5, w: FontWeight.w600, c: SK.ink),
          ),
        ),
      ),
    );
  }
}

class GlassButton extends StatelessWidget {
  const GlassButton(
    this.label, {
    super.key,
    required this.onTap,
    this.height = 52,
  });
  final String label;
  final VoidCallback? onTap;
  final double height;

  @override
  Widget build(BuildContext context) => PressScale(
    scale: 0.968,
    onTap: onTap,
    child: Opacity(
      opacity: onTap == null ? 0.48 : 1.0,
      child: Glass(
        radius: 999,
        child: SizedBox(
          height: height,
          child: Center(
            child: Text(label, style: SK.t(15, w: FontWeight.w500)),
          ),
        ),
      ),
    ),
  );
}

/// T-26: Sheet silhouette — rounded shoulders, then a shallow pointed crown.
Path _crownPath(Size z) {
  const r = 30.0, h = 16.0;
  final w = z.width, c = w / 2;
  return Path()
    ..moveTo(0, z.height)
    ..lineTo(0, h + r)
    ..quadraticBezierTo(0, h, r, h)
    ..lineTo(c - 120, h)
    ..cubicTo(c - 60, h, c - 18, h - 4, c, 0)
    ..cubicTo(c + 18, h - 4, c + 60, h, c + 120, h)
    ..lineTo(w - r, h)
    ..quadraticBezierTo(w, h, w, h + r)
    ..lineTo(w, z.height)
    ..close();
}

class _CrownClipper extends CustomClipper<Path> {
  const _CrownClipper();
  @override
  Path getClip(Size size) => _crownPath(size);
  @override
  bool shouldReclip(_CrownClipper oldClipper) => false;
}

/// Specular rim along the crown edge (bright at the apex, fading outward).
class _CrownRimPainter extends CustomPainter {
  _CrownRimPainter(this.dark);
  final bool dark;
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromLTWH(0, 0, size.width, 60);
    final edge = Path()
      ..moveTo(0, 46)
      ..quadraticBezierTo(0, 16, 30, 16)
      ..lineTo(size.width / 2 - 120, 16)
      ..cubicTo(
        size.width / 2 - 60,
        16,
        size.width / 2 - 18,
        12,
        size.width / 2,
        0.6,
      )
      ..cubicTo(
        size.width / 2 + 18,
        12,
        size.width / 2 + 60,
        16,
        size.width / 2 + 120,
        16,
      )
      ..lineTo(size.width - 30, 16)
      ..quadraticBezierTo(size.width, 16, size.width, 46);
    canvas.drawPath(
      edge,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..shader = LinearGradient(
          colors: dark
              ? const [Color(0x33AEC0C0), Color(0xCCF2F5F5), Color(0x33AEC0C0)]
              : const [Color(0x66AEC0C0), Color(0xFFFFFFFF), Color(0x66AEC0C0)],
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(_CrownRimPainter old) => old.dark != dark;
}

class _CrownStar extends CustomPainter {
  _CrownStar(this.color);
  final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final p = Paint()..color = color;
    for (final a in [0.0, 0.7853981633974483]) {
      canvas.save();
      canvas.translate(c.dx, c.dy);
      canvas.rotate(a);
      canvas.drawRect(
        Rect.fromCenter(
          center: Offset.zero,
          width: size.width * 0.7,
          height: size.width * 0.7,
        ),
        p,
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_CrownStar old) => old.color != color;
}

/// T-08 (P0 smoothness, zero look change): paints exactly the same rounded
/// box shadows a `BoxDecoration` would (same rrect, offset, spread and blur
/// sigma), but rasterises them ONCE into a device-resolution image that is
/// reused on every later frame. On Mali-class GPUs the per-frame Gaussian
/// shadow passes cost ~10 ms of raster time while scrolling; a cached texture
/// is a single cheap draw. Images are keyed by size / radius / shadows / DPR
/// and kept in a small LRU.
class CachedShadow extends StatelessWidget {
  const CachedShadow({
    super.key,
    required this.radius,
    required this.shadows,
    required this.child,
  });
  final double radius;
  final List<BoxShadow> shadows;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (shadows.isEmpty) return child;
    return CustomPaint(
      painter: _CachedShadowPainter(
        radius,
        shadows,
        MediaQuery.devicePixelRatioOf(context),
      ),
      child: child,
    );
  }
}

class _CachedShadowPainter extends CustomPainter {
  _CachedShadowPainter(this.radius, this.shadows, this.dpr);
  final double radius;
  final List<BoxShadow> shadows;
  final double dpr;

  static final _cache = <String, (ui.Image, double)>{};
  static const _maxEntries = 32;

  /// How far the blurred shadows reach outside the box (logical px).
  double get _margin {
    var m = 0.0;
    for (final s in shadows) {
      final reach =
          s.blurSigma * 3 + s.spreadRadius.abs() + s.offset.distance + 2;
      if (reach > m) m = reach;
    }
    return m.ceilToDouble();
  }

  void _paintShadows(Canvas c, Size size) {
    final rect = Offset.zero & size;
    final br = BorderRadius.circular(radius);
    for (final s in shadows) {
      c.drawRRect(
        br.toRRect(rect.shift(s.offset).inflate(s.spreadRadius)),
        s.toPaint(),
      );
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final m = _margin;
    final key = StringBuffer()
      ..write('${size.width.toStringAsFixed(1)}x')
      ..write('${size.height.toStringAsFixed(1)}r$radius@$dpr');
    for (final s in shadows) {
      key.write(
        '|${s.color.toARGB32()},${s.blurRadius},'
        '${s.spreadRadius},${s.offset.dx},${s.offset.dy}',
      );
    }
    final k = key.toString();
    (ui.Image, double)? hit = _cache.remove(k);
    if (hit == null) {
      final w = ((size.width + 2 * m) * dpr).ceil();
      final h = ((size.height + 2 * m) * dpr).ceil();
      // Huge surfaces (> ~4 MP) would cost too much memory: draw live.
      if (w * h > 4000000) {
        _paintShadows(canvas, size);
        return;
      }
      final rec = PictureRecorder();
      final c = Canvas(rec)
        ..scale(dpr)
        ..translate(m, m);
      _paintShadows(c, size);
      final pic = rec.endRecording();
      hit = (pic.toImageSync(w, h), m);
      pic.dispose();
      if (_cache.length >= _maxEntries) {
        final oldest = _cache.keys.first;
        _cache.remove(oldest)!.$1.dispose();
      }
    }
    final entry = hit;
    _cache[k] = entry; // most recently used goes last
    final (img, mm) = entry;
    canvas.drawImageRect(
      img,
      Offset.zero & Size(img.width.toDouble(), img.height.toDouble()),
      Rect.fromLTWH(-mm, -mm, img.width / dpr, img.height / dpr),
      Paint()..filterQuality = FilterQuality.low,
    );
  }

  @override
  bool shouldRepaint(_CachedShadowPainter old) =>
      old.radius != radius ||
      old.dpr != dpr ||
      !listEquals(old.shadows, shadows);
}
