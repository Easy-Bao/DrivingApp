import 'package:core_domain/core_domain.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'accepted_booking.freezed.dart';

@freezed
abstract class AcceptedBooking with _$AcceptedBooking {
  const factory AcceptedBooking({required String rideId, int? fareAmount}) =
      _AcceptedBooking;
}

extension AcceptedBookingTypedValues on AcceptedBooking {
  RideId get typedRideId => RideId(rideId);

  FareCents? get typedFare {
    final amount = fareAmount;
    return amount == null ? null : FareCents(amount);
  }
}
