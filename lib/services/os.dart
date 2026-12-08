import 'package:flutter/foundation.dart';

/// Web-safe platform checks (dart:io's Platform throws in the browser PWA).
abstract final class OS {
  static bool get web => kIsWeb;
  static bool get android =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
  static bool get ios => !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;
}
