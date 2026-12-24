// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'bid_session_snapshot.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_BidSessionSnapshot _$BidSessionSnapshotFromJson(
  Map<String, dynamic> json,
) => _BidSessionSnapshot(
  id: _trimmedText(json['id']),
  bookingReference: _readBookingReference(json, 'bookingReference') == null
      ? ''
      : _trimmedText(_readBookingReference(json, 'bookingReference')),
  status: _status(json['status']),
  expiresAt: _utcTime(_readExpiresAt(json, 'expiresAt')),
  createdAt: _utcTime(_readCreatedAt(json, 'createdAt')),
  pickupLatitude: _nullableDouble(_readPickupLatitude(json, 'pickupLatitude')),
  pickupLongitude: _nullableDouble(
    _readPickupLongitude(json, 'pickupLongitude'),
  ),
  pickupName: _nullableString(_readPickupName(json, 'pickupName')),
  dropoffLatitude: _nullableDouble(
    _readDropoffLatitude(json, 'dropoffLatitude'),
  ),
  dropoffLongitude: _nullableDouble(
    _readDropoffLongitude(json, 'dropoffLongitude'),
  ),
  dropoffName: _nullableString(_readDropoffName(json, 'dropoffName')),
  distanceKm: _nullableDouble(_readDistanceKm(json, 'distanceKm')),
  durationMinutes: _nullableDouble(
    _readDurationMinutes(json, 'durationMinutes'),
  ),
  offeredFareAmount: _integer(_readOfferedFare(json, 'offeredFareAmount')),
  customFareAmount: _integer(_readCustomFare(json, 'customFareAmount')),
  passengerNote: _readPassengerNote(json, 'passengerNote') == null
      ? ''
      : _trimmedText(_readPassengerNote(json, 'passengerNote')),
  fareDiscount: _readFareDiscount(json, 'fareDiscount') == null
      ? FareDiscount.none
      : FareDiscount.fromWire(_readFareDiscount(json, 'fareDiscount')),
  passengerCount: _readPassengerCount(json, 'passengerCount') == null
      ? 1
      : passengerCountOrOne(_readPassengerCount(json, 'passengerCount')),
  targetDriverId: _nullableString(_readTargetDriverId(json, 'targetDriverId')),
  acceptedDriverId: _nullableString(
    _readAcceptedDriverId(json, 'acceptedDriverId'),
  ),
  rideId: _nullableString(_readRideId(json, 'rideId')),
);
