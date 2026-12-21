import 'dart:convert';

import 'package:foundation/foundation.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:passenger/src/features/saved_places/domain/entities/saved_place.dart';

part 'saved_place_dto.freezed.dart';
part 'saved_place_dto.g.dart';

@Freezed(toJson: true)
abstract class SavedPlaceDto with _$SavedPlaceDto {
  @JsonSerializable(createToJson: true, includeIfNull: false)
  const factory SavedPlaceDto({
    @Default('')
    @JsonKey(fromJson: _trimmedText, toJson: _nullIfEmpty)
    String id,
    @JsonKey(fromJson: _label) required String label,
    @JsonKey(fromJson: _iconName) required String iconName,
    @JsonKey(fromJson: _nullableText) String? savedAddress,
    @JsonKey(fromJson: SafeParse.toNullableDouble) double? latitude,
    @JsonKey(fromJson: SafeParse.toNullableDouble) double? longitude,
    @Default(false)
    @JsonKey(readValue: _readIsDefault, fromJson: _parseBoolean)
    bool isDefault,
  }) = _SavedPlaceDto;

  const SavedPlaceDto._();

  factory SavedPlaceDto.fromJson(Map<String, dynamic> json) =>
      _$SavedPlaceDtoFromJson(json);

  factory SavedPlaceDto.fromEntity(SavedPlace place) => SavedPlaceDto(
    id: place.id,
    label: place.label,
    iconName: place.iconName,
    savedAddress: place.savedAddress,
    latitude: place.latitude,
    longitude: place.longitude,
    isDefault: place.isDefault,
  );

  SavedPlace toEntity() => SavedPlace(
    id: id,
    label: label,
    iconName: iconName,
    savedAddress: savedAddress,
    latitude: latitude,
    longitude: longitude,
    isDefault: isDefault,
  );

  static String encodeList(List<SavedPlaceDto> places) {
    return jsonEncode(places.map((p) => p.toJson()).toList());
  }
}

Object? _readIsDefault(Map<dynamic, dynamic> json, String _) =>
    json['isDefault'] ?? json['is_default'];

String _trimmedText(Object? value) => SafeParse.toStringValue(value).trim();

String _textOr(Object? value, String fallback) {
  final text = _trimmedText(value);
  return text.isEmpty ? fallback : text;
}

String _label(Object? value) => _textOr(value, 'Saved Place');

String _iconName(Object? value) => _textOr(value, 'map_pin');

String? _nullableText(Object? value) => _nullIfEmpty(_trimmedText(value));

String? _nullIfEmpty(String value) => value.isEmpty ? null : value;

bool _parseBoolean(Object? value) {
  return switch (value) {
    final bool booleanValue => booleanValue,
    final num numericValue => numericValue != 0,
    final String stringValue => switch (stringValue.trim().toLowerCase()) {
      'true' || '1' => true,
      _ => false,
    },
    _ => false,
  };
}
