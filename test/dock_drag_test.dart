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

  testWidgets('RTL: dragging left moves forward in the visual order', (
    t,
  ) async {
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

  testWidgets('two quick taps end on the second tab (T-77)', (t) async {
    final taps = await pump(t, TextDirection.ltr);
    double orb() => t
        .getCenter(
          find.descendant(
            of: find.byType(MihrabDock),
            matching: find.byWidgetPredicate(
              (w) => w is Positioned && w.width == 96,
            ),
          ),
        )
        .dx;
    final rest = orb();
    await t.tap(find.text('اسأل'));
    await t.pump(const Duration(milliseconds: 60));
    await t.tap(find.text('اليوم')); // back before the orb has left for good
    await t.pumpAndSettle();
    expect(taps, [2, 3]);
    expect(orb(), moreOrLessEquals(rest, epsilon: 1));
  });

  testWidgets('the raised half of the orb is the tab, not the page', (t) async {
    final taps = await pump(t, TextDirection.ltr);
    final top = t.getTopLeft(find.byType(MihrabDock)).dy;
    await t.tapAt(Offset(t.getCenter(find.text('اليوم')).dx, top + 10));
    await t.pumpAndSettle();
    expect(taps, [3]);
  });

  testWidgets('the space round the orb: bigger on the way, same at rest', (
    t,
  ) async {
    await pump(t, TextDirection.rtl);
    Rect orb() => t.getRect(
      find.descendant(
        of: find.byType(MihrabDock),
        matching: find.byWidgetPredicate(
          (w) => w is Positioned && w.width == 96,
        ),
      ),
    );
    // clear glassless space straight under the orb, down to the bowl
    double space() {
      final clip = t.widget<ClipPath>(
        find.descendant(
          of: find.byType(MihrabDock),
          matching: find.byType(ClipPath),
        ),
      );
      final dock = t.getRect(find.byType(MihrabDock));
      final path = clip.clipper!.getClip(dock.size);
      final o = orb().center - dock.topLeft;
      var y = o.dy;
      while (!path.contains(Offset(o.dx, y))) {
        y += 0.25;
      }
      return y - o.dy - MihrabDock.orbR;
    }

    final rest = space();
    await t.tap(find.text('المزيد'));
    var most = 0.0, last = orb().center.dx, back = 0.0;
    for (var i = 0; i < 90; i++) {
      await t.pump(const Duration(milliseconds: 8));
      most = most > space() ? most : space();
      final x = orb().center.dx;
      if (x - last > back) back = x - last; // it goes left: never jerks back
      last = x;
    }
    await t.pumpAndSettle();
    expect(most, greaterThan(rest + 4));
    expect(space(), moreOrLessEquals(rest, epsilon: 0.3));
    expect(back, lessThan(0.6));
  });

  testWidgets('a flick goes one tab further, never across the bar', (t) async {
    final taps = await pump(t, TextDirection.ltr);
    await t.tap(find.text('المزيد'));
    await t.pumpAndSettle();
    // about one slot to the left, very fast
    await t.flingFrom(
      t.getCenter(find.text('المزيد')),
      const Offset(-70, 0),
      2500,
    );
    await t.pumpAndSettle();
    // visual order [0,1,3,2,4]: from 4, past 2, to 3 at the furthest
    expect(taps.first, 4);
    expect(taps.last, isIn([2, 3]));
  });
}
