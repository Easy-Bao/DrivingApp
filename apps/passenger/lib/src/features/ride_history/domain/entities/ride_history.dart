import 'package:foundation/foundation.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'ride_history.freezed.dart';
part 'ride_history.g.dart';

@Freezed(toJson: true)
abstract class RideHistory with _$RideHistory {
  @JsonSerializable(createToJson: true)
  const factory RideHistory({
    @JsonKey(fromJson: _text) required String id,
    @Default('')
    @JsonKey(
      name: 'booking_reference',
      readValue: _readBookingReference,
      fromJson: _trimmedText,
    )
    String bookingReference,
    @JsonKey(readValue: _readPickup, fromJson: _text) required String pickup,
    @JsonKey(readValue: _readDestination, fromJson: _text)
    required String destination,
    @JsonKey(readValue: _readPickupLat, fromJson: SafeParse.toDouble)
    required double pickupLat,
    @JsonKey(readValue: _readPickupLng, fromJson: SafeParse.toDouble)
    required double pickupLng,
    @JsonKey(readValue: _readDestLat, fromJson: SafeParse.toDouble)
    required double destLat,
    @JsonKey(readValue: _readDestLng, fromJson: SafeParse.toDouble)
    required double destLng,
    @JsonKey(readValue: _readDate, fromJson: _text) required String date,
    @JsonKey(readValue: _readRecordedAt, fromJson: _localTime)
    DateTime? recordedAt,
    @JsonKey(readValue: _readPrice, fromJson: _text) required String price,
    @JsonKey(fromJson: _text) required String status,
    @JsonKey(readValue: _readDriverId, fromJson: _text)
    required String driverId,
    @JsonKey(readValue: _readDriverName, fromJson: _text)
    required String driverName,
    @JsonKey(readValue: _readVehiclePlate, fromJson: _text)
    required String vehiclePlate,
    @JsonKey(readValue: _readVehicleType, fromJson: _text)
    required String vehicleType,
    @JsonKey(readValue: _readDriverRating, fromJson: SafeParse.toNullableDouble)
    double? driverRating,
  }) = _RideHistory;

  const RideHistory._();

  factory RideHistory.fromJson(Map<String, dynamic> json) =>
      _$RideHistoryFromJson(json);

  String get displayDriverName {
    final value = driverName.trim();
    return value.isEmpty ? 'Driver' : value;
  }

  String get displayVehicleSummary {
    final details = [
      vehicleType.trim(),
      vehiclePlate.trim(),
    ].where((value) => value.isNotEmpty).toList();
    return details.isEmpty
        ? 'Vehicle details unavailable'
        : details.join(' • ');
  }
}

Object? _readBookingReference(Map<dynamic, dynamic> json, String _) =>
    json['booking_reference'] ?? json['bookingReference'];

Object? _readPickup(Map<dynamic, dynamic> json, String _) =>
    json['pickup'] ?? json['pickup_name'];

Object? _readDestination(Map<dynamic, dynamic> json, String _) =>
    json['destination'] ?? json['dropoff_name'];

Object? _readPickupLat(Map<dynamic, dynamic> json, String _) =>
    json['pickupLat'] ?? json['pickup_latitude'];

Object? _readPickupLng(Map<dynamic, dynamic> json, String _) =>
    json['pickupLng'] ?? json['pickup_longitude'];

Object? _readDestLat(Map<dynamic, dynamic> json, String _) =>
    json['destLat'] ?? json['dropoff_latitude'];

Object? _readDestLng(Map<dynamic, dynamic> json, String _) =>
    json['destLng'] ?? json['dropoff_longitude'];

Object? _readDate(Map<dynamic, dynamic> json, String _) =>
    json['date'] ?? json['completed_at'] ?? json['created_at'];

Object? _readRecordedAt(Map<dynamic, dynamic> json, String _) =>
    json['recordedAt'] ??
    json['recorded_at'] ??
    json['completed_at'] ??
    json['created_at'] ??
    json['date'];

Object? _readPrice(Map<dynamic, dynamic> json, String _) =>
    json['price'] ?? json['fare'];

Object? _readDriverId(Map<dynamic, dynamic> json, String _) =>
    json['driverId'] ?? json['driver_id'];

Object? _readDriverName(Map<dynamic, dynamic> json, String _) =>
    json['driverName'] ?? json['driver_name'];

Object? _readVehiclePlate(Map<dynamic, dynamic> json, String _) =>
    json['vehiclePlate'] ?? json['plate_number'];

Object? _readVehicleType(Map<dynamic, dynamic> json, String _) =>
    json['vehicleType'] ?? json['vehicle_type'];

Object? _readDriverRating(Map<dynamic, dynamic> json, String _) =>
    json['driver_rating'] ?? json['driverRating'];

String _text(Object? value) => SafeParse.toStringValue(value);

String _trimmedText(Object? value) => _text(value).trim();

DateTime? _localTime(Object? value) => switch (value) {
  final DateTime timestamp => timestamp.toLocal(),
  _ => DateTime.tryParse(_text(value))?.toLocal(),
};
