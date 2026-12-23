import 'package:core_domain/src/ride/identifiers.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'booking_state.freezed.dart';

@freezed
sealed class ShortHopBookingState with _$ShortHopBookingState {
  const factory ShortHopBookingState.idle() = ShortHopIdle;

  const factory ShortHopBookingState.dispatching({
    required BookingSessionId sessionId,
    required RideCoordinates pickup,
    required RideCoordinates destination,
    required DistanceKm routeDistance,
    required FareCents estimatedFare,
  }) = ShortHopDispatching;

  const factory ShortHopBookingState.driverAssigned({
    required RideId rideId,
    required RideDriver driver,
    required RideCoordinates driverLocation,
    required RideCoordinates pickup,
    required RideCoordinates destination,
    required Duration eta,
  }) = ShortHopDriverAssigned;

  const factory ShortHopBookingState.inTransit({
    required RideId rideId,
    required RideDriver driver,
    required RideCoordinates currentLocation,
    required RideCoordinates destination,
    required Duration eta,
  }) = ShortHopInTransit;

  const factory ShortHopBookingState.completed({
    required RideId rideId,
    required FareCents fare,
    required DistanceKm distance,
  }) = ShortHopCompleted;

  const factory ShortHopBookingState.cancelled({
    required RideId rideId,
    required String reason,
  }) = ShortHopCancelled;

  const factory ShortHopBookingState.failed({
    required String message,
    required int code,
  }) = ShortHopFailed;
}

@freezed
abstract class RideDriver with _$RideDriver {
  const factory RideDriver({
    required DriverId id,
    required String name,
    required String vehicleDescription,
    required double rating,
  }) = _RideDriver;

  const RideDriver._();

  String get displayName => name.trim().isEmpty ? 'Driver' : name.trim();
}

extension ShortHopBookingStatePresentation on ShortHopBookingState {
  String get statusMessage => switch (this) {
    ShortHopIdle() => 'Ready to request a short hop.',
    ShortHopDispatching(:final routeDistance) when routeDistance.isShortHop =>
      'Connecting with nearby drivers...',
    ShortHopDispatching(:final routeDistance) =>
      'Connecting within ${routeDistance.label}...',
    ShortHopDriverAssigned(
      :final driver,
      driverLocation: (final latitude, final longitude),
    )
        when isValidRideCoordinates((latitude, longitude)) &&
            !(latitude == 0 && longitude == 0) =>
      '${driver.displayName} is on the way at '
          '(${latitude.toStringAsFixed(4)}, ${longitude.toStringAsFixed(4)}).',
    ShortHopDriverAssigned(:final driver) =>
      '${driver.displayName} is on the way.',
    ShortHopInTransit(:final eta) when eta > Duration.zero =>
      'Arriving in ${_formatDuration(eta)}.',
    ShortHopInTransit() => 'Your short hop is in progress.',
    ShortHopCompleted(:final fare) => 'Trip complete • ${fare.displayAmount}.',
    ShortHopCancelled(:final reason) => 'Ride cancelled: $reason',
    ShortHopFailed(:final message, :final code) =>
      'Ride failed [$code]: $message',
  };

  double? get driverLatitude => switch (this) {
    ShortHopDriverAssigned(driverLocation: (final latitude, _)) => latitude,
    ShortHopInTransit(currentLocation: (final latitude, _)) => latitude,
    _ => null,
  };
}

String _formatDuration(Duration duration) {
  final seconds = duration.inSeconds;
  if (seconds < 60) return '$seconds sec';
  return '${(seconds / 60).round()} min';
}
