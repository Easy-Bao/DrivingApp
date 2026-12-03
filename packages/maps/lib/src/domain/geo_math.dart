import 'dart:math' as math;
import 'dart:typed_data';

/// Pure geographic calculations shared across map data and presentation layers.
class GeoMath._() {
  static const double earthRadiusKm = 6371.0;

  static double _toRadians(double degrees) => degrees * math.pi / 180.0;

  static double haversineKm(
    double latitude1,
    double longitude1,
    double latitude2,
    double longitude2,
  ) {
    final deltaLatitude = _toRadians(latitude2 - latitude1);
    final deltaLongitude = _toRadians(longitude2 - longitude1);

    final haversineA =
        (math.sin(deltaLatitude / 2.0) * math.sin(deltaLatitude / 2.0) +
                math.cos(_toRadians(latitude1)) *
                    math.cos(_toRadians(latitude2)) *
                    math.sin(deltaLongitude / 2.0) *
                    math.sin(deltaLongitude / 2.0))
            .clamp(0.0, 1.0)
            .toDouble();

    return earthRadiusKm * 2.0 * math.asin(math.sqrt(haversineA));
  }

  /// Shortest distance in metres from a point to a route line.
  ///
  /// [lngLatCoordinates] holds interleaved longitude, latitude pairs, as in
  /// a route's coordinate buffer. Distances use a flat projection around the
  /// point, which is accurate to well under a metre over a city route.
  /// Returns infinity for an empty line.
  static double distanceToPolylineMeters(
    double latitude,
    double longitude,
    Float64List lngLatCoordinates,
  ) {
    final pointCount = lngLatCoordinates.length ~/ 2;
    if (pointCount == 0) return double.infinity;
    final metresPerDegreeLatitude = earthRadiusKm * 1000 * math.pi / 180.0;
    final metresPerDegreeLongitude =
        metresPerDegreeLatitude * math.cos(_toRadians(latitude));
    double x(int index) =>
        (lngLatCoordinates[index * 2] - longitude) * metresPerDegreeLongitude;
    double y(int index) =>
        (lngLatCoordinates[index * 2 + 1] - latitude) * metresPerDegreeLatitude;

    var ax = x(0);
    var ay = y(0);
    var nearestSquared = ax * ax + ay * ay;
    for (var index = 1; index < pointCount; index++) {
      final bx = x(index);
      final by = y(index);
      final dx = bx - ax;
      final dy = by - ay;
      final lengthSquared = dx * dx + dy * dy;
      // Project the point (the origin) onto the segment and clamp to its ends.
      final t = lengthSquared == 0
          ? 0.0
          : (-(ax * dx + ay * dy) / lengthSquared).clamp(0.0, 1.0);
      final px = ax + t * dx;
      final py = ay + t * dy;
      final squared = px * px + py * py;
      if (squared < nearestSquared) nearestSquared = squared;
      ax = bx;
      ay = by;
    }
    return math.sqrt(nearestSquared);
  }

  static bool isValidCoordinate(double latitude, double longitude) {
    return latitude.isFinite &&
        longitude.isFinite &&
        latitude >= -90 &&
        latitude <= 90 &&
        longitude >= -180 &&
        longitude <= 180;
  }
}
