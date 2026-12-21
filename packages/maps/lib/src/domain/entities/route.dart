import 'dart:typed_data';

import 'package:foundation/foundation.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:maps/src/domain/geo_math.dart';

part 'route.freezed.dart';
part 'route.g.dart';

enum RoutePreference { fastest, shortest }

enum RouteProfile { driving, drivingTraffic }

final Expando<Float64List> _routeCoordinateBuffers = Expando<Float64List>();

extension RoutePreferenceApi on RoutePreference {
  String get apiValue => switch (this) {
    RoutePreference.fastest => 'fastest',
    RoutePreference.shortest => 'shortest',
  };
}

extension RouteProfileApi on RouteProfile {
  String get apiValue => switch (this) {
    RouteProfile.driving => 'driving',
    RouteProfile.drivingTraffic => 'driving-traffic',
  };
}

@Freezed(toJson: true)
abstract class Route with _$Route {
  @JsonSerializable(createToJson: true)
  const factory Route({
    @JsonKey(name: 'polylinePoints', readValue: _readPoints, fromJson: _points)
    required List<List<double>> polylinePoints,
    @JsonKey(
      name: 'distanceKm',
      readValue: _readDistanceKm,
      fromJson: SafeParse.toDouble,
    )
    required double distanceKm,
    @JsonKey(name: 'durationSeconds', readValue: _readDurationSeconds)
    required int durationSeconds,
    @Default('') @JsonKey(fromJson: _readString) String summary,
    @Default('fastest') @JsonKey(fromJson: _readPreference) String preference,
    @Default('driving') @JsonKey(fromJson: _readProfile) String profile,
  }) = _Route;

  const Route._();

  factory Route.fromJson(Map<String, dynamic> json) => _$RouteFromJson(json);

  Float64List get coordinateBuffer {
    final cached = _routeCoordinateBuffers[this];
    if (cached != null) return cached;
    final buffer = _buildCoordinateBuffer(polylinePoints).asUnmodifiableView();
    _routeCoordinateBuffers[this] = buffer;
    return buffer;
  }
}

Object? _readPoints(Map<dynamic, dynamic> json, String _) =>
    _readPointCollection(
      json['polylinePoints'],
      json['polyline'],
      json['waypoints'],
    );

List<List<double>> _points(Object? value) => List<List<double>>.unmodifiable(
  (value is List ? value : const <Object?>[])
      .map(_readPoint)
      .whereType<List<double>>(),
);

Object? _readDistanceKm(Map<dynamic, dynamic> json, String _) =>
    json['distanceKm'] ?? json['distance_km'];

Object? _readDurationSeconds(Map<dynamic, dynamic> json, String _) {
  final seconds = SafeParse.toNullableDouble(
    json['durationSeconds'] ?? json['duration_seconds'],
  );
  final minutes = SafeParse.toNullableDouble(
    json['durationMin'] ?? json['duration_min'],
  );
  return seconds?.toInt() ?? ((minutes ?? 0) * 60).round();
}

String _readPreference(Object? value) => _readString(value, 'fastest');

String _readProfile(Object? value) => _readString(value, 'driving');

List<Object?> _readPointCollection(
  Object? polylinePoints,
  Object? polyline,
  Object? waypoints,
) {
  for (final value in [polylinePoints, polyline, waypoints]) {
    if (value is List) return List<Object?>.from(value);
  }
  return const [];
}

List<double>? _readPoint(Object? rawPoint) {
  final (longitudeValue, latitudeValue) = switch (rawPoint) {
    [final longitude, final latitude, ...] => (longitude, latitude),
    _ => (null, null),
  };
  final longitude = SafeParse.toNullableDouble(longitudeValue);
  final latitude = SafeParse.toNullableDouble(latitudeValue);
  if (longitude == null || latitude == null) return null;
  return List<double>.unmodifiable([longitude, latitude]);
}

String _readString(Object? value, [String fallback = '']) {
  return value is String ? value : fallback;
}

extension RouteExtension on Route {
  List<List<double>> get validPolylinePoints => polylinePoints
      .where(_isValidPolylinePoint)
      .map((point) => [point[0], point[1]])
      .toList(growable: false);

  bool get hasGeometry {
    var validCount = 0;
    for (final point in polylinePoints) {
      if (_isValidPolylinePoint(point) && ++validCount >= 2) {
        return true;
      }
    }
    return false;
  }

  ({double lat, double lng})? get bufferedStartCoordinate {
    final buffer = coordinateBuffer;
    if (buffer.length < 2) return null;
    return (lat: buffer[1], lng: buffer[0]);
  }

  ({double lat, double lng})? get startCoordinate {
    for (final point in polylinePoints) {
      if (_isValidPolylinePoint(point)) {
        return (lat: point[1], lng: point[0]);
      }
    }
    return null;
  }
}

extension RoutePolylinePointsApi on List<List<double>> {
  Float64List toCoordinateBuffer() =>
      _buildCoordinateBuffer(this).asUnmodifiableView();
}

bool _isValidPolylinePoint(List<double> point) {
  return point.length >= 2 && GeoMath.isValidCoordinate(point[1], point[0]);
}

Float64List _buildCoordinateBuffer(List<List<double>> points) {
  final buffer = Float64List(points.length * 2);
  var offset = 0;
  for (final point in points) {
    if (!_isValidPolylinePoint(point)) continue;
    buffer[offset++] = point[0];
    buffer[offset++] = point[1];
  }
  return offset == buffer.length ? buffer : buffer.sublist(0, offset);
}
