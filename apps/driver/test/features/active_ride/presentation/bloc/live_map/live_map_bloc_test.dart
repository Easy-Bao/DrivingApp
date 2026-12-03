import 'dart:typed_data';

import 'package:driver/src/features/active_ride/domain/repositories/ride_repository.dart';
import 'package:driver/src/features/active_ride/presentation/bloc/live_map/live_map_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _RideRepository extends Mock implements RideRepository {}

void main() {
  // A straight 2 km road heading north.
  const startLatitude = 7.828;
  const longitude = 123.434;
  const metresPerDegreeLatitude = 111194.9;
  final road = Float64List.fromList([
    longitude,
    startLatitude,
    longitude,
    startLatitude + 2000 / metresPerDegreeLatitude,
  ]);

  test('driving along the route only refreshes it for traffic', () {
    final start = DateTime.utc(2026, 1, 1, 8);
    var fetchedAt = start;
    var refreshes = 1; // The first route request when the trip opened.
    // Fifty metres every four seconds for 160 seconds, as at 45 km/h.
    for (var tick = 1; tick <= 40; tick++) {
      final now = start.add(Duration(seconds: tick * 4));
      final shouldRefresh = shouldRefreshDriverRoute(
        targetChanged: false,
        routeCoordinates: road,
        lastFetchedAt: fetchedAt,
        now: now,
        driverLatitude: startLatitude + tick * 50 / metresPerDegreeLatitude,
        driverLongitude: longitude,
      );
      if (shouldRefresh) {
        refreshes++;
        fetchedAt = now;
      }
    }

    expect(refreshes, lessThanOrEqualTo(2));
  });

  test('leaving the route refreshes it on the next update', () {
    final now = DateTime.utc(2026, 1, 1, 8);
    bool refreshAt(double metresEast) => shouldRefreshDriverRoute(
      targetChanged: false,
      routeCoordinates: road,
      lastFetchedAt: now.subtract(const Duration(seconds: 4)),
      now: now,
      driverLatitude: startLatitude + 0.005,
      driverLongitude:
          longitude + metresEast / (metresPerDegreeLatitude * 0.9907),
    );

    expect(refreshAt(40), isFalse);
    expect(refreshAt(75), isTrue);
  });

  test('a new stop always gets a new route', () {
    expect(
      shouldRefreshDriverRoute(
        targetChanged: true,
        routeCoordinates: road,
        lastFetchedAt: DateTime.utc(2026),
        now: DateTime.utc(2026),
        driverLatitude: startLatitude,
        driverLongitude: longitude,
      ),
      isTrue,
    );
  });

  test('a failed route request is retried after a short wait', () {
    final failedAt = DateTime.utc(2026, 1, 1, 8);
    bool refreshAfter(int seconds) => shouldRefreshDriverRoute(
      targetChanged: false,
      routeCoordinates: null,
      lastFetchedAt: failedAt,
      now: failedAt.add(Duration(seconds: seconds)),
      driverLatitude: startLatitude,
      driverLongitude: longitude,
    );

    expect(refreshAfter(4), isFalse);
    expect(refreshAfter(15), isTrue);
  });

  test('LiveMapState subclasses support value equality', () {
    expect(const LiveMapInitial(), equals(const LiveMapInitial()));
    expect(
      const LiveMapReady(7.828, 123.434),
      equals(const LiveMapReady(7.828, 123.434)),
    );
    expect(
      const LiveMapReady(7.828, 123.434),
      isNot(equals(const LiveMapReady(7.829, 123.434))),
    );
    expect(
      const LiveMapRouteUpdated(
        driverLatitude: 7.8,
        driverLongitude: 123.4,
        passengerLatitude: 7.9,
        passengerLongitude: 123.5,
      ),
      equals(
        const LiveMapRouteUpdated(
          driverLatitude: 7.8,
          driverLongitude: 123.4,
          passengerLatitude: 7.9,
          passengerLongitude: 123.5,
        ),
      ),
    );
    expect(
      const LiveMapRouteUpdated(
        driverLatitude: 7.8,
        driverLongitude: 123.4,
        passengerLatitude: 7.9,
        passengerLongitude: 123.5,
      ),
      isNot(
        equals(
          const LiveMapRouteUpdated(
            driverLatitude: 7.8,
            driverLongitude: 123.4,
            passengerLatitude: null,
            passengerLongitude: null,
          ),
        ),
      ),
    );
  });

  test('route updates differ when the remaining route changes', () {
    expect(
      const LiveMapRouteUpdated(
        driverLatitude: 7.8,
        driverLongitude: 123.4,
        passengerLatitude: null,
        passengerLongitude: null,
        distanceKm: 3.2,
        durationSeconds: 480,
      ),
      isNot(
        equals(
          const LiveMapRouteUpdated(
            driverLatitude: 7.8,
            driverLongitude: 123.4,
            passengerLatitude: null,
            passengerLongitude: null,
            distanceKm: 2.9,
            durationSeconds: 420,
          ),
        ),
      ),
    );
  });

  test('stops framing the route after a manual pan until recentered', () async {
    final bloc = LiveMapBloc(rideRepository: _RideRepository());
    addTearDown(bloc.close);
    expect(bloc.isFollowingRoute, isTrue);

    bloc.add(const FollowRouteCameraEvent(follow: false));
    await pumpEventQueue();
    expect(bloc.isFollowingRoute, isFalse);

    bloc.add(const FollowRouteCameraEvent(follow: true));
    await pumpEventQueue();
    expect(bloc.isFollowingRoute, isTrue);
  });
}
