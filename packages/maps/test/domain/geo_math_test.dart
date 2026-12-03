import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:maps/maps.dart';

void main() {
  // A road running due north from (7.0, 123.0) for about 2.2 km.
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
}
