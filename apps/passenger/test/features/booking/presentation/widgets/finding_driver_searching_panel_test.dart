import 'package:design_system/design_system.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:maps/maps.dart';
import 'package:material_ui/material_ui.dart';
import 'package:passenger/src/features/booking/presentation/widgets/finding_driver_searching_panel.dart';

void main() {
  const destination = Place(
    id: 'destination-1',
    name: 'Pet Express - Mall Of Asia',
    fullAddress: 'Pet Express - Mall Of Asia, Pacific Drive, Pasay City, Metro Manila, Philippines',
    latitude: 7.83,
    longitude: 123.44,
  );

  testWidgets('renders searching status without repeating receipt references', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: FindingDriverSearchingPanel(
            message: 'Searching for a driver',
            fare: 27.57,
            destination: destination,
            requestCreated: true,
            onCancelPressed: () {},
          ),
        ),
      ),
    );

    expect(find.text('Finding a driver...'), findsOneWidget);
    expect(find.textContaining('Booking ID'), findsNothing);
    expect(find.byKey(const ValueKey('copy-booking-id-button')), findsNothing);
  });

  testWidgets(
    'renders location details card with pickup and drop-off information',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: FindingDriverSearchingPanel(
              message: 'Searching for a driver',
              fare: 27.57,
              destination: destination,
              pickupAddress: 'Mountain View, California',
              distance: '3.2 km',
              duration: '9 mins',
              requestCreated: true,
              onCancelPressed: () {},
            ),
          ),
        ),
      );

      expect(find.text('Pick up'), findsOneWidget);
      expect(find.text('Mountain View'), findsOneWidget);
      expect(find.text('Mountain View, California'), findsOneWidget);

      expect(find.text('Drop off · 3.2 km · 9 mins'), findsOneWidget);
      expect(find.text('Pet Express - Mall Of Asia'), findsOneWidget);
      expect(
        find.text(
          'Pet Express - Mall Of Asia, Pacific Drive, Pasay City, Metro Manila, Philippines',
        ),
        findsOneWidget,
      );

      expect(find.byType(RouteStopMarker), findsNWidgets(2));
    },
  );

  testWidgets(
    'hides a zero tip and cancels the search from an outlined action',
    (tester) async {
      var canceled = false;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: FindingDriverSearchingPanel(
              message: 'Searching for a driver',
              fare: 27.57,
              destination: destination,
              onCancelPressed: () => canceled = true,
            ),
          ),
        ),
      );

      expect(find.byIcon(LucideIcons.banknote), findsNothing);
      expect(find.text('Total · Cash'), findsOneWidget);
      expect(find.text('₱27.57'), findsOneWidget);
      expect(find.textContaining('Tip'), findsNothing);
      expect(find.text('Current location'), findsOneWidget);
      for (final isPickup in [true, false]) {
        final marker = find.descendant(
          of: find.byWidgetPredicate(
            (widget) =>
                widget is RouteStopMarker && widget.isPickup == isPickup,
          ),
          matching: find.byType(CustomPaint),
        );
        expect(marker, findsOneWidget);
      }

      expect(find.textContaining('Solo'), findsNothing);

      final cardFinder = find.byKey(
        const ValueKey<String>('finding-driver-location-card'),
      );
      expect(cardFinder, findsOneWidget);
      expect(
        find.descendant(of: cardFinder, matching: find.text('₱27.57')),
        findsOneWidget,
      );

      final cancelButton = tester.widget<OutlinedButton>(
        find.byKey(const ValueKey('cancel-booking-button')),
      );
      final colors = Theme.of(tester.element(find.byType(OutlinedButton)))
          .colorScheme;
      expect(cancelButton.style!.foregroundColor!.resolve({}), colors.error);
      final cancelBtn = find.text('Cancel search');
      expect(cancelBtn, findsOneWidget);
      await tester.tap(cancelBtn);
      await tester.pump();
      expect(canceled, isTrue);
    },
  );

  testWidgets('shows the fare and tip split only when a tip is added', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: FindingDriverSearchingPanel(
            message: 'Searching for a driver',
            fare: 37.57,
            baseFare: 27.57,
            tipAmount: 10,
            destination: destination,
            onCancelPressed: () {},
          ),
        ),
      ),
    );

    expect(find.byIcon(LucideIcons.banknote), findsNothing);
    expect(find.text('Fare ₱27.57 · Tip ₱10.00'), findsOneWidget);
    expect(find.text('₱37.57'), findsOneWidget);
    expect(find.textContaining('Solo'), findsNothing);

    final cardFinder = find.byKey(
      const ValueKey<String>('finding-driver-location-card'),
    );
    expect(cardFinder, findsOneWidget);
    expect(
      find.descendant(of: cardFinder, matching: find.text('₱37.57')),
      findsOneWidget,
    );
  });
}
