// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'saved_place_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_SavedPlaceDto _$SavedPlaceDtoFromJson(Map<String, dynamic> json) =>
    _SavedPlaceDto(
      id: json['id'] == null ? '' : _trimmedText(json['id']),
      label: _label(json['label']),
      iconName: _iconName(json['iconName']),
      savedAddress: _nullableText(json['savedAddress']),
      latitude: SafeParse.toNullableDouble(json['latitude']),
      longitude: SafeParse.toNullableDouble(json['longitude']),
      isDefault: _readIsDefault(json, 'isDefault') == null
          ? false
          : _parseBoolean(_readIsDefault(json, 'isDefault')),
    );

Map<String, dynamic> _$SavedPlaceDtoToJson(_SavedPlaceDto instance) =>
    <String, dynamic>{
      'id': ?_nullIfEmpty(instance.id),
      'label': instance.label,
      'iconName': instance.iconName,
      'savedAddress': ?instance.savedAddress,
      'latitude': ?instance.latitude,
      'longitude': ?instance.longitude,
      'isDefault': instance.isDefault,
    };
