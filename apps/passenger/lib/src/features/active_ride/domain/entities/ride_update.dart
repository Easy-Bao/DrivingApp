import 'package:core_domain/core_domain.dart';
import 'package:foundation/foundation.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'ride_update.freezed.dart';
part 'ride_update.g.dart';

@freezed
abstract class RideUpdate with _$RideUpdate {
  const factory RideUpdate({
    @JsonKey(fromJson: _status) required RideStatus status,
    @JsonKey(readValue: _readDriverId, fromJson: _nullableString)
    String? driverId,
    @Default('Driver')
    @JsonKey(readValue: _readDriverName, fromJson: _driverName)
    String driverName,
    @Default('—')
    @JsonKey(readValue: _readVehiclePlate, fromJson: _vehiclePlate)
    String vehiclePlate,
    @Default('Bao Bao')
    @JsonKey(readValue: _readVehicleType, fromJson: _vehicleType)
    String vehicleType,
    @JsonKey(name: 'pickup_latitude', fromJson: SafeParse.toNullableDouble)
    double? pickupLat,
    @JsonKey(name: 'pickup_longitude', fromJson: SafeParse.toNullableDouble)
    double? pickupLng,
    @JsonKey(name: 'dropoff_latitude', fromJson: SafeParse.toNullableDouble)
    double? destinationLat,
    @JsonKey(name: 'dropoff_longitude', fromJson: SafeParse.toNullableDouble)
    double? destinationLng,
  }) = _RideUpdate;

  factory RideUpdate.fromJson(Map<String, dynamic> json) =>
      _$RideUpdateFromJson(json);
}

Object? _readDriverId(Map<dynamic, dynamic> json, String _) =>
    json['driver_id'] ?? json['driverId'];

Object? _readDriverName(Map<dynamic, dynamic> json, String _) =>
    json['driver_name'] ?? json['driverName'];

Object? _readVehiclePlate(Map<dynamic, dynamic> json, String _) =>
    json['plate_number'] ?? json['vehiclePlate'];

Object? _readVehicleType(Map<dynamic, dynamic> json, String _) =>
    json['vehicle_type'] ?? json['vehicleType'];

RideStatus _status(Object? value) =>
    RideStatus.fromString(SafeParse.toStringValue(value, 'requested'));

String _driverName(Object? value) => SafeParse.toStringValue(value, 'Driver');

String _vehiclePlate(Object? value) => SafeParse.toStringValue(value, '—');

String _vehicleType(Object? value) => SafeParse.toStringValue(value, 'Bao Bao');

String? _nullableString(Object? value) {
  final normalized = SafeParse.toStringValue(value).trim();
  return normalized.isEmpty ? null : normalized;
}
