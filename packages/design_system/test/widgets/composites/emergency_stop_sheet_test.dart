import 'package:design_system/design_system.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  Future<void> openSheet(
    WidgetTester tester, {
    ValueChanged<String?>? onClosed,
    VoidCallback? onCall,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.main,
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async {
                final reason = await showAppEmergencyStopSheet(
                  context,
                  onCallEmergencyServices: onCall,
                );
                onClosed?.call(reason);
              },
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
  }

  testWidgets('returns the chosen reason only after confirmation', (
    tester,
  ) async {
    String? reason;
    await openSheet(tester, onClosed: (value) => reason = value);

    final confirm = find.byKey(const ValueKey('emergency-stop-confirm'));
    expect(tester.widget<FilledButton>(confirm).onPressed, isNull);
    expect(find.byKey(const ValueKey('emergency-stop-call')), findsNothing);

    await tester.tap(find.byKey(const ValueKey('emergency-stop-reason')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Accident').last);
    await tester.pumpAndSettle();
    await tester.tap(confirm);
    await tester.pumpAndSettle();

    expect(reason, 'accident');
  });

  testWidgets('offers the emergency call action when provided', (tester) async {
    var calls = 0;
    await openSheet(tester, onCall: () => calls++);

    await tester.tap(find.byKey(const ValueKey('emergency-stop-call')));
    expect(calls, 1);

    await tester.tap(find.text('Keep trip'));
    await tester.pumpAndSettle();
    expect(find.byType(AppEmergencyStopSheet), findsNothing);
  });
}
