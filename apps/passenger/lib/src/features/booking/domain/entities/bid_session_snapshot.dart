import 'package:core_domain/core_domain.dart';
import 'package:foundation/foundation.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:passenger/src/features/booking/domain/entities/fare_discount.dart';

part 'bid_session_snapshot.freezed.dart';
part 'bid_session_snapshot.g.dart';

@freezed
abstract class BidSessionSnapshot with _$BidSessionSnapshot {
  const factory BidSessionSnapshot({
    @JsonKey(fromJson: _trimmedText) required String id,
    @Default('')
    @JsonKey(readValue: _readBookingReference, fromJson: _trimmedText)
    String bookingReference,
    @JsonKey(fromJson: _status) required String status,
    @JsonKey(readValue: _readExpiresAt, fromJson: _utcTime)
    required DateTime? expiresAt,
    @JsonKey(readValue: _readCreatedAt, fromJson: _utcTime) DateTime? createdAt,
    @JsonKey(readValue: _readPickupLatitude, fromJson: _nullableDouble)
    double? pickupLatitude,
    @JsonKey(readValue: _readPickupLongitude, fromJson: _nullableDouble)
    double? pickupLongitude,
    @JsonKey(readValue: _readPickupName, fromJson: _nullableString)
    String? pickupName,
    @JsonKey(readValue: _readDropoffLatitude, fromJson: _nullableDouble)
    double? dropoffLatitude,
    @JsonKey(readValue: _readDropoffLongitude, fromJson: _nullableDouble)
    double? dropoffLongitude,
    @JsonKey(readValue: _readDropoffName, fromJson: _nullableString)
    String? dropoffName,
    @JsonKey(readValue: _readDistanceKm, fromJson: _nullableDouble)
    double? distanceKm,
    @JsonKey(readValue: _readDurationMinutes, fromJson: _nullableDouble)
    double? durationMinutes,
    @JsonKey(readValue: _readOfferedFare, fromJson: _integer)
    int? offeredFareAmount,
    @JsonKey(readValue: _readCustomFare, fromJson: _integer)
    int? customFareAmount,
    @Default('')
    @JsonKey(readValue: _readPassengerNote, fromJson: _trimmedText)
    String passengerNote,
    @Default(FareDiscount.none)
    @JsonKey(readValue: _readFareDiscount, fromJson: FareDiscount.fromWire)
    FareDiscount fareDiscount,
    @Default(1)
    @JsonKey(readValue: _readPassengerCount, fromJson: passengerCountOrOne)
    int passengerCount,
    @JsonKey(readValue: _readTargetDriverId, fromJson: _nullableString)
    String? targetDriverId,
    @JsonKey(readValue: _readAcceptedDriverId, fromJson: _nullableString)
    String? acceptedDriverId,
    @JsonKey(readValue: _readRideId, fromJson: _nullableString) String? rideId,
  }) = _BidSessionSnapshot;

  const BidSessionSnapshot._();

  factory BidSessionSnapshot.fromJson(Map<String, dynamic> json) =>
      _$BidSessionSnapshotFromJson(json);

  bool get isDeclined => status.trim().toLowerCase() == 'declined';
  bool get isExpired {
    final expiry = expiresAt;
    return status.trim().toLowerCase() == 'expired' ||
        (expiry != null && expiry.isBefore(DateTime.now()));
  }

  bool get isOpen {
    final expiry = expiresAt;
    return status.trim().toLowerCase() == 'open' &&
        (expiry == null || !expiry.isBefore(DateTime.now()));
  }

  bool get isAccepted => status.trim().toLowerCase() == 'accepted';
  bool get isCancelled =>
      const {'cancelled', 'canceled'}.contains(status.trim().toLowerCase());
}

Object? _readBookingReference(Map<dynamic, dynamic> json, String _) =>
    json['booking_reference'] ?? json['bookingReference'];

Object? _readExpiresAt(Map<dynamic, dynamic> json, String _) =>
    json['expires_at'] ?? json['expiresAt'];

Object? _readCreatedAt(Map<dynamic, dynamic> json, String _) =>
    json['created_at'] ?? json['createdAt'];

Object? _readPickupLatitude(Map<dynamic, dynamic> json, String _) =>
    json['pickup_latitude'] ?? json['pickupLatitude'];

Object? _readPickupLongitude(Map<dynamic, dynamic> json, String _) =>
    json['pickup_longitude'] ?? json['pickupLongitude'];

Object? _readPickupName(Map<dynamic, dynamic> json, String _) =>
    json['pickup_name'] ?? json['pickupName'];

Object? _readDropoffLatitude(Map<dynamic, dynamic> json, String _) =>
    json['dropoff_latitude'] ?? json['dropoffLatitude'];

Object? _readDropoffLongitude(Map<dynamic, dynamic> json, String _) =>
    json['dropoff_longitude'] ?? json['dropoffLongitude'];

Object? _readDropoffName(Map<dynamic, dynamic> json, String _) =>
    json['dropoff_name'] ?? json['dropoffName'];

Object? _readDistanceKm(Map<dynamic, dynamic> json, String _) =>
    json['distance_km'] ?? json['distanceKm'];

Object? _readDurationMinutes(Map<dynamic, dynamic> json, String _) =>
    json['duration_minutes'] ?? json['durationMinutes'];

Object? _readOfferedFare(Map<dynamic, dynamic> json, String _) =>
    json['offered_fare'] ?? json['offeredFare'];

Object? _readCustomFare(Map<dynamic, dynamic> json, String _) =>
    json['custom_fare'] ?? json['customFare'];

Object? _readPassengerNote(Map<dynamic, dynamic> json, String _) =>
    json['passenger_note'] ?? json['passengerNote'];

Object? _readFareDiscount(Map<dynamic, dynamic> json, String _) =>
    json['fare_discount'] ?? json['fareDiscount'];

Object? _readPassengerCount(Map<dynamic, dynamic> json, String _) =>
    json['passenger_count'] ?? json['passengerCount'];

Object? _readTargetDriverId(Map<dynamic, dynamic> json, String _) =>
    json['target_driver_id'] ?? json['targetDriverId'];

Object? _readAcceptedDriverId(Map<dynamic, dynamic> json, String _) =>
    json['accepted_driver_id'] ?? json['acceptedDriverId'];

Object? _readRideId(Map<dynamic, dynamic> json, String _) =>
    json['ride_id'] ?? json['rideId'];

String _trimmedText(Object? value) => SafeParse.toStringValue(value).trim();

String _status(Object? value) => _trimmedText(value).toLowerCase();

DateTime? _utcTime(Object? value) =>
    DateTime.tryParse(_trimmedText(value))?.toUtc();

double? _nullableDouble(Object? value) => SafeParse.toNullableDouble(value);

String? _nullableString(Object? value) {
  final normalized = _trimmedText(value);
  return normalized.isEmpty ? null : normalized;
}

int? _integer(Object? value) => SafeParse.toNullableDouble(value)?.round();
