import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sakina/data/l10n.dart';
import 'package:sakina/data/settings.dart';
import 'package:sakina/screens/customize.dart';
import 'package:shared_preferences/shared_preferences.dart';

// T-46: the salawat reminder is tunable from the Customize hub, and it writes
// the same Settings the Alerts screen uses.
void main() {
  testWidgets('Customize hub shows and changes the salawat reminder', (
    tester,
  ) async {
    // The living sky's painter needs a real clock/size; only layout matters here.
    final errors = <String>[];
    final prev = FlutterError.onError;
    FlutterError.onError = (d) => errors.add(d.exceptionAsString());
    addTearDown(() => FlutterError.onError = prev);
    SharedPreferences.setMockInitialValues({});
    await Settings.I.load();
    Settings.I.appLocale = 'ar';
    L10n.sync(const Locale('ar'));
    await tester.binding.setSurfaceSize(const Size(420, 900));
    await tester.pumpWidget(
      const MaterialApp(
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: CustomizeScreen(),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));

    final title = find.text('الصلاة على النبي ﷺ');
    await tester.scrollUntilVisible(
      title,
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(title, findsOneWidget);

    // T-67: the Khushoo section has its own «صامت»; the salawat one comes first
    final silent = find.text('صامت').first;
    await tester.scrollUntilVisible(
      silent,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(silent);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(silent);
    await tester.pump(const Duration(milliseconds: 300));
    expect(Settings.I.salawatSound, 'silent');

    await tester.ensureVisible(find.text('مقفول').first);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('مقفول').first);
    await tester.pump(const Duration(milliseconds: 300));
    expect(Settings.I.salawatEvery, 0);
    expect(errors.where((e) => e.contains('overflowed')), isEmpty);
  });
}
