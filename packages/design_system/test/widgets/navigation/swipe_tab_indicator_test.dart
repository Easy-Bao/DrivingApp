import 'package:design_system/design_system.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('selection progress is finite and limited to adjacent tabs', () {
    expect(SwipeActiveTabIndicator.selectionProgress(0.5, 0), 0.5);
    expect(SwipeActiveTabIndicator.selectionProgress(0.5, 1), 0.5);
    expect(SwipeActiveTabIndicator.selectionProgress(0.5, 2), 0);
    expect(SwipeActiveTabIndicator.selectionProgress(double.nan, 0), 1);
    expect(SwipeActiveTabIndicator.selectionProgress(double.infinity, 0), 1);
  });

  testWidgets('stretches one solid capsule as the page moves', (tester) async {
    await tester.pumpWidget(_indicatorAt(0));
    final start = tester.getRect(_capsule);

    await tester.pumpWidget(_indicatorAt(0.5));
    expect(_capsule, findsOneWidget);
    final halfway = tester.getRect(_capsule);
    final decoration = tester.widget<DecoratedBox>(_capsule).decoration;
    expect((decoration as BoxDecoration).color, Colors.black);
    expect(halfway.center, start.center.translate(60, 0));
    expect(halfway.left, greaterThan(start.left));
    expect(halfway.width, greaterThan(start.width));
    expect(halfway.height, lessThan(start.height));

    await tester.pumpWidget(_indicatorAt(1));
    final end = tester.getRect(_capsule);
    expect(end, start.shift(const Offset(120, 0)));
    expect(halfway.right, lessThan(end.right));

    await tester.pumpWidget(_indicatorAt(0.5));
    expect(tester.getRect(_capsule), halfway);
    await tester.pumpWidget(_indicatorAt(0));
    expect(tester.getRect(_capsule), start);
  });

  testWidgets('mirrors the liquid indicator in right-to-left layouts', (
    tester,
  ) async {
    await tester.pumpWidget(_indicatorAt(0, direction: TextDirection.rtl));
    final start = tester.getRect(_capsule);

    await tester.pumpWidget(_indicatorAt(0.5, direction: TextDirection.rtl));
    final halfway = tester.getRect(_capsule);
    expect(halfway.center, start.center.translate(-60, 0));
    expect(halfway.width, greaterThan(start.width));

    await tester.pumpWidget(_indicatorAt(1, direction: TextDirection.rtl));
    expect(tester.getRect(_capsule), start.shift(const Offset(-120, 0)));
  });

  testWidgets('clamps page positions without losing the indicator', (
    tester,
  ) async {
    await tester.pumpWidget(_indicatorAt(0));
    final start = tester.getRect(_capsule);
    await tester.pumpWidget(_indicatorAt(double.nan));
    expect(tester.getRect(_capsule), start);
    await tester.pumpWidget(_indicatorAt(-0.1));
    expect(tester.getRect(_capsule), start);
    await tester.pumpWidget(_indicatorAt(1.1));
    expect(tester.getRect(_capsule), start.shift(const Offset(120, 0)));
  });
}

final _capsule = find.descendant(
  of: find.byType(SwipeActiveTabIndicator),
  matching: find.byType(DecoratedBox),
);

Widget _indicatorAt(
  double pagePosition, {
  TextDirection direction = TextDirection.ltr,
}) {
  return Directionality(
    textDirection: direction,
    child: Center(
      child: SizedBox(
        width: 240,
        height: 54,
        child: SwipeActiveTabIndicator(
          pagePosition: pagePosition,
          itemCount: 2,
          color: Colors.black,
        ),
      ),
    ),
  );
}
