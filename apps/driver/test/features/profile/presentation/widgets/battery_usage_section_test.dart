import 'package:design_system/design_system.dart';
import 'package:driver/src/features/profile/presentation/widgets/battery_usage_section.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  Future<void> show(
    WidgetTester tester, {
    required Future<bool> Function() isOptimizationEnabled,
    Future<bool> Function()? openSettings,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.main,
        home: Scaffold(
          body: BatteryUsageSection(
            isOptimizationEnabled: isOptimizationEnabled,
            openSettings: openSettings ?? () async => true,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('stays hidden when the app may use the battery freely', (
    tester,
  ) async {
    await show(tester, isOptimizationEnabled: () async => false);

    expect(find.text('Battery use'), findsNothing);
  });

  testWidgets('opens battery settings while battery saver limits the app', (
    tester,
  ) async {
    var opened = 0;
    await show(
      tester,
      isOptimizationEnabled: () async => true,
      openSettings: () async {
        opened++;
        return true;
      },
    );

    await tester.tap(find.text('Battery use'));
    expect(opened, 1);
  });

  testWidgets('checks again when the app returns to the foreground', (
    tester,
  ) async {
    var restricted = true;
    await show(tester, isOptimizationEnabled: () async => restricted);
    expect(find.text('Battery use'), findsOneWidget);

    restricted = false;
    tester.binding
      ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
      ..handleAppLifecycleStateChanged(AppLifecycleState.hidden)
      ..handleAppLifecycleStateChanged(AppLifecycleState.paused)
      ..handleAppLifecycleStateChanged(AppLifecycleState.hidden)
      ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
      ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();

    expect(find.text('Battery use'), findsNothing);
  });
}
