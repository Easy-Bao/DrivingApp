import 'package:driver/src/features/dashboard/presentation/pages/incoming_ride_request_page.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('trip details show pickup distance and trip length', () {
    final lines = incomingRequestTripDetails(
      {
        'pickup_latitude': 14.5995,
        'pickup_longitude': 120.9842,
        'distance_km': 3.24,
        'duration_minutes': 12.4,
      },
      driverLatitude: 14.6085,
      driverLongitude: 120.9842,
    );

    expect(lines, ['Pickup about 1 km away', 'Trip 3.2 km · 12 min']);
  });

  test('trip details ask the driver to check a declared discount ID', () {
    expect(incomingRequestTripDetails(const {'fare_discount': 'senior'}), [
      'Senior discount · Check ID',
    ]);
    expect(
      incomingRequestTripDetails(const {'fare_discount': 'unknown'}),
      isEmpty,
    );
  });

  test('trip details skip what the request does not include', () {
    expect(incomingRequestTripDetails(const {}), isEmpty);
  });
}
