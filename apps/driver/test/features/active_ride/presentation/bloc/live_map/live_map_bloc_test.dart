// ignore_for_file: invalid_use_of_internal_member

import 'dart:typed_data';

import 'package:driver/src/features/active_ride/domain/repositories/ride_repository.dart';
import 'package:driver/src/features/active_ride/presentation/bloc/live_map/live_map_bloc.dart';
import 'package:flutter/widgets.dart' hide Route;
import 'package:flutter_test/flutter_test.dart';
import 'package:foundation/foundation.dart';
// ignore: depend_on_referenced_packages
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart' show MapboxMap;
import 'package:mapbox_maps_flutter_platform_interface/mapbox_maps_flutter_platform_interface_internal.dart'
    hide Size;
import 'package:maps/maps.dart';
import 'package:mocktail/mocktail.dart';

class _RideRepository extends Mock implements RideRepository {}

class _MapService extends Mock implements MapNativeService {}

void main() {
  setUpAll(() {
    registerFallbackValue(RoutePreference.fastest);
    registerFallbackValue(RouteProfile.driving);
  });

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
    var refreshes = 1;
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
    final bloc = LiveMapBloc(
      rideRepository: _RideRepository(),
      readVehicleType: () async => null,
    );
    addTearDown(bloc.close);
    expect(bloc.isFollowingRoute, isTrue);

    bloc.add(const FollowRouteCameraEvent(follow: false));
    await pumpEventQueue();
    expect(bloc.isFollowingRoute, isFalse);

    bloc.add(const FollowRouteCameraEvent(follow: true));
    await pumpEventQueue();
    expect(bloc.isFollowingRoute, isTrue);
  });

  test('the vehicle faces the route to the pickup and then onwards', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    const driverLatitude = 7.8;
    final service = _MapService();
    MapLookupService.configure(service);
    addTearDown(MapLookupService.clearLookupCaches);
    final annotations = _TestAnnotations();
    final bloc = LiveMapBloc(
      rideRepository: _RideRepository(),
      readVehicleType: () async => 'Bao Bao',
    );
    addTearDown(bloc.close);
    Future<List<double?>> bearingsToward(
      double targetLatitude, {
      required double firstTurnLongitude,
    }) async {
      when(
        () => service.getRoute(
          originLatitude: any(named: 'originLatitude'),
          originLongitude: any(named: 'originLongitude'),
          destinationLatitude: any(named: 'destinationLatitude'),
          destinationLongitude: any(named: 'destinationLongitude'),
          preference: any(named: 'preference'),
          profile: any(named: 'profile'),
          excludePoints: any(named: 'excludePoints'),
        ),
      ).thenAnswer(
        (_) async => Ok(
          Route(
            polylinePoints: [
              [123.4, driverLatitude],
              [firstTurnLongitude, driverLatitude],
              [123.4, targetLatitude],
            ],
            distanceKm: 12,
            durationSeconds: 600,
          ),
        ),
      );
      final previousCount = annotations.points.isEmpty
          ? 0
          : annotations.markerAt(driverLatitude).markers.length;
      final routeShown = bloc.stream.firstWhere(
        (state) => state is LiveMapRouteUpdated,
      );
      bloc.add(
        UpdateLocationsAndDrawRouteEvent(
          driverLatitude: driverLatitude,
          driverLongitude: 123.4,
          passengerLatitude: targetLatitude,
          passengerLongitude: 123.4,
        ),
      );
      await routeShown;
      await Future<void>.delayed(const Duration(milliseconds: 600));
      return [
        for (final marker
            in annotations.markerAt(driverLatitude).markers.skip(previousCount))
          marker.bearing,
      ];
    }

    bloc.add(
      InitializeMapEvent(
        controller: AppMapController(MapboxMap(_TestMap(annotations))),
        defaultLatitude: driverLatitude,
        defaultLongitude: 123.4,
        routeColor: const Color(0xFF000000),
      ),
    );

    final toPickup = await bearingsToward(7.9, firstTurnLongitude: 123.5);
    expect(toPickup.first, closeTo(0, 0.1));
    expect(toPickup.last, closeTo(90, 0.1));

    final onwards = await bearingsToward(7.7, firstTurnLongitude: 123.3);
    expect(onwards.last, closeTo(270, 0.1));
  });
}

class _TestMap(this.annotations) implements MapboxMapPlatformInterface {
  @override
  final AnnotationManagerPlatformInterface annotations;

  @override
  final StylePlatformInterface style = _TestStyle();

  @override
  Future<CameraOptions> cameraForCoordinateBounds(
    CoordinateBounds bounds,
    MbxEdgeInsets? padding,
    double? bearing,
    double? pitch,
    double? maxZoom,
    ScreenCoordinate? offset,
  ) async => CameraOptions(zoom: 14);

  @override
  Future<void> easeTo(
    CameraOptions cameraOptions,
    MapAnimationOptions? mapAnimationOptions,
  ) async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _TestStyle implements StylePlatformInterface {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _TestAnnotations implements AnnotationManagerPlatformInterface {
  final List<_TestPoints> points = [];

  _TestPoints markerAt(double latitude) =>
      points.singleWhere((point) => point.markers.first.latitude == latitude);

  @override
  Future<PointAnnotationManagerPlatformInterface> createPointAnnotationManager({
    String? id,
    String? below,
  }) async {
    final manager = _TestPoints();
    points.add(manager);
    return manager;
  }

  @override
  Future<PolylineAnnotationManagerPlatformInterface>
  createPolylineAnnotationManager({String? id, String? below}) async =>
      _TestLines();

  @override
  Future<void> removeAnnotationManager(
    BaseAnnotationManagerPlatformInterface manager,
  ) async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _TestPoints implements PointAnnotationManagerPlatformInterface {
  final List<({double latitude, double? bearing})> markers = [];

  @override
  String get id => 'points';

  @override
  Future<void> setIconRotationAlignment(
    IconRotationAlignment iconRotationAlignment,
  ) async {}

  @override
  Future<PointAnnotation> create(PointAnnotationOptions options) async {
    markers.add((
      latitude: options.geometry.coordinates.lat.toDouble(),
      bearing: options.iconRotate,
    ));
    return PointAnnotation(
      id: 'point',
      geometry: options.geometry,
      iconRotate: options.iconRotate,
      iconSize: options.iconSize,
      symbolSortKey: options.symbolSortKey,
    );
  }

  @override
  Future<void> update(PointAnnotation annotation) async => markers.add((
    latitude: annotation.geometry.coordinates.lat.toDouble(),
    bearing: annotation.iconRotate,
  ));

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _TestLines implements PolylineAnnotationManagerPlatformInterface {
  final List<PolylineAnnotation> _lines = [];

  @override
  String get id => 'lines';

  @override
  Future<PolylineAnnotation> create(PolylineAnnotationOptions options) async {
    final line = PolylineAnnotation(id: 'line', geometry: options.geometry);
    _lines.add(line);
    return line;
  }

  @override
  Future<List<PolylineAnnotation>> getAnnotations() async => _lines;

  @override
  Future<void> update(PolylineAnnotation annotation) async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
