import 'package:foundation/foundation.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'auth_credentials.freezed.dart';
part 'auth_credentials.g.dart';

@Freezed(toJson: true, toStringOverride: false)
abstract class AuthCredentials with _$AuthCredentials {
  @JsonSerializable(createToJson: true)
  const factory AuthCredentials({
    @JsonKey(readValue: _readDriverId, fromJson: _string)
    required String driverId,
    @JsonKey(readValue: _readDriverName, fromJson: _string)
    required String driverName,
    @JsonKey(readValue: _readDriverEmail, fromJson: _string)
    required String driverEmail,
    @JsonKey(fromJson: _vehicleType) required String vehicleType,
    @JsonKey(fromJson: _plateNumber) required String plateNumber,
    @JsonKey(fromJson: SafeParse.toDouble) required double rating,
  }) = _AuthCredentials;

  const AuthCredentials._();

  factory AuthCredentials.fromJson(Map<String, dynamic> json) =>
      _$AuthCredentialsFromJson(json);

  String get accountId => driverId;
}

Object? _readDriverId(Map<dynamic, dynamic> json, String _) =>
    json['driverId'] ?? json['id'];

Object? _readDriverName(Map<dynamic, dynamic> json, String _) =>
    json['driverName'] ?? json['name'];

Object? _readDriverEmail(Map<dynamic, dynamic> json, String _) =>
    json['driverEmail'] ?? json['email'];

String _string(Object? value) => SafeParse.toStringValue(value);

String _vehicleType(Object? value) =>
    SafeParse.toStringValue(value, 'Unknown vehicle');

String _plateNumber(Object? value) =>
    SafeParse.toStringValue(value, 'No plate number');
