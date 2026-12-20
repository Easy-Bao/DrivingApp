// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'route.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_Route _$RouteFromJson(Map<String, dynamic> json) => _Route(
  polylinePoints: _points(_readPoints(json, 'polylinePoints')),
  distanceKm: SafeParse.toDouble(_readDistanceKm(json, 'distanceKm')),
  durationSeconds: (_readDurationSeconds(json, 'durationSeconds') as num)
      .toInt(),
  summary: json['summary'] == null ? '' : _readString(json['summary']),
  preference: json['preference'] == null
      ? 'fastest'
      : _readPreference(json['preference']),
  profile: json['profile'] == null ? 'driving' : _readProfile(json['profile']),
);

Map<String, dynamic> _$RouteToJson(_Route instance) => <String, dynamic>{
  'polylinePoints': instance.polylinePoints,
  'distanceKm': instance.distanceKm,
  'durationSeconds': instance.durationSeconds,
  'summary': instance.summary,
  'preference': instance.preference,
  'profile': instance.profile,
};
