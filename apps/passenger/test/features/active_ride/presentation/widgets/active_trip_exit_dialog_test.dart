import 'package:design_system/design_system.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:passenger/src/features/active_ride/presentation/widgets/active_trip_exit_dialog.dart';

void main() {
  testWidgets('offers safe actions for an active trip', (tester) async {
    ActiveTripExitAction? selectedAction;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.main,
        home: Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () async {
                selectedAction = await showDialog<ActiveTripExitAction>(
                  context: context,
                  builder: (_) =>
                      const ActiveTripExitDialog(driverName: 'Alex'),
                );
              },
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    expect(find.text('Trip in progress'), findsOneWidget);
    expect(find.text('Keep tracking'), findsOneWidget);
    expect(find.text('Go to home'), findsOneWidget);
    expect(find.text('Cancel ride'), findsOneWidget);

    await tester.tap(find.text('Cancel ride'));
    await tester.pumpAndSettle();

    expect(selectedAction, ActiveTripExitAction.cancel);
  });

  testWidgets('hides Cancel ride once the trip is in transit', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.main,
        home: const Scaffold(
          body: ActiveTripExitDialog(driverName: 'Alex', canCancel: false),
        ),
      ),
    );

    expect(find.text('Keep tracking'), findsOneWidget);
    expect(find.text('Go to home'), findsOneWidget);
    expect(find.text('Cancel ride'), findsNothing);
    expect(find.byType(Icon), findsNothing);
  });

  testWidgets('stacks actions cleanly at 2.0x text scale on 320px', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 568));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.main,
        home: const MediaQuery(
          data: MediaQueryData(
            size: Size(320, 568),
            textScaler: TextScaler.linear(2),
          ),
          child: Scaffold(body: ActiveTripExitDialog(driverName: 'Alex')),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final keepRect = tester.getRect(find.byType(FilledButton));
    final homeRect = tester.getRect(find.byType(OutlinedButton));
    final cancelRect = tester.getRect(find.byType(TextButton));
    expect(keepRect.bottom, lessThanOrEqualTo(homeRect.top));
    expect(homeRect.bottom, lessThanOrEqualTo(cancelRect.top));
    expect(tester.takeException(), isNull);
  });
}
