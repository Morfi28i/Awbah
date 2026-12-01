import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sakina/data/settings.dart';
import 'package:sakina/screens/onboarding.dart';
import 'package:sakina/services/location.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('manual city picker shows cities and persists a selection', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await Settings.I.load();

    City? chosen;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () async {
                chosen = await pickCity(context);
                if (chosen != null) await Loc.setCity(chosen!);
              },
              child: const Text('Choose city'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Choose city'));
    await tester.pumpAndSettle();
    expect(find.text('اختار مدينتك'), findsOneWidget);
    expect(find.text('القاهرة'), findsOneWidget);

    await tester.tap(find.text('القاهرة'));
    await tester.pumpAndSettle();

    expect(chosen?.name, 'القاهرة');
    expect(Settings.I.city, 'القاهرة');
    expect(Settings.I.lat, cities.first.lat);
    expect(Settings.I.lng, cities.first.lng);
    expect(Settings.I.manualLocation, isTrue);
  });
}
