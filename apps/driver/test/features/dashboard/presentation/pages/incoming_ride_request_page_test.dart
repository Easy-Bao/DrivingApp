import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:design_system/design_system.dart';
import 'package:driver/src/features/dashboard/presentation/bloc/dashboard/dashboard_cubit.dart';
import 'package:driver/src/features/dashboard/presentation/bloc/dashboard/dashboard_state.dart';
import 'package:driver/src/features/dashboard/presentation/pages/incoming_ride_request_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

class _DashboardCubit extends MockCubit<DashboardState>
    implements DashboardCubit {}

void main() {
  late _DashboardCubit cubit;
  late StreamController<DashboardState> states;
  const bid = <String, dynamic>{
    'id': 'request',
    'target_driver_id': 42,
    'offered_fare': 12000,
    'pickup_name': 'Pickup street',
    'dropoff_name': 'Destination street',
    'passenger_note': 'Outside the entrance',
  };
  const waiting = DashboardState(isOnline: true, activeBids: [bid]);

  setUp(() {
    cubit = _DashboardCubit();
    states = StreamController<DashboardState>();
    whenListen(cubit, states.stream, initialState: waiting);
    when(() => cubit.removeExpiredRideOffers()).thenReturn(false);
  });
  tearDown(() async {
    await states.close();
    await cubit.close();
  });

  Future<void> open(WidgetTester tester, {bool settle = true}) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.main,
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => Navigator.of(context).push<void>(
                MaterialPageRoute<void>(
                  builder: (_) => IncomingRideRequestPage(
                    cubit: cubit,
                    sessionId: 'request',
                  ),
                ),
              ),
              child: const Text('Open request'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open request'));
    if (settle) {
      await tester.pumpAndSettle();
    } else {
      // The waiting screen animates without end; pump past the transition.
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
    }
  }

  testWidgets('shows trip details and accepts the displayed fare once', (
    tester,
  ) async {
    final response = Completer<bool>();
    when(() => cubit.submitRideOffer(sessionId: 'request', farePesos: 120))
        .thenAnswer((_) => response.future);
    await open(tester);
    expect(find.text('A passenger chose you'), findsOneWidget);
    expect(find.text('Pickup street'), findsOneWidget);
    expect(find.text('Destination street'), findsOneWidget);
    final acceptButton = tester.widget<FilledButton>(
      find.byKey(const ValueKey<String>('driver-request-accept')),
    );
    expect(acceptButton.style?.enableFeedback, isFalse);
    expect(acceptButton.style?.splashFactory, NoSplash.splashFactory);
    final declineButton = tester.widget<OutlinedButton>(
      find.byKey(const ValueKey<String>('driver-request-decline')),
    );
    expect(declineButton.style?.enableFeedback, isFalse);
    expect(declineButton.style?.splashFactory, NoSplash.splashFactory);
    await tester.tap(find.text('Accept ride'));
    await tester.pump();
    expect(find.text('Sending response…'), findsOneWidget);
    verify(() => cubit.submitRideOffer(sessionId: 'request', farePesos: 120))
        .called(1);
    response.complete(true);
    await tester.pump();
    expect(find.text('Confirming your trip…'), findsOneWidget);
    expect(find.text('Accept ride'), findsNothing);
    states.add(const DashboardState(isOnline: true));
    await tester.pumpAndSettle();
    expect(find.text('Open request'), findsOneWidget);
  });

  testWidgets('keeps a failed decline visible and supports retry', (
    tester,
  ) async {
    final decline = Completer<bool>();
    when(() => cubit.declineRideRequest('request'))
        .thenAnswer((_) => decline.future);
    await open(tester);
    await tester.tap(find.text('Decline'));
    await tester.pump();
    expect(find.text('Declining…'), findsOneWidget);
    expect(find.text('Accept ride'), findsOneWidget);
    expect(find.text('Sending response…'), findsNothing);
    decline.complete(false);
    await tester.pumpAndSettle();
    expect(find.text('Unable to respond. Please try again.'), findsOneWidget);
    expect(find.text('Accept ride'), findsOneWidget);
    verify(() => cubit.dismissError()).called(1);
  });

  testWidgets(
    'closes when a cancelled or expired request leaves dispatch state',
    (tester) async {
      await open(tester);
      states.add(const DashboardState(isOnline: true));
      await tester.pumpAndSettle();
      expect(find.text('Open request'), findsOneWidget);
      expect(find.text('Accept ride'), findsNothing);
    },
  );

  testWidgets('declining a request sent to every driver remembers it', (
    tester,
  ) async {
    const broadcast = <String, dynamic>{
      'id': 'request',
      'offered_fare': 12000,
      'pickup_name': 'Pickup street',
      'dropoff_name': 'Destination street',
    };
    whenListen(
      cubit,
      states.stream,
      initialState: const DashboardState(
        isOnline: true,
        activeBids: [broadcast],
      ),
    );
    await open(tester);

    await tester.tap(find.text('Decline'));
    await tester.pump();

    verify(() => cubit.dismissRideRequest('request')).called(1);
    verifyNever(() => cubit.declineRideRequest(any()));
  });

  testWidgets('a driver waiting for confirmation can withdraw the offer', (
    tester,
  ) async {
    const submitted = DashboardState(
      isOnline: true,
      submittedOffers: [
        {...bid, 'local_offer_submitted': true},
      ],
    );
    whenListen(cubit, states.stream, initialState: submitted);
    when(() => cubit.withdrawRideOffer('request'))
        .thenAnswer((_) async => true);
    await open(tester, settle: false);
    expect(find.text('Confirming your trip…'), findsOneWidget);

    await tester.tap(find.text('Withdraw offer'));
    // Closing takes two frames before the route pops.
    for (var frame = 0; frame < 4; frame++) {
      await tester.pump();
    }
    await tester.pump(const Duration(seconds: 1));

    verify(() => cubit.withdrawRideOffer('request')).called(1);
    expect(find.byType(IncomingRideRequestPage), findsNothing);
  });
}
