import 'package:design_system/design_system.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('marks finished steps and announces the current one', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.main,
        home: Scaffold(
          body: AppStepIndicator(
            currentIndex: 1,
            steps: const [
              (label: 'About you', icon: AppIcons.account),
              (label: 'Sign-in', icon: AppIcons.lock),
              (label: 'Vehicle', icon: AppIcons.tuktuk),
            ],
          ),
        ),
      ),
    );

    expect(
      [
        for (final icon in tester.widgetList<AppIcon>(find.byType(AppIcon)))
          icon.icon,
      ],
      [AppIcons.check, AppIcons.lock, AppIcons.tuktuk],
    );
    expect(find.text('Vehicle'), findsOneWidget);
    expect(find.bySemanticsLabel('Step 2 of 3: Sign-in'), findsOneWidget);
  });
}
