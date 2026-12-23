// ignore_for_file: invalid_use_of_internal_member

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
// ignore: depend_on_referenced_packages
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart' show MapboxMap;
import 'package:mapbox_maps_flutter_platform_interface/mapbox_maps_flutter_platform_interface_internal.dart'
    hide Size;
import 'package:maps/maps.dart';
import 'package:passenger/src/features/active_ride/active_ride.dart';
import 'package:passenger/src/features/active_ride/presentation/widgets/track_driver_map_controller.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the vehicle faces the pickup, then the destination', () async {
    const driverLatitude = 7.8;
    final annotations = _TestAnnotations();
    final controller = TrackDriverMapController(
      pickupLatitude: 7.9,
      pickupLongitude: 123.4,
      dropoffLatitude: 7.7,
      dropoffLongitude: 123.4,
      resolveRouteColor: () => const Color(0xFF000000),
      resolveViewportPadding: () => EdgeInsets.zero,
      isMounted: () => true,
    );
    addTearDown(controller.dispose);
    controller
      ..onMapCreated(AppMapController(MapboxMap(_TestMap(annotations))))
      ..onMapReady();
    Future<double?> update(
      RideStatus status, {
      List<List<double>>? route,
    }) async {
      await controller.update(
        TrackDriverMapUpdate(
          driverLatitude: driverLatitude,
          driverLongitude: 123.4,
          routePoints: route,
          status: status,
          vehicleType: 'Tricycle',
        ),
      );
      return annotations.markerAt(driverLatitude).markers.last.bearing;
    }

    expect(await update(RideStatus.accepted), closeTo(0, 0.1));
    expect(
      await update(
        RideStatus.accepted,
        route: const [
          [123.4, 7.8],
          [123.5, 7.8],
          [123.4, 7.9],
        ],
      ),
      closeTo(90, 0.1),
    );
    expect(
      await update(
        RideStatus.inTransit,
        route: const [
          [123.4, 7.8],
          [123.3, 7.8],
          [123.4, 7.7],
        ],
      ),
      closeTo(270, 0.1),
    );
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
