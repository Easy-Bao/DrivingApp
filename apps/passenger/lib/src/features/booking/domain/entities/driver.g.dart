// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'driver.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_Driver _$DriverFromJson(Map<String, dynamic> json) => _Driver(
  id: _text(_readId(json, 'id')),
  name: _text(_readName(json, 'name')),
  vehicleType: _text(_readVehicleType(json, 'vehicleType')),
  plateNumber: _text(_readPlateNumber(json, 'plateNumber')),
  rating: SafeParse.toDouble(json['rating']),
  lat: SafeParse.toDouble(json['lat']),
  lng: SafeParse.toDouble(json['lng']),
  distanceKm: SafeParse.toDouble(_readDistanceKm(json, 'distanceKm')),
  etaMinutes: SafeParse.toDouble(_readEtaMinutes(json, 'etaMinutes')),
  score: SafeParse.toDouble(json['score']),
  onboardPassengerCount: _nullableInt(
    _readOnboardPassengerCount(json, 'onboardPassengerCount'),
  ),
  avatarUrl: _nullableString(_readAvatarUrl(json, 'avatarUrl')),
  recentFeedback: _nullableString(_readRecentFeedback(json, 'recentFeedback')),
);
