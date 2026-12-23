import 'dart:math' as math;
import 'dart:typed_data';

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

  static double distanceToPolylineMeters(
    double latitude,
    double longitude,
    Float64List lngLatCoordinates,
  ) =>
      _LocalPolyline(latitude, longitude, lngLatCoordinates).nearest?.meters ??
      double.infinity;

  /// The compass direction of the line where it passes the given place, or
  /// null when the line is further away than [maxDistanceMeters].
  static double? bearingAlongPolyline(
    double latitude,
    double longitude,
    Float64List lngLatCoordinates, {
    double maxDistanceMeters = 60,
    double lookAheadMeters = 20,
  }) {
    final line = _LocalPolyline(latitude, longitude, lngLatCoordinates);
    final nearest = line.nearest;
    if (nearest == null || nearest.meters > maxDistanceMeters) return null;
    final ahead = line.walk(nearest, lookAheadMeters, forward: true);
    final isNearEnd = ahead.remainingMeters > lookAheadMeters * 0.75;
    final from = isNearEnd
        ? line.walk(nearest, lookAheadMeters, forward: false)
        : (x: nearest.x, y: nearest.y, remainingMeters: 0.0);
    final dx = ahead.x - from.x;
    final dy = ahead.y - from.y;
    if (dx == 0 && dy == 0) return null;
    return (math.atan2(dx, dy) * 180 / math.pi) % 360;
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

class _LocalPolyline(this._latitude, this._longitude, this._lngLatCoordinates) {
  static const _metersPerDegreeLatitude =
      GeoMath.earthRadiusKm * 1000 * math.pi / 180.0;

  final double _latitude;
  final double _longitude;
  final Float64List _lngLatCoordinates;
  late final double _metersPerDegreeLongitude =
      _metersPerDegreeLatitude * math.cos(GeoMath._toRadians(_latitude));

  int get _pointCount => _lngLatCoordinates.length ~/ 2;

  double _x(int index) =>
      (_lngLatCoordinates[index * 2] - _longitude) * _metersPerDegreeLongitude;

  double _y(int index) =>
      (_lngLatCoordinates[index * 2 + 1] - _latitude) *
      _metersPerDegreeLatitude;

  ({double x, double y, int segment, double meters})? get nearest {
    if (_pointCount == 0) return null;
    var ax = _x(0);
    var ay = _y(0);
    var nearestX = ax;
    var nearestY = ay;
    var nearestSegment = 0;
    var nearestSquared = ax * ax + ay * ay;
    for (var index = 1; index < _pointCount; index++) {
      final bx = _x(index);
      final by = _y(index);
      final dx = bx - ax;
      final dy = by - ay;
      final lengthSquared = dx * dx + dy * dy;
      final t = lengthSquared == 0
          ? 0.0
          : (-(ax * dx + ay * dy) / lengthSquared).clamp(0.0, 1.0);
      final px = ax + t * dx;
      final py = ay + t * dy;
      final squared = px * px + py * py;
      if (squared < nearestSquared) {
        nearestX = px;
        nearestY = py;
        nearestSegment = index - 1;
        nearestSquared = squared;
      }
      ax = bx;
      ay = by;
    }
    return (
      x: nearestX,
      y: nearestY,
      segment: nearestSegment,
      meters: math.sqrt(nearestSquared),
    );
  }

  ({double x, double y, double remainingMeters}) walk(
    ({double x, double y, int segment, double meters}) start,
    double meters, {
    required bool forward,
  }) {
    final step = forward ? 1 : -1;
    var x = start.x;
    var y = start.y;
    var remaining = meters;
    var index = forward ? start.segment + 1 : start.segment;
    while (index >= 0 && index < _pointCount && remaining > 0) {
      final dx = _x(index) - x;
      final dy = _y(index) - y;
      final length = math.sqrt(dx * dx + dy * dy);
      if (length > remaining) {
        return (
          x: x + dx * remaining / length,
          y: y + dy * remaining / length,
          remainingMeters: 0,
        );
      }
      x += dx;
      y += dy;
      remaining -= length;
      index += step;
    }
    return (x: x, y: y, remainingMeters: remaining);
  }
}
