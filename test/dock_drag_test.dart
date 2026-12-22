import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sakina/widgets/mihrab_dock.dart';

/// T-74: the dock's orb can be dragged between tabs like liquid glass.
void main() {
  const tabs = [
    ('book', 'القرآن'),
    ('shield', 'الأذكار'),
    ('search', 'اسأل'),
    ('sun', 'اليوم'),
    ('grid', 'المزيد'),
  ];

  Future<List<int>> pump(WidgetTester t, TextDirection dir) async {
    final taps = <int>[];
    var current = 3;
    await t.pumpWidget(
      MaterialApp(
        home: Directionality(
          textDirection: dir,
          child: StatefulBuilder(
            builder: (c, set) => Scaffold(
              body: Align(
                alignment: Alignment.bottomCenter,
                child: SizedBox(
                  width: 400,
                  child: MihrabDock(
                    tabs: tabs,
                    current: current,
                    onTap: (i) {
                      taps.add(i);
                      set(() => current = i);
                    },
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    return taps;
  }

  testWidgets('dragging the orb lands on the nearest tab (LTR)', (t) async {
    final taps = await pump(t, TextDirection.ltr);
    final dock = find.byType(MihrabDock);
    final c = t.getCenter(dock);
    // slot width = (400 - 52) / 5 ≈ 69.6; drag ~1.3 slots to the right
    final g = await t.startGesture(Offset(c.dx, c.dy + 20));
    for (var k = 0; k < 9; k++) {
      await g.moveBy(const Offset(10, 0));
      await t.pump(const Duration(milliseconds: 40));
    }
    await t.pump(const Duration(milliseconds: 300));
    await g.up();
    await t.pumpAndSettle();
    // visual order: [0,1,3,2,4] → one slot right of Today is index 2
    expect(taps, [2]);
  });

  testWidgets('RTL: dragging left moves forward in the visual order', (t) async {
    final taps = await pump(t, TextDirection.rtl);
    final c = t.getCenter(find.byType(MihrabDock));
    final g = await t.startGesture(Offset(c.dx, c.dy + 20));
    for (var k = 0; k < 9; k++) {
      await g.moveBy(const Offset(-10, 0));
      await t.pump(const Duration(milliseconds: 40));
    }
    await t.pump(const Duration(milliseconds: 300));
    await g.up();
    await t.pumpAndSettle();
    expect(taps, [2]);
  });

  testWidgets('a short drag snaps back and a tap still works', (t) async {
    final taps = await pump(t, TextDirection.ltr);
    final c = t.getCenter(find.byType(MihrabDock));
    final g = await t.startGesture(Offset(c.dx, c.dy + 20));
    await g.moveBy(const Offset(20, 0));
    await t.pump(const Duration(milliseconds: 400));
    await g.up();
    await t.pumpAndSettle();
    expect(taps, isEmpty);
    await t.tap(find.text('القرآن'));
    await t.pumpAndSettle();
    expect(taps, [0]);
  });
}
