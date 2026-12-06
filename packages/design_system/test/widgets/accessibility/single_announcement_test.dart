import 'package:design_system/design_system.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Future<void> _pump(WidgetTester tester, Widget child) => tester.pumpWidget(
  MaterialApp(
    theme: AppTheme.main,
    home: Scaffold(body: child),
  ),
);

void main() {
  testWidgets('a settings tile reads its title and subtitle once', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await _pump(
      tester,
      AppSettingsNavigationTile(
        icon: Icons.lock,
        title: 'Privacy',
        subtitle: 'Control data',
        onTap: () {},
      ),
    );

    expect(
      tester.getSemantics(find.byType(AppSettingsNavigationTile)),
      matchesSemantics(
        label: 'Privacy. Control data',
        isButton: true,
        hasTapAction: true,
        isFocusable: true,
        hasFocusAction: true,
      ),
    );
    semantics.dispose();
  });

  testWidgets('a segmented tab reads its label once', (tester) async {
    final semantics = tester.ensureSemantics();
    await _pump(
      tester,
      AppSegmentedTabBar<int>(
        options: const [
          AppSegmentedTabOption(value: 0, label: 'Upcoming'),
          AppSegmentedTabOption(value: 1, label: 'Past'),
        ],
        selectedValue: 0,
        onSelected: (_) {},
      ),
    );

    expect(find.bySemanticsLabel('Upcoming'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('Upcoming.*Upcoming')), findsNothing);
    semantics.dispose();
  });

  testWidgets('an error banner reads its message once and keeps Retry', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await _pump(
      tester,
      AppErrorBanner(message: 'Trips could not load.', onRetry: () {}),
    );

    expect(find.bySemanticsLabel('Trips could not load.'), findsOneWidget);
    expect(
      find.bySemanticsLabel(
        RegExp('could not load.*could not load', dotAll: true),
      ),
      findsNothing,
    );
    expect(find.bySemanticsLabel('Retry'), findsOneWidget);
    semantics.dispose();
  });
}
