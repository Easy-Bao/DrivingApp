import 'dart:math' as math;

import 'package:flutter/foundation.dart' show PlatformDispatcher;
import 'package:foundation/foundation.dart';
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart' as mapbox;
import 'package:material_ui/material_ui.dart';

class const LatLng(this.latitude, this.longitude) {
  final double latitude;
  final double longitude;
}

class const AppMapController(this.native) {
  final mapbox.MapboxMap native;
}

class MapCameraService._() {
  static const _defaultFitBoundsMaxZoom = 15.5;

  static Future<void> moveCamera(
    AppMapController controller,
    double latitude,
    double longitude, {
    double? zoom,
    EdgeInsets? viewportPadding,
    bool animate = true,
    Duration duration = const Duration(milliseconds: 550),
  }) => traceTimelineStage('maps.camera.move', () async {
    final camera = mapbox.CameraOptions(
      center: mapbox.Point(coordinates: mapbox.Position(longitude, latitude)),
      zoom: zoom,
      padding: viewportPadding == null
          ? null
          : mapbox.MbxEdgeInsets(
              top: viewportPadding.top,
              left: viewportPadding.left,
              bottom: viewportPadding.bottom,
              right: viewportPadding.right,
            ),
    );

    final shouldAnimate =
        animate &&
        !PlatformDispatcher.instance.accessibilityFeatures.disableAnimations;
    if (shouldAnimate) {
      await traceTimelineStage(
        'maps.camera.fly_to',
        () => controller.native.easeTo(
          camera,
          mapbox.MapAnimationOptions(duration: duration.inMilliseconds),
        ),
      );
    } else {
      await traceTimelineStage(
        'maps.camera.set',
        () => controller.native.setCamera(camera),
      );
    }
  });

  static Future<LatLng> getCameraCenter(AppMapController controller) =>
      traceTimelineStage('maps.camera.get_center', () async {
        final camera = await controller.native.getCameraState();
        final center = camera.center;
        return LatLng(
          center.coordinates.lat.toDouble(),
          center.coordinates.lng.toDouble(),
        );
      });

  static Future<Offset> getScreenCoordinate(
    AppMapController controller,
    double latitude,
    double longitude,
  ) => traceTimelineStage('maps.camera.project_coordinate', () async {
    final coordinate = await controller.native.pixelForCoordinate(
      mapbox.Point(coordinates: mapbox.Position(longitude, latitude)),
    );
    return Offset(coordinate.x, coordinate.y);
  });

  static Future<void> fitBounds(
    AppMapController controller,
    List<LatLng> points, {
    double padding = 80.0,
    EdgeInsets? viewportPadding,
    double? maxZoom,
    bool animate = true,
    Duration duration = const Duration(milliseconds: 650),
  }) => traceTimelineStage('maps.camera.fit_bounds', () async {
    if (points.isEmpty) return;

    var minLatitude = points.first.latitude;
    var maxLatitude = points.first.latitude;
    var minLongitude = points.first.longitude;
    var maxLongitude = points.first.longitude;

    for (final point in points) {
      minLatitude = math.min(minLatitude, point.latitude);
      maxLatitude = math.max(maxLatitude, point.latitude);
      minLongitude = math.min(minLongitude, point.longitude);
      maxLongitude = math.max(maxLongitude, point.longitude);
    }

    final bounds = mapbox.CoordinateBounds(
      southwest: mapbox.Point(
        coordinates: mapbox.Position(minLongitude, minLatitude),
      ),
      northeast: mapbox.Point(
        coordinates: mapbox.Position(maxLongitude, maxLatitude),
      ),
      infiniteBounds: false,
    );

    final insets =
        viewportPadding ??
        EdgeInsets.fromLTRB(padding, padding, padding, padding + 100);
    final camera = await traceTimelineStage(
      'maps.camera.calculate_bounds',
      () => controller.native.cameraForCoordinateBounds(
        bounds,
        mapbox.MbxEdgeInsets(
          top: insets.top,
          left: insets.left,
          bottom: insets.bottom,
          right: insets.right,
        ),
        null,
        null,
        null,
        null,
      ),
    );

    final cameraToShow = _limitZoom(
      camera,
      maxZoom ?? _defaultFitBoundsMaxZoom,
    );

    final shouldAnimate =
        animate &&
        !PlatformDispatcher.instance.accessibilityFeatures.disableAnimations;
    if (shouldAnimate) {
      await traceTimelineStage(
        'maps.camera.fly_to_bounds',
        () => controller.native.easeTo(
          cameraToShow,
          mapbox.MapAnimationOptions(duration: duration.inMilliseconds),
        ),
      );
    } else {
      await traceTimelineStage(
        'maps.camera.set_bounds',
        () => controller.native.setCamera(cameraToShow),
      );
    }
  });

  static mapbox.CameraOptions _limitZoom(
    mapbox.CameraOptions camera,
    double? maxZoom,
  ) {
    final zoom = camera.zoom;
    if (maxZoom == null || zoom == null || zoom <= maxZoom) return camera;

    return mapbox.CameraOptions(
      center: camera.center,
      padding: camera.padding,
      anchor: camera.anchor,
      zoom: maxZoom,
      bearing: camera.bearing,
      pitch: camera.pitch,
    );
  }
}
