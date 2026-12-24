// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'booking_session_request.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_BookingSessionRequest _$BookingSessionRequestFromJson(
  Map<String, dynamic> json,
) => _BookingSessionRequest(
  pickupLatitude: SafeParse.toDouble(json['pickup_latitude']),
  pickupLongitude: SafeParse.toDouble(json['pickup_longitude']),
  pickupName: _trimmedText(json['pickup_name']),
  dropoffLatitude: SafeParse.toDouble(json['dropoff_latitude']),
  dropoffLongitude: SafeParse.toDouble(json['dropoff_longitude']),
  dropoffName: _trimmedText(json['dropoff_name']),
  distanceKm: SafeParse.toDouble(json['distance_km']),
  durationMinutes: SafeParse.toDouble(json['duration_minutes']),
  customFareAmount: _fareAmount(json['custom_fare']),
  passengerNote: _text(json['passenger_note']),
  fareDiscount: json['fare_discount'] == null
      ? FareDiscount.none
      : FareDiscount.fromWire(json['fare_discount']),
  passengerCount: json['passenger_count'] == null
      ? 1
      : passengerCountOrOne(json['passenger_count']),
  paymentMethod: json['payment_method'] == null
      ? PaymentMethod.cash
      : PaymentMethod.fromWire(json['payment_method']),
  targetDriverId: _optionalRoundedInt(json['target_driver_id']),
);

Map<String, dynamic> _$BookingSessionRequestToJson(
  _BookingSessionRequest instance,
) => <String, dynamic>{
  'pickup_latitude': instance.pickupLatitude,
  'pickup_longitude': instance.pickupLongitude,
  'pickup_name': instance.pickupName,
  'dropoff_latitude': instance.dropoffLatitude,
  'dropoff_longitude': instance.dropoffLongitude,
  'dropoff_name': instance.dropoffName,
  'distance_km': instance.distanceKm,
  'duration_minutes': instance.durationMinutes,
  'custom_fare': instance.customFareAmount,
  'passenger_note': instance.passengerNote,
  'fare_discount': ?_appliedDiscount(instance.fareDiscount),
  'passenger_count': ?_groupSize(instance.passengerCount),
  'payment_method': _paymentMethod(instance.paymentMethod),
  'target_driver_id': ?instance.targetDriverId,
};
