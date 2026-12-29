import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sakina/screens/widgets_gallery.dart';

/// T-84 / T-85: the launcher's picker and the gallery inside AWBAH show the
/// same picture of each widget, at the smallest size it can really take.
void main() {
  final cells = WidgetsGalleryScreen.cells;
  String xml(String id) => File(
    'android/app/src/main/res/xml/${id == 'next' ? 'sakina_widget' : 'widget_$id'}_info.xml',
  ).readAsStringSync();

  test('every widget is listed once, with the cells its XML asks for', () {
    expect(cells.keys.toSet(), {
      for (final it in WidgetsGalleryScreen.items) it.$1,
    });
    for (final MapEntry(key: id, value: (w, h)) in cells.entries) {
      final x = xml(id);
      expect(x, contains('android:targetCellWidth="$w"'), reason: id);
      expect(x, contains('android:targetCellHeight="$h"'), reason: id);
      int dp(String k) =>
          int.parse(RegExp('android:$k="(\\d+)dp"').firstMatch(x)![1]!);
      // it lands at its smallest: nothing in the launcher can shrink it further
      expect(dp('minWidth'), dp('minResizeWidth'), reason: id);
      expect(dp('minHeight'), dp('minResizeHeight'), reason: id);
    }
  });

  test('both places use the same picture', () {
    for (final id in cells.keys) {
      expect(
        File('assets/widgets/$id.png').readAsBytesSync(),
        File('android/app/src/main/res/drawable-nodpi/widget_preview_$id.png')
            .readAsBytesSync(),
        reason: id,
      );
    }
  });

  testWidgets('fits a narrow phone and explains a widget on tap', (
    tester,
  ) async {
    final errors = <String>[];
    final prev = FlutterError.onError;
    FlutterError.onError = (d) => errors.add(d.exceptionAsString());
    await tester.binding.setSurfaceSize(const Size(320, 1600));
    await tester.pumpWidget(
      const MaterialApp(
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: WidgetsGalleryScreen(),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 800));
    await tester.tap(find.text('السبحة'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('عدّاد من الشاشة الرئيسية'), findsOneWidget);
    FlutterError.onError = prev;
    expect(errors.where((e) => e.contains('overflowed')), isEmpty);
  });
}
