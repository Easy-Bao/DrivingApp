// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'place.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_Place _$PlaceFromJson(Map<String, dynamic> json) => _Place(
  id: _stringOrEmpty(json['id']),
  name: _stringOrEmpty(json['name']),
  fullAddress: _stringOrEmpty(_readFullAddress(json, 'fullAddress')),
  latitude: _latitude(_readLatitude(json, 'latitude')),
  longitude: _longitude(_readLongitude(json, 'longitude')),
  category: _stringOrNull(json['category']),
  distanceKm: _distanceKm(_readDistanceKm(json, 'distanceKm')),
  matchType: _stringOrNull(_readMatchType(json, 'matchType')),
  distanceMeters: _distanceMeters(_readDistanceMeters(json, 'distanceMeters')),
  confidence: _confidence(json['confidence']),
  context: json['context'] == null ? const {} : _contextMap(json['context']),
);

Map<String, dynamic> _$PlaceToJson(_Place instance) => <String, dynamic>{
  'id': instance.id,
  'name': instance.name,
  'fullAddress': instance.fullAddress,
  'latitude': instance.latitude,
  'longitude': instance.longitude,
  'category': instance.category,
  'distanceKm': instance.distanceKm,
  'matchType': instance.matchType,
  'distanceMeters': instance.distanceMeters,
  'confidence': instance.confidence,
  'context': instance.context,
};
