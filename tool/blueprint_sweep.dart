// T-105 / T-106: opens every screen of AWBAH the way a real person might have
// it — a small phone, large text, sideways, Arabic and English — and reports:
//   OVERFLOW  anything that throws or doesn't fit
//   NOLABEL   a button a screen reader can't name
//   PLAIN     something to press that is read out as plain text
//   SPLIT     a button that a screen reader can read but not press
//   TWICE     a name a screen reader says two times (report only)
//   SMALL     a button under 40 px (report only)
//   ARABIC    Arabic left on screen while the app is in English (report only)
//
// The whole sweep (about two minutes):
//   OUT=/tmp/sweep.txt flutter test tool/blueprint_sweep.dart
// test/screens_gate_test.dart runs the short one with the normal tests.
import 'dart:io';
import 'dart:ui' show CheckedState, Tristate;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sakina/data/l10n.dart';
import 'package:sakina/data/settings.dart';
import 'package:sakina/screens/home.dart';
import 'package:sakina/screens/onboarding.dart';
import 'package:sakina/services/web_routes.dart';
import 'package:sakina/theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

typedef Frame = ({double w, double h, double text});

const small = (w: 320.0, h: 640.0, text: 1.0);
const phone = (w: 360.0, h: 740.0, text: 1.0);
const bigText = (w: 360.0, h: 740.0, text: 1.6);
const sideways = (w: 740.0, h: 360.0, text: 1.0);

const _paths = [
  '/mushaf/25', '/quran/2', '/adhkar/1', '/tasbih', '/dua', '/khatma', //
  '/saved', '/hifz', '/hifz/quiz', '/hifz/words', '/surah-virtues', '/radio',
  '/ruqyah', '/calm', '/asma', '/occasion-duas', '/deeds',
  '/record/achievements', '/record/reflection', '/qada', '/sunnah', '/monthly',
  '/traveler', '/zakat', '/sadaqa', '/inheritance', '/umrah', '/guides',
  '/widgets', '/watch-faces', '/customize', '/settings', '/settings/alerts',
  '/settings/calculation', '/settings/location', '/qibla', '/about', '/profile',
  '/adhan-voices',
];

const _channels = [
  'dev.fluttercommunity.plus/sensors/method',
  'dev.fluttercommunity.plus/sensors/accelerometer',
  'hemanthraj/flutter_compass',
  'awbah/files',
  'awbah/adhan',
  'awbah/wear',
  'xyz.luan/audioplayers',
  'xyz.luan/audioplayers.global',
  'xyz.luan/audioplayers.global/events',
  'plugins.flutter.io/path_provider',
];

const _fonts = {
  'Plex': ['IBMPlexSansArabic-Regular.ttf', 'IBMPlexSansArabic-SemiBold.ttf'],
  'ThmanyahSans': ['ThmanyahSans-Regular.otf', 'ThmanyahSans-Bold.otf'],
  'Naskh': ['NotoNaskhArabic.ttf'],
  'Hafs': ['UthmanicHafs1Ver18.ttf'],
};

void main() => sweep(frames: const [phone, small, bigText, sideways]);

void sweep({
  required List<Frame> frames,
  List<String> langs = const ['ar', 'en'],
}) {
  final path = Platform.environment['OUT'];
  final out = path == null ? null : File(path).openSync(mode: FileMode.write);
  if (out != null) tearDownAll(out.closeSync);

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    // ignore: invalid_use_of_visible_for_testing_member
    SharedPreferences.setMockInitialValues({});
    await Settings.I.load();
    Settings.I
      ..onboarded = true
      ..city = 'القاهرة'
      ..lat = 30.04
      ..lng = 31.23;
    for (final c in _channels) {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
            MethodChannel(c),
            (_) async => c.endsWith('path_provider') ? '/tmp' : null,
          );
    }
    for (final e in _fonts.entries) {
      final l = FontLoader(e.key);
      for (final f in e.value) {
        l.addFont(rootBundle.load('assets/fonts/$f'));
      }
      await l.load();
    }
  });

  final pages = <String, Widget Function()>{
    'welcome': () => const OnboardingFlow(),
    for (var i = 0; i < 5; i++) 'tab$i': () => HomeShell(initial: i),
    for (final p in _paths) p: () => WebRoutes.pageFor(p)!,
  };

  for (final lang in langs) {
    for (final f in frames) {
      for (final e in pages.entries) {
        final name = '$lang ${f.w.toInt()}x${f.h.toInt()} text ${f.text}';
        testWidgets('$name ${e.key}', (t) async {
          final semantics = t.ensureSemantics();
          final seen = <String>{};
          final old = FlutterError.onError;
          FlutterError.onError = (d) {
            final what = d.exceptionAsString().split('\n').first;
            // plugins have no other side in a test
            if (what.startsWith('MissingPluginException')) return;
            final at = RegExp(r'lib/[\w/]+\.dart:\d+')
                .firstMatch(d.toString())
                ?.group(0);
            seen.add('OVERFLOW $what @ ${at ?? '?'}');
          };
          L10n.sync(Locale(lang));
          t.view.physicalSize = Size(f.w, f.h) * 2;
          t.view.devicePixelRatio = 2;
          addTearDown(t.view.reset);
          await t.pumpWidget(
            MaterialApp(
              theme: SK.theme(),
              builder: (c, w) => MediaQuery(
                data: MediaQuery.of(c)
                    .copyWith(textScaler: TextScaler.linear(f.text)),
                child: Directionality(
                  textDirection: lang == 'ar'
                      ? TextDirection.rtl
                      : TextDirection.ltr,
                  child: w!,
                ),
              ),
              home: e.value(),
            ),
          );
          for (var i = 0; i < 4; i++) {
            await t.runAsync(
              () => Future<void>.delayed(const Duration(milliseconds: 40)),
            );
            await t.pump(const Duration(milliseconds: 400));
          }
          void look() {
            _buttons(t, f, seen);
            if (lang == 'en') _arabic(t, seen);
          }

          look();
          final scroll = find.byType(Scrollable);
          for (var k = 0; k < 6 && scroll.evaluate().isNotEmpty; k++) {
            try {
              await t.drag(
                scroll.first,
                const Offset(0, -500),
                warnIfMissed: false,
              );
            } catch (_) {
              break; // off screen: nothing more to scroll
            }
            await t.pump(const Duration(milliseconds: 300));
            look();
          }
          await t.pumpWidget(const SizedBox());
          await t.pump(const Duration(seconds: 8));
          FlutterError.onError = old;
          t.takeException();
          semantics.dispose();
          for (final s in seen) {
            out?.writeStringSync('$name|${e.key}|$s\n');
          }
          expect(
            seen.where(
              (s) => const [
                'OVER',
                'NOLA',
                'SPLI',
                'PLAI',
                'TWIC',
              ].any(s.startsWith),
            ),
            isEmpty,
          );
        });
      }
    }
  }
}

void _buttons(WidgetTester t, Frame f, Set<String> seen) {
  void walk(SemanticsNode n) {
    final d = n.getSemanticsData();
    if (d.flagsCollection.isButton &&
        !d.flagsCollection.isHidden &&
        !d.hasAction(SemanticsAction.tap) &&
        d.flagsCollection.isEnabled != Tristate.isFalse) {
      seen.add('SPLIT "${d.label.replaceAll('\n', ' ')}"');
    }
    final r = n.rect;
    // the reader's page itself takes taps; its text is what is read out
    final page = r.width >= f.w && r.height >= f.h;
    if (!d.flagsCollection.isHidden &&
        !page &&
        d.hasAction(SemanticsAction.tap)) {
      final size = '${r.width.round()}x${r.height.round()}';
      final words = '${d.label}${d.tooltip}${d.value}${d.hint}'.trim();
      if (words.isEmpty) {
        final at = MatrixUtils.transformPoint(
          n.transform ?? Matrix4.identity(),
          Offset.zero,
        );
        seen.add('NOLABEL $size at ${at.dx.round()},${at.dy.round()}');
      } else if (r.width < 40 || r.height < 40) {
        final s = words.replaceAll('\n', ' ');
        seen.add('SMALL $size "${s.length > 30 ? s.substring(0, 30) : s}"');
      }
      final flags = d.flagsCollection;
      if (words.isNotEmpty &&
          !flags.isButton &&
          !flags.isLink &&
          !flags.isTextField &&
          !flags.isSlider &&
          // an ExpansionTile says «Collapsed» / «Expanded» instead
          d.hint != 'Collapsed' &&
          d.hint != 'Expanded' &&
          !flags.isInMutuallyExclusiveGroup &&
          flags.isToggled == Tristate.none &&
          flags.isChecked == CheckedState.none) {
        final s = words.replaceAll('\n', ' ');
        seen.add('PLAIN "${s.length > 40 ? s.substring(0, 40) : s}"');
      }
    }
    final lines = d.label.split('\n');
    if (!d.flagsCollection.isHidden &&
        lines.length > 1 &&
        lines.first.length > 2 &&
        lines.first == lines[1]) {
      seen.add('TWICE "${lines.first}"');
    }
    // a merged row is one button: its parts are already in its own label
    if (n.mergeAllDescendantsIntoThisNode) return;
    n.visitChildren((c) {
      walk(c);
      return true;
    });
  }

  final root =
      t.binding.renderViews.first.owner!.semanticsOwner!.rootSemanticsNode;
  if (root != null) walk(root);
}

final _ar = RegExp('[\u0621-\u064A]{2,}');

void _arabic(WidgetTester t, Set<String> seen) {
  for (final p in t.renderObjectList<RenderParagraph>(find.byType(RichText))) {
    final s = p.text.toPlainText().replaceAll('\n', ' ');
    if (_ar.hasMatch(s)) {
      seen.add('ARABIC ${s.length > 70 ? s.substring(0, 70) : s}');
    }
  }
}
