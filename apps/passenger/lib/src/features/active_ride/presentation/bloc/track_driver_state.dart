import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:passenger/src/features/active_ride/active_ride.dart';

part 'track_driver_state.freezed.dart';

@freezed
sealed class RideState with _$RideState {
  const factory RideState.idle() = Idle;

  const factory RideState.searchingDriver({String? driverName}) =
      SearchingDriver;

  const factory RideState.driverEnRoute({
    required double driverLat,
    required double driverLng,
    required double progress,
    required String eta,
    required String driverName,
    required String vehiclePlate,
    required String vehicleType,
    List<List<double>>? routePoints,
    @Default(RideStatus.accepted) RideStatus status,
  }) = DriverEnRoute;

  const factory RideState.tripInProgress({
    required double driverLat,
    required double driverLng,
    required double progress,
    required String eta,
    required String driverName,
    required String vehiclePlate,
    required String vehicleType,
    List<List<double>>? routePoints,
    @Default(RideStatus.inTransit) RideStatus status,
  }) = TripInProgress;

  const factory RideState.tripCompleted({
    required String driverId,
    required String driverName,
  }) = TripCompleted;

  @Implements<RideFailed>()
  const factory RideState.failed(String message) = TrackDriverFailed;

  @Implements<RideFailed>()
  @With<_CanceledMessage>()
  const factory RideState.canceled({@Default(true) bool canceledByPassenger}) =
      TrackDriverCanceled;

  @Implements<RideFailed>()
  @With<_EmergencyStoppedMessage>()
  const factory RideState.emergencyStopped() = TrackDriverEmergencyStopped;
}

typedef TrackDriverState = RideState;

typedef TrackDriverInitial = Idle;

typedef TrackDriverInProgress = DriverEnRoute;

typedef TrackDriverTripInProgress = TripInProgress;

typedef TrackDriverCompleted = TripCompleted;

sealed class RideFailed implements RideState {
  String get message;
}

mixin _CanceledMessage {
  bool get canceledByPassenger;

  String get message => canceledByPassenger
      ? 'Ride cancelled.'
      : 'Your driver cancelled this trip.';
}

mixin _EmergencyStoppedMessage {
  String get message => 'Ride ended for safety.';
}

extension TrackDriverRideStatePresentation on RideState {
  bool get isTerminal => switch (this) {
    TripCompleted() || RideFailed() => true,
    Idle() || SearchingDriver() || DriverEnRoute() || TripInProgress() => false,
  };

  bool get isTracking => switch (this) {
    DriverEnRoute() || TripInProgress() => true,
    Idle() || SearchingDriver() || TripCompleted() || RideFailed() => false,
  };

  bool get isInTransit => switch (this) {
    TripInProgress() => true,
    Idle() ||
    SearchingDriver() ||
    DriverEnRoute() ||
    TripCompleted() ||
    RideFailed() => false,
  };

  bool get hasArrived => switch (this) {
    DriverEnRoute(:final status) => status == RideStatus.arrived,
    Idle() ||
    SearchingDriver() ||
    TripInProgress() ||
    TripCompleted() ||
    RideFailed() => false,
  };

  double? get driverLatitude => switch (this) {
    DriverEnRoute(:final driverLat) ||
    TripInProgress(:final driverLat) => driverLat,
    Idle() || SearchingDriver() || TripCompleted() || RideFailed() => null,
  };

  double? get driverLongitude => switch (this) {
    DriverEnRoute(:final driverLng) ||
    TripInProgress(:final driverLng) => driverLng,
    Idle() || SearchingDriver() || TripCompleted() || RideFailed() => null,
  };

  String get trackingEta => switch (this) {
    DriverEnRoute(:final eta) || TripInProgress(:final eta) => eta,
    Idle() || SearchingDriver() || TripCompleted() || RideFailed() => '',
  };

  String get activeDriverName => switch (this) {
    DriverEnRoute(:final driverName) ||
    TripInProgress(:final driverName) => driverName,
    Idle() || SearchingDriver() || TripCompleted() || RideFailed() => '',
  };

  String get activeVehiclePlate => switch (this) {
    DriverEnRoute(:final vehiclePlate) ||
    TripInProgress(:final vehiclePlate) => vehiclePlate,
    Idle() || SearchingDriver() || TripCompleted() || RideFailed() => '',
  };

  String get activeVehicleType => switch (this) {
    DriverEnRoute(:final vehicleType) ||
    TripInProgress(:final vehicleType) => vehicleType,
    Idle() || SearchingDriver() || TripCompleted() || RideFailed() => '',
  };

  List<List<double>>? get activeRoutePoints => switch (this) {
    DriverEnRoute(:final routePoints) ||
    TripInProgress(:final routePoints) => routePoints,
    Idle() || SearchingDriver() || TripCompleted() || RideFailed() => null,
  };

  RideStatus get trackingStatus => switch (this) {
    DriverEnRoute(:final status) => status,
    TripInProgress(:final status) => status,
    Idle() || SearchingDriver() => RideStatus.unknown,
    TripCompleted() => RideStatus.completed,
    RideFailed() => RideStatus.cancelled,
  };
}
