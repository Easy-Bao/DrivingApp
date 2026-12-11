import 'package:maps/src/domain/entities/place.dart';

const List<String> mapPoiLayerIds = [
  'poi-label',
  'airport-label',
  'transit-label',
];

Place? placeFromMapPoi({
  required Map<String, Object?> properties,
  required Map<String?, Object?> geometry,
  String? featureId,
  ({double latitude, double longitude})? tappedPoint,
}) {
  final name = _text(properties['name']) ?? _text(properties['name_en']);
  if (name == null) return null;
  final point = _pointFrom(geometry) ?? tappedPoint;
  if (point == null) return null;
  final category =
      _text(properties['category_en']) ??
      _readable(_text(properties['type'])) ??
      _readable(_text(properties['class']));
  final id = featureId?.trim();
  return Place(
    id: 'poi_${id == null || id.isEmpty ? '${point.latitude},${point.longitude}' : id}',
    name: name,
    fullAddress: name,
    latitude: point.latitude,
    longitude: point.longitude,
    category: category,
  );
}

({double latitude, double longitude})? _pointFrom(
  Map<String?, Object?> geometry,
) {
  if (geometry['type'] != 'Point') return null;
  final coordinates = geometry['coordinates'];
  if (coordinates is! List || coordinates.length < 2) return null;
  final longitude = coordinates[0];
  final latitude = coordinates[1];
  if (longitude is! num || latitude is! num) return null;
  final lat = latitude.toDouble();
  final lng = longitude.toDouble();
  if (!lat.isFinite || !lng.isFinite || lat.abs() > 90 || lng.abs() > 180) {
    return null;
  }
  return (latitude: lat, longitude: lng);
}

String? _text(Object? value) {
  if (value is! String) return null;
  final trimmed = value.trim();
  return trimmed.isEmpty ? null : trimmed;
}

String? _readable(String? value) {
  if (value == null) return null;
  final words = value
      .split(RegExp('[_-]+'))
      .where((word) => word.isNotEmpty)
      .toList();
  if (words.isEmpty) return null;
  final first = words.first;
  words[0] = '${first[0].toUpperCase()}${first.substring(1)}';
  return words.join(' ');
}
