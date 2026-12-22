import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sakina/data/l10n.dart';
import 'package:sakina/data/settings.dart';
import 'package:sakina/screens/profile.dart';
import 'package:sakina/services/drive_backup.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets(
    'ProfileScreen renders real Google Sign-In UI unlinked and linked on Android',
    (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      try {
        SharedPreferences.setMockInitialValues({'drive.linked': false});
        await Settings.I.load();
        Settings.I
          ..appLocale = 'ar'
          ..name = 'أحمد';
        L10n.sync(const Locale('ar'));

        final d = DriveBackup.I
          ..linked = false
          ..accountEmail = null
          ..accountName = null
          ..lastSync = null
          ..error = null;

        await tester.binding.setSurfaceSize(const Size(360, 780));
        await tester.pumpWidget(
          const MaterialApp(
            home: Directionality(
              textDirection: TextDirection.rtl,
              child: ProfileScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('حساب Google والمزامنة'), findsWidgets);
        expect(find.text('تسجيل الدخول بحساب Google'), findsOneWidget);
        expect(find.text('اختياري'), findsOneWidget);
        // the sign-in button is on the first screen, no scrolling needed
        expect(
          tester.getBottomLeft(find.text('تسجيل الدخول بحساب Google')).dy,
          lessThan(780),
        );
        expect(tester.takeException(), isNull);

        d
          ..linked = true
          ..accountName = 'Ahmed Mostafa'
          ..accountEmail = 'morfi.private@gmail.com'
          ..lastSync = DateTime(2026, 12, 8, 12, 30);
        // Re-pump ProfileScreen with a fresh key to verify the signed-in UI.
        await tester.pumpWidget(
          MaterialApp(
            home: Directionality(
              textDirection: TextDirection.rtl,
              child: ProfileScreen(key: UniqueKey()),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Ahmed Mostafa'), findsOneWidget);
        expect(find.text('morfi.private@gmail.com'), findsOneWidget);
        expect(find.text('متصل ✓'), findsOneWidget);
        expect(find.text('مزامنة وحفظ الآن'), findsOneWidget);
        expect(find.text('تسجيل الخروج من Google'), findsOneWidget);
        expect(tester.takeException(), isNull);
      } finally {
        debugDefaultTargetPlatformOverride = null;
      }
    },
  );
}
