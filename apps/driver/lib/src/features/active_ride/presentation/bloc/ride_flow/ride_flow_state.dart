import 'package:core_domain/core_domain.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'ride_flow_state.freezed.dart';

@freezed
sealed class RideState with _$RideState {
  @Implements<Idle>()
  const factory RideState.initial() = RideFlowInitial;

  const factory RideState.searchingDriver({String? passengerName}) =
      SearchingDriver;

  @Implements<DriverEnRoute>()
  @With<_NotWaitingAtPickup>()
  const factory RideState.navigatingToPickup({
    required String passengerName,
    double? pickupLatitude,
    double? pickupLongitude,
    double? destinationLatitude,
    double? destinationLongitude,
  }) = RideFlowNavigatingToPickup;

  @Implements<DriverEnRoute>()
  const factory RideState.waitingPassenger({
    required String passengerName,
    required int? waitTimeSeconds,
    double? pickupLatitude,
    double? pickupLongitude,
    double? destinationLatitude,
    double? destinationLongitude,
  }) = RideFlowWaitingPassenger;

  @Implements<TripInProgress>()
  const factory RideState.inTransit({
    required String passengerName,
    double? destinationLatitude,
    double? destinationLongitude,
    double? distanceKm,
    double? passengerLatitude,
    double? passengerLongitude,
  }) = RideFlowInTransit;

  const factory RideState.completed({required double fare}) = TripCompleted;

  @Implements<RideFailed>()
  const factory RideState.error(String message) = RideFlowError;

  @Implements<RideFailed>()
  const factory RideState.terminal({
    required String rideId,
    required String status,
    required String message,
  }) = RideFlowTerminal;
}

typedef RideFlowState = RideState;

sealed class Idle implements RideState {}

sealed class DriverEnRoute implements RideState {
  String get passengerName;
  double? get pickupLatitude;
  double? get pickupLongitude;
  double? get destinationLatitude;
  double? get destinationLongitude;
  int? get waitTimeSeconds;
}

sealed class TripInProgress implements RideState {
  String get passengerName;
  double? get destinationLatitude;
  double? get destinationLongitude;
  double? get distanceKm;
  double? get passengerLatitude;
  double? get passengerLongitude;
}

sealed class RideFailed implements RideState {
  String get message;
}

mixin _NotWaitingAtPickup {
  int? get waitTimeSeconds => null;
}

extension RideStatePresentation on RideState {
  String get statusMessage => switch (this) {
    Idle() => 'Ready for the next short hop.',
    SearchingDriver(:final passengerName) =>
      passengerName == null
          ? 'Hunting for nearby requests.'
          : 'Finding a ride for $passengerName.',
    DriverEnRoute(:final passengerName, :final waitTimeSeconds) =>
      waitTimeSeconds == null
          ? 'Heading to $passengerName.'
          : 'Waiting for $passengerName.',
    TripInProgress(:final passengerName, :final distanceKm) =>
      distanceKm == null
          ? 'Driving $passengerName.'
          : 'Driving $passengerName for ${DistanceKm(distanceKm).label}.',
    TripCompleted(:final fare) =>
      'Trip complete • ${FareCents((fare * 100).round()).displayAmount}.',
    RideFailed(:final message) => message,
  };

  bool get isWaitingAtPickup => switch (this) {
    Idle() ||
    SearchingDriver() ||
    TripInProgress() ||
    TripCompleted() ||
    RideFailed() => false,
    DriverEnRoute(:final waitTimeSeconds) => waitTimeSeconds != null,
  };

  String passengerNameOr(String fallback) => switch (this) {
    Idle() || SearchingDriver() || TripCompleted() || RideFailed() => fallback,
    DriverEnRoute(:final passengerName) ||
    TripInProgress(:final passengerName) => passengerName,
  };

  int waitTimeSecondsOr(int fallback) => switch (this) {
    Idle() ||
    SearchingDriver() ||
    TripInProgress() ||
    TripCompleted() ||
    RideFailed() => fallback,
    DriverEnRoute(:final waitTimeSeconds) => waitTimeSeconds ?? fallback,
  };

  double? get pickupLatitude => switch (this) {
    Idle() ||
    SearchingDriver() ||
    TripInProgress() ||
    TripCompleted() ||
    RideFailed() => null,
    DriverEnRoute(:final pickupLatitude) => pickupLatitude,
  };

  double? get pickupLongitude => switch (this) {
    Idle() ||
    SearchingDriver() ||
    TripInProgress() ||
    TripCompleted() ||
    RideFailed() => null,
    DriverEnRoute(:final pickupLongitude) => pickupLongitude,
  };

  double? get destinationLatitude => switch (this) {
    Idle() || SearchingDriver() || TripCompleted() || RideFailed() => null,
    DriverEnRoute(:final destinationLatitude) ||
    TripInProgress(:final destinationLatitude) => destinationLatitude,
  };

  double? get destinationLongitude => switch (this) {
    Idle() || SearchingDriver() || TripCompleted() || RideFailed() => null,
    DriverEnRoute(:final destinationLongitude) ||
    TripInProgress(:final destinationLongitude) => destinationLongitude,
  };

  DistanceKm? get routeDistance => switch (this) {
    TripInProgress(:final distanceKm) when distanceKm != null => DistanceKm(
      distanceKm,
    ),
    _ => null,
  };

  double? get passengerLatitude => switch (this) {
    Idle() ||
    SearchingDriver() ||
    DriverEnRoute() ||
    TripCompleted() ||
    RideFailed() => null,
    TripInProgress(:final passengerLatitude) => passengerLatitude,
  };

  double? get passengerLongitude => switch (this) {
    Idle() ||
    SearchingDriver() ||
    DriverEnRoute() ||
    TripCompleted() ||
    RideFailed() => null,
    TripInProgress(:final passengerLongitude) => passengerLongitude,
  };

  String? get failureMessage => switch (this) {
    Idle() ||
    SearchingDriver() ||
    DriverEnRoute() ||
    TripInProgress() ||
    TripCompleted() => null,
    RideFailed(:final message) => message,
  };
}
