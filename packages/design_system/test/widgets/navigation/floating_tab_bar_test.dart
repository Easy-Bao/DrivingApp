import 'package:design_system/design_system.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets(
    'renders destinations without overflowing at large text scale factors',
    (tester) async {
      final destinations = [
        const AppTabDestination(icon: Icons.home, label: 'Home'),
        const AppTabDestination(icon: Icons.history, label: 'Activity'),
        const AppTabDestination(icon: Icons.person, label: 'Account'),
      ];

      var selected = 0;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.main,
          home: MediaQuery(
            data: const MediaQueryData(textScaler: TextScaler.linear(1.5)),
            child: Scaffold(
              bottomNavigationBar: AppFloatingTabBar(
                destinations: destinations,
                selectedIndex: selected,
                onDestinationSelected: (index) => selected = index,
                itemKeyPrefix: 'tab',
                indicatorKey: 'tab-indicator',
              ),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Home'), findsOneWidget);
      expect(find.text('Activity'), findsOneWidget);
      expect(find.text('Account'), findsOneWidget);
      expect(tester.getSize(find.byType(AppFloatingTabBar)).height, 58);

      await tester.tap(find.text('Activity'));
      await tester.pumpAndSettle();
      expect(selected, 1);
    },
  );

  testWidgets('reduced motion moves the capsule only on selection', (
    tester,
  ) async {
    final pagePosition = ValueNotifier<double>(0);
    addTearDown(pagePosition.dispose);
    var selectedIndex = 0;

    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: Scaffold(
            bottomNavigationBar: StatefulBuilder(
              builder: (context, setState) => AppFloatingTabBar(
                destinations: const [
                  AppTabDestination(icon: Icons.home, label: 'Home'),
                  AppTabDestination(icon: Icons.history, label: 'Activity'),
                ],
                selectedIndex: selectedIndex,
                pagePosition: pagePosition,
                onDestinationSelected: (index) {
                  setState(() => selectedIndex = index);
                },
                itemKeyPrefix: 'tab',
                indicatorKey: 'tab-indicator',
              ),
            ),
          ),
        ),
      ),
    );

    final capsule = find.byKey(const ValueKey('tab-indicator-capsule'));
    final start = tester.getRect(capsule);
    pagePosition.value = 0.5;
    await tester.pump();
    expect(tester.getRect(capsule), start);

    await tester.tap(find.text('Activity'));
    await tester.pump();
    final activity = find.byKey(const ValueKey('tab-1'));
    expect(tester.getSize(capsule), start.size);
    expect(tester.getCenter(capsule).dx, tester.getCenter(activity).dx);
  });

  testWidgets('paints the swiping tabs apart from the shadowed frame', (
    tester,
  ) async {
    final position = ValueNotifier<double>(0);
    addTearDown(position.dispose);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.main,
        home: Scaffold(
          body: AppFloatingTabBar(
            destinations: const [
              AppTabDestination(icon: Icons.home, label: 'Home'),
              AppTabDestination(icon: Icons.person, label: 'Account'),
            ],
            selectedIndex: 0,
            onDestinationSelected: (_) {},
            itemKeyPrefix: 'tab',
            indicatorKey: 'tab-indicator',
            pagePosition: position,
            header: const Text('Banner'),
          ),
        ),
      ),
    );

    final boundaryAroundTabs = find.ancestor(
      of: find.text('Account'),
      matching: find.descendant(
        of: find.byType(AppFloatingTabBar),
        matching: find.byType(RepaintBoundary),
      ),
    );
    expect(boundaryAroundTabs, findsWidgets);
    expect(
      find.ancestor(of: find.text('Banner'), matching: boundaryAroundTabs),
      findsNothing,
    );
  });
}
