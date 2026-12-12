import 'package:flutter_test/flutter_test.dart';
import 'package:foundation/foundation.dart';

void main() {
  test('reads extras before query fallbacks', () {
    final data = RoutePayload.from(
      extra: {'distance': ' 12.5 '},
      queryParameters: {'distance': '9.5', 'duration': '18 min'},
    );

    expect(data.string('distance'), '12.5');
    expect(data.string('duration'), '18 min');
  });

  test('falls back when an extra is empty', () {
    final data = RoutePayload.from(
      extra: {'name': ' '},
      queryParameters: {'name': 'Destination'},
    );

    expect(data.string('name'), 'Destination');
  });

  test('SafeParse rejects non-finite numbers and strings', () {
    expect(SafeParse.toDouble('NaN', 4.5), 4.5);
    expect(SafeParse.toDouble(double.infinity, 4.5), 4.5);
    expect(SafeParse.toNullableDouble('Infinity'), isNull);
    expect(SafeParse.toNullableDouble(double.nan), isNull);
    expect(SafeParse.toInt(double.infinity, 9), 9);
    expect(SafeParse.toInt(double.nan, 9), 9);
  });

  test('keeps typed objects available at the route seam', () {
    final destination = Object();
    final data = RoutePayload.from(extra: {'destination': destination});

    expect(data.object<Object>('destination'), same(destination));
    expect(data.object<String>('destination'), isNull);
  });
}
