// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'booking_offer.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_BookingOffer _$BookingOfferFromJson(Map<String, dynamic> json) =>
    _BookingOffer(
      offerId: _trimmedText(_readOfferId(json, 'offerId')),
      sessionId: _trimmedText(json['session_id']),
      driverId: _trimmedText(json['driver_id']),
      driverName: _trimmedText(json['driver_name']),
      vehicleType: _trimmedText(json['vehicle_type']),
      plateNumber: _trimmedText(json['plate_number']),
      status: _status(json['status']),
      proposedFareAmount: _roundedFare(json['proposed_fare']),
      driverRating: SafeParse.toNullableDouble(json['driver_rating']),
    );
