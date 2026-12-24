import 'package:core_domain/core_domain.dart';
import 'package:design_system/design_system.dart';
import 'package:driver/src/features/dashboard/presentation/widgets/active_bookings_list.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('shows all five bookings and opens the selected passenger', (
    tester,
  ) async {
    String? selected;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.main,
        home: Scaffold(
          body: SingleChildScrollView(
            child: ActiveBookingsList(
              rides: [
                for (var i = 0; i < 5; i++)
                  RideSnapshot(
                    id: 'ride-$i',
                    passengerName: 'Passenger $i',
                    status: i == 0 ? 'in_transit' : 'accepted',
                    pickupName: 'Pickup $i',
                    dropoffName: 'Destination $i',
                  ),
              ],
              onOpen: (id) => selected = id,
            ),
          ),
        ),
      ),
    );
    expect(find.text('5 of 5 seats'), findsOneWidget);
    expect(find.text('Onboard · 1 person\nDestination 0'), findsOneWidget);
    expect(find.text('Awaiting pickup · 1 person\nPickup 4'), findsOneWidget);
    await tester.ensureVisible(find.text('Passenger 4'));
    final bookingRow = tester.widget<InkWell>(
      find.byKey(const ValueKey<String>('driver-active-booking-ride-4')),
    );
    expect(bookingRow.enableFeedback, isFalse);
    expect(bookingRow.splashFactory, NoSplash.splashFactory);
    await tester.tap(find.text('Passenger 4'));
    expect(selected, 'ride-4');
    expect(tester.takeException(), isNull);
  });

  testWidgets('counts seats by the people in each booking', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.main,
        home: Scaffold(
          body: ActiveBookingsList(
            rides: const [
              RideSnapshot(
                id: 'group',
                status: 'in_transit',
                pickupName: 'Pickup',
                dropoffName: 'Market',
                passengerCount: 3,
              ),
              RideSnapshot(
                id: 'single',
                status: 'accepted',
                pickupName: 'School',
                dropoffName: 'Home',
              ),
            ],
            onOpen: (_) {},
          ),
        ),
      ),
    );
    expect(find.text('4 of 5 seats'), findsOneWidget);
    expect(find.text('Onboard · 3 people\nMarket'), findsOneWidget);
    expect(find.text('Awaiting pickup · 1 person\nSchool'), findsOneWidget);
  });
}
