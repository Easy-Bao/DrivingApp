import 'package:design_system/design_system.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:passenger/src/features/active_ride/presentation/widgets/trip_cancellation_dialog.dart';

void main() {
  Widget buildTestableWidget(Widget child) {
    return MaterialApp(
      theme: AppTheme.main,
      home: Scaffold(body: child),
    );
  }

  testWidgets('renders cancellation dialog with dropdown and actions', (
    tester,
  ) async {
    await tester.pumpWidget(
      buildTestableWidget(
        Builder(
          builder: (context) {
            return ElevatedButton(
              onPressed: () => showTripCancellationSheet(context),
              child: const Text('Open'),
            );
          },
        ),
      ),
    );

    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    expect(find.text('Cancel ride?'), findsOneWidget);
    expect(
      find.text(
        'Free for 2 minutes after a driver accepts. After that, 3 '
        'cancellations in a day pause booking for 30 minutes.',
      ),
      findsOneWidget,
    );
    expect(find.text('Reason'), findsOneWidget);
    expect(find.text('Select a reason'), findsOneWidget);
    expect(find.text('Keep ride'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('confirm-cancel-ride-button')),
      findsOneWidget,
    );
  });

  testWidgets(
    'keeps the ride without an extra confirmation after selecting a reason',
    (tester) async {
      String? result;

      await tester.pumpWidget(
        buildTestableWidget(
          Builder(
            builder: (context) {
              return ElevatedButton(
                onPressed: () async {
                  result = await showTripCancellationSheet(context);
                },
                child: const Text('Open'),
              );
            },
          ),
        ),
      );

      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      await tester.tap(
        find.byKey(const ValueKey('cancellation-reason-dropdown')),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Driver is taking too long').last);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Keep ride'));
      await tester.pumpAndSettle();

      expect(find.text('Cancel ride?'), findsNothing);
      expect(result, isNull);
    },
  );

  testWidgets(
    'confirms cancel ride directly when Cancel ride button is tapped',
    (tester) async {
      String? result;

      await tester.pumpWidget(
        buildTestableWidget(
          Builder(
            builder: (context) {
              return ElevatedButton(
                onPressed: () async {
                  result = await showTripCancellationSheet(context);
                },
                child: const Text('Open'),
              );
            },
          ),
        ),
      );

      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      await tester.tap(
        find.byKey(const ValueKey('cancellation-reason-dropdown')),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Changed my mind').last);
      await tester.pumpAndSettle();

      await tester.tap(
        find.byKey(const ValueKey('confirm-cancel-ride-button')),
      );
      await tester.pumpAndSettle();

      expect(find.text('Cancel ride?'), findsNothing);
      expect(result, 'passenger_changed_mind');
    },
  );
}
