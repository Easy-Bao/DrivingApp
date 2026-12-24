import 'package:design_system/design_system.dart';
import 'package:driver/src/features/dashboard/presentation/pages/incoming_ride_request_page.dart';
import 'package:driver/src/features/dashboard/presentation/widgets/incoming_request_trip_facts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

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
    expect(facts.trip, '3.2 km · 12 min');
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
    expect(facts.pickupDistance, isNull);
    expect(facts.trip, isNull);
    expect(facts.discount, isNull);
  });

  test('trip facts show the length alone when the time is missing', () {
    expect(
      incomingRequestTripFacts(const {'distance_km': 3.24}).trip,
      '3.2 km',
    );
  });

  testWidgets('the route puts each distance next to its stop', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.main,
        home: const Scaffold(
          body: IncomingRequestRoute(
            pickup: 'City market',
            dropoff: 'Central school',
            facts: IncomingRequestTripFacts(
              pickupDistance: '400 m',
              tripDistance: '3.2 km',
              tripDuration: '12 min',
            ),
          ),
        ),
      ),
    );

    double top(String text) => tester.getTopLeft(find.text(text)).dy;
    expect(top('400 m away'), top('Pickup'));
    expect(top('3.2 km · 12 min'), top('Drop off'));
    expect(top('City market'), lessThan(top('Drop off')));
  });
}
