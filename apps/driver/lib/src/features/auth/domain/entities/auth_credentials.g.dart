// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'auth_credentials.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_AuthCredentials _$AuthCredentialsFromJson(Map<String, dynamic> json) =>
    _AuthCredentials(
      driverId: _string(_readDriverId(json, 'driverId')),
      driverName: _string(_readDriverName(json, 'driverName')),
      driverEmail: _string(_readDriverEmail(json, 'driverEmail')),
      vehicleType: _vehicleType(json['vehicleType']),
      plateNumber: _plateNumber(json['plateNumber']),
      rating: SafeParse.toDouble(json['rating']),
    );

Map<String, dynamic> _$AuthCredentialsToJson(_AuthCredentials instance) =>
    <String, dynamic>{
      'driverId': instance.driverId,
      'driverName': instance.driverName,
      'driverEmail': instance.driverEmail,
      'vehicleType': instance.vehicleType,
      'plateNumber': instance.plateNumber,
      'rating': instance.rating,
    };
