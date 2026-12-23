import 'dart:math' as math;
import 'dart:typed_data';

import 'package:design_system/design_system.dart'
    show AppPalette, AppStatusColors;
import 'package:maps/src/domain/geo_math.dart';
import 'package:material_ui/material_ui.dart';

class TripMapMarkerStyle._() {
  static const double pinIconSize = 1.22;
  static const double vehicleSize = 64;
  static const Color ownLocation = AppPalette.obsidian;
  static const Color tripLocation = AppStatusColors.success;
  static const Color markerSurface = AppPalette.white;
  static const Color labelForeground = AppPalette.obsidian;

  static Color colorFor({required bool isOrigin}) {
    return isOrigin ? ownLocation : tripLocation;
  }
}

class MapMarkerMotion._() {
  static const _arrivedDistanceMeters = 15.0;

  /// The direction a vehicle faces on its way to a target: along [route] when
  /// it is on it, otherwise straight to the target. Null once it has arrived,
  /// so that the vehicle keeps its last direction.
  static double? vehicleBearing({
    required double latitude,
    required double longitude,
    required double targetLatitude,
    required double targetLongitude,
    Float64List? route,
  }) {
    final alongRoute = route == null
        ? null
        : GeoMath.bearingAlongPolyline(latitude, longitude, route);
    if (alongRoute != null) return alongRoute;
    final distanceMeters =
        GeoMath.haversineKm(
          latitude,
          longitude,
          targetLatitude,
          targetLongitude,
        ) *
        1000;
    if (distanceMeters < _arrivedDistanceMeters) return null;
    return bearingBetween(
      startLatitude: latitude,
      startLongitude: longitude,
      targetLatitude: targetLatitude,
      targetLongitude: targetLongitude,
    );
  }

  static double bearingBetween({
    required double startLatitude,
    required double startLongitude,
    required double targetLatitude,
    required double targetLongitude,
  }) {
    final startLatitudeRad = _radians(startLatitude);
    final targetLatitudeRad = _radians(targetLatitude);
    final longitudeDelta = _radians(targetLongitude - startLongitude);
    final x = math.sin(longitudeDelta) * math.cos(targetLatitudeRad);
    final y =
        math.cos(startLatitudeRad) * math.sin(targetLatitudeRad) -
        math.sin(startLatitudeRad) *
            math.cos(targetLatitudeRad) *
            math.cos(longitudeDelta);
    if (x == 0 && y == 0) return 0;
    return _normalize(math.atan2(x, y) * 180 / math.pi);
  }

  static double interpolateBearing(
    double start,
    double target,
    double progress,
  ) {
    final shortestDelta = _normalize(target - start + 180) - 180;
    return _normalize(start + shortestDelta * progress);
  }

  static double _radians(double degrees) => degrees * math.pi / 180;

  static double _normalize(double degrees) {
    final normalized = degrees % 360;
    return normalized < 0 ? normalized + 360 : normalized;
  }
}
