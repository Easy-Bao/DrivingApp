import 'package:design_system/design_system.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  for (final scale in [1.0, 2.0]) {
    testWidgets('receipt date sits beside the back button at scale $scale', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      var wentBack = false;
      const date = 'Oct 24, 2026 · 12:21 PM';
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.main,
          home: MediaQuery(
            data: MediaQueryData(textScaler: TextScaler.linear(scale)),
            child: TripReceiptLayout(
              dateLabel: date,
              onBack: () => wentBack = true,
              child: const Text('Receipt'),
            ),
          ),
        ),
      );
      final toolbar = tester.getRect(find.byType(AppBar));
      expect(find.byIcon(AppIcons.arrowLeft), findsOneWidget);
      final title = tester.getRect(find.text(date));
      final back = tester.getRect(find.byTooltip('Back'));
      expect(title.left, greaterThanOrEqualTo(back.right));
      expect(title.left - back.right, lessThan(AppSpacing.lg));
      expect(title.right, lessThanOrEqualTo(toolbar.right));
      expect(title.top, greaterThanOrEqualTo(toolbar.top));
      expect(title.bottom, lessThanOrEqualTo(toolbar.bottom));
      expect(title.center.dy, closeTo(toolbar.center.dy, 0.5));
      await tester.tap(find.byTooltip('Back'));
      expect(wentBack, isTrue);
      expect(tester.takeException(), isNull);
    });
  }
}
