import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sakina/data/l10n.dart';
import 'package:sakina/data/settings.dart';
import 'package:sakina/screens/onboarding.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets(
    'WelcomeLocal offers optional Google sign-in and continues locally with optional name',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      await Settings.I.load();
      Settings.I.appLocale = 'ar';
      L10n.sync(const Locale('ar'));
      Settings.I.name = '';
      var done = false;

      await tester.pumpWidget(
        MaterialApp(
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: Scaffold(
              body: Center(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: WelcomeLocal(onDone: () => done = true),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('تسجيل الدخول بحساب Google'), findsOneWidget);
      expect(find.text('اختياري'), findsOneWidget);
      expect(find.text('الدخول بدون حساب Google'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'أحمد');
      await tester.tap(find.text('الدخول بدون حساب Google'));
      await tester.pumpAndSettle();

      expect(done, isTrue);
      expect(Settings.I.name, 'أحمد');

      // Verify English labels and zero overflow on compact 360x640 viewport.
      Settings.I.appLocale = 'en';
      L10n.sync(const Locale('en'));
      await tester.binding.setSurfaceSize(const Size(360, 640));
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: WelcomeLocal(onDone: () {}),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Sign in with Google'), findsOneWidget);
      expect(find.text('Optional'), findsOneWidget);
      expect(find.text('Continue without Google'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
