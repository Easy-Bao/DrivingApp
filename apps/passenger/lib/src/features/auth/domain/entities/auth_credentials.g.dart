// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'auth_credentials.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_AuthCredentials _$AuthCredentialsFromJson(Map<String, dynamic> json) =>
    _AuthCredentials(
      passengerId: _identifier(_readPassengerId(json, 'passengerId')),
      passengerName: _text(_readPassengerName(json, 'passengerName')),
      passengerEmail: _text(_readPassengerEmail(json, 'passengerEmail')),
      passengerPhone: _text(_readPassengerPhone(json, 'passengerPhone')),
      token: _text(json['token']),
      refreshToken: json['refreshToken'] as String? ?? '',
      needsVerification: json['needsVerification'] as bool? ?? false,
    );

Map<String, dynamic> _$AuthCredentialsToJson(_AuthCredentials instance) =>
    <String, dynamic>{
      'passengerId': instance.passengerId,
      'passengerName': instance.passengerName,
      'passengerEmail': instance.passengerEmail,
      'passengerPhone': instance.passengerPhone,
      'token': instance.token,
      'refreshToken': instance.refreshToken,
      'needsVerification': instance.needsVerification,
    };
