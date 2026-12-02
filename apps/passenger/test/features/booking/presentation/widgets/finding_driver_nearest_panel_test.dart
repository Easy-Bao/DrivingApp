import 'package:design_system/design_system.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:maps/maps.dart';
import 'package:material_ui/material_ui.dart';
import 'package:passenger/src/features/booking/domain/entities/bid_session_trip.dart';
import 'package:passenger/src/features/booking/domain/entities/driver.dart';
import 'package:passenger/src/features/booking/presentation/bloc/booking/booking_bloc.dart';
import 'package:passenger/src/features/booking/presentation/widgets/finding_driver_nearest_panel.dart';

void main() {
  const driver = Driver(
    id: 'driver-1',
    name: 'Kuya Mario',
    vehicleType: 'Tricycle',
    plateNumber: 'ABC 123',
    rating: 4.8,
    lat: 14.6,
    lng: 120.9,
    distanceKm: 0.3,
    etaMinutes: 2,
    score: 1,
  );
  const state = NearestDriverFound(
    driver: driver,
    trip: BidSessionTrip(
      fare: 45,
      destination: Place(
        id: 'destination',
        name: 'City Hall',
        fullAddress: 'City Hall',
        latitude: 14.61,
        longitude: 120.91,
      ),
      distance: '2 km',
      duration: '6 mins',
    ),
    pickupLat: 14.6,
    pickupLng: 120.9,
  );

  testWidgets('summarizes the nearest driver on one line with plain actions', (
    tester,
  ) async {
    var chosen = 0;
    var compared = 0;
    var canceled = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.main,
        home: Scaffold(
          body: FindingDriverNearestPanel(
            state: state,
            fare: 45,
            onViewFullProfilePressed: () {},
            onBookDirectPressed: () => chosen++,
            onSearchAllDriversPressed: () => compared++,
            onCancelRidePressed: () => canceled++,
          ),
        ),
      ),
    );

    expect(find.text('Nearest driver'), findsOneWidget);
    expect(find.text('Kuya Mario'), findsOneWidget);
    expect(find.text('₱45.00'), findsOneWidget);
    expect(find.textContaining('4.8 rating · 300 m away'), findsOneWidget);
    expect(find.text('Estimated Fare'), findsNothing);

    await tester.tap(find.text('Choose'));
    await tester.tap(find.text('See all drivers'));
    await tester.tap(find.text('Cancel'));
    expect((chosen, compared, canceled), (1, 1, 1));
  });
}
