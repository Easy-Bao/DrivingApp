import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:maps/maps.dart';

void main() {
  final northbound = Float64List.fromList([123.0, 7.0, 123.0, 7.02]);
  const metresPerDegreeLatitude = 111194.9;

  test('a point on the line is zero metres away', () {
    expect(
      GeoMath.distanceToPolylineMeters(7.01, 123.0, northbound),
      closeTo(0, 0.01),
    );
  });

  test('measures sideways distance from the line, not from its start', () {
    final distance = GeoMath.distanceToPolylineMeters(
      7.015,
      123.0 + 75 / (metresPerDegreeLatitude * 0.99255),
      northbound,
    );
    expect(distance, closeTo(75, 0.5));
  });

  test('past the end of the line, measures to its last point', () {
    final distance = GeoMath.distanceToPolylineMeters(
      7.02 + 100 / metresPerDegreeLatitude,
      123.0,
      northbound,
    );
    expect(distance, closeTo(100, 0.5));
  });

  test('uses the nearest of several segments', () {
    final bend = Float64List.fromList([123.0, 7.0, 123.0, 7.01, 123.01, 7.01]);
    expect(
      GeoMath.distanceToPolylineMeters(7.01, 123.005, bend),
      closeTo(0, 0.01),
    );
  });

  test('an empty line is infinitely far away', () {
    expect(
      GeoMath.distanceToPolylineMeters(7.0, 123.0, Float64List(0)),
      double.infinity,
    );
  });

  group('direction along a line', () {
    const degreesPerMetre = 1 / metresPerDegreeLatitude;
    final northThenEast = Float64List.fromList([
      123.0,
      7.0,
      123.0,
      7.0 + 200 * degreesPerMetre,
      123.0 + 200 * degreesPerMetre,
      7.0 + 200 * degreesPerMetre,
    ]);
    double? bearing(double metresNorth, {double metresEast = 0}) =>
        GeoMath.bearingAlongPolyline(
          7.0 + metresNorth * degreesPerMetre,
          123.0 + metresEast * degreesPerMetre,
          northThenEast,
        );

    test('follows the part of the line at the vehicle', () {
      expect(bearing(100), closeTo(0, 0.1));
      expect(bearing(200, metresEast: 100), closeTo(90, 0.1));
    });

    test('starts to turn shortly before a corner', () {
      expect(bearing(190), inExclusiveRange(30, 60));
    });

    test('keeps the last direction at the end of the line', () {
      expect(bearing(200, metresEast: 199), closeTo(90, 0.1));
      expect(bearing(200, metresEast: 220), closeTo(90, 0.1));
    });

    test('points south and west as well', () {
      final southThenWest = Float64List.fromList([
        123.0,
        7.0,
        123.0,
        6.99,
        122.99,
        6.99,
      ]);
      expect(
        GeoMath.bearingAlongPolyline(6.995, 123.0, southThenWest),
        closeTo(180, 0.1),
      );
      expect(
        GeoMath.bearingAlongPolyline(6.99, 122.995, southThenWest),
        closeTo(270, 0.1),
      );
    });

    test('has no direction away from the line or without a line', () {
      expect(bearing(100, metresEast: -100), isNull);
      expect(GeoMath.bearingAlongPolyline(7, 123, Float64List(0)), isNull);
      expect(
        GeoMath.bearingAlongPolyline(
          7,
          123,
          Float64List.fromList([123, 7, 123, 7]),
        ),
        isNull,
      );
    });
  });
}
