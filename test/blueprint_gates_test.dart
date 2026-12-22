// T-56: gates from the engineering blueprint that a test can hold for good.
//  • Protected source: the Mushaf text ships byte for byte as it was released.
//  • WCAG contrast: text tokens read clearly on the app background, in Dark
//    and Light, for every accent preset.
//  • Separator: no «·» beside Arabic-Indic digits (it reads like «٠»).

import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sakina/data/l10n.dart';
import 'package:sakina/data/settings.dart';
import 'package:sakina/theme.dart';

double _lum(Color c) {
  double ch(double v) =>
      v <= 0.03928 ? v / 12.92 : pow((v + 0.055) / 1.055, 2.4).toDouble();
  return 0.2126 * ch(c.r) + 0.7152 * ch(c.g) + 0.0722 * ch(c.b);
}

Color _over(Color fg, Color bg) => Color.alphaBlend(fg, bg);

double contrast(Color fg, Color bg) {
  final a = _lum(_over(fg, bg)) + 0.05, b = _lum(bg) + 0.05;
  return max(a, b) / min(a, b);
}

void main() {
  test('the Mushaf text is the released text, byte for byte', () {
    final bytes = File('assets/quran/quran.json').readAsBytesSync();
    expect(
      sha256.convert(bytes).toString(),
      '5dc0ac608b63f356e2b00df1d439ab42a7c2c226a2c1e0a14688e81131fcbd83',
      reason:
          'assets/quran/quran.json is protected: never edit, translate '
          'or reformat it',
    );
    final surahs = jsonDecode(utf8.decode(bytes)) as List;
    expect(surahs.length, 114);
    expect(
      surahs.fold<int>(0, (n, s) => n + ((s as Map)['v'] as List).length),
      6236,
    );
  });

  test('no translation table carries Qur\'an text as a value', () {
    final quran = (jsonDecode(
      File('assets/quran/quran.json').readAsStringSync(),
    ) as List).expand((s) => ((s as Map)['v'] as List).cast<String>()).toSet();
    for (final f in Directory('assets/l10n').listSync().whereType<File>()) {
      final table = (jsonDecode(f.readAsStringSync()) as Map)
          .cast<String, dynamic>();
      for (final e in table.entries) {
        expect(quran.contains(e.key), isFalse, reason: '${f.path}: ${e.key}');
      }
    }
  });

  for (final dark in [true, false]) {
    test(
      'text tokens meet WCAG on the background (${dark ? 'Dark' : 'Light'})',
      () {
        SK.sync(dark ? Brightness.dark : Brightness.light);
        // body text: AA 4.5:1
        for (final (name, c) in [
          ('pearl', SK.pearl),
          ('text2', SK.text2),
          ('text3', SK.text3),
          ('danger', SK.danger),
        ]) {
          expect(contrast(c, SK.bg), greaterThanOrEqualTo(4.5), reason: name);
        }
        // accents are UI marks and large/bold labels: AA 3:1, every preset
        for (final a in const ['sage', 'emerald', 'sky', 'sand', 'mono']) {
          Settings.I.accent = a;
          for (final (name, c) in [
            ('lilac', SK.lilac),
            ('candle', SK.candle),
          ]) {
            expect(
              contrast(c, SK.bg),
              greaterThanOrEqualTo(3.0),
              reason: '$a $name',
            );
          }
        }
        Settings.I.accent = 'sage';
      },
    );
  }

  test('Arabic lists separate with «،», not «·» beside digits', () {
    L10n.lang = 'ar';
    expect(L10n.sep, '، ');
    final digit = RegExp('[٠-٩] · | · [٠-٩]');
    final offenders = <String>[];
    for (final f in Directory('lib').listSync(recursive: true)) {
      if (f is! File || !f.path.endsWith('.dart')) continue;
      final lines = f.readAsLinesSync();
      for (var i = 0; i < lines.length; i++) {
        final line = lines[i].trimLeft();
        if (line.startsWith('//')) continue; // notes that explain the trap
        if (digit.hasMatch(line)) offenders.add('${f.path}:${i + 1}');
      }
    }
    expect(offenders, isEmpty);
  });

  // T-74: one palette. A new colour goes in lib/palette.dart first.
  test('every colour in the app is a step of the palette', () {
    int rgb(Color c) => c.toARGB32() & 0xFFFFFF;
    final known = {for (final t in Tone.all) rgb(t)};
    // pictures and brand marks keep their own colours
    const pictures = {
      'palette.dart', 'living_bg.dart', 'sky_tile.dart', 'google_badge.dart', //
      'logo.dart', 'splash.dart',
    };
    // the reading papers (sepia, green) and the accent swatches in Customize
    const own = {
      'reader_bars.dart', 'customize.dart', 'deeds.dart', //
    };
    final bad = <String>[];
    for (final f in Directory('lib').listSync(recursive: true)) {
      if (f is! File || !f.path.endsWith('.dart')) continue;
      final name = f.uri.pathSegments.last;
      if (pictures.contains(name) || own.contains(name)) continue;
      for (final m in RegExp(
        r'Color\(0x[0-9A-Fa-f]{2}([0-9A-Fa-f]{6})\)',
      ).allMatches(f.readAsStringSync())) {
        if (!known.contains(int.parse(m[1]!, radix: 16))) {
          bad.add('$name ${m[0]}');
        }
      }
    }
    expect(bad, isEmpty);
  });
}
