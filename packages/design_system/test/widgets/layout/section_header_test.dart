import 'package:design_system/design_system.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  Widget host(Widget child, {double textScale = 1}) => MaterialApp(
    theme: AppTheme.main,
    home: MediaQuery(
      data: MediaQueryData(
        size: const Size(320, 640),
        textScaler: TextScaler.linear(textScale),
      ),
      child: Scaffold(body: SizedBox(width: 320, child: child)),
    ),
  );

  testWidgets('announces the title as a header', (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(host(const AppSectionHeader('Recent trips')));

    expect(
      tester.getSemantics(find.text('Recent trips')),
      isSemantics(label: 'Recent trips', isHeader: true),
    );
    semantics.dispose();
  });

  testWidgets('runs its action from a full size touch target', (tester) async {
    var taps = 0;
    await tester.pumpWidget(
      host(
        AppSectionHeader(
          'Recent trips',
          actionLabel: 'See all',
          onAction: () => taps++,
        ),
      ),
    );

    await tester.tap(find.text('See all'));
    expect(taps, 1);
    expect(
      tester.getSize(find.byType(TextButton)).height,
      greaterThanOrEqualTo(AppSize.minimumTouchTarget),
    );
  });

  testWidgets('keeps the trailing badge on screen with large text', (
    tester,
  ) async {
    await tester.pumpWidget(
      host(
        const AppSectionHeader('Route', trailing: Text('Completed')),
        textScale: 2,
      ),
    );

    expect(tester.takeException(), isNull);
    expect(
      tester.getTopRight(find.text('Completed')).dx,
      lessThanOrEqualTo(320),
    );
  });
}
