import 'package:core_domain/src/internal/json_parsing.dart';
import 'package:core_domain/src/ride/identifiers.dart';
import 'package:core_domain/src/ride/passenger_count.dart';
import 'package:core_domain/src/ride/ride_status.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'ride_snapshot.freezed.dart';
part 'ride_snapshot.g.dart';

@freezed
abstract class RideSnapshot with _$RideSnapshot {
  const factory RideSnapshot({
    @JsonKey(fromJson: readTrimmedString) required String id,
    @Default('')
    @JsonKey(readValue: _readBookingReference, fromJson: readTrimmedString)
    String bookingReference,
    @JsonKey(fromJson: _readStatus) required String status,
    @JsonKey(readValue: _readPickupName, fromJson: _readPickupLabel)
    required String pickupName,
    @JsonKey(readValue: _readDropoffName, fromJson: _readDropoffLabel)
    required String dropoffName,
    @JsonKey(readValue: _readPassengerId, fromJson: readTrimmedNonEmpty)
    String? passengerId,
    @JsonKey(readValue: _readPassengerName, fromJson: readTrimmedNonEmpty)
    String? passengerName,
    @Default(1)
    @JsonKey(readValue: _readPassengerCount, fromJson: passengerCountOrOne)
    int passengerCount,
    @JsonKey(readValue: _readDriverId, fromJson: readTrimmedNonEmpty)
    String? driverId,
    @JsonKey(readValue: _readDriverName, fromJson: readTrimmedNonEmpty)
    String? driverName,
    @JsonKey(readValue: _readVehicleType, fromJson: readTrimmedNonEmpty)
    String? vehicleType,
    @JsonKey(readValue: _readPlateNumber, fromJson: readTrimmedNonEmpty)
    String? plateNumber,
    @JsonKey(readValue: _readPickupLatitude, fromJson: readNullableDouble)
    double? pickupLatitude,
    @JsonKey(readValue: _readPickupLongitude, fromJson: readNullableDouble)
    double? pickupLongitude,
    @JsonKey(readValue: _readDropoffLatitude, fromJson: readNullableDouble)
    double? dropoffLatitude,
    @JsonKey(readValue: _readDropoffLongitude, fromJson: readNullableDouble)
    double? dropoffLongitude,
    @JsonKey(readValue: _readDistanceKm, fromJson: readNullableDouble)
    double? distanceKm,
    @JsonKey(readValue: _readDurationMinutes, fromJson: readNullableDouble)
    double? durationMinutes,
    @JsonKey(readValue: _readFareAmount) int? fareAmount,
    @JsonKey(readValue: _readDriverRating, fromJson: readNullableDouble)
    double? driverRating,
    @JsonKey(readValue: _readCreatedAt, fromJson: readNullableUtcDateTime)
    DateTime? createdAt,
    @JsonKey(readValue: _readArrivedAt, fromJson: readNullableUtcDateTime)
    DateTime? arrivedAt,
    @JsonKey(readValue: _readWaitingUntil, fromJson: readNullableUtcDateTime)
    DateTime? waitingUntil,
    @JsonKey(readValue: _readPaymentStatus, fromJson: readLowerTrimmedNonEmpty)
    String? paymentStatus,
    @JsonKey(readValue: _readCashReceivedAt, fromJson: readNullableUtcDateTime)
    DateTime? cashReceivedAt,
    @JsonKey(readValue: _readCashOutcome, fromJson: readLowerTrimmedNonEmpty)
    String? cashOutcome,
    @JsonKey(readValue: _readCashReceivedAmount, fromJson: readRoundedInt)
    int? cashReceivedAmount,
    @JsonKey(readValue: _readCashChangeAmount, fromJson: readRoundedInt)
    int? cashChangeAmount,
    @JsonKey(readValue: _readCompletedAt, fromJson: readNullableUtcDateTime)
    DateTime? completedAt,
    @Default(false) @JsonKey(readValue: _readCashSettled) bool cashSettled,
  }) = _RideSnapshot;

  const RideSnapshot._();

  factory RideSnapshot.fromJson(Map<String, dynamic> json) =>
      _$RideSnapshotFromJson(json);

  RideSnapshot withFallbackId(String? fallbackId) =>
      id.isNotEmpty || fallbackId == null ? this : copyWith(id: fallbackId);

  double? get farePesos => fareAmount == null ? null : fareAmount! / 100;

  RideId? get typedId => RideId.tryParse(id);

  RideCoordinates? get pickupCoordinates =>
      _coordinatesOrNull(pickupLatitude, pickupLongitude);

  RideCoordinates? get dropoffCoordinates =>
      _coordinatesOrNull(dropoffLatitude, dropoffLongitude);

  DistanceKm? get routeDistance =>
      distanceKm == null ? null : DistanceKm(distanceKm!);

  FareCents? get typedFare =>
      fareAmount == null ? null : FareCents(fareAmount!);

  String? get displayDriverRating {
    final rating = driverRating;
    if (rating == null || rating <= 0) return null;
    return rating.toStringAsFixed(1);
  }

  String get displayDriverName {
    final value = driverName?.trim() ?? '';
    return value.isEmpty ? 'Driver' : value;
  }

  String get displayVehicleSummary {
    final details = [
      vehicleType?.trim() ?? '',
      plateNumber?.trim() ?? '',
    ].where((value) => value.isNotEmpty).toList();
    return details.isEmpty
        ? 'Vehicle details unavailable'
        : details.join(' • ');
  }

  bool get isTerminal => RideStatus.fromString(status).isTerminal;

  bool needsRecoveryReview(DateTime now) {
    if (isTerminal) return false;
    final current = now.toUtc();
    if (status == 'arrived' && waitingUntil != null) {
      return !current.isBefore(waitingUntil!);
    }
    final started = createdAt;
    if (started == null || current.isBefore(started)) return false;
    if (status == 'accepted' || status == 'assigned' || status == 'arrived') {
      return current.difference(started) >= const Duration(minutes: 15);
    }
    if (status != 'in_transit') return false;
    final estimate = durationMinutes;
    final minutes = estimate != null && estimate.isFinite && estimate > 0
        ? estimate.ceil() + 30
        : 60;
    return current.difference(started) >=
        Duration(minutes: minutes < 60 ? 60 : minutes);
  }
}

String _readStatus(Object? value) => readTrimmedString(value).toLowerCase();

String _readPickupLabel(Object? value) =>
    readStringValue(value, 'Pickup').trim();

String _readDropoffLabel(Object? value) =>
    readStringValue(value, 'Dropoff').trim();

Object? _readBookingReference(Map<dynamic, dynamic> json, String _) =>
    json['booking_reference'] ?? json['bookingReference'];

Object? _readPickupName(Map<dynamic, dynamic> json, String _) =>
    json['pickup_name'] ?? json['pickup'];

Object? _readDropoffName(Map<dynamic, dynamic> json, String _) =>
    json['dropoff_name'] ?? json['destination'];

Object? _readPassengerId(Map<dynamic, dynamic> json, String _) =>
    json['passenger_id'] ?? json['passengerId'];

Object? _readPassengerName(Map<dynamic, dynamic> json, String _) =>
    json['passenger_name'] ?? json['passengerName'];

Object? _readPassengerCount(Map<dynamic, dynamic> json, String _) =>
    json['passenger_count'] ?? json['passengerCount'];

Object? _readDriverId(Map<dynamic, dynamic> json, String _) =>
    json['driver_id'] ?? json['driverId'];

Object? _readDriverName(Map<dynamic, dynamic> json, String _) =>
    json['driver_name'] ?? json['driverName'];

Object? _readVehicleType(Map<dynamic, dynamic> json, String _) =>
    json['vehicle_type'] ?? json['vehicleType'];

Object? _readPlateNumber(Map<dynamic, dynamic> json, String _) =>
    json['plate_number'] ?? json['plateNumber'];

Object? _readDriverRating(Map<dynamic, dynamic> json, String _) =>
    json['driver_rating'] ?? json['driverRating'];

Object? _readPickupLatitude(Map<dynamic, dynamic> json, String _) =>
    json['pickup_latitude'] ?? json['pickupLat'];

Object? _readPickupLongitude(Map<dynamic, dynamic> json, String _) =>
    json['pickup_longitude'] ?? json['pickupLng'];

Object? _readDropoffLatitude(Map<dynamic, dynamic> json, String _) =>
    json['dropoff_latitude'] ??
    json['dropoffLatitude'] ??
    json['destination_latitude'];

Object? _readDropoffLongitude(Map<dynamic, dynamic> json, String _) =>
    json['dropoff_longitude'] ??
    json['dropoffLongitude'] ??
    json['destination_longitude'];

Object? _readDistanceKm(Map<dynamic, dynamic> json, String _) =>
    json['distance_km'] ?? json['distance'];

Object? _readDurationMinutes(Map<dynamic, dynamic> json, String _) =>
    json['duration_minutes'] ?? json['durationMinutes'];

Object? _readFareAmount(Map<dynamic, dynamic> json, String _) =>
    _fareAmount(json['fare_amount'], json['fare']);

Object? _readCreatedAt(Map<dynamic, dynamic> json, String _) =>
    json['created_at'] ?? json['createdAt'];

Object? _readArrivedAt(Map<dynamic, dynamic> json, String _) =>
    json['arrived_at'] ?? json['arrivedAt'];

Object? _readWaitingUntil(Map<dynamic, dynamic> json, String _) =>
    json['waiting_until'] ?? json['waitingUntil'];

Object? _readPaymentStatus(Map<dynamic, dynamic> json, String _) =>
    json['payment_status'] ?? json['paymentStatus'];

Object? _readCashReceivedAt(Map<dynamic, dynamic> json, String _) =>
    json['cash_received_at'] ?? json['cashReceivedAt'];

Object? _readCashOutcome(Map<dynamic, dynamic> json, String _) =>
    json['cash_outcome'] ?? json['cashOutcome'];

Object? _readCashReceivedAmount(Map<dynamic, dynamic> json, String _) =>
    json['cash_received_amount'] ?? json['cashReceivedAmount'];

Object? _readCashChangeAmount(Map<dynamic, dynamic> json, String _) =>
    json['cash_change_amount'] ?? json['cashChangeAmount'];

Object? _readCompletedAt(Map<dynamic, dynamic> json, String _) =>
    json['completed_at'] ?? json['completedAt'];

Object? _readCashSettled(Map<dynamic, dynamic> json, String _) =>
    json['cash_settled'] == true || json['cashSettled'] == true;

int? _fareAmount(Object? rawAmount, Object? rawPesos) {
  final amount = readNullableDouble(rawAmount);
  if (amount != null && amount.isFinite && amount >= 0) {
    return amount.round();
  }
  final pesos = readNullableDouble(rawPesos);
  if (pesos != null && pesos.isFinite && pesos >= 0) {
    return (pesos * 100).round();
  }
  return null;
}

RideCoordinates? _coordinatesOrNull(double? latitude, double? longitude) {
  if (latitude == null || longitude == null) return null;
  final coordinates = (latitude, longitude);
  return isValidRideCoordinates(coordinates) ? coordinates : null;
}
