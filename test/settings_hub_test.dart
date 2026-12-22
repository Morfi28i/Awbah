import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sakina/data/adhkar_search.dart' show foldSearch;
import 'package:sakina/data/l10n.dart';
import 'package:sakina/data/settings.dart';
import 'package:sakina/screens/settings_hub.dart';
import 'package:shared_preferences/shared_preferences.dart';

// T-72 (2): one settings screen with four groups and a search.
void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await Settings.I.load();
    Settings.I.appLocale = 'ar';
    L10n.sync(const Locale('ar'));
  });

  List<SettingEntry> find_(String q) {
    final f = foldSearch(q).toLowerCase();
    return settingEntries().where((e) => e.matches(f)).toList();
  }

  test('every setting belongs to a group and opens something', () {
    final all = settingEntries();
    expect(all.length, greaterThanOrEqualTo(15));
    for (final e in all) {
      expect(e.group, inInclusiveRange(0, 4), reason: e.en);
      // the three on this screen (theme, language, share) have no page
      if (e.open == null) {
        expect(['Theme', 'Language', 'Share AWBAH'], contains(e.en));
      } else {
        expect(e.open!(), isA<Widget>(), reason: e.en);
      }
    }
    // every group shows at least one row
    for (var g = 0; g < 5; g++) {
      expect(all.where((e) => e.group == g && e.row), isNotEmpty);
    }
    // no two entries share a title
    expect(all.map((e) => e.en).toSet().length, all.length);
  });

  test(
    'search finds settings by Arabic without diacritics, and by English',
    () {
      expect(find_('الاذان').map((e) => e.en), contains('Prayer alerts'));
      expect(find_('أَذان').map((e) => e.en), contains('Adhan sound'));
      expect(
        find_('الخط').map((e) => e.en),
        contains('Look, Khushoo & typography'),
      );
      expect(find_('نسمة').map((e) => e.en), contains('Dhikr through the day'));
      expect(find_('بيتا').map((e) => e.en), contains('App audio & updates'));
      expect(find_('drive').map((e) => e.en), contains('Account & backup'));
      expect(
        find_('FONT').map((e) => e.en),
        contains('Look, Khushoo & typography'),
      );
      expect(find_('زززز'), isEmpty);
    },
  );

  test('old addresses still open, and /settings is new', () {
    final routes = File('lib/services/web_routes.dart').readAsStringSync();
    for (final p in [
      "'/settings'",
      "'/settings/alerts'",
      "'/settings/calculation'",
      "'/settings/location'",
      "'/customize'",
      "'/profile'",
      "'/about'",
      "'/adhan-voices'",
    ]) {
      expect(routes, contains(p));
    }
  });

  testWidgets(
    'the screen shows its five groups, searches, and says when nothing matches',
    (tester) async {
      final errors = <String>[];
      final prev = FlutterError.onError;
      FlutterError.onError = (d) => errors.add(d.exceptionAsString());
      addTearDown(() => FlutterError.onError = prev);
      await tester.binding.setSurfaceSize(const Size(420, 900));
      await tester.pumpWidget(
        const MaterialApp(
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: SettingsHub(),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.text('الإعدادات'), findsOneWidget);
      for (final g in ['حسابك', 'الصلاة', 'التذكيرات', 'الشكل', 'التطبيق']) {
        await tester.scrollUntilVisible(
          find.text(g),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text(g), findsOneWidget);
      }

      // theme switch writes the same setting More uses
      await tester.scrollUntilVisible(
        find.text('فاتح'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -250));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(find.text('فاتح'));
      await tester.pump(const Duration(milliseconds: 300));
      expect(Settings.I.themeMode, 'light');

      await tester.scrollUntilVisible(
        find.byType(TextField),
        -300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.enterText(find.byType(TextField), 'علو');
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('علو الأذان'), findsOneWidget);
      expect(find.text('التذكيرات'), findsNothing);

      await tester.enterText(find.byType(TextField), 'زززز');
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.textContaining('مفيش إعداد بالاسم ده'), findsOneWidget);
      expect(errors.where((e) => e.contains('overflowed')), isEmpty);
    },
  );
}
