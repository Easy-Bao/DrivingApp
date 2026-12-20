import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:maps/src/domain/entities/route.dart';

part 'route_request_key.freezed.dart';

@freezed
abstract class RouteRequestKey with _$RouteRequestKey {
  const factory RouteRequestKey.normalized({
    required String originLatitude,
    required String originLongitude,
    required String destinationLatitude,
    required String destinationLongitude,
    required RoutePreference preference,
    required RouteProfile profile,
    required String excludePoints,
  }) = _RouteRequestKey;

  factory RouteRequestKey.forRequest({
    required double originLatitude,
    required double originLongitude,
    required double destinationLatitude,
    required double destinationLongitude,
    required RoutePreference preference,
    required RouteProfile profile,
    required List<({double latitude, double longitude})> excludePoints,
  }) => RouteRequestKey.normalized(
    originLatitude: _coordinateKey(originLatitude),
    originLongitude: _coordinateKey(originLongitude),
    destinationLatitude: _coordinateKey(destinationLatitude),
    destinationLongitude: _coordinateKey(destinationLongitude),
    preference: preference,
    profile: profile,
    excludePoints: excludePoints
        .map(
          (point) =>
              '${_coordinateKey(point.latitude)},${_coordinateKey(point.longitude)}',
        )
        .join(';'),
  );
}

// About ten metres, so GPS jitter between requests for one trip shares a key.
String _coordinateKey(double value) => value.toStringAsFixed(4);
