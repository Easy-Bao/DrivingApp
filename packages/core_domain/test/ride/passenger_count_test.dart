import 'package:core_domain/core_domain.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('reads a passenger count and falls back to one person', () {
    expect(passengerCountOrOne(3), 3);
    expect(passengerCountOrOne('4'), 4);
    expect(passengerCountOrOne(null), 1);
    expect(passengerCountOrOne('many'), 1);
    expect(passengerCountOrOne(0), 1);
    expect(passengerCountOrOne(9), maxPassengersPerBooking);
  });

  test('never reports fewer than zero seats left', () {
    expect(seatsLeftAfter(0), 5);
    expect(seatsLeftAfter(4), 1);
    expect(seatsLeftAfter(7), 0);
  });

  test('names one person and a group', () {
    expect(passengerCountLabel(1), '1 person');
    expect(passengerCountLabel(3), '3 people');
  });
}
