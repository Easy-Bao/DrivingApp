// ignore_for_file: invalid_use_of_internal_member

import 'package:flutter_test/flutter_test.dart';
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart' as mapbox;
import 'package:mapbox_maps_flutter_platform_interface/mapbox_maps_flutter_platform_interface_internal.dart';
import 'package:maps/src/presentation/camera_service.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  const manila = LatLng(14.5995, 120.9842);

  group('MapCameraService.shouldFly', () {
    test('glides for a nearby move at street zoom', () {
      expect(
        MapCameraService.shouldFly(
          from: manila,
          fromZoom: 15,
          to: const LatLng(14.6010, 120.9860),
          toZoom: 15,
        ),
        isFalse,
      );
    });

    test('flies when the target is several viewports away', () {
      expect(
        MapCameraService.shouldFly(
          from: manila,
          fromZoom: 15,
          to: const LatLng(14.6760, 121.0437),
          toZoom: 15,
        ),
        isTrue,
      );
    });

    test('glides across a city when zoomed out to city scale', () {
      expect(
        MapCameraService.shouldFly(
          from: manila,
          fromZoom: 11,
          to: const LatLng(14.6760, 121.0437),
          toZoom: 11,
        ),
        isFalse,
      );
    });

    test('flies on a large zoom change in place', () {
      expect(
        MapCameraService.shouldFly(
          from: manila,
          fromZoom: 10,
          to: manila,
          toZoom: 16,
        ),
        isTrue,
      );
    });

    test('ignores zoom when the target keeps the current zoom', () {
      expect(
        MapCameraService.shouldFly(from: manila, fromZoom: 15, to: manila),
        isFalse,
      );
    });
  });

  test(
    'lets the map apply the zoom limit while it fits a short trip',
    () async {
      final map = _Map();
      await MapCameraService.fitBounds(
        AppMapController(mapbox.MapboxMap(map)),
        const [LatLng(7.83, 123.44), LatLng(7.82, 123.43)],
        viewportPadding: const EdgeInsets.fromLTRB(48, 128, 40, 591),
        maxZoom: 15.5,
        animate: false,
      );

      expect(map.maxZoom, 15.5);
      expect(map.padding?.encode(), [128.0, 48.0, 591.0, 40.0]);
      expect(map.shown, same(map.fitted));
    },
  );
}

class _Map implements MapboxMapPlatformInterface {
  final fitted = mapbox.CameraOptions(zoom: 15.5);

  @override
  final StylePlatformInterface style = _Style();

  double? maxZoom;
  mapbox.MbxEdgeInsets? padding;
  mapbox.CameraOptions? shown;

  @override
  Future<mapbox.CameraOptions> cameraForCoordinateBounds(
    mapbox.CoordinateBounds bounds,
    mapbox.MbxEdgeInsets padding,
    double? bearing,
    double? pitch,
    double? maxZoom,
    mapbox.ScreenCoordinate? offset,
  ) async {
    this.maxZoom = maxZoom;
    this.padding = padding;
    return fitted;
  }

  @override
  Future<void> setCamera(mapbox.CameraOptions cameraOptions) async =>
      shown = cameraOptions;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Style implements StylePlatformInterface {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
