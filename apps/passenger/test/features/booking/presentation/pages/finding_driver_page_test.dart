import 'package:bloc_test/bloc_test.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mapbox_maps_flutter_platform_interface/mapbox_maps_flutter_platform_interface_internal.dart';
import 'package:maps/maps.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:passenger/src/features/booking/domain/entities/bid_session_trip.dart';
import 'package:passenger/src/features/booking/presentation/bloc/booking/booking_bloc.dart';
import 'package:passenger/src/features/booking/presentation/bloc/live_map/live_map_bloc.dart';
import 'package:passenger/src/features/booking/presentation/bloc/nearby_drivers/nearby_drivers_cubit.dart';
import 'package:passenger/src/features/booking/presentation/pages/finding_driver_page.dart';
import 'package:passenger/src/features/driver_profile/domain/repositories/driver_profile_repository.dart';
import 'package:passenger/src/features/home/home_routes.dart';

class _MockBookingBloc extends MockBloc<BookingEvent, BookingState>
    implements BookingBloc {}

class _MockNearbyDriversCubit extends MockCubit<NearbyDriversState>
    implements NearbyDriversCubit {}

class _MockLiveMapBloc extends MockBloc<LiveMapEvent, LiveMapState>
    implements LiveMapBloc {}

class _MockProfileRepository extends Mock implements DriverProfileRepository {}

final class _TestMapPlatform extends MapboxMapsFlutterPlatform {
  @override
  Widget buildView({
    required String styleUri,
    PlatformMapCreatedCallback? onMapCreated,
    ViewportState? viewport,
    ViewportTransition? viewportTransition,
    void Function(bool)? viewportTransitionCompletion,
    void Function(MapEvent)? onMapEvent,
    MapOptions? mapOptions,
    bool? textureView,
    // ignore: experimental_member_use
    required AndroidPlatformViewHostingMode androidHostingMode,
    Set<Factory<OneSequenceGestureRecognizer>>? gestureRecognizers,
    bool? isOpaque = true,
  }) => const SizedBox.expand();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  test('allows only one home navigation while cancellation is settling', () {
    expect(
      shouldStartFindingDriverHomeNavigation(
        isMounted: true,
        isNavigationInFlight: false,
      ),
      isTrue,
    );
    expect(
      shouldStartFindingDriverHomeNavigation(
        isMounted: true,
        isNavigationInFlight: true,
      ),
      isFalse,
    );
    expect(
      shouldStartFindingDriverHomeNavigation(
        isMounted: false,
        isNavigationInFlight: false,
      ),
      isFalse,
    );
  });

  test('parses route duration strings including hours and minutes', () {
    expect(parseRouteDurationMinutes('1 hr 15 min'), 75);
    expect(parseRouteDurationMinutes('2 hrs 5 mins'), 125);
    expect(parseRouteDurationMinutes('1 hr'), 60);
    expect(parseRouteDurationMinutes('12 min'), 12);
    expect(parseRouteDurationMinutes('4.5 mins'), 4.5);
    expect(parseRouteDurationMinutes(''), isNull);
  });

  test('parses route distance strings in kilometers and meters', () {
    expect(parseRouteDistanceKm('2.4 km'), 2.4);
    expect(parseRouteDistanceKm('450 m'), 0.45);
    expect(parseRouteDistanceKm(''), isNull);
  });

  test('a driver matched before the page opened leads to the trip', () {
    expect(
      tripReadyOnOpen(
        const BookingDriverMatched(
          rideId: 'ride-77',
          matchResult: DriverMatchResult(
            driverId: 'driver-7',
            driverName: 'Kuya Ben',
            vehicleType: 'Sedan',
            plateNumber: 'ABC 123',
            proposedFare: 50,
          ),
        ),
      ),
      (rideId: 'ride-77'),
    );
    expect(
      tripReadyOnOpen(
        const BookingRideRecovered(sessionId: 's-1', rideId: 'ride-78'),
      ),
      (rideId: 'ride-78'),
    );
    expect(tripReadyOnOpen(const BookingInitial()), isNull);
  });

  testWidgets(
    'Back to trip goes to Home instead of popping back to ride selection',
    (tester) async {
      registerFallbackValue(const ResetBookingEvent());
      MapboxMapsFlutterPlatform.instance = _TestMapPlatform();
      final booking = _MockBookingBloc();
      final nearby = _MockNearbyDriversCubit();
      final map = _MockLiveMapBloc();
      const destination = Place(
        id: 'dest-1',
        name: 'City Mall',
        fullAddress: 'City Mall',
        latitude: 14.7,
        longitude: 121.0,
      );
      const trip = BidSessionTrip(
        fare: 65,
        destination: destination,
        distance: '2 km',
        duration: '5 min',
      );
      const findingState = BookingFindingNearbyDrivers(
        trip: trip,
        pickupLat: 14.6,
        pickupLng: 120.9,
      );
      whenListen(
        booking,
        const Stream<BookingState>.empty(),
        initialState: findingState,
      );
      when(() => booking.hasActiveDriverSearch).thenReturn(true);
      when(() => booking.activeDriverSearch).thenReturn(
        const ActiveDriverSearch(trip: trip, pickupLat: 14.6, pickupLng: 120.9),
      );
      when(() => nearby.state).thenReturn(const NearbyDriversState());
      when(() => nearby.stream).thenAnswer((_) => const Stream.empty());
      when(() => map.state).thenReturn(const LiveMapInitial());
      when(() => map.stream).thenAnswer((_) => const Stream.empty());

      final router = GoRouter(
        initialLocation: '/ride-selection',
        routes: [
          GoRoute(
            name: HomeRoutes.home,
            path: HomeRoutes.fullHomePath,
            builder: (_, _) => const Scaffold(body: Text('Home screen')),
          ),
          GoRoute(
            path: '/ride-selection',
            builder: (context, _) => Scaffold(
              body: Column(
                children: [
                  const Text('Ride selection screen'),
                  TextButton(
                    onPressed: () => context.push('/finding-driver'),
                    child: const Text('Find driver'),
                  ),
                ],
              ),
            ),
          ),
          GoRoute(
            path: '/finding-driver',
            builder: (_, _) => MultiBlocProvider(
              providers: [
                BlocProvider<BookingBloc>.value(value: booking),
                BlocProvider<NearbyDriversCubit>.value(value: nearby),
                BlocProvider<LiveMapBloc>.value(value: map),
              ],
              child: FindingDriverPageContent(
                fare: 65,
                distance: '2 km',
                duration: '5 min',
                destination: destination,
                pickupLatitude: 14.6,
                pickupLongitude: 120.9,
                profileRepository: _MockProfileRepository(),
              ),
            ),
          ),
        ],
      );
      addTearDown(router.dispose);

      await tester.pumpWidget(
        MaterialApp.router(theme: AppTheme.main, routerConfig: router),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Find driver'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Back to trip'), findsOneWidget);
      await tester.tap(find.text('Back to trip'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Home screen'), findsOneWidget);
      expect(find.text('Ride selection screen'), findsNothing);
      verifyNever(() => booking.add(any(that: isA<ResetBookingEvent>())));
    },
  );
}
