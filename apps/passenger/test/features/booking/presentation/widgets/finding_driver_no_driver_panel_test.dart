import 'package:design_system/design_system.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:maps/maps.dart';
import 'package:material_ui/material_ui.dart';
import 'package:passenger/src/features/booking/presentation/widgets/finding_driver_no_driver_panel.dart';

void main() {
  const destination = Place(
    id: 'destination-1',
    name: 'Destination',
    fullAddress: 'Destination address',
    latitude: 7.83,
    longitude: 123.44,
  );

  testWidgets('offers retry and cancel after empty discovery', (tester) async {
    var retryCount = 0;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: FindingDriverNoDriverPanel(
            fare: 100,
            destination: destination,
            pickupAddress: 'Pickup address',

            onRetryPressed: () => retryCount++,
            onCancelPressed: () {},
          ),
        ),
      ),
    );

    expect(find.text('No drivers nearby'), findsOneWidget);
    expect(
      tester
          .widget<AppIllustrationPicture>(find.byType(AppIllustrationPicture))
          .illustration,
      AppIllustration.driverNotFound,
    );
    expect(find.text('Try again in a moment.'), findsOneWidget);
    expect(find.text('Total · Cash'), findsOneWidget);
    expect(find.text('Request a ride anyway'), findsNothing);

    await tester.tap(find.text('Search again'));
    await tester.pump();

    expect(retryCount, 1);
  });

  testWidgets('displays No driver accepted when request has expired', (
    tester,
  ) async {
    var retryCount = 0;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: FindingDriverNoDriverPanel(
            fare: 100,
            destination: destination,
            pickupAddress: 'Pickup address',
            requestExpired: true,
            onRetryPressed: () => retryCount++,
            onCancelPressed: () {},
          ),
        ),
      ),
    );

    expect(
      tester
          .widget<AppIllustrationPicture>(find.byType(AppIllustrationPicture))
          .illustration,
      AppIllustration.driverNoResponse,
    );
    expect(find.text('No driver accepted'), findsOneWidget);
    expect(find.text('Search again or choose another driver.'), findsOneWidget);
    expect(find.text('No drivers nearby'), findsNothing);
    expect(find.text('No driver found'), findsNothing);

    await tester.tap(find.text('Search again'));
    await tester.pump();

    expect(retryCount, 1);
  });
  testWidgets(
    'keeps text actions reachable and route pins consistent on a small screen',
    (tester) async {
      tester.view.physicalSize = const Size(320, 560);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      var canceled = false;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.main,
          home: Scaffold(
            body: FindingDriverNoDriverPanel(
              fare: 100,
              destination: destination,
              pickupAddress: 'Pickup address',
              onRetryPressed: () {},
              onCancelPressed: () => canceled = true,
            ),
          ),
        ),
      );
      final card = find.byKey(const ValueKey('finding-driver-trip-context'));
      for (final isPickup in [true, false]) {
        final marker = find.descendant(
          of: find.descendant(
            of: card,
            matching: find.byWidgetPredicate(
              (widget) =>
                  widget is RouteStopMarker && widget.isPickup == isPickup,
            ),
          ),
          matching: find.byType(CustomPaint),
        );
        expect(marker, findsOneWidget);
      }
      for (final type in [FilledButton, TextButton]) {
        expect(
          find.descendant(of: find.byType(type), matching: find.byType(Icon)),
          findsNothing,
        );
      }
      final scroll = find.byType(SingleChildScrollView);
      for (final label in ['₱100.00', 'Search again', 'Cancel search']) {
        expect(
          find.descendant(of: scroll, matching: find.text(label)),
          findsOneWidget,
        );
      }
      final fareBottom = tester.getBottomRight(find.text('₱100.00')).dy;
      expect(
        tester.getTopLeft(find.byType(FilledButton)).dy,
        greaterThan(fareBottom),
      );
      await tester.ensureVisible(find.text('Cancel search'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancel search'));
      expect(canceled, isTrue);
      expect(tester.takeException(), isNull);
    },
  );
}
