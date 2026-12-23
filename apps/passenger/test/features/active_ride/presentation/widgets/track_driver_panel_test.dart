import 'package:core_domain/core_domain.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:passenger/src/features/active_ride/presentation/widgets/track_driver_panel.dart';

void main() {
  testWidgets(
    'shows live ETA and defers details on a compact large-text screen',
    (tester) async {
      tester.view.physicalSize = const Size(320, 480);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.main,
          home: MediaQuery(
            data: const MediaQueryData(textScaler: TextScaler.linear(2)),
            child: Scaffold(
              body: SingleChildScrollView(
                child: TrackDriverPanel(
                  ride: const RideSnapshot(
                    id: 'ride-compact',
                    bookingReference: 'reference-compact',
                    pickupName: 'Mountain View',
                    dropoffName: 'Charleston Park',
                    status: 'accepted',
                    fareAmount: 2788,
                  ),
                  statusTitle: 'Driver is on the way',
                  statusSubtitle: 'Mountain View',
                  etaText: '6 min',
                  driverName: 'A driver with a long full name',
                  vehicleSummary: 'Tricycle · ABC 1234',
                  unreadChatMessagesCount: 2,
                  onChatDriverPressed: () {},

                  onReportDriverPressed: () {},
                  onCancelTripPressed: () {},
                ),
              ),
            ),
          ),
        ),
      );
      expect(find.text('6 min'), findsOneWidget);
      expect(find.text('Agreed fare'), findsOneWidget);
      expect(find.text('₱27.88'), findsOneWidget);
      expect(find.byTooltip('Message driver'), findsOneWidget);
      final buttonSurface = tester.widget<Material>(
        find
            .descendant(
              of: find.byWidgetPredicate(
                (widget) =>
                    widget is IconButton && widget.tooltip == 'Message driver',
              ),
              matching: find.byType(Material),
            )
            .last,
      );
      expect(buttonSurface.color, AppTheme.main.colorScheme.secondaryContainer);
      expect(
        tester.widget<Text>(find.text('2')).style?.color,
        AppTheme.main.colorScheme.onError,
      );

      final cancelButton = tester.widget<OutlinedButton>(
        find.widgetWithText(OutlinedButton, 'Cancel ride'),
      );
      expect(
        cancelButton.style?.foregroundColor?.resolve({}),
        AppTheme.main.colorScheme.error,
      );
      expect(
        cancelButton.style?.side?.resolve({})?.color,
        AppTheme.main.colorScheme.error.withValues(alpha: 0.45),
      );
      expect(cancelButton.style?.enableFeedback, isFalse);
      expect(cancelButton.style?.splashFactory, NoSplash.splashFactory);
      expect(
        cancelButton.style?.overlayColor?.resolve({WidgetState.pressed}),
        Colors.transparent,
      );
      expect(
        cancelButton.style?.overlayColor?.resolve({WidgetState.focused}),
        isNot(Colors.transparent),
      );

      expect(find.byTooltip('Call driver'), findsNothing);
      expect(find.textContaining('Booking ID'), findsNothing);
      expect(tester.takeException(), isNull);
      expect(find.text('Trip details'), findsNothing);
      expect(find.textContaining('Booking ID'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('keeps reporting accessible without duplicate trip details', (
    tester,
  ) async {
    var reportPressed = false;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.main,
        home: Scaffold(
          body: TrackDriverPanel(
            ride: const RideSnapshot(
              id: 'ride-1',
              pickupName: 'Pickup',
              dropoffName: 'Destination',
              pickupLatitude: 14.6,
              pickupLongitude: 120.98,
              dropoffLatitude: 14.61,
              dropoffLongitude: 120.99,
              status: 'accepted',
              driverId: 'driver-1',
              driverName: 'Alex',
              plateNumber: 'ABC 123',
              vehicleType: 'Sedan',
            ),
            statusTitle: 'Driver assigned',
            statusSubtitle: 'Driver is heading to pickup',
            etaText: '5 min',
            unreadChatMessagesCount: 0,
            onChatDriverPressed: () {},

            onReportDriverPressed: () => reportPressed = true,
            onCancelTripPressed: () {},
          ),
        ),
      ),
    );

    expect(find.text('Emergency SOS'), findsNothing);
    expect(find.text('Trip details'), findsNothing);
    await tester.tap(find.text('Report issue'));

    expect(reportPressed, isTrue);
  });

  testWidgets('keeps reporting accessible during an in-progress trip', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.main,
        home: Scaffold(
          body: TrackDriverPanel(
            ride: const RideSnapshot(
              id: 'ride-1',
              pickupName: 'Pickup',
              dropoffName: 'Destination',
              pickupLatitude: 14.6,
              pickupLongitude: 120.98,
              dropoffLatitude: 14.61,
              dropoffLongitude: 120.99,
              status: 'in_transit',
              driverId: 'driver-1',
              driverName: 'Alex',
              plateNumber: 'ABC 123',
              vehicleType: 'Sedan',
            ),
            statusTitle: 'Heading to destination',
            statusSubtitle: 'Trip in progress',
            etaText: '8 min',
            unreadChatMessagesCount: 0,
            showContactActions: false,
            onChatDriverPressed: () {},

            onReportDriverPressed: () {},
            onCancelTripPressed: () {},
          ),
        ),
      ),
    );

    expect(find.text('Emergency SOS'), findsNothing);
    expect(find.text('Report issue'), findsOneWidget);
    expect(find.text('Cancel ride'), findsNothing);
  });

  testWidgets('hides rating pill when no driver rating is available', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.main,
        home: Scaffold(
          body: TrackDriverPanel(
            ride: const RideSnapshot(
              id: 'ride-1',
              pickupName: 'Pickup',
              dropoffName: 'Destination',
              status: 'accepted',
              driverName: 'Driver Name',
            ),
            statusTitle: 'Heading to destination',
            statusSubtitle: 'Trip in progress',
            etaText: '8 min',
            unreadChatMessagesCount: 0,
            onChatDriverPressed: () {},

            onReportDriverPressed: () {},
            onCancelTripPressed: () {},
          ),
        ),
      ),
    );

    expect(find.text('4.9 (240+)'), findsNothing);
    expect(find.byIcon(AppIcons.starFilled), findsNothing);
  });

  testWidgets('displays driver rating badge when provided', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.main,
        home: Scaffold(
          body: TrackDriverPanel(
            ride: const RideSnapshot(
              id: 'ride-1',
              pickupName: 'Pickup',
              dropoffName: 'Destination',
              status: 'accepted',
              driverName: 'Driver Name',
              driverRating: 4.8,
            ),
            statusTitle: 'Heading to destination',
            statusSubtitle: 'Trip in progress',
            etaText: '8 min',
            unreadChatMessagesCount: 0,
            onChatDriverPressed: () {},

            onReportDriverPressed: () {},
            onCancelTripPressed: () {},
          ),
        ),
      ),
    );

    expect(find.text('4.9 (240+)'), findsNothing);
    expect(find.text('4.8'), findsOneWidget);
    expect(find.byIcon(AppIcons.starFilled), findsOneWidget);
  });

  testWidgets(
    'hides cancel action when isInTransit is true even if ride snapshot status is accepted',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.main,
          home: Scaffold(
            body: TrackDriverPanel(
              ride: const RideSnapshot(
                id: 'ride-1',
                pickupName: 'Pickup',
                dropoffName: 'Destination',
                status: 'accepted',
                driverName: 'Driver Name',
              ),
              statusTitle: 'Heading to destination',
              statusSubtitle: 'Trip in progress',
              etaText: '8 min',
              unreadChatMessagesCount: 0,
              isInTransit: true,
              onChatDriverPressed: () {},

              onReportDriverPressed: () {},
              onCancelTripPressed: () {},
            ),
          ),
        ),
      );

      expect(find.text('Cancel ride'), findsNothing);
    },
  );

  testWidgets(
    'displays Driver arrived and Trip in progress milestone pills cleanly at large scale',
    (tester) async {
      tester.view.physicalSize = const Size(320, 480);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.main,
          home: MediaQuery(
            data: const MediaQueryData(textScaler: TextScaler.linear(2)),
            child: Scaffold(
              body: SingleChildScrollView(
                child: TrackDriverPanel(
                  ride: const RideSnapshot(
                    id: 'ride-arrived',
                    pickupName: 'Pickup',
                    dropoffName: 'Destination',
                    status: 'arrived',
                    driverName: 'Alex',
                  ),
                  statusTitle: 'Meet your driver',
                  statusSubtitle: 'Pickup',
                  etaText: '',
                  hasArrived: true,
                  isInTransit: false,
                  unreadChatMessagesCount: 0,
                  onChatDriverPressed: () {},
                  onReportDriverPressed: () {},
                  onCancelTripPressed: () {},
                ),
              ),
            ),
          ),
        ),
      );

      expect(find.text('Driver arrived'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('offers an emergency stop only while the trip is in transit', (
    tester,
  ) async {
    var emergencyStops = 0;
    Widget panel(String status) => MaterialApp(
      theme: AppTheme.main,
      home: Scaffold(
        body: SingleChildScrollView(
          child: TrackDriverPanel(
            ride: RideSnapshot(
              id: 'ride-1',
              pickupName: 'Pickup',
              dropoffName: 'Destination',
              status: status,
              driverName: 'Driver Name',
            ),
            statusTitle: 'Heading to destination',
            statusSubtitle: 'Trip in progress',
            etaText: '8 min',
            unreadChatMessagesCount: 0,
            onChatDriverPressed: () {},
            onReportDriverPressed: () {},
            onCancelTripPressed: () {},
            onEmergencyStopPressed: () => emergencyStops++,
          ),
        ),
      ),
    );

    await tester.pumpWidget(panel('accepted'));
    expect(
      find.byKey(const ValueKey('passenger-emergency-stop')),
      findsNothing,
    );
    expect(find.text('Cancel ride'), findsOneWidget);

    await tester.pumpWidget(panel('in_transit'));
    await tester.pumpAndSettle();
    final stop = find.byKey(const ValueKey('passenger-emergency-stop'));
    expect(stop, findsOneWidget);
    expect(find.text('Cancel ride'), findsNothing);
    await tester.ensureVisible(stop);
    await tester.tap(stop);
    expect(emergencyStops, 1);
  });

  for (final canCall in [true, false]) {
    testWidgets('call driver shows only when calling is allowed: $canCall', (
      tester,
    ) async {
      var calls = 0;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.main,
          home: Scaffold(
            body: TrackDriverPanel(
              ride: const RideSnapshot(
                id: 'ride-1',
                pickupName: 'Pickup',
                dropoffName: 'Destination',
                status: 'accepted',
                driverName: 'Alex',
              ),
              statusTitle: 'Driver assigned',
              statusSubtitle: 'Driver is heading to pickup',
              etaText: '5 min',
              unreadChatMessagesCount: 0,
              onChatDriverPressed: () {},
              onCallDriverPressed: canCall ? () => calls++ : null,
              onReportDriverPressed: () {},
              onCancelTripPressed: () {},
            ),
          ),
        ),
      );

      final call = find.byTooltip('Call driver');
      if (!canCall) {
        expect(call, findsNothing);
        return;
      }
      expect(tester.getSize(call).height, greaterThanOrEqualTo(48));
      await tester.tap(call);
      expect(calls, 1);
    });
  }

  testWidgets('opens the driver profile from the driver icon', (tester) async {
    var opened = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.main,
        home: Scaffold(
          body: SingleChildScrollView(
            child: TrackDriverPanel(
              ride: const RideSnapshot(
                id: 'ride-profile',
                pickupName: 'Mountain View',
                dropoffName: 'Charleston Park',
                status: 'accepted',
              ),
              statusTitle: 'Driver is on the way',
              statusSubtitle: 'Mountain View',
              etaText: '6 min',
              driverName: 'Jordan Reyes',
              vehicleSummary: 'Tricycle · ABC 123',
              unreadChatMessagesCount: 0,
              onChatDriverPressed: () {},
              onReportDriverPressed: () {},
              onCancelTripPressed: () {},
              onDriverProfilePressed: () => opened++,
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.bySemanticsLabel('View profile of Jordan Reyes'));
    expect(opened, 1);
  });
}
