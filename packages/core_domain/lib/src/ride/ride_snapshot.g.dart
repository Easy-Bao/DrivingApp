// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'ride_snapshot.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_RideSnapshot _$RideSnapshotFromJson(
  Map<String, dynamic> json,
) => _RideSnapshot(
  id: readTrimmedString(json['id']),
  bookingReference: _readBookingReference(json, 'bookingReference') == null
      ? ''
      : readTrimmedString(_readBookingReference(json, 'bookingReference')),
  status: _readStatus(json['status']),
  pickupName: _readPickupLabel(_readPickupName(json, 'pickupName')),
  dropoffName: _readDropoffLabel(_readDropoffName(json, 'dropoffName')),
  passengerId: readTrimmedNonEmpty(_readPassengerId(json, 'passengerId')),
  passengerName: readTrimmedNonEmpty(_readPassengerName(json, 'passengerName')),
  passengerCount: _readPassengerCount(json, 'passengerCount') == null
      ? 1
      : passengerCountOrOne(_readPassengerCount(json, 'passengerCount')),
  driverId: readTrimmedNonEmpty(_readDriverId(json, 'driverId')),
  driverName: readTrimmedNonEmpty(_readDriverName(json, 'driverName')),
  vehicleType: readTrimmedNonEmpty(_readVehicleType(json, 'vehicleType')),
  plateNumber: readTrimmedNonEmpty(_readPlateNumber(json, 'plateNumber')),
  pickupLatitude: readNullableDouble(
    _readPickupLatitude(json, 'pickupLatitude'),
  ),
  pickupLongitude: readNullableDouble(
    _readPickupLongitude(json, 'pickupLongitude'),
  ),
  dropoffLatitude: readNullableDouble(
    _readDropoffLatitude(json, 'dropoffLatitude'),
  ),
  dropoffLongitude: readNullableDouble(
    _readDropoffLongitude(json, 'dropoffLongitude'),
  ),
  distanceKm: readNullableDouble(_readDistanceKm(json, 'distanceKm')),
  durationMinutes: readNullableDouble(
    _readDurationMinutes(json, 'durationMinutes'),
  ),
  fareAmount: (_readFareAmount(json, 'fareAmount') as num?)?.toInt(),
  driverRating: readNullableDouble(_readDriverRating(json, 'driverRating')),
  createdAt: readNullableUtcDateTime(_readCreatedAt(json, 'createdAt')),
  arrivedAt: readNullableUtcDateTime(_readArrivedAt(json, 'arrivedAt')),
  waitingUntil: readNullableUtcDateTime(
    _readWaitingUntil(json, 'waitingUntil'),
  ),
  paymentStatus: readLowerTrimmedNonEmpty(
    _readPaymentStatus(json, 'paymentStatus'),
  ),
  cashReceivedAt: readNullableUtcDateTime(
    _readCashReceivedAt(json, 'cashReceivedAt'),
  ),
  cashOutcome: readLowerTrimmedNonEmpty(_readCashOutcome(json, 'cashOutcome')),
  cashReceivedAmount: readRoundedInt(
    _readCashReceivedAmount(json, 'cashReceivedAmount'),
  ),
  cashChangeAmount: readRoundedInt(
    _readCashChangeAmount(json, 'cashChangeAmount'),
  ),
  completedAt: readNullableUtcDateTime(_readCompletedAt(json, 'completedAt')),
  cashSettled: _readCashSettled(json, 'cashSettled') as bool? ?? false,
);
