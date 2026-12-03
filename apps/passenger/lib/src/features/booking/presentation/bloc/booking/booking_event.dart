part of 'booking_bloc.dart';

sealed class const BookingEvent();

final class const LocateNearestDriverEvent({
  required this.pickupLat,
  required this.pickupLng,
  required this.trip,
}) extends BookingEvent {
  final double pickupLat;
  final double pickupLng;
  final BidSessionTrip trip;
}

final class const StartNearbyDriverSearchEvent({
  required this.trip,
  required this.pickupLat,
  required this.pickupLng,
  this.distanceKm,
  this.durationMinutes,
}) extends BookingEvent {
  final BidSessionTrip trip;
  final double pickupLat;
  final double pickupLng;
  final double? distanceKm;
  final double? durationMinutes;
}

final class const LoadDriverReviewsEvent({required this.driverId})
    extends BookingEvent {
  final String driverId;
}

final class const StartDirectBookingEvent({
  required this.targetDriver,
  required this.trip,
  required this.pickupLat,
  required this.pickupLng,
  required this.distanceKm,
  required this.durationMinutes,
}) extends BookingEvent {
  final Driver targetDriver;
  final BidSessionTrip trip;
  final double pickupLat;
  final double pickupLng;
  final double distanceKm;
  final double durationMinutes;
}

final class const StartOpenBookingEvent({
  required this.trip,
  required this.pickupLat,
  required this.pickupLng,
  required this.distanceKm,
  required this.durationMinutes,
}) extends BookingEvent {
  final BidSessionTrip trip;
  final double pickupLat;
  final double pickupLng;
  final double distanceKm;
  final double durationMinutes;
}

final class const AcceptBidOfferEvent({
  required this.offerId,
  required this.driverId,
  required this.driverName,
  required this.vehicleType,
  required this.plateNumber,
  required this.proposedFare,
  this.driverRating,
}) extends BookingEvent {
  final String offerId;
  final String driverId;
  final String driverName;
  final String vehicleType;
  final String plateNumber;
  final double proposedFare;
  final String? driverRating;
}

final class const CancelBookingEvent() extends BookingEvent;

final class const ResetBookingEvent() extends BookingEvent;

/// Drops the signed-out passenger's booking from memory only. It makes no
/// network call and writes nothing, because the session and its stored
/// booking state are already gone and the next passenger must start clean.
final class const ClearBookingForSignOutEvent() extends BookingEvent;

final class const RestoreActiveBookingEvent() extends BookingEvent;

final class const RefreshBookingSessionEvent() extends BookingEvent;

final class const UpdateOffersEvent(
  this.offers, {
  this.session,
  this.refreshError,
}) extends BookingEvent {
  final List<BookingOffer> offers;
  final BidSessionSnapshot? session;
  final String? refreshError;
}

final class const DriverMatchedEvent(this.matchResult) extends BookingEvent {
  final DriverMatchResult matchResult;
}

final class const _NearbyDriversPollCompletedEvent({
  required this.generation,
  required this.result,
}) extends BookingEvent {
  final int generation;
  final Result<List<Driver>, DomainFailure> result;
}

final class const _NearbyDriverSearchTimedOutEvent({required this.generation})
    extends BookingEvent {
  final int generation;
}
