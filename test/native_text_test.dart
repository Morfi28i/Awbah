// T-50 (phase 2): what Android draws by itself follows the app language.
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sakina/data/l10n.dart';
import 'package:sakina/data/native_text.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final kotlinKeys = <String>{
    for (final f in Directory(
      'android/app/src/main/kotlin/app/sakina/app',
    ).listSync().whereType<File>().where((f) => f.path.endsWith('.kt')))
      for (final m in RegExp(
        r'NativeText\.t\([^,]+,\s*"([^"$]+)(\$\w+)?"',
      ).allMatches(f.readAsStringSync()))
        m.group(2) == null ? m.group(1)! : '${m.group(1)}*',
  };

  test('every word Kotlin asks for is published by Dart', () {
    L10n.sync(const Locale('ar'));
    final keys = NativeText.table().keys.toSet();
    expect(kotlinKeys, isNotEmpty);
    for (final k in kotlinKeys) {
      if (k.endsWith('*')) {
        final prefix = k.substring(0, k.length - 1);
        expect(
          keys.where((x) => x.startsWith(prefix)),
          hasLength(5),
          reason: k,
        );
      } else {
        expect(keys, contains(k), reason: k);
      }
    }
  });

  test('Arabic stays as it was; other languages get their own words', () async {
    L10n.sync(const Locale('ar'));
    await L10n.load('ar');
    expect(NativeText.table()['now_fajr'], 'حان الآن موعد أذان الفجر');
    expect(NativeText.table()['themeClear'], 'شفاف على الخلفية');

    L10n.sync(const Locale('fr'));
    await L10n.load('fr');
    final fr = NativeText.table();
    expect(fr['now_maghrib'], startsWith('C’est l’heure de'));
    expect(fr['themeClear'], 'Transparent');
    expect(fr['updTitle'], 'Nouvelle mise à jour d’AWBAH');
    for (final e in fr.entries) {
      expect(RegExp(r'[؀-ۿ]').hasMatch(e.value), isFalse, reason: e.key);
    }
    L10n.sync(const Locale('ar'));
    await L10n.load('ar');
  });

  // the 13 home-screen widgets (SakinaWidget.kt): AwbahWidgets.w("key", "عربي") / wt("key", "عربي {0}", …)
  final widgetCalls = <String, String>{
    for (final m in RegExp(r'\bwt?\("([A-Za-z]+)", "([^"]*)"').allMatches(
      File('android/app/src/main/kotlin/app/sakina/app/SakinaWidget.kt')
          .readAsStringSync(),
    ))
      if (RegExp(r'[؀-ۿ]').hasMatch(m.group(2)!)) m.group(1)!: m.group(2)!,
  };
  final ph = RegExp(r'\{\d\}');
  Set<String> slots(String s) => {for (final m in ph.allMatches(s)) m[0]!};

  test('every widget word is published, with the same placeholders', () async {
    expect(widgetCalls.length, greaterThan(70));
    for (final lang in ['ar', 'fr', 'ur', 'bn']) {
      L10n.sync(Locale(lang));
      await L10n.load(lang);
      final w = NativeText.widgets();
      for (final e in widgetCalls.entries) {
        expect(w, contains(e.key), reason: '$lang ${e.key}');
        expect(
          slots(w[e.key]!),
          slots(e.value),
          reason: '$lang ${e.key}: ${w[e.key]}',
        );
      }
      if (lang == 'ar') {
        // Arabic reads exactly what the widget had before (it never even looks the table up)
        for (final e in widgetCalls.entries) {
          expect(w[e.key], e.value, reason: e.key);
        }
      }
      if (lang == 'fr') {
        expect(w['fajr'], 'Fajr');
        expect(w['inHM'], 'dans {0} h {1} min');
        for (final e in w.entries) {
          expect(RegExp(r'[؀-ۿ]').hasMatch(e.value), isFalse, reason: e.key);
        }
      }
    }
    L10n.sync(const Locale('ar'));
    await L10n.load('ar');
  });

  test('the watch gets every word it asks for, Arabic unchanged', () async {
    final calls = <String, String>{
      for (final f in Directory(
        'android/wear/src/main/kotlin/app/sakina/app',
      ).listSync().whereType<File>().where((f) => f.path.endsWith('.kt')))
        for (final m in RegExp(
          r'Tx\.wt?\("([A-Za-z]+)", "([^"]*)"',
        ).allMatches(f.readAsStringSync()))
          m.group(1)!: m.group(2)!,
    };
    expect(calls.length, greaterThan(25));
    for (final lang in ['ar', 'fr', 'fa']) {
      L10n.sync(Locale(lang));
      await L10n.load(lang);
      final w = NativeText.wear();
      expect((w['days'] as List).length, 7);
      expect((w['months'] as List).length, 12);
      for (final e in calls.entries) {
        expect(w, contains(e.key), reason: '$lang ${e.key}');
        expect(
          slots(w[e.key] as String),
          slots(e.value),
          reason: '$lang ${e.key}',
        );
        if (lang == 'ar') expect(w[e.key], e.value, reason: e.key);
      }
      if (lang == 'fr') {
        expect(w['turnLeft'], 'Tournez à gauche');
        expect((w['days'] as List).first, 'Lundi');
      }
    }
    L10n.sync(const Locale('ar'));
    await L10n.load('ar');
  });
}
