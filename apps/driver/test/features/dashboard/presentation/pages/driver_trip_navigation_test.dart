import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:core_domain/core_domain.dart';
import 'package:design_system/design_system.dart';
import 'package:driver/src/features/active_ride/active_ride_routes.dart';
import 'package:driver/src/features/active_ride/presentation/bloc/ride_flow/ride_flow_cubit.dart';
import 'package:driver/src/features/active_ride/presentation/bloc/ride_flow/ride_flow_state.dart';
import 'package:driver/src/features/dashboard/presentation/bloc/dashboard/dashboard_cubit.dart';
import 'package:driver/src/features/dashboard/presentation/bloc/dashboard/dashboard_state.dart';
import 'package:driver/src/features/dashboard/presentation/pages/dashboard_page.dart';
import 'package:driver/src/features/profile/presentation/bloc/verification/driver_verification_cubit.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foundation/foundation.dart';
import 'package:go_router/go_router.dart';
import 'package:maps/maps.dart' hide Route;
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

class _Dashboard extends MockCubit<DashboardState> implements DashboardCubit {}

class _RideFlow extends MockCubit<RideFlowState> implements RideFlowCubit {}

class _Location extends MockCubit<LocationAccessViewState>
    implements LocationAccessCubit {}

class _Verification extends MockCubit<DriverVerification>
    implements DriverVerificationCubit {}

DriverVerificationCubit _verifiedDriver() {
  final verification = _Verification();
  when(() => verification.state).thenReturn(DriverVerification.verified);
  when(verification.load).thenAnswer((_) async {});
  return verification;
}

class _TripObserver extends NavigatorObserver {
  int pushes = 0;
  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (route.settings.name == ActiveRideRoutes.trip) pushes++;
  }
}

void main() {
  for (final status in ['accepted', 'arrived', 'in_transit']) {
    for (final scenario in [
      'assignment',
      'nestedNavigator',
      'restored',
      'retry',
      'review',
      'closedDuringReview',
    ]) {
      if (scenario == 'closedDuringReview' && status != 'accepted') continue;
      final reviewing =
          scenario == 'review' || scenario == 'closedDuringReview';
      testWidgets(
        'opens the $status trip stage after $scenario once and keeps bookings accessible after Back',
        (tester) async {
          final dashboard = _Dashboard();
          final flow = _RideFlow();
          final location = _Location();
          final states = StreamController<DashboardState>();
          final lifecycle = AppLifecycleCoordinator();
          final realtime = RealtimeWebSocketClient(
            uri: Uri.parse('ws://example.test'),
            tokenProvider: () async => null,
          );
          final trip = RideSnapshot(
            id: 'trip',
            status: status,
            createdAt: reviewing
                ? DateTime.now().subtract(const Duration(days: 1))
                : null,
            pickupName: 'Pickup',
            dropoffName: 'Destination',
            distanceKm: 2,
            durationMinutes: 5,
            fareAmount: 2800,
          );
          whenListen(
            dashboard,
            states.stream,
            initialState: scenario == 'restored'
                ? DashboardState(activeRides: [trip])
                : const DashboardState(),
          );
          when(() => flow.state).thenReturn(const RideFlowInitial());
          when(() => location.state).thenReturn(const LocationAccessReady());
          when(
            () => dashboard.loadDispatchSnapshot(
              includeOffers: false,
              silent: true,
            ),
          ).thenAnswer((_) async => true);
          when(() => dashboard.removeExpiredRideOffers()).thenReturn(false);
          when(() => dashboard.removeActiveRide('trip')).thenAnswer((_) {
            states.add(const DashboardState());
          });
          var fetchCount = 0;
          when(() => dashboard.fetchAuthoritativeRide('trip'))
              .thenAnswer((_) async {
                fetchCount++;
                if (scenario == 'closedDuringReview' && fetchCount > 1) {
                  return const RideSnapshot(
                    id: 'trip',
                    status: 'cancelled',
                    pickupName: 'Pickup',
                    dropoffName: 'Destination',
                  );
                }
                return scenario == 'retry' && fetchCount == 1 ? null : trip;
              });
          when(
            () => flow.resumeRide(
              rideId: any(named: 'rideId'),
              status: any(named: 'status'),
              passengerName: any(named: 'passengerName'),
              passengerId: any(named: 'passengerId'),
              distanceKm: any(named: 'distanceKm'),
              pickupLatitude: any(named: 'pickupLatitude'),
              pickupLongitude: any(named: 'pickupLongitude'),
              destinationLatitude: any(named: 'destinationLatitude'),
              destinationLongitude: any(named: 'destinationLongitude'),
              arrivedAt: any(named: 'arrivedAt'),
              waitingUntil: any(named: 'waitingUntil'),
            ),
          ).thenAnswer((_) async => true);
          final observer = _TripObserver();
          final router = GoRouter(
            observers: [observer],
            routes: [
              if (scenario == 'nestedNavigator')
                ShellRoute(
                  builder: (_, _, child) => child,
                  routes: [
                    GoRoute(
                      path: '/',
                      builder: (_, _) => DashboardPage(
                        lifecycleCoordinator: lifecycle,
                        realtimeClient: realtime,
                      ),
                    ),
                  ],
                )
              else
                GoRoute(
                  path: '/',
                  builder: (_, _) => DashboardPage(
                    lifecycleCoordinator: lifecycle,
                    realtimeClient: realtime,
                  ),
                ),
              GoRoute(
                path: ActiveRideRoutes.fullTripPath,
                name: ActiveRideRoutes.trip,
                builder: (_, state) {
                  expect(state.extra, isA<DriverTripRouteExtra>());
                  return const Scaffold(body: Text('Active trip'));
                },
              ),
            ],
          );
          await tester.pumpWidget(
            MultiBlocProvider(
              providers: [
                BlocProvider<DashboardCubit>.value(value: dashboard),
                BlocProvider<DriverVerificationCubit>.value(
                  value: _verifiedDriver(),
                ),
                BlocProvider<RideFlowCubit>.value(value: flow),
                BlocProvider<LocationAccessCubit>.value(value: location),
              ],
              child: MaterialApp.router(
                theme: AppTheme.main,
                routerConfig: router,
              ),
            ),
          );
          await tester.pump();
          if (scenario != 'restored') {
            states.add(DashboardState(activeRides: [trip]));
          }
          if (reviewing) {
            for (
              var frame = 0;
              frame < 8 && find.text('Review this trip').evaluate().isEmpty;
              frame++
            ) {
              await tester.pump(const Duration(milliseconds: 100));
            }
          } else if (scenario == 'nestedNavigator') {
            for (var frame = 0; frame < 12; frame++) {
              await tester.pump(const Duration(milliseconds: 100));
            }
            expect(observer.pushes, 1);
            expect(find.text('Active trip'), findsOneWidget);
          } else {
            await tester.pumpAndSettle();
          }
          if (reviewing) {
            expect(find.text('Review this trip'), findsOneWidget);
            await tester.tap(find.text('Open trip'));
            await tester.pumpAndSettle();
          }
          if (scenario == 'retry') {
            expect(
              find.text(
                'Your trip could not be opened. Refresh its status and try again.',
              ),
              findsOneWidget,
            );
            await tester.tap(find.text('Try again'));
            await tester.pumpAndSettle();
          }
          expect(
            find.text('Active trip'),
            scenario == 'closedDuringReview' ? findsNothing : findsOneWidget,
          );
          if (scenario == 'closedDuringReview') {
            verify(() => dashboard.removeActiveRide('trip')).called(1);
          }
          verify(() => dashboard.fetchAuthoritativeRide('trip'))
              .called(scenario == 'retry' || reviewing ? 2 : 1);
          if (scenario == 'nestedNavigator') {
            states.add(DashboardState(activeRides: [trip], earnings: 1));
            await tester.pumpAndSettle();
            expect(find.text('Active trip'), findsOneWidget);
            router.pop();
            await tester.pumpAndSettle();
            expect(router.routeInformationProvider.value.uri.path, '/');
            expect(find.text('1 / 5 active bookings'), findsOneWidget);
            expect(observer.pushes, 1);
            states.add(DashboardState(activeRides: [trip], earnings: 2));
            await tester.pumpAndSettle();
            expect(router.routeInformationProvider.value.uri.path, '/');
            expect(find.text('1 / 5 active bookings'), findsOneWidget);
            expect(observer.pushes, 1);
            states.add(
              DashboardState(
                activeRides: [trip],
                errorMessage: 'Check your internet and try again.',
              ),
            );
            await tester.pumpAndSettle();
            expect(find.byType(SnackBar), findsNothing);
          }
          expect(find.text('Continue Navigation'), findsNothing);
          expect(find.textContaining('Booking ID'), findsNothing);
          await tester.pumpWidget(const SizedBox());
          router.dispose();
          await states.close();
          await lifecycle.dispose();
          await realtime.dispose();
          await dashboard.close();
          await flow.close();
          await location.close();
        },
      );
    }
  }

  testWidgets(
    'accepting a second booking from an open trip switches to the new trip',
    (tester) async {
      final dashboard = _Dashboard();
      final flow = _RideFlow();
      final location = _Location();
      final states = StreamController<DashboardState>.broadcast();
      final lifecycle = AppLifecycleCoordinator();
      final realtime = RealtimeWebSocketClient(
        uri: Uri.parse('ws://example.test'),
        tokenProvider: () async => null,
      );
      const firstTrip = RideSnapshot(
        id: 'trip-1',
        status: 'accepted',
        pickupName: 'First Pickup',
        dropoffName: 'First Destination',
        distanceKm: 2,
        durationMinutes: 5,
        fareAmount: 2800,
      );
      const secondTrip = RideSnapshot(
        id: 'trip-2',
        status: 'accepted',
        pickupName: 'Second Pickup',
        dropoffName: 'Second Destination',
        distanceKm: 3,
        durationMinutes: 8,
        fareAmount: 3500,
      );
      const secondBid = <String, dynamic>{
        'id': 'session-2',
        'target_driver_id': 42,
        'offered_fare': 3500,
        'pickup_name': 'Second Pickup',
        'dropoff_name': 'Second Destination',
      };

      var currentState = const DashboardState(isOnline: true);
      when(() => dashboard.state).thenAnswer((_) => currentState);
      when(() => dashboard.stream).thenAnswer((_) => states.stream);
      void emitDashboard(DashboardState next) {
        currentState = next;
        states.add(next);
      }

      when(() => flow.state).thenReturn(const RideFlowInitial());
      when(() => location.state).thenReturn(const LocationAccessReady());
      when(
        () => dashboard.loadDispatchSnapshot(
          includeOffers: any(named: 'includeOffers'),
          silent: any(named: 'silent'),
          force: any(named: 'force'),
        ),
      ).thenAnswer((_) async => true);
      when(() => dashboard.removeExpiredRideOffers()).thenReturn(false);
      when(
        () => dashboard.refreshOnlinePresence(
          lat: any(named: 'lat'),
          lng: any(named: 'lng'),
        ),
      ).thenAnswer((_) async => true);
      when(() => dashboard.fetchAuthoritativeRide('trip-1'))
          .thenAnswer((_) async => firstTrip);
      when(() => dashboard.fetchAuthoritativeRide('trip-2'))
          .thenAnswer((_) async => secondTrip);
      when(
        () => dashboard.submitRideOffer(sessionId: 'session-2', farePesos: 35),
      ).thenAnswer((_) async {
        emitDashboard(
          const DashboardState(
            isOnline: true,
            activeRides: [firstTrip, secondTrip],
          ),
        );
        return true;
      });
      when(
        () => flow.resumeRide(
          rideId: any(named: 'rideId'),
          status: any(named: 'status'),
          passengerName: any(named: 'passengerName'),
          passengerId: any(named: 'passengerId'),
          distanceKm: any(named: 'distanceKm'),
          pickupLatitude: any(named: 'pickupLatitude'),
          pickupLongitude: any(named: 'pickupLongitude'),
          destinationLatitude: any(named: 'destinationLatitude'),
          destinationLongitude: any(named: 'destinationLongitude'),
          arrivedAt: any(named: 'arrivedAt'),
          waitingUntil: any(named: 'waitingUntil'),
        ),
      ).thenAnswer((_) async => true);

      final observer = _TripObserver();
      final openedTrips = <String?>[];
      final router = GoRouter(
        observers: [observer],
        routes: [
          GoRoute(
            path: '/',
            builder: (_, _) => DashboardPage(
              lifecycleCoordinator: lifecycle,
              realtimeClient: realtime,
            ),
          ),
          GoRoute(
            path: ActiveRideRoutes.fullTripPath,
            name: ActiveRideRoutes.trip,
            builder: (_, state) {
              final extra = state.extra! as DriverTripRouteExtra;
              if (openedTrips.lastOrNull != extra.rideId) {
                openedTrips.add(extra.rideId);
              }
              return Scaffold(body: Text('Active trip ${extra.rideId}'));
            },
          ),
        ],
      );

      await tester.pumpWidget(
        MultiBlocProvider(
          providers: [
            BlocProvider<DashboardCubit>.value(value: dashboard),
            BlocProvider<DriverVerificationCubit>.value(
              value: _verifiedDriver(),
            ),
            BlocProvider<RideFlowCubit>.value(value: flow),
            BlocProvider<LocationAccessCubit>.value(value: location),
          ],
          child: MaterialApp.router(theme: AppTheme.main, routerConfig: router),
        ),
      );
      await tester.pump();

      emitDashboard(
        const DashboardState(isOnline: true, activeRides: [firstTrip]),
      );
      await tester.pumpAndSettle();
      expect(find.text('Active trip trip-1'), findsOneWidget);
      expect(observer.pushes, 1);

      emitDashboard(
        const DashboardState(
          isOnline: true,
          activeRides: [firstTrip],
          activeBids: [secondBid],
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Request for you'), findsOneWidget);
      expect(find.text('Second Pickup'), findsOneWidget);

      await tester.tap(find.text('Accept ride'));
      await tester.pumpAndSettle();
      expect(find.text('Active trip trip-2'), findsOneWidget);
      expect(find.text('Active trip trip-1'), findsNothing);
      expect(find.text('Ride added to your active trips.'), findsNothing);
      expect(observer.pushes, 2);
      expect(openedTrips, ['trip-1', 'trip-2']);
      verify(
        () => flow.resumeRide(
          rideId: 'trip-2',
          status: any(named: 'status'),
          passengerName: any(named: 'passengerName'),
          passengerId: any(named: 'passengerId'),
          distanceKm: any(named: 'distanceKm'),
          pickupLatitude: any(named: 'pickupLatitude'),
          pickupLongitude: any(named: 'pickupLongitude'),
          destinationLatitude: any(named: 'destinationLatitude'),
          destinationLongitude: any(named: 'destinationLongitude'),
          arrivedAt: any(named: 'arrivedAt'),
          waitingUntil: any(named: 'waitingUntil'),
        ),
      ).called(1);

      await tester.pumpWidget(const SizedBox());
      router.dispose();
      await states.close();
      await lifecycle.dispose();
      await realtime.dispose();
      await dashboard.close();
      await flow.close();
      await location.close();
    },
  );

  testWidgets(
    'dismissing trip recovery review with Not now keeps driver on dashboard without error',
    (tester) async {
      final dashboard = _Dashboard();
      final flow = _RideFlow();
      final location = _Location();
      final states = StreamController<DashboardState>.broadcast();
      final lifecycle = AppLifecycleCoordinator();
      final realtime = RealtimeWebSocketClient(
        uri: Uri.parse('ws://example.test'),
        tokenProvider: () async => null,
      );
      final staleTrip = RideSnapshot(
        id: 'trip-stale',
        status: 'accepted',
        createdAt: DateTime.now().subtract(const Duration(days: 1)),
        pickupName: 'Pickup',
        dropoffName: 'Destination',
        distanceKm: 2,
        durationMinutes: 5,
        fareAmount: 2800,
      );
      whenListen(
        dashboard,
        states.stream,
        initialState: DashboardState(activeRides: [staleTrip]),
      );
      when(() => flow.state).thenReturn(const RideFlowInitial());
      when(() => location.state).thenReturn(const LocationAccessReady());
      when(
        () =>
            dashboard.loadDispatchSnapshot(includeOffers: false, silent: true),
      ).thenAnswer((_) async => true);
      when(() => dashboard.removeExpiredRideOffers()).thenReturn(false);
      when(() => dashboard.fetchAuthoritativeRide('trip-stale'))
          .thenAnswer((_) async => staleTrip);

      final router = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (_, _) => DashboardPage(
              lifecycleCoordinator: lifecycle,
              realtimeClient: realtime,
            ),
          ),
          GoRoute(
            path: ActiveRideRoutes.fullTripPath,
            name: ActiveRideRoutes.trip,
            builder: (_, _) => const Scaffold(body: Text('Trip route opened')),
          ),
        ],
      );
      addTearDown(() async {
        router.dispose();
        await states.close();
        await lifecycle.dispose();
        await realtime.dispose();
        await dashboard.close();
        await flow.close();
        await location.close();
      });

      await tester.pumpWidget(
        MultiBlocProvider(
          providers: [
            BlocProvider<DashboardCubit>.value(value: dashboard),
            BlocProvider<DriverVerificationCubit>.value(
              value: _verifiedDriver(),
            ),
            BlocProvider<RideFlowCubit>.value(value: flow),
            BlocProvider<LocationAccessCubit>.value(value: location),
          ],
          child: MaterialApp.router(theme: AppTheme.main, routerConfig: router),
        ),
      );
      await tester.pump();
      for (
        var frame = 0;
        frame < 8 && find.text('Review this trip').evaluate().isEmpty;
        frame++
      ) {
        await tester.pump(const Duration(milliseconds: 100));
      }

      expect(find.text('Review this trip'), findsOneWidget);
      expect(find.text('Not now'), findsOneWidget);

      await tester.tap(find.text('Not now'));
      await tester.pumpAndSettle();

      expect(find.text('Trip route opened'), findsNothing);
      expect(router.routeInformationProvider.value.uri.path, '/');
      verifyNever(
        () => flow.resumeRide(
          rideId: any(named: 'rideId'),
          status: any(named: 'status'),
          passengerName: any(named: 'passengerName'),
          passengerId: any(named: 'passengerId'),
          distanceKm: any(named: 'distanceKm'),
          pickupLatitude: any(named: 'pickupLatitude'),
          pickupLongitude: any(named: 'pickupLongitude'),
          destinationLatitude: any(named: 'destinationLatitude'),
          destinationLongitude: any(named: 'destinationLongitude'),
          arrivedAt: any(named: 'arrivedAt'),
          waitingUntil: any(named: 'waitingUntil'),
        ),
      );
      expect(
        find.text(
          'Your trip could not be opened. Refresh its status and try again.',
        ),
        findsNothing,
      );
      expect(find.text('1 / 5 active bookings'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    },
  );
}
