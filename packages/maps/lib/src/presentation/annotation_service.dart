import 'dart:developer' as dev;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:design_system/design_system.dart';
import 'package:flutter/foundation.dart'
    show PlatformDispatcher, defaultTargetPlatform;
import 'package:foundation/foundation.dart';
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart' as mapbox;
import 'package:maps/src/domain/geo_math.dart';
import 'package:maps/src/presentation/camera_service.dart';
import 'package:maps/src/presentation/map_marker_cache.dart';
import 'package:maps/src/presentation/marker_style_and_motion.dart';
import 'package:maps/src/presentation/polyline_annotation_controller.dart';
import 'package:material_ui/material_ui.dart';

export 'package:maps/src/presentation/marker_style_and_motion.dart';

typedef MapPointAnnotationManager = mapbox.PointAnnotationManager;
typedef MapPolylineAnnotationManager = mapbox.PolylineAnnotationManager;
typedef MapBaseAnnotationManager = mapbox.BaseAnnotationManager;

class MapAnnotationService._() {
  static final Expando<AppMapController> _annotationManagerOwners = Expando(
    'MapAnnotationService.annotationManagerOwners',
  );
  static final Expando<Future<void>> _annotationManagerCleanup = Expando(
    'MapAnnotationService.annotationManagerCleanup',
  );
  static final Expando<int> _animationGenerationByManager = Expando(
    'MapAnnotationService.animationGenerationByManager',
  );
  static final Expando<String> _markerImageKeyByManager = Expando(
    'MapAnnotationService.markerImageKeyByManager',
  );
  // The marker each manager shows, kept so a move does not have to read it
  // back over the platform channel; Android re-encodes the image as PNG for
  // every read.
  static final Expando<mapbox.PointAnnotation> _markerByManager = Expando(
    'MapAnnotationService.markerByManager',
  );
  // The direction of each vehicle and where it was last worked out. GPS drifts
  // by a few meters while a vehicle stands still, which must not turn it.
  static final Expando<({double latitude, double longitude, double bearing})>
  _headingByManager = Expando('MapAnnotationService.headingByManager');
  static const _minimumHeadingDistanceMeters = 5.0;
  static final Expando<mapbox.Cancelable> _tapSubscriptionByManager = Expando(
    'MapAnnotationService.tapSubscriptionByManager',
  );

  // Android keeps a marker's current image when an update carries none, so
  // the bytes are sent only when the image changes. iOS rebuilds the marker
  // from each update and needs the image every time.
  static bool get _keepsImageWithoutBytes =>
      defaultTargetPlatform == TargetPlatform.android;

  static void _rememberMarker(
    mapbox.PointAnnotationManager manager,
    mapbox.PointAnnotation marker,
  ) {
    if (_keepsImageWithoutBytes) marker.image = null;
    _markerByManager[manager] = marker;
  }

  static void _registerOwner(
    mapbox.BaseAnnotationManager manager,
    AppMapController owner,
  ) {
    _annotationManagerOwners[manager] = owner;
    owner.annotationManagers.add(manager);
  }

  /// Removes everything the page drew and ignores what it asks for later.
  static Future<void> releaseMap(AppMapController controller) async {
    controller.isReleased = true;
    await Future.wait([
      for (final manager in controller.annotationManagers.toList())
        clearAnnotations(manager),
    ]);
  }

  static void _checkShown(AppMapController controller) {
    if (controller.isReleased) {
      throw StateError('The map is showing another page.');
    }
  }

  static Future<mapbox.PointAnnotationManager> addMarker(
    AppMapController controller,
    double latitude,
    double longitude, {
    String? vehicleType,
    bool isOrigin = false,
    Color? color,
    double? bearing,
    VoidCallback? onTap,
  }) => traceTimelineStage('maps.marker.add', () async {
    _checkShown(controller);
    final annotationManager = await controller.native.annotations
        .createPointAnnotationManager();
    _registerOwner(annotationManager, controller);

    try {
      final imageKey = MapMarkerCache.keyFor(
        color ?? TripMapMarkerStyle.colorFor(isOrigin: isOrigin),
        vehicleType: vehicleType,
      );
      final options = await _markerOptions(
        latitude,
        longitude,
        vehicleType: vehicleType,
        isOrigin: isOrigin,
        color: color,
        bearing: bearing ?? 0,
      );
      await _alignRotation(
        annotationManager,
        isVehicle: _isVehicle(vehicleType),
      );
      final marker = await traceTimelineStage(
        'maps.marker.platform_create',
        () => annotationManager.create(options),
      );
      _rememberMarker(annotationManager, marker);
      if (_isVehicle(vehicleType)) {
        _headingByManager[annotationManager] = (
          latitude: latitude,
          longitude: longitude,
          bearing: bearing ?? 0,
        );
      }
      _markerImageKeyByManager[annotationManager] = imageKey;
      if (onTap != null) {
        _tapSubscriptionByManager[annotationManager] = annotationManager
            .tapEvents(onTap: (_) => onTap());
      }
      if (controller.isReleased) await clearAnnotations(annotationManager);
      return annotationManager;
    } catch (_) {
      await clearAnnotations(annotationManager);
      rethrow;
    }
  });

  static Future<void> replaceMarker(
    mapbox.PointAnnotationManager annotationManager,
    double latitude,
    double longitude, {
    String? vehicleType,
    bool isOrigin = false,
    Color? color,
    double? bearing,
    bool animate = false,
  }) => traceTimelineStage('maps.marker.replace', () async {
    if (_annotationManagerCleanup[annotationManager] != null) return;
    final generation =
        (_animationGenerationByManager[annotationManager] ?? 0) + 1;
    _animationGenerationByManager[annotationManager] = generation;
    final imageKey = MapMarkerCache.keyFor(
      color ?? TripMapMarkerStyle.colorFor(isOrigin: isOrigin),
      vehicleType: vehicleType,
    );
    final isVehicle = _isVehicle(vehicleType);

    final remembered = _markerByManager[annotationManager];
    final annotations = remembered != null
        ? [remembered]
        : await traceTimelineStage(
            'maps.marker.read_annotations',
            annotationManager.getAnnotations,
          );
    if (_animationGenerationByManager[annotationManager] != generation) {
      return;
    }
    if (annotations.isEmpty) {
      final options = await _markerOptions(
        latitude,
        longitude,
        vehicleType: vehicleType,
        isOrigin: isOrigin,
        color: color,
        bearing: bearing ?? 0,
      );
      if (_animationGenerationByManager[annotationManager] != generation) {
        return;
      }
      final marker = await traceTimelineStage(
        'maps.marker.platform_create',
        () => annotationManager.create(options),
      );
      _rememberMarker(annotationManager, marker);
      _markerImageKeyByManager[annotationManager] = imageKey;
      return;
    }

    final annotation = annotations.first;
    final startLatitude = annotation.geometry.coordinates.lat.toDouble();
    final startLongitude = annotation.geometry.coordinates.lng.toDouble();
    final startBearing = annotation.iconRotate ?? 0;
    final targetBearing = isVehicle
        ? _vehicleBearing(
            annotationManager,
            latitude,
            longitude,
            reported: bearing,
            current: startBearing,
          )
        : 0.0;
    final imageChanged =
        _markerImageKeyByManager[annotationManager] != imageKey;
    final iconSize = _iconSize(isVehicle: isVehicle);
    final sortKey = isOrigin ? 10.0 : 20.0;
    final unchanged =
        remembered != null &&
        !imageChanged &&
        (startLatitude - latitude).abs() < 0.000001 &&
        (startLongitude - longitude).abs() < 0.000001 &&
        (startBearing - targetBearing).abs() < 0.01 &&
        annotation.iconSize == iconSize &&
        annotation.symbolSortKey == sortKey;
    if (unchanged) return;
    if (_keepsImageWithoutBytes && !imageChanged) annotation.image = null;
    if (imageChanged) {
      final markerColor =
          color ?? TripMapMarkerStyle.colorFor(isOrigin: isOrigin);
      annotation.image = await MapMarkerCache.imageFor(
        markerColor,
        vehicleType: vehicleType,
      );
      if (_animationGenerationByManager[annotationManager] != generation) {
        return;
      }
      await _alignRotation(annotationManager, isVehicle: isVehicle);
      if (_animationGenerationByManager[annotationManager] != generation) {
        return;
      }
      _markerImageKeyByManager[annotationManager] = imageKey;
    }
    annotation.iconAnchor = _iconAnchor(isVehicle: isVehicle);
    annotation.iconSize = iconSize;
    annotation.iconRotate = targetBearing;
    annotation.symbolSortKey = sortKey;
    final shouldAnimate =
        animate &&
        !PlatformDispatcher.instance.accessibilityFeatures.disableAnimations;
    if (shouldAnimate) {
      await traceTimelineStage(
        'maps.marker.animate_8_updates',
        () => _animateMarker(
          annotationManager,
          annotation,
          startBearing: startBearing,
          targetLatitude: latitude,
          targetLongitude: longitude,
          targetBearing: targetBearing,
          generation: generation,
        ),
      );
    } else {
      annotation.geometry = mapbox.Point(
        coordinates: mapbox.Position(longitude, latitude),
      );
      await traceTimelineStage(
        'maps.marker.platform_update',
        () => annotationManager.update(annotation),
      );
    }
    if (_animationGenerationByManager[annotationManager] == generation) {
      _rememberMarker(annotationManager, annotation);
    }
    if (annotations.length > 1 &&
        _animationGenerationByManager[annotationManager] == generation) {
      await traceTimelineStage(
        'maps.marker.platform_delete_extras',
        () => annotationManager.deleteMulti(annotations.skip(1).toList()),
      );
    }
  });

  static bool _isVehicle(String? vehicleType) =>
      AppVehiclePicture.assetName(vehicleType) != null;

  static double _vehicleBearing(
    mapbox.PointAnnotationManager manager,
    double latitude,
    double longitude, {
    required double? reported,
    required double current,
  }) {
    final last = _headingByManager[manager];
    if (reported == null &&
        last != null &&
        GeoMath.haversineKm(
                  last.latitude,
                  last.longitude,
                  latitude,
                  longitude,
                ) *
                1000 <
            _minimumHeadingDistanceMeters) {
      return last.bearing;
    }
    final bearing =
        reported ??
        (last == null
            ? current
            : MapMarkerMotion.bearingBetween(
                startLatitude: last.latitude,
                startLongitude: last.longitude,
                targetLatitude: latitude,
                targetLongitude: longitude,
              ));
    _headingByManager[manager] = (
      latitude: latitude,
      longitude: longitude,
      bearing: bearing,
    );
    return bearing;
  }

  // A vehicle points along the road, so it turns together with the map. Pins
  // stay upright on the screen.
  static Future<void> _alignRotation(
    mapbox.PointAnnotationManager manager, {
    required bool isVehicle,
  }) => manager.setIconRotationAlignment(
    isVehicle
        ? mapbox.IconRotationAlignment.MAP
        : mapbox.IconRotationAlignment.VIEWPORT,
  );

  static mapbox.IconAnchor _iconAnchor({required bool isVehicle}) =>
      isVehicle ? mapbox.IconAnchor.CENTER : mapbox.IconAnchor.BOTTOM;

  static double _iconSize({required bool isVehicle}) =>
      isVehicle ? 1.0 : TripMapMarkerStyle.pinIconSize;

  static Future<void> _animateMarker(
    mapbox.PointAnnotationManager annotationManager,
    mapbox.PointAnnotation annotation, {
    required double startBearing,
    required double targetLatitude,
    required double targetLongitude,
    required double targetBearing,
    required int generation,
  }) async {
    final startLatitude = annotation.geometry.coordinates.lat.toDouble();
    final startLongitude = annotation.geometry.coordinates.lng.toDouble();
    const frameCount = 8;
    for (var frame = 1; frame <= frameCount; frame++) {
      if (_animationGenerationByManager[annotationManager] != generation) {
        return;
      }
      final progress = AppMotion.easeOut.transform(frame / frameCount);
      final nextLongitude =
          ui.lerpDouble(startLongitude, targetLongitude, progress) ??
          targetLongitude;
      final nextLatitude =
          ui.lerpDouble(startLatitude, targetLatitude, progress) ??
          targetLatitude;
      annotation.geometry = mapbox.Point(
        coordinates: mapbox.Position(nextLongitude, nextLatitude),
      );
      annotation.iconRotate = MapMarkerMotion.interpolateBearing(
        startBearing,
        targetBearing,
        progress,
      );
      await annotationManager.update(annotation);
      // A new image only needs to reach the map once.
      if (_keepsImageWithoutBytes) annotation.image = null;
      if (frame < frameCount) {
        await Future<void>.delayed(const Duration(milliseconds: 50));
        if (_animationGenerationByManager[annotationManager] != generation) {
          return;
        }
      }
    }
  }

  static Future<mapbox.PointAnnotationOptions> _markerOptions(
    double latitude,
    double longitude, {
    String? vehicleType,
    required bool isOrigin,
    Color? color,
    required double bearing,
  }) async {
    final markerColor =
        color ?? TripMapMarkerStyle.colorFor(isOrigin: isOrigin);
    final isVehicle = _isVehicle(vehicleType);
    return mapbox.PointAnnotationOptions(
      geometry: mapbox.Point(coordinates: mapbox.Position(longitude, latitude)),
      image: await MapMarkerCache.imageFor(
        markerColor,
        vehicleType: vehicleType,
      ),
      iconAnchor: _iconAnchor(isVehicle: isVehicle),
      iconRotate: isVehicle ? bearing : 0,
      iconSize: _iconSize(isVehicle: isVehicle),
      symbolSortKey: isOrigin ? 10 : 20,
    );
  }

  static Future<mapbox.PolylineAnnotationManager> addPolyline(
    AppMapController controller,
    List<List<double>> points, {
    Color color = TripMapMarkerStyle.ownLocation,
    double width = 4.0,
  }) {
    _checkShown(controller);
    return PolylineAnnotationController.addPolyline(
      controller,
      points,
      registerOwner: _registerOwner,
      clearAnnotations: clearAnnotations,
      color: color,
      width: width,
    );
  }

  static Future<mapbox.PolylineAnnotationManager> addPolylineBuffer(
    AppMapController controller,
    Float64List coordinates, {
    Color color = TripMapMarkerStyle.ownLocation,
    double width = 4.0,
  }) {
    _checkShown(controller);
    return PolylineAnnotationController.addPolylineBuffer(
      controller,
      coordinates,
      registerOwner: _registerOwner,
      clearAnnotations: clearAnnotations,
      color: color,
      width: width,
    );
  }

  static Future<void> replacePolyline(
    mapbox.PolylineAnnotationManager annotationManager,
    List<List<double>> points, {
    Color color = TripMapMarkerStyle.ownLocation,
    double width = 4.0,
  }) async {
    if (_annotationManagerCleanup[annotationManager] != null) return;
    await PolylineAnnotationController.replacePolyline(
      annotationManager,
      points,
      color: color,
      width: width,
    );
  }

  static Future<void> replacePolylineBuffer(
    mapbox.PolylineAnnotationManager annotationManager,
    Float64List coordinates, {
    Color color = TripMapMarkerStyle.ownLocation,
    double width = 4.0,
  }) async {
    if (_annotationManagerCleanup[annotationManager] != null) return;
    await PolylineAnnotationController.replacePolylineBuffer(
      annotationManager,
      coordinates,
      color: color,
      width: width,
    );
  }

  static Future<void> clearAnnotations(
    mapbox.BaseAnnotationManager? manager,
  ) async {
    if (manager == null) return;
    return _annotationManagerCleanup[manager] ??= _clearAnnotations(manager);
  }

  static Future<void> _clearAnnotations(
    mapbox.BaseAnnotationManager manager,
  ) async {
    if (manager is mapbox.PointAnnotationManager) {
      _animationGenerationByManager[manager] =
          (_animationGenerationByManager[manager] ?? 0) + 1;
      _markerImageKeyByManager[manager] = null;
      _markerByManager[manager] = null;
      _headingByManager[manager] = null;
      _tapSubscriptionByManager[manager]?.cancel();
      _tapSubscriptionByManager[manager] = null;
    }
    final owner = _annotationManagerOwners[manager];
    _annotationManagerOwners[manager] = null;
    owner?.annotationManagers.remove(manager);
    try {
      if (owner != null) {
        // A disposed map may reject removal. Never fall back to deleteAll:
        // Android can crash if the native manager no longer exists.
        await owner.native.annotations.removeAnnotationManager(manager);
        return;
      }

      switch (manager) {
        case final mapbox.PointAnnotationManager pointManager:
          await pointManager.deleteAll();
        case final mapbox.PolylineAnnotationManager polylineManager:
          await polylineManager.deleteAll();
        case final mapbox.CircleAnnotationManager circleManager:
          await circleManager.deleteAll();
        case final mapbox.PolygonAnnotationManager polygonManager:
          await polygonManager.deleteAll();
        case _:
          dev.log(
            'Unsupported annotation manager type: ${manager.runtimeType}',
            name: 'maps',
          );
      }
    } catch (error) {
      dev.log('Unable to clear annotations.', name: 'maps', error: error);
    }
  }
}
