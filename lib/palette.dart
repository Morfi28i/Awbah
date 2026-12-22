import 'dart:ui' show Color;

/// T-74: AWBAH's one palette. Every colour in the app is one of these steps
/// (or one of them with less opacity); `test/blueprint_gates_test.dart` fails
/// on any other. Only pictures keep their own colours: the living sky, the
/// little sky tiles, the reading papers and Google's badge.
///
/// Three quiet families, dark to light:
///   night (surfaces) · smoke (cool greys) · sage (the identity).
abstract final class Tone {
  // --- night: surfaces of the dark theme, ink of the light one ---
  static const black = Color(0xFF000000);
  static const night = Color(0xFF06070B);
  static const obsidian = Color(0xFF0E1015);
  static const coal = Color(0xFF161A1E);
  static const slab = Color(0xFF1F252A);
  static const charcoal = Color(0xFF363946);

  // --- smoke: lines and quiet words ---
  static const slate = Color(0xFF4A4E60);
  static const smoke = Color(0xFF696773);
  static const ash = Color(0xFF9FA8AB);

  // --- sage: the identity ---
  static const pine = Color(0xFF314545);
  static const sageDeep = Color(0xFF4F6666);
  static const sageDim = Color(0xFF687C7C);
  static const sage = Color(0xFF819595);
  static const sageLight = Color(0xFF9EB0B0);
  static const mist = Color(0xFFAEC0C0);
  static const dew = Color(0xFFC8D6D6);

  // --- pearl: surfaces of the light theme, words of the dark one ---
  static const frost = Color(0xFFDFE9E9);
  static const shell = Color(0xFFEDF3F3);
  static const pearl = Color(0xFFF2F5F5);
  static const porcelain = Color(0xFFF8FBFB);
  static const white = Color(0xFFFFFFFF);

  // --- icons in lists: the same families, a little fuller so they part ---
  static const iconSage = Color(0xFF5F8383);
  static const iconTeal = Color(0xFF4A7072);
  static const iconPlum = Color(0xFF756E86);
  static const iconInk = Color(0xFF4F5878);
  static const iconMist = Color(0xFF5D7E92);
  static const iconMoss = Color(0xFF58765F);

  // --- the only two that speak up ---
  static const danger = Color(0xFFFF8A8A);
  static const dangerDeep = Color(0xFFC62828);

  static const all = [
    black, night, obsidian, coal, slab, charcoal, //
    slate, smoke, ash, //
    pine, sageDeep, sageDim, sage, sageLight, mist, dew, //
    frost, shell, pearl, porcelain, white, danger, dangerDeep, //
    iconSage, iconTeal, iconPlum, iconInk, iconMist, iconMoss,
  ];
}
