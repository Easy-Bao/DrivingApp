import 'dart:async';

import 'package:design_system/design_system.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  const listHeight = 600.0;
  const triggerDistance = listHeight / 4;

  Future<void> pumpList(
    WidgetTester tester, {
    required RefreshCallback onRefresh,
    bool reduceMotion = false,
  }) => tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.main,
      home: MediaQuery(
        data: MediaQueryData(
          size: const Size(800, listHeight),
          disableAnimations: reduceMotion,
        ),
        child: Scaffold(
          body: AppRefreshIndicator(
            onRefresh: onRefresh,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(
                parent: ClampingScrollPhysics(),
              ),
              children: const [SizedBox(height: 200, child: Text('Trips'))],
            ),
          ),
        ),
      ),
    ),
  );

  Finder badgeFinder() => find.byType(AppRefreshBadge);

  AppRefreshBadge badge(WidgetTester tester) =>
      tester.widget<AppRefreshBadge>(badgeFinder());

  const pullStart = Offset(400, 100);

  Future<void> pullTo(
    WidgetTester tester,
    TestGesture gesture,
    double distance,
  ) async {
    await gesture.moveTo(pullStart + Offset(0, distance));
    await tester.pump();
  }

  testWidgets('fills with color little by little as the list is pulled', (
    tester,
  ) async {
    await pumpList(tester, onRefresh: () async {});
    expect(badgeFinder(), findsNothing);

    final gesture = await tester.startGesture(pullStart);
    final fills = <double>[];
    for (var step = 1; step <= 10; step++) {
      await pullTo(tester, gesture, triggerDistance * step / 10);
      fills.add(badge(tester).fill);
    }

    expect(badgeFinder(), findsOneWidget);
    expect(fills.first, 0);
    expect(fills.last, closeTo(1, 0.001));
    final partial = fills.where((fill) => fill > 0 && fill < 1).toList();
    expect(partial.length, greaterThanOrEqualTo(6));
    for (var index = 1; index < partial.length; index++) {
      expect(partial[index] - partial[index - 1], closeTo(1 / 7, 0.001));
    }

    await pullTo(tester, gesture, triggerDistance / 2);
    expect(badge(tester).fill, closeTo(2 / 7, 0.001));

    await gesture.up();
    await tester.pumpAndSettle();
  });

  testWidgets('letting go before it is full does not refresh', (tester) async {
    var refreshes = 0;
    await pumpList(tester, onRefresh: () async => refreshes++);

    final gesture = await tester.startGesture(pullStart);
    await pullTo(tester, gesture, triggerDistance * 0.98);
    expect(badge(tester).fill, inExclusiveRange(0.95, 1));
    await gesture.up();
    await tester.pumpAndSettle();

    expect(refreshes, 0);
    expect(badgeFinder(), findsNothing);
  });

  testWidgets('refreshes once it is full and stays until the work ends', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    final work = Completer<void>();
    var refreshes = 0;
    await pumpList(
      tester,
      onRefresh: () {
        refreshes++;
        return work.future;
      },
    );

    final gesture = await tester.startGesture(pullStart);
    await pullTo(tester, gesture, triggerDistance);
    expect(badge(tester).fill, 1);
    await gesture.up();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pump(const Duration(milliseconds: 200));

    expect(refreshes, 1);
    expect(badge(tester).fill, 1);
    expect(badge(tester).drive.value, greaterThan(0));
    expect(find.bySemanticsLabel('Refresh'), findsOneWidget);

    work.complete();
    await tester.pumpAndSettle();
    expect(badgeFinder(), findsNothing);
    expect(find.bySemanticsLabel('Refresh'), findsNothing);
    semantics.dispose();
  });

  testWidgets('can be pulled again after a refresh', (tester) async {
    var refreshes = 0;
    await pumpList(tester, onRefresh: () async => refreshes++);

    for (var pull = 0; pull < 2; pull++) {
      final gesture = await tester.startGesture(pullStart);
      await pullTo(tester, gesture, triggerDistance * 0.2);
      expect(badge(tester).fill, 0);
      await pullTo(tester, gesture, triggerDistance);
      await gesture.up();
      await tester.pumpAndSettle();
    }

    expect(refreshes, 2);
  });

  testWidgets('keeps the ring still when motion is reduced', (tester) async {
    final work = Completer<void>();
    await pumpList(tester, onRefresh: () => work.future, reduceMotion: true);

    final gesture = await tester.startGesture(pullStart);
    await pullTo(tester, gesture, triggerDistance);
    await gesture.up();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pump(const Duration(milliseconds: 200));

    expect(badge(tester).fill, 1);
    expect(badge(tester).drive.value, 0);
    work.complete();
    await tester.pumpAndSettle();
  });
}
