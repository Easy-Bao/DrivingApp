import 'package:flutter_test/flutter_test.dart';
import 'package:maps/maps.dart';

void main() {
  group('placeFromMapPoi', () {
    test('reads the name, point and category of a tapped POI', () {
      final place = placeFromMapPoi(
        properties: const {
          'name': 'Harbor Coffee',
          'category_en': 'Cafe',
          'class': 'food_and_drink',
        },
        geometry: const {
          'type': 'Point',
          'coordinates': [123.4375, 7.8312],
        },
        featureId: '42',
      );

      expect(place, isNotNull);
      expect(place!.id, 'poi_42');
      expect(place.name, 'Harbor Coffee');
      expect(place.fullAddress, 'Harbor Coffee');
      expect(place.latitude, 7.8312);
      expect(place.longitude, 123.4375);
      expect(place.category, 'Cafe');
    });

    test('falls back to the tapped point and a readable type', () {
      final place = placeFromMapPoi(
        properties: const {'name': 'Pagadian Airport', 'type': 'aerodrome'},
        geometry: const {'type': 'Polygon', 'coordinates': []},
        tappedPoint: (latitude: 7.8256, longitude: 123.4596),
      );

      expect(place!.latitude, 7.8256);
      expect(place.longitude, 123.4596);
      expect(place.category, 'Aerodrome');
      expect(place.id, 'poi_7.8256,123.4596');
    });

    test('formats snake case classes', () {
      final place = placeFromMapPoi(
        properties: const {'name': 'Plaza Luz', 'class': 'commercial_services'},
        geometry: const {
          'type': 'Point',
          'coordinates': [123.43, 7.83],
        },
      );

      expect(place!.category, 'Commercial services');
    });

    test('ignores POIs without a name or a usable point', () {
      expect(
        placeFromMapPoi(
          properties: const {'name': '  '},
          geometry: const {
            'type': 'Point',
            'coordinates': [123.43, 7.83],
          },
        ),
        isNull,
      );
      expect(
        placeFromMapPoi(
          properties: const {'name': 'Somewhere'},
          geometry: const {
            'type': 'Point',
            'coordinates': [400, 7.83],
          },
        ),
        isNull,
      );
    });
  });
}
