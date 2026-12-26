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
    double contentHeight = 200,
    ScrollController? controller,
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
              controller: controller,
              physics: const AlwaysScrollableScrollPhysics(
                parent: ClampingScrollPhysics(),
              ),
              children: [
                SizedBox(height: contentHeight, child: const Text('Trips')),
              ],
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

  testWidgets('the screen is not painted again while the badge is pulled', (
    tester,
  ) async {
    var screenPaints = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.main,
        home: Scaffold(
          body: CustomPaint(
            painter: _CountingPainter(() => screenPaints++),
            child: AppRefreshIndicator(
              onRefresh: () async {},
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(
                  parent: ClampingScrollPhysics(),
                ),
                children: const [SizedBox(height: 200)],
              ),
            ),
          ),
        ),
      ),
    );
    final gesture = await tester.startGesture(pullStart);
    await pullTo(tester, gesture, triggerDistance * 0.4);

    final paintsBefore = screenPaints;
    final fillBefore = badge(tester).fill;
    for (final part in [0.5, 0.6, 0.7, 0.8, 0.9]) {
      await pullTo(tester, gesture, triggerDistance * part);
    }
    expect(badge(tester).fill, greaterThan(fillBefore));
    expect(screenPaints, paintsBefore);

    await gesture.up();
    await tester.pumpAndSettle();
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

  testWidgets('the page stays still while the pull is held', (tester) async {
    final controller = ScrollController();
    addTearDown(controller.dispose);
    await pumpList(
      tester,
      onRefresh: () async {},
      contentHeight: 2000,
      controller: controller,
    );
    final restingPlace = tester.getRect(find.text('Trips'));

    final gesture = await tester.startGesture(pullStart);
    for (final distance in const [0.5, 1.0, 1.4, 0.9, 1.2, 0.6, 0.1, -0.4]) {
      await pullTo(tester, gesture, triggerDistance * distance);
      await tester.pump(const Duration(milliseconds: 100));
      expect(controller.offset, 0, reason: 'scrolled at $distance');
      expect(
        tester.getRect(find.text('Trips')),
        restingPlace,
        reason: 'moved at $distance',
      );
    }
    await pullTo(tester, gesture, triggerDistance * 0.65);
    expect(badge(tester).fill, closeTo(0.5, 0.001));

    await gesture.up();
    await tester.pumpAndSettle();
    expect(controller.offset, 0);
  });

  testWidgets('a flick back up closes the pull without scrolling', (
    tester,
  ) async {
    var refreshes = 0;
    final controller = ScrollController();
    addTearDown(controller.dispose);
    await pumpList(
      tester,
      onRefresh: () async => refreshes++,
      contentHeight: 2000,
      controller: controller,
    );

    final gesture = await tester.startGesture(pullStart);
    await pullTo(tester, gesture, triggerDistance * 1.2);
    for (var step = 1; step <= 6; step++) {
      await gesture.moveTo(
        pullStart + Offset(0, triggerDistance * (1.2 - step * 0.15)),
        timeStamp: Duration(milliseconds: 100 + step * 8),
      );
      await tester.pump(const Duration(milliseconds: 8));
    }
    await gesture.up(timeStamp: const Duration(milliseconds: 150));
    await tester.pumpAndSettle();

    expect(controller.offset, 0);
    expect(refreshes, 0);
    expect(badgeFinder(), findsNothing);
  });

  testWidgets('a small nudge down still lets the page scroll', (tester) async {
    final controller = ScrollController();
    addTearDown(controller.dispose);
    await pumpList(
      tester,
      onRefresh: () async {},
      contentHeight: 2000,
      controller: controller,
    );

    final gesture = await tester.startGesture(pullStart);
    await pullTo(tester, gesture, 12);
    await pullTo(tester, gesture, 0);
    expect(controller.offset, 0);
    await pullTo(tester, gesture, -80);
    expect(controller.offset, 80);
    await gesture.up();
    await tester.pumpAndSettle();
  });

  testWidgets('clips the badge inside its repaint boundary during a pull', (
    tester,
  ) async {
    await pumpList(tester, onRefresh: () async {});

    final gesture = await tester.startGesture(pullStart);
    await pullTo(tester, gesture, 20);

    final clip = find.descendant(
      of: find.byType(AppRefreshIndicator),
      matching: find.byType(ClipRect),
    );
    expect(clip, findsWidgets);
    expect(
      find.ancestor(
        of: badgeFinder(),
        matching: find.descendant(
          of: find.byType(AppRefreshIndicator),
          matching: find.byType(ClipRect),
        ),
      ),
      findsWidgets,
    );
    expect(
      find.ancestor(
        of: clip.first,
        matching: find.descendant(
          of: find.byType(AppRefreshIndicator),
          matching: find.byType(RepaintBoundary),
        ),
      ),
      findsOneWidget,
    );

    await gesture.up();
    await tester.pumpAndSettle();
    expect(badgeFinder(), findsNothing);
  });

  testWidgets('hides right away when a tiny pull returns to zero offset', (
    tester,
  ) async {
    await pumpList(tester, onRefresh: () async {});

    final gesture = await tester.startGesture(pullStart);
    await pullTo(tester, gesture, 25);
    await pullTo(tester, gesture, 0);
    await gesture.up();
    await tester.pump();
    await tester.pump();

    expect(badgeFinder(), findsNothing);
  });

  testWidgets('stays hidden across repeated partial pulls and taps', (
    tester,
  ) async {
    var taps = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.main,
        home: MediaQuery(
          data: const MediaQueryData(size: Size(800, listHeight)),
          child: AppSecondaryPage(
            title: 'Credits',
            onBack: () {},
            child: AppRefreshIndicator(
              onRefresh: () async {},
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(
                  parent: ClampingScrollPhysics(),
                ),
                children: [
                  SizedBox(
                    height: 900,
                    child: Align(
                      alignment: Alignment.topCenter,
                      child: TextButton(
                        onPressed: () => taps++,
                        child: const Text('Top up'),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    for (var i = 0; i < 3; i++) {
      final gesture = await tester.startGesture(pullStart);
      await pullTo(tester, gesture, 25);
      await gesture.up();
      await tester.pumpAndSettle();
      expect(badgeFinder(), findsNothing);

      await tester.tap(find.text('Top up'));
      await tester.pumpAndSettle();
      expect(badgeFinder(), findsNothing);
    }

    expect(taps, 3);
  });
}

class _CountingPainter(this.onPaint) extends CustomPainter {
  final VoidCallback onPaint;

  @override
  void paint(Canvas canvas, Size size) => onPaint();

  @override
  bool shouldRepaint(_CountingPainter oldDelegate) => false;
}
