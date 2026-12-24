import 'package:design_system/design_system.dart';
import 'package:driver/src/features/active_ride/presentation/bloc/ride_flow/ride_flow_state.dart';
import 'package:driver/src/features/active_ride/presentation/widgets/driver_trip_panel.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  for (final state in <RideState>[
    const RideFlowNavigatingToPickup(
      passengerName: 'Passenger with a long name',
    ),
    const RideFlowWaitingPassenger(
      passengerName: 'Passenger with a long name',
      waitTimeSeconds: 35,
    ),
    const RideFlowInTransit(passengerName: 'Passenger with a long name'),
  ]) {
    for (final dark in [false, true]) {
      for (final scale in [1.0, 2.0]) {
        testWidgets(
          'trip stage ${state.runtimeType} fits compact viewport dark=$dark scale=$scale',
          (tester) async {
            tester.view.physicalSize = const Size(320, 480);
            tester.view.devicePixelRatio = 1;
            addTearDown(tester.view.resetPhysicalSize);
            addTearDown(tester.view.resetDevicePixelRatio);
            var chats = 0;
            await tester.pumpWidget(
              MaterialApp(
                theme: dark
                    ? AppTheme.main.copyWith(
                        colorScheme: ColorScheme.fromSeed(
                          seedColor: AppTheme.main.colorScheme.primary,
                          brightness: Brightness.dark,
                        ),
                      )
                    : AppTheme.main,
                home: MediaQuery(
                  data: MediaQueryData(textScaler: TextScaler.linear(scale)),
                  child: Scaffold(
                    body: SingleChildScrollView(
                      child: DriverTripPanel(
                        state: state,
                        pickup: 'Mountain View near the main entrance',
                        dropoff: 'Charleston Park',
                        fare: 27.88,
                        progress: 0,
                        isBusy: false,
                        unreadCount: 3,
                        onProgressChanged: (_) {},
                        onAdvance: () {},
                        onChat: () => chats++,
                        onCancel: () {},
                        onNoShow: null,
                        noShowRemaining: const Duration(minutes: 2),
                      ),
                    ),
                  ),
                ),
              ),
            );
            expect(tester.takeException(), isNull);
            expect(find.byType(SnackBar), findsNothing);
            expect(find.byTooltip('Call passenger'), findsNothing);
            expect(find.textContaining('Booking ID'), findsNothing);
            await tester.ensureVisible(find.byTooltip('Chat with passenger'));
            await tester.tap(find.byTooltip('Chat with passenger'));
            expect(chats, 1);
            if (state.isWaitingAtPickup) {
              await tester.ensureVisible(find.text('Start trip'));
              expect(find.text('No-show available in 02:00'), findsOneWidget);
            } else if (state is TripInProgress) {
              expect(find.text('Cancel ride'), findsNothing);
              expect(find.text('Charleston Park'), findsOneWidget);
            } else {
              expect(
                find.text('Mountain View near the main entrance'),
                findsOneWidget,
              );
            }
            if (state is! TripInProgress) {
              final cancelButton = tester.widget<OutlinedButton>(
                find.widgetWithText(OutlinedButton, 'Cancel ride'),
              );
              expect(cancelButton.style?.side?.resolve({}), BorderSide.none);
              expect(cancelButton.style?.enableFeedback, isFalse);
              expect(cancelButton.style?.splashFactory, NoSplash.splashFactory);
            }
            expect(tester.takeException(), isNull);
          },
        );
      }
    }
  }

  testWidgets('says how many people to pick up', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.main,
        home: Scaffold(
          body: SingleChildScrollView(
            child: DriverTripPanel(
              state: const RideState.navigatingToPickup(passengerName: 'Maria'),
              pickup: 'Pickup',
              dropoff: 'Dropoff',
              fare: 60,
              passengerCount: 3,
              progress: 0,
              isBusy: false,
              unreadCount: 0,
              onProgressChanged: (_) {},
              onAdvance: () {},
              onChat: () {},
              onCancel: () {},
              onNoShow: null,
            ),
          ),
        ),
      ),
    );
    expect(find.text('Your passenger · 3 people'), findsOneWidget);
  });

  testWidgets(
    'keeps primary action label intact while cancelling or recording no-show',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.main,
          home: Scaffold(
            body: DriverTripPanel(
              state: const RideFlowWaitingPassenger(
                passengerName: 'Alex',
                waitTimeSeconds: 180,
              ),
              pickup: 'Pickup',
              dropoff: 'Dropoff',
              fare: 50,
              progress: 0,
              isBusy: true,
              busyAction: DriverTripBusyAction.markingNoShow,
              unreadCount: 0,
              onProgressChanged: (_) {},
              onAdvance: () {},
              onChat: () {},
              onCancel: () {},
              onNoShow: () {},
              noShowRemaining: Duration.zero,
            ),
          ),
        ),
      );

      expect(find.text('Start trip'), findsOneWidget);
      expect(find.text('Starting trip…'), findsNothing);
      expect(find.text('Recording no-show…'), findsOneWidget);
    },
  );

  testWidgets('offers an emergency stop only while the trip is in transit', (
    tester,
  ) async {
    var emergencyStops = 0;
    Widget panel(RideState state) => MaterialApp(
      theme: AppTheme.main,
      home: Scaffold(
        body: SingleChildScrollView(
          child: DriverTripPanel(
            state: state,
            pickup: 'Pickup',
            dropoff: 'Dropoff',
            fare: 50,
            progress: 0,
            isBusy: false,
            unreadCount: 0,
            onProgressChanged: (_) {},
            onAdvance: () {},
            onChat: () {},
            onCancel: () {},
            onNoShow: null,
            onEmergencyStop: () => emergencyStops++,
          ),
        ),
      ),
    );

    await tester.pumpWidget(
      panel(
        const RideFlowWaitingPassenger(
          passengerName: 'Alex',
          waitTimeSeconds: 0,
        ),
      ),
    );
    expect(find.byKey(const ValueKey('driver-emergency-stop')), findsNothing);

    await tester.pumpWidget(
      panel(const RideFlowInTransit(passengerName: 'Alex')),
    );
    await tester.pump();
    final stop = find.byKey(const ValueKey('driver-emergency-stop'));
    expect(stop, findsOneWidget);
    expect(find.text('Cancel ride'), findsNothing);
    await tester.ensureVisible(stop);
    await tester.tap(stop);
    expect(emergencyStops, 1);
  });

  test('formats a glanceable route summary', () {
    expect(
      formatDriverRouteSummary(distanceKm: 3.24, durationSeconds: 470),
      '8 min · 3.2 km',
    );
    expect(
      formatDriverRouteSummary(distanceKm: 0.85, durationSeconds: 30),
      '1 min · 850 m',
    );
    expect(
      formatDriverRouteSummary(distanceKm: 61, durationSeconds: 3900),
      '1 h 5 min · 61.0 km',
    );
    expect(formatDriverRouteSummary(distanceKm: 2), isNull);
  });

  testWidgets('shows the route summary only while driving', (tester) async {
    Widget panel(RideState state) => MaterialApp(
      theme: AppTheme.main,
      home: Scaffold(
        body: SingleChildScrollView(
          child: DriverTripPanel(
            state: state,
            pickup: 'Pickup',
            dropoff: 'Dropoff',
            fare: 50,
            progress: 0,
            isBusy: false,
            unreadCount: 0,
            routeSummary: '8 min · 3.2 km',
            onProgressChanged: (_) {},
            onAdvance: () {},
            onChat: () {},
            onCancel: () {},
            onNoShow: null,
          ),
        ),
      ),
    );

    await tester.pumpWidget(
      panel(const RideFlowInTransit(passengerName: 'Alex')),
    );
    await tester.pump();
    expect(find.text('8 min · 3.2 km'), findsOneWidget);
    expect(find.byKey(const ValueKey<String>('driver-navigate')), findsNothing);

    await tester.pumpWidget(
      panel(
        const RideFlowWaitingPassenger(
          passengerName: 'Alex',
          waitTimeSeconds: 0,
        ),
      ),
    );
    await tester.pump();
    expect(find.text('8 min · 3.2 km'), findsNothing);
  });
}
