part of 'live_map_bloc.dart';

@freezed
sealed class LiveMapState with _$LiveMapState {
  const factory LiveMapState.initial() = LiveMapInitial;

  const factory LiveMapState.ready(
    double currentLatitude,
    double currentLongitude,
  ) = LiveMapReady;

  const factory LiveMapState.routeUpdated({
    required double driverLatitude,
    required double driverLongitude,
    required double? passengerLatitude,
    required double? passengerLongitude,
    double? distanceKm,
    int? durationSeconds,
  }) = LiveMapRouteUpdated;
}
