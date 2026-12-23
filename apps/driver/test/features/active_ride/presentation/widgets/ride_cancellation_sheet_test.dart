import 'package:design_system/design_system.dart';
import 'package:driver/src/features/active_ride/presentation/widgets/ride_cancellation_sheet.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  Widget buildTestableWidget(Widget child) {
    return MaterialApp(
      theme: AppTheme.main,
      home: Scaffold(body: child),
    );
  }

  testWidgets(
    'renders cancellation sheet with dropdown, info card, and actions',
    (tester) async {
      await tester.pumpWidget(
        buildTestableWidget(
          Builder(
            builder: (context) {
              return ElevatedButton(
                onPressed: () => showRideCancellationSheet(context),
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
        find.text('Choose the reason that best describes what happened.'),
        findsOneWidget,
      );
      expect(find.text('Reason for cancellation'), findsOneWidget);
      expect(find.text('Select a reason'), findsOneWidget);
      expect(
        find.text('Cancelling costs 10 credits unless it is for your safety.'),
        findsOneWidget,
      );
      expect(find.textContaining('Passenger did not arrive'), findsOneWidget);
      expect(find.text('Keep ride'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('confirm-driver-cancel-ride-button')),
        findsOneWidget,
      );

      final cancelButton = tester.widget<FilledButton>(
        find.byKey(const ValueKey('confirm-driver-cancel-ride-button')),
      );
      expect(cancelButton.onPressed, isNull);
      expect(cancelButton.style?.enableFeedback, isFalse);
      expect(cancelButton.style?.splashFactory, NoSplash.splashFactory);
    },
  );

  testWidgets(
    'keeps the ride without an extra confirmation after selecting a reason',
    (tester) async {
      CancellationChoice? result;

      await tester.pumpWidget(
        buildTestableWidget(
          Builder(
            builder: (context) {
              return ElevatedButton(
                onPressed: () async {
                  result = await showRideCancellationSheet(context);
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
        find.byKey(const ValueKey('driver-cancellation-reason-dropdown')),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Vehicle problem').last);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Keep ride'));
      await tester.pumpAndSettle();

      expect(find.text('Cancel ride?'), findsNothing);
      expect(result, isNull);
    },
  );

  testWidgets('confirms cancel ride when reason is selected and tapped', (
    tester,
  ) async {
    CancellationChoice? result;

    await tester.pumpWidget(
      buildTestableWidget(
        Builder(
          builder: (context) {
            return ElevatedButton(
              onPressed: () async {
                result = await showRideCancellationSheet(context);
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
      find.byKey(const ValueKey('driver-cancellation-reason-dropdown')),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Passenger is unreachable').last);
    await tester.pumpAndSettle();

    await tester.tap(
      find.byKey(const ValueKey('confirm-driver-cancel-ride-button')),
    );
    await tester.pumpAndSettle();

    expect(find.text('Cancel ride?'), findsNothing);
    expect(result, isNotNull);
    expect(result!.reason, 'passenger_unreachable');
    expect(result!.details, isEmpty);
  });

  testWidgets('requires details when choosing Other', (tester) async {
    CancellationChoice? result;

    await tester.pumpWidget(
      buildTestableWidget(
        Builder(
          builder: (context) {
            return ElevatedButton(
              onPressed: () async {
                result = await showRideCancellationSheet(context);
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
      find.byKey(const ValueKey('driver-cancellation-reason-dropdown')),
    );
    await tester.pumpAndSettle();

    final otherOption = find.text('Other (requires details)').last;
    await tester.scrollUntilVisible(
      otherOption,
      100,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(otherOption);
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey('driver-cancellation-details')),
      findsOneWidget,
    );

    await tester.tap(
      find.byKey(const ValueKey('confirm-driver-cancel-ride-button')),
    );
    await tester.pumpAndSettle();

    expect(find.text('Add details when choosing Other.'), findsOneWidget);
    expect(result, isNull);

    await tester.enterText(
      find.byKey(const ValueKey('driver-cancellation-details')),
      'Flat tire on expressway',
    );
    await tester.pumpAndSettle();

    await tester.tap(
      find.byKey(const ValueKey('confirm-driver-cancel-ride-button')),
    );
    await tester.pumpAndSettle();

    expect(find.text('Cancel ride?'), findsNothing);
    expect(result, isNotNull);
    expect(result!.reason, 'other');
    expect(result!.details, 'Flat tire on expressway');
  });

  testWidgets('keeps selected inputs open when onSubmit returns an error', (
    tester,
  ) async {
    var attempts = 0;
    CancellationChoice? result;

    await tester.pumpWidget(
      buildTestableWidget(
        Builder(
          builder: (context) {
            return ElevatedButton(
              onPressed: () async {
                result = await showRideCancellationSheet(
                  context,
                  onSubmit: (choice) async {
                    attempts++;
                    return attempts == 1 ? 'Network error. Try again.' : null;
                  },
                );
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
      find.byKey(const ValueKey('driver-cancellation-reason-dropdown')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Vehicle problem').last);
    await tester.pumpAndSettle();

    await tester.tap(
      find.byKey(const ValueKey('confirm-driver-cancel-ride-button')),
    );
    await tester.pumpAndSettle();

    expect(find.text('Cancel ride?'), findsOneWidget);
    expect(find.text('Network error. Try again.'), findsOneWidget);
    expect(result, isNull);

    await tester.tap(
      find.byKey(const ValueKey('confirm-driver-cancel-ride-button')),
    );
    await tester.pumpAndSettle();

    expect(find.text('Cancel ride?'), findsNothing);
    expect(result?.reason, 'vehicle_problem');
  });

  testWidgets('says whether the chosen reason costs credits', (tester) async {
    await tester.pumpWidget(
      buildTestableWidget(
        Builder(
          builder: (context) {
            return ElevatedButton(
              onPressed: () => showRideCancellationSheet(context),
              child: const Text('Open'),
            );
          },
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    Future<void> choose(String label) async {
      await tester.tap(
        find.byKey(const ValueKey('driver-cancellation-reason-dropdown')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text(label).last);
      await tester.pumpAndSettle();
    }

    String note() => tester
        .widget<Text>(
          find.byKey(const ValueKey('driver-cancellation-credit-note')),
        )
        .data!;

    await choose('Vehicle problem');
    expect(
      note(),
      'Cancelling costs 10 credits, and your 5-credit booking fee is not '
      'refunded. Your balance may go below zero.',
    );

    await choose('Passenger is unreachable');
    expect(
      note(),
      'Cancelling costs 10 credits now. They are returned if a review clears '
      'you. Your balance may go below zero.',
    );

    await choose('Medical emergency · No penalty');
    expect(
      note(),
      'No cancellation penalty for safety reasons. Your 5-credit booking fee '
      'is not refunded.',
    );
  });

  testWidgets('clears details when switching away from Other', (tester) async {
    CancellationChoice? result;
    await tester.pumpWidget(
      buildTestableWidget(
        Builder(
          builder: (context) => ElevatedButton(
            onPressed: () async {
              result = await showRideCancellationSheet(context);
            },
            child: const Text('Open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    await tester.tap(
      find.byKey(const ValueKey('driver-cancellation-reason-dropdown')),
    );
    await tester.pumpAndSettle();
    final otherOption = find.text('Other (requires details)').last;
    await tester.scrollUntilVisible(
      otherOption,
      100,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(otherOption);
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('driver-cancellation-details')),
      'Temporary note',
    );
    await tester.pumpAndSettle();

    await tester.tap(
      find.byKey(const ValueKey('driver-cancellation-reason-dropdown')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Vehicle problem').last);
    await tester.pumpAndSettle();

    await tester.tap(
      find.byKey(const ValueKey('confirm-driver-cancel-ride-button')),
    );
    await tester.pumpAndSettle();

    expect(result?.reason, 'vehicle_problem');
    expect(result?.details, isEmpty);
  });
}
