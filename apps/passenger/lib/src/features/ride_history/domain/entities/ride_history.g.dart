// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'ride_history.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_RideHistory _$RideHistoryFromJson(Map<String, dynamic> json) => _RideHistory(
  id: _text(json['id']),
  bookingReference: _readBookingReference(json, 'booking_reference') == null
      ? ''
      : _trimmedText(_readBookingReference(json, 'booking_reference')),
  pickup: _text(_readPickup(json, 'pickup')),
  destination: _text(_readDestination(json, 'destination')),
  pickupLat: SafeParse.toDouble(_readPickupLat(json, 'pickupLat')),
  pickupLng: SafeParse.toDouble(_readPickupLng(json, 'pickupLng')),
  destLat: SafeParse.toDouble(_readDestLat(json, 'destLat')),
  destLng: SafeParse.toDouble(_readDestLng(json, 'destLng')),
  date: _text(_readDate(json, 'date')),
  recordedAt: _localTime(_readRecordedAt(json, 'recordedAt')),
  price: _text(_readPrice(json, 'price')),
  status: _text(json['status']),
  driverId: _text(_readDriverId(json, 'driverId')),
  driverName: _text(_readDriverName(json, 'driverName')),
  vehiclePlate: _text(_readVehiclePlate(json, 'vehiclePlate')),
  vehicleType: _text(_readVehicleType(json, 'vehicleType')),
  driverRating: SafeParse.toNullableDouble(
    _readDriverRating(json, 'driverRating'),
  ),
);

Map<String, dynamic> _$RideHistoryToJson(_RideHistory instance) =>
    <String, dynamic>{
      'id': instance.id,
      'booking_reference': instance.bookingReference,
      'pickup': instance.pickup,
      'destination': instance.destination,
      'pickupLat': instance.pickupLat,
      'pickupLng': instance.pickupLng,
      'destLat': instance.destLat,
      'destLng': instance.destLng,
      'date': instance.date,
      'recordedAt': instance.recordedAt?.toIso8601String(),
      'price': instance.price,
      'status': instance.status,
      'driverId': instance.driverId,
      'driverName': instance.driverName,
      'vehiclePlate': instance.vehiclePlate,
      'vehicleType': instance.vehicleType,
      'driverRating': instance.driverRating,
    };
