// ignore_for_file: invalid_use_of_internal_member

import 'dart:async';
import 'dart:typed_data';

import 'package:design_system/design_system.dart'
    show AppPalette, AppStatusColors;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart' as mapbox;
import 'package:mapbox_maps_flutter_platform_interface/mapbox_maps_flutter_platform_interface_internal.dart';
import 'package:maps/maps.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('annotation manager cleanup', () {
    for (final removalFails in [false, true]) {
      test('removes an owned manager once (failure: $removalFails)', () async {
        final annotations = _TestAnnotations(removalFails: removalFails);
        final controller = AppMapController(
          mapbox.MapboxMap(_TestMap(annotations)),
        );
        final manager = await MapAnnotationService.addMarker(
          controller,
          7.8,
          123.4,
        );

        await MapAnnotationService.clearAnnotations(manager);
        await MapAnnotationService.clearAnnotations(manager);

        expect(annotations.removalCalls, 1);
        expect(annotations.point.deleteAllCalls, 0);
      });
    }

    test('concurrent cleanup waits for the same removal', () async {
      final removal = Completer<void>();
      final annotations = _TestAnnotations(removal: removal);
      final controller = AppMapController(
        mapbox.MapboxMap(_TestMap(annotations)),
      );
      final manager = await MapAnnotationService.addMarker(
        controller,
        7.8,
        123.4,
      );
      var secondCompleted = false;

      final first = MapAnnotationService.clearAnnotations(manager);
      final second = MapAnnotationService.clearAnnotations(manager).then((_) {
        secondCompleted = true;
      });
      await Future<void>.delayed(Duration.zero);
      final callsBeforeCompletion = annotations.removalCalls;
      final completedBeforeRemoval = secondCompleted;
      removal.complete();
      await Future.wait([first, second]);

      expect(callsBeforeCompletion, 1);
      expect(completedBeforeRemoval, isFalse);
      expect(annotations.point.deleteAllCalls, 0);
    });

    test('clears an externally created manager once', () async {
      final point = _TestPoint();
      final manager = mapbox.PointAnnotationManager(point);

      await MapAnnotationService.clearAnnotations(manager);
      await MapAnnotationService.clearAnnotations(manager);

      expect(point.deleteAllCalls, 1);
    });
  });

  test('trip markers keep one screen-space size and role colors', () {
    expect(TripMapMarkerStyle.pinIconSize, greaterThan(1.0));
    expect(TripMapMarkerStyle.colorFor(isOrigin: true), AppPalette.obsidian);
    expect(
      TripMapMarkerStyle.colorFor(isOrigin: false),
      AppStatusColors.success,
    );
  });

  test('marker motion follows the shortest bearing arc', () {
    expect(
      MapMarkerMotion.interpolateBearing(350, 10, 0.5),
      closeTo(0, 0.0001),
    );
    expect(
      MapMarkerMotion.bearingBetween(
        startLatitude: 7.8,
        startLongitude: 123.4,
        targetLatitude: 7.8,
        targetLongitude: 123.5,
      ),
      closeTo(89.99, 0.5),
    );
  });

  test('a vehicle faces its route, then its target, until it arrives', () {
    double? bearing({double latitude = 7.8, Float64List? route}) =>
        MapMarkerMotion.vehicleBearing(
          latitude: latitude,
          longitude: 123.4,
          targetLatitude: 7.7,
          targetLongitude: 123.4,
          route: route,
        );
    final eastFirst = Float64List.fromList([123.4, 7.8, 123.5, 7.8]);

    expect(bearing(route: eastFirst), closeTo(90, 0.1));
    expect(bearing(), closeTo(180, 0.1));
    expect(bearing(latitude: 7.75, route: eastFirst), closeTo(180, 0.1));
    expect(bearing(latitude: 7.70001), isNull);
  });

  group('polyline annotations', () {
    test(
      'addPolyline and replacePolyline filter invalid points in a single pass',
      () async {
        final annotations = _TestAnnotations();
        final controller = AppMapController(
          mapbox.MapboxMap(_TestMap(annotations)),
        );

        final manager = await MapAnnotationService.addPolyline(
          controller,
          const [
            [123.4, 7.8],
            [double.nan, 7.9],
            [123.5, 7.9],
          ],
        );
        expect(annotations.polyline.createdCoordinates, hasLength(2));

        await MapAnnotationService.replacePolyline(manager, const [
          [123.6, 8.0],
          [123.7, 95.0],
          [123.8, 8.1],
        ]);
        expect(annotations.polyline.updatedCoordinates, hasLength(2));

        await expectLater(
          () => MapAnnotationService.addPolyline(controller, const [
            [123.4, 7.8],
            [double.nan, 7.9],
          ]),
          throwsArgumentError,
        );
      },
    );
  });

  group('vehicle marker', () {
    test('turns a known vehicle in the direction it moves', () async {
      final annotations = _TestAnnotations();
      final controller = AppMapController(
        mapbox.MapboxMap(_TestMap(annotations)),
      );
      final manager = await MapAnnotationService.addMarker(
        controller,
        7.8,
        123.4,
        vehicleType: 'Tricycle',
        bearing: 180,
      );
      final created = annotations.point.createdOptions.single;
      expect(created.iconAnchor, mapbox.IconAnchor.CENTER);
      expect(created.iconRotate, 180);
      expect(
        annotations.point.rotationAlignment,
        mapbox.IconRotationAlignment.MAP,
      );
      expect(created.iconSize, 1);

      await MapAnnotationService.replaceMarker(
        manager,
        7.8,
        123.5,
        vehicleType: 'Tricycle',
        animate: true,
      );
      final moves = annotations.point.updatedAnnotations;
      expect(moves, isNotEmpty);
      expect(moves.last.iconRotate, closeTo(90, 0.1));
      expect(moves.map((move) => move.image), everyElement(isNull));
    });

    test('ignores GPS drift but follows a slow vehicle', () async {
      const metre = 1 / 111194.9;
      final annotations = _TestAnnotations();
      final controller = AppMapController(
        mapbox.MapboxMap(_TestMap(annotations)),
      );
      final manager = await MapAnnotationService.addMarker(
        controller,
        7.8,
        123.4,
        vehicleType: 'Bao Bao',
        bearing: 90,
      );
      Future<double?> moveSouth(double metres) async {
        await MapAnnotationService.replaceMarker(
          manager,
          7.8 - metres * metre,
          123.4,
          vehicleType: 'Bao Bao',
        );
        return annotations.point.updatedAnnotations.last.iconRotate;
      }

      expect(await moveSouth(2), 90);
      expect(await moveSouth(4), 90);
      expect(await moveSouth(6), closeTo(180, 0.1));
    });

    test('changes the pin once the vehicle becomes known', () async {
      final annotations = _TestAnnotations();
      final controller = AppMapController(
        mapbox.MapboxMap(_TestMap(annotations)),
      );
      final manager = await MapAnnotationService.addMarker(
        controller,
        7.8,
        123.4,
      );
      await MapAnnotationService.replaceMarker(
        manager,
        7.8,
        123.4,
        vehicleType: 'Bao Bao',
      );
      final update = annotations.point.updatedAnnotations.single;
      expect(update.image, isNotNull);
      expect(update.iconAnchor, mapbox.IconAnchor.CENTER);
    });

    test('keeps the pin for an unknown vehicle', () async {
      final annotations = _TestAnnotations();
      final controller = AppMapController(
        mapbox.MapboxMap(_TestMap(annotations)),
      );
      await MapAnnotationService.addMarker(
        controller,
        7.8,
        123.4,
        vehicleType: 'Sedan',
      );
      final created = annotations.point.createdOptions.single;
      expect(created.iconAnchor, mapbox.IconAnchor.BOTTOM);
      expect(created.iconSize, TripMapMarkerStyle.pinIconSize);
      expect(
        created.image,
        await MarkerBitmapRenderer.getOrRender(TripMapMarkerStyle.tripLocation),
      );
    });

    test('keeps a pin upright when it moves to another place', () async {
      final annotations = _TestAnnotations();
      final controller = AppMapController(
        mapbox.MapboxMap(_TestMap(annotations)),
      );
      final manager = await MapAnnotationService.addMarker(
        controller,
        7.8,
        123.4,
        isOrigin: true,
        bearing: 90,
      );
      expect(annotations.point.createdOptions.single.iconRotate, 0);
      await MapAnnotationService.replaceMarker(manager, 7.8, 123.3);
      await MapAnnotationService.replaceMarker(
        manager,
        7.8,
        123.2,
        bearing: 90,
      );
      expect(
        annotations.point.updatedAnnotations.map((move) => move.iconRotate),
        [0, 0],
      );
    });

    test('draws each vehicle differently', () async {
      final [tricycle, baoBao] = await Future.wait([
        for (final type in ['Tricycle', 'Bao Bao'])
          MarkerBitmapRenderer.getOrRender(
            TripMapMarkerStyle.ownLocation,
            vehicleType: type,
          ),
      ]);
      expect(tricycle, isNot(baoBao));
    });
  });

  group('marker replacement', () {
    test('skips redundant image upload when marker style is unchanged and isolates concurrent maps', () async {
      final annotationsA = _TestAnnotations();
      final annotationsB = _TestAnnotations();
      final controllerA = AppMapController(
        mapbox.MapboxMap(_TestMap(annotationsA)),
      );
      final controllerB = AppMapController(
        mapbox.MapboxMap(_TestMap(annotationsB)),
      );

      final managerA = await MapAnnotationService.addMarker(
        controllerA,
        7.8,
        123.4,
        isOrigin: true,
      );
      final managerB = await MapAnnotationService.addMarker(
        controllerB,
        7.9,
        123.5,
        isOrigin: true,
      );

      await MapAnnotationService.replaceMarker(
        managerA,
        7.81,
        123.41,
        isOrigin: true,
      );
      expect(annotationsA.point.updatedAnnotations, hasLength(1));
      expect(annotationsA.point.updatedAnnotations.single.image, isNull);

      await MapAnnotationService.replaceMarker(
        managerB,
        7.91,
        123.51,
        isOrigin: false,
      );
      expect(annotationsB.point.updatedAnnotations, hasLength(1));
      expect(annotationsB.point.updatedAnnotations.single.image, isNotNull);
    });

    test(
      'moves a marker without reading it back or resending its image',
      () async {
        final annotations = _TestAnnotations();
        final controller = AppMapController(
          mapbox.MapboxMap(_TestMap(annotations)),
        );
        final manager = await MapAnnotationService.addMarker(
          controller,
          7.8,
          123.4,
          isOrigin: true,
        );

        await MapAnnotationService.replaceMarker(
          manager,
          7.81,
          123.41,
          isOrigin: false,
          animate: true,
        );
        final moves = annotations.point.updatedAnnotations;
        expect(moves, hasLength(8));
        expect(moves.first.image, isNotNull);
        expect(moves.skip(1).map((move) => move.image), everyElement(isNull));

        await MapAnnotationService.replaceMarker(
          manager,
          7.81,
          123.41,
          isOrigin: false,
        );
        expect(moves, hasLength(8));
        expect(annotations.point.readCalls, 0);
      },
    );
  });
}

class _TestMap(this.annotations) implements MapboxMapPlatformInterface {
  @override
  final AnnotationManagerPlatformInterface annotations;

  @override
  final StylePlatformInterface style = _TestStyle();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _TestStyle implements StylePlatformInterface {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _TestAnnotations({this.removalFails = false, this.removal})
    implements AnnotationManagerPlatformInterface {
  final bool removalFails;
  final Completer<void>? removal;
  final point = _TestPoint();
  final polyline = _TestPolyline();
  int removalCalls = 0;

  @override
  Future<PointAnnotationManagerPlatformInterface> createPointAnnotationManager({
    String? id,
    String? below,
  }) async => point;

  @override
  Future<PolylineAnnotationManagerPlatformInterface>
  createPolylineAnnotationManager({String? id, String? below}) async =>
      polyline;

  @override
  Future<void> removeAnnotationManager(
    BaseAnnotationManagerPlatformInterface manager,
  ) async {
    removalCalls++;
    if (removalFails) {
      throw MissingPluginException('annotation#remove_manager');
    }
    await removal?.future;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _TestPolyline implements PolylineAnnotationManagerPlatformInterface {
  List<mapbox.Position>? createdCoordinates;
  List<mapbox.Position>? updatedCoordinates;
  final List<PolylineAnnotation> _annotations = [];

  @override
  String get id => '3';

  @override
  Future<PolylineAnnotation> create(PolylineAnnotationOptions options) async {
    createdCoordinates = options.geometry.coordinates;
    final annotation = PolylineAnnotation(
      id: 'polyline',
      geometry: options.geometry,
    );
    _annotations.add(annotation);
    return annotation;
  }

  @override
  Future<List<PolylineAnnotation>> getAnnotations() async =>
      List<PolylineAnnotation>.from(_annotations);

  @override
  Future<void> update(PolylineAnnotation annotation) async {
    updatedCoordinates = annotation.geometry.coordinates;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _TestPoint implements PointAnnotationManagerPlatformInterface {
  int deleteAllCalls = 0;
  final List<PointAnnotation> _annotations = [];
  final List<PointAnnotation> updatedAnnotations = [];
  final List<PointAnnotationOptions> createdOptions = [];

  @override
  String get id => '2';

  @override
  Future<PointAnnotation> create(PointAnnotationOptions options) async {
    createdOptions.add(options);
    final annotation = PointAnnotation(id: 'point', geometry: options.geometry);
    _annotations.add(annotation);
    return annotation;
  }

  @override
  Future<List<PointAnnotation>> getAnnotations() async {
    readCalls++;
    return List<PointAnnotation>.from(_annotations);
  }

  int readCalls = 0;
  mapbox.IconRotationAlignment? rotationAlignment;

  @override
  Future<void> setIconRotationAlignment(
    mapbox.IconRotationAlignment iconRotationAlignment,
  ) async => rotationAlignment = iconRotationAlignment;

  @override
  Future<void> update(PointAnnotation annotation) async {
    // The platform channel copies the annotation when it is sent.
    updatedAnnotations.add(
      PointAnnotation(
        id: annotation.id,
        geometry: annotation.geometry,
        image: annotation.image,
        iconRotate: annotation.iconRotate,
        iconAnchor: annotation.iconAnchor,
      ),
    );
  }

  @override
  Future<void> deleteAll() async {
    deleteAllCalls++;
    _annotations.clear();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
