import 'package:driver/src/features/dashboard/presentation/pages/incoming_ride_request_page.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('trip facts show pickup distance and trip length', () {
    final facts = incomingRequestTripFacts(
      {
        'pickup_latitude': 14.5995,
        'pickup_longitude': 120.9842,
        'distance_km': 3.24,
        'duration_minutes': 12.4,
      },
      driverLatitude: 14.6085,
      driverLongitude: 120.9842,
    );

    expect(facts.pickupDistance, '1 km');
    expect(facts.tripDistance, '3.2 km');
    expect(facts.tripDuration, '12 min');
    expect(facts.discount, isNull);
    expect(facts.hasRouteFacts, isTrue);
  });

  test('trip facts name a declared discount so the driver checks the ID', () {
    expect(
      incomingRequestTripFacts(const {'fare_discount': 'senior'}).discount,
      'Senior',
    );
    expect(
      incomingRequestTripFacts(const {'fare_discount': 'unknown'}).discount,
      isNull,
    );
  });

  test('trip facts skip what the request does not include', () {
    final facts = incomingRequestTripFacts(const {});
    expect(facts.hasRouteFacts, isFalse);
    expect(facts.discount, isNull);
  });
}
