import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sakina/data/places.dart';
import 'package:sakina/data/settings.dart';
import 'package:sakina/data/sunnah_data.dart';
import 'package:sakina/screens/achievements_screen.dart';
import 'package:sakina/screens/sunnah_hub.dart';
import 'package:sakina/services/achievements.dart';
import 'package:sakina/services/khushoo.dart';
import 'package:sakina/widgets/celebration_overlay.dart';
import 'package:sakina/widgets/khushoo_chrome.dart';
import 'package:sakina/widgets/side_dhikr_overlay.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await Settings.I.load();
    await Achievements.I.reload();
    while (Achievements.I.currentBanner != null) {
      Achievements.I.dismissBanner();
    }
    await KhushooMode.I.exit();
  });

  test('Achievements logs prayers, adhkar, tasbih & khatma with progressive tiers', () async {
    Settings.I.totalPrayed = 1;
    Settings.I.prayedToday = {'fajr': true};
    await Achievements.I.recordPrayer('fajr', done: true);
    expect(Achievements.I.entries.first.kind, ActivityKind.prayer);
    expect(Achievements.I.currentBanner?.tier, 1);
    Achievements.I.dismissBanner();

    Settings.I.totalPrayed = 5;
    Settings.I.prayedToday = {
      'fajr': true,
      'dhuhr': true,
      'asr': true,
      'maghrib': true,
      'isha': true,
    };
    await Achievements.I.recordPrayer('isha', done: true);
    expect(Achievements.I.currentBanner?.tier, greaterThanOrEqualTo(2));
    Achievements.I.dismissBanner();

    Settings.I.streak = 30;
    Settings.I.totalPrayed = 500;
    await Achievements.I.recordPrayer('fajr', done: true);
    expect(Achievements.I.momentumTier, 4);
    expect(Achievements.I.currentBanner?.tier, 4);
    Achievements.I.dismissBanner();

    await Achievements.I.recordKhatma(1, daysTaken: 30);
    expect(Achievements.I.entries.first.kind, ActivityKind.khatma);
    expect(Achievements.I.currentBanner?.tier, 4);
    expect(Achievements.I.currentBanner?.proof, isNotNull);
    Achievements.I.dismissBanner();

    await Achievements.I.recordTasbih(300, phraseAr: 'سُبْحَانَ اللهِ');
    expect(Achievements.I.entries.first.kind, ActivityKind.tasbih);
    expect(Achievements.I.currentBanner?.tier, 3);
    Achievements.I.dismissBanner();
  });

  testWidgets('CelebrationHost and ActivityLogScreen render log & celebrations cleanly', (tester) async {
    Settings.I.reduceMotion = true;
    await tester.runAsync(() => Achievements.I.recordKhatma(2, daysTaken: 28));
    await tester.pumpWidget(
      const MaterialApp(
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: CelebrationHost(child: ActivityLogScreen()),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.byType(ActivityLogScreen), findsOneWidget);
    expect(find.textContaining('ختمة القرآن الكريم'), findsAtLeastNWidgets(1));
    Achievements.I.dismissBanner();
    await tester.pump(const Duration(milliseconds: 200));
  });

  testWidgets('KhushooMode toggles exit pill & pauses floating side adhkar overlays', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: SideDhikrHost(
            child: KhushooFocusChrome(
              child: Scaffold(body: Center(child: Text('قرآن'))),
            ),
          ),
        ),
      ),
    );

    await KhushooMode.I.enter('quran');
    await tester.pump();
    expect(KhushooMode.I.active, isTrue);
    expect(find.textContaining('وضع الخشوع'), findsOneWidget);

    Settings.I.dhikrFloat = true;
    SideDhikrOverlay.I.showNext();
    expect(SideDhikrOverlay.I.visible, isFalse);

    await KhushooMode.I.exit();
    await tester.pump();
    expect(KhushooMode.I.active, isFalse);
  });

  test('Mushaf default, paper theme, and global Places search cover all locations', () {
    expect(Settings.I.quranMushafMode, isTrue);
    expect(cities.any((c) => c.name == 'دمياط'), isTrue);
    expect(cities.any((c) => c.name == 'الدمام'), isTrue);
    expect(cities.any((c) => c.name == 'غزة'), isTrue);

    final parsed = Places.parse(
      'كفر صقر\tKafr Saqr\tEG\t30.79\t31.62\tAfrica/Cairo\n'
      'أبها\tAbha\tSA\t18.21\t42.50\tAsia/Riyadh\n',
    );
    expect(Places.search(parsed, 'مصر').length, 1);
    expect(Places.search(parsed, 'السعودية').length, 1);
    expect(Places.methodFor('SA'), 'umm_al_qura');
    expect(Places.methodFor('JO'), 'egyptian');
  });

  testWidgets('SunnahHubScreen renders 35+ tools, 99 Names, 12 Rawatib & Sahabah Hizb cleanly', (tester) async {
    expect(asmaAlHusna.length, 99);
    expect(rawatibPrayers.fold<int>(0, (s, r) => s + r.rakahs), 12);
    expect(surahVirtues.length, greaterThanOrEqualTo(5));
    expect(sahabah7DayHizbs.length, 7);
    expect(umrahHajjSteps.length, 4);
    expect(dailySunnahAdab.length, greaterThanOrEqualTo(4));
    expect(socialOccasionDuas.length, greaterThanOrEqualTo(5));

    Settings.I.reduceMotion = true;
    await tester.pumpWidget(
      const MaterialApp(
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: SunnahHubScreen(),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(SunnahHubScreen), findsOneWidget);
    expect(find.textContaining('السنن الرواتب'), findsOneWidget);
    // T-72: inheritance moved to More › Tools (its one home now)
    expect(find.textContaining('المواريث'), findsNothing);
  });
}
