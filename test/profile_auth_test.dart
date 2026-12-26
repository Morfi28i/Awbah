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

        expect(find.text('تسجيل الدخول بحساب Google'), findsOneWidget);
        expect(find.text('تغيير الاسم'), findsOneWidget);
        expect(find.text('تسجيل الخروج من Google'), findsNothing);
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
        // T-77: everything the account offers, in one place
        for (final t in [
          'تغيير الاسم',
          'تغيير الصورة',
          'حفظ تلقائي',
          'استرجع من Drive',
          'حفظ نسخة على الجهاز',
          'مسح نسختي من Drive',
          'تبديل الحساب',
        ]) {
          expect(find.text(t), findsOneWidget, reason: t);
        }
        // leaving is the last thing on the page, below settings
        expect(
          tester.getTopLeft(find.text('تسجيل الخروج من Google')).dy,
          greaterThan(tester.getTopLeft(find.text('الإعدادات')).dy),
        );
        // signing out asks first, and «cancel» leaves the account alone
        await tester.ensureVisible(find.text('تسجيل الخروج من Google'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('تسجيل الخروج من Google'));
        await tester.pumpAndSettle();
        expect(find.text('تسجيل الخروج من Google؟'), findsOneWidget);
        await tester.tap(find.text('إلغاء'));
        await tester.pumpAndSettle();
        expect(d.linked, isTrue);
        expect(tester.takeException(), isNull);
      } finally {
        debugDefaultTargetPlatformOverride = null;
      }
    },
  );
}
