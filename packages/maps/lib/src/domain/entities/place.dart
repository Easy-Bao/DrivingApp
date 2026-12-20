import 'package:freezed_annotation/freezed_annotation.dart';

part 'place.freezed.dart';
part 'place.g.dart';

@Freezed(toJson: true)
abstract class Place with _$Place {
  @JsonSerializable(createToJson: true)
  const factory Place({
    @JsonKey(fromJson: _stringOrEmpty) required String id,
    @JsonKey(fromJson: _stringOrEmpty) required String name,
    @JsonKey(
      name: 'fullAddress',
      readValue: _readFullAddress,
      fromJson: _stringOrEmpty,
    )
    required String fullAddress,
    @JsonKey(readValue: _readLatitude, fromJson: _latitude)
    required double latitude,
    @JsonKey(readValue: _readLongitude, fromJson: _longitude)
    required double longitude,
    @JsonKey(fromJson: _stringOrNull) String? category,
    @JsonKey(
      name: 'distanceKm',
      readValue: _readDistanceKm,
      fromJson: _distanceKm,
    )
    double? distanceKm,
    @JsonKey(
      name: 'matchType',
      readValue: _readMatchType,
      fromJson: _stringOrNull,
    )
    String? matchType,
    @JsonKey(
      name: 'distanceMeters',
      readValue: _readDistanceMeters,
      fromJson: _distanceMeters,
    )
    double? distanceMeters,
    @JsonKey(fromJson: _confidence) double? confidence,
    @Default({}) @JsonKey(fromJson: _contextMap) Map<String, String> context,
  }) = _Place;

  const Place._();

  factory Place.fromJson(Map<String, dynamic> json) => _$PlaceFromJson(json);

  String get displayName {
    final value = name.trim().isNotEmpty ? name.trim() : fullAddress.trim();
    final type = matchType?.trim().toLowerCase();
    final distance = distanceMeters ?? 0;
    if (value.isEmpty ||
        distance <= 0 ||
        type == null ||
        type.isEmpty ||
        type == 'direct') {
      return value;
    }
    if (value.toLowerCase().startsWith('near ')) {
      return value;
    }
    return 'Near $value';
  }
}

String _stringOrEmpty(Object? value) => value?.toString() ?? '';

String? _stringOrNull(Object? value) => value?.toString();

double _latitude(Object? value) => _numberOrDefault(value, 'latitude');

double _longitude(Object? value) => _numberOrDefault(value, 'longitude');

double? _distanceKm(Object? value) => _nullableNumber(value, 'distance_km');

double? _distanceMeters(Object? value) =>
    _nullableNumber(value, 'distance_meters');

double? _confidence(Object? value) => _nullableNumber(value, 'confidence');

Object? _readFullAddress(Map<dynamic, dynamic> json, String _) =>
    json['fullAddress'] ?? json['full_address'] ?? json['address'];

Object? _readLatitude(Map<dynamic, dynamic> json, String _) =>
    json['latitude'] ?? json['lat'];

Object? _readLongitude(Map<dynamic, dynamic> json, String _) =>
    json['longitude'] ?? json['lng'];

Object? _readDistanceKm(Map<dynamic, dynamic> json, String _) =>
    json['distanceKm'] ?? json['distance_km'];

Object? _readMatchType(Map<dynamic, dynamic> json, String _) =>
    json['matchType'] ?? json['match_type'];

Object? _readDistanceMeters(Map<dynamic, dynamic> json, String _) =>
    json['distanceMeters'] ?? json['distance_meters'];

double _numberOrDefault(Object? value, String field) {
  return switch (value) {
    null => 0,
    final num number => _finiteNumber(number.toDouble(), field),
    final String text => _parseStringNumber(text, field),
    _ => throw FormatException('Place $field must be numeric.'),
  };
}

double? _nullableNumber(Object? value, String field) {
  return switch (value) {
    null => null,
    final num number => _finiteNumber(number.toDouble(), field),
    final String text => _parseStringNumber(text, field),
    _ => throw FormatException('Place $field must be numeric.'),
  };
}

double _parseStringNumber(String value, String field) {
  final parsed = double.tryParse(value);
  if (parsed == null) {
    throw FormatException('Place $field must be numeric.');
  }
  return _finiteNumber(parsed, field);
}

double _finiteNumber(double value, String field) {
  if (!value.isFinite) {
    throw FormatException('Place $field must be numeric.');
  }
  return value;
}

Map<String, String> _contextMap(Object? value) {
  final context = <String, String>{};
  if (value is Map) {
    value.forEach((key, item) {
      if (item != null) context[key.toString()] = item.toString();
    });
  }
  return context;
}
