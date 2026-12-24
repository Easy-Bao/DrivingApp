import 'package:core_domain/core_domain.dart';
import 'package:foundation/foundation.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'driver.freezed.dart';
part 'driver.g.dart';

@freezed
abstract class Driver with _$Driver {
  const factory Driver({
    @JsonKey(readValue: _readId, fromJson: _text) required String id,
    @JsonKey(readValue: _readName, fromJson: _text) required String name,
    @JsonKey(readValue: _readVehicleType, fromJson: _text)
    required String vehicleType,
    @JsonKey(readValue: _readPlateNumber, fromJson: _text)
    required String plateNumber,
    @JsonKey(fromJson: SafeParse.toDouble) required double rating,
    @JsonKey(fromJson: SafeParse.toDouble) required double lat,
    @JsonKey(fromJson: SafeParse.toDouble) required double lng,
    @JsonKey(readValue: _readDistanceKm, fromJson: SafeParse.toDouble)
    required double distanceKm,
    @JsonKey(readValue: _readEtaMinutes, fromJson: SafeParse.toDouble)
    required double etaMinutes,
    @JsonKey(fromJson: SafeParse.toDouble) required double score,
    @JsonKey(readValue: _readOnboardPassengerCount, fromJson: _nullableInt)
    int? onboardPassengerCount,
    @JsonKey(readValue: _readAvatarUrl, fromJson: _nullableString)
    String? avatarUrl,
    @JsonKey(readValue: _readRecentFeedback, fromJson: _nullableString)
    String? recentFeedback,
  }) = _Driver;

  const Driver._();

  factory Driver.fromJson(Map<String, dynamic> json) => _$DriverFromJson(json);

  DriverId? get typedId => DriverId.tryParse(id);

  RideCoordinates get coordinates => (lat, lng);

  DistanceKm get distance => DistanceKm(distanceKm);

  bool get hasPassengerOnboard => (onboardPassengerCount ?? 0) > 0;

  int get seatsLeft => seatsLeftAfter(onboardPassengerCount ?? 0);

  bool canSeat(int passengerCount) => seatsLeft >= passengerCount;

  String get displayName {
    final value = name.trim();
    return value.isEmpty ? 'Driver' : value;
  }

  String get vehicleSummary {
    final details = [
      vehicleType.trim(),
      plateNumber.trim(),
    ].where((value) => value.isNotEmpty).toList();
    return details.isEmpty
        ? 'Vehicle details unavailable'
        : details.join(' • ');
  }
}

Object? _readId(Map<dynamic, dynamic> json, String _) =>
    json['id'] ?? json['user_id'];

Object? _readName(Map<dynamic, dynamic> json, String _) =>
    json['name'] ?? json['driver_name'] ?? json['driverName'];

Object? _readVehicleType(Map<dynamic, dynamic> json, String _) =>
    json['vehicleType'] ?? json['vehicle_type'];

Object? _readPlateNumber(Map<dynamic, dynamic> json, String _) =>
    json['plateNumber'] ?? json['plate_number'];

Object? _readDistanceKm(Map<dynamic, dynamic> json, String _) =>
    json['distanceKm'] ?? json['distance_km'];

Object? _readEtaMinutes(Map<dynamic, dynamic> json, String _) =>
    json['etaMinutes'] ?? json['eta_minutes'];

Object? _readOnboardPassengerCount(Map<dynamic, dynamic> json, String _) =>
    json['onboardPassengerCount'] ?? json['onboard_passenger_count'];

Object? _readAvatarUrl(Map<dynamic, dynamic> json, String _) =>
    json['avatarUrl'] ?? json['avatar_url'];

Object? _readRecentFeedback(Map<dynamic, dynamic> json, String _) =>
    json['recentFeedback'] ?? json['recent_feedback'];

String _text(Object? value) => SafeParse.toStringValue(value);

int? _nullableInt(Object? value) {
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value.trim());
  return null;
}

String? _nullableString(Object? value) {
  final normalized = SafeParse.toStringValue(value).trim();
  return normalized.isEmpty ? null : normalized;
}
