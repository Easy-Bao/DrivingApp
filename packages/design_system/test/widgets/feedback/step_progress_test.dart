import 'package:design_system/design_system.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('fills one segment for each completed step', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.main,
        home: const Scaffold(
          body: AppStepProgress(completed: 2, total: 3, label: 'Step 2 of 3'),
        ),
      ),
    );

    final colors = [
      for (final segment in tester.widgetList<AnimatedContainer>(
        find.byType(AnimatedContainer),
      ))
        (segment.decoration! as BoxDecoration).color,
    ];
    final primary = AppTheme.main.colorScheme.primary;
    expect(colors, hasLength(3));
    expect(colors.take(2), everyElement(primary));
    expect(colors.last, isNot(primary));
    expect(find.text('Step 2 of 3'), findsOneWidget);
  });
}
