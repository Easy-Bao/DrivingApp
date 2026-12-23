import 'package:design_system/design_system.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:passenger/src/features/home/presentation/widgets/recent_ride_history_preview.dart';
import 'package:passenger/src/features/ride_history/ride_history.dart';

void main() {
  const rides = [
    RideHistory(
      id: 'ride-1',
      pickup: 'Mountain View',
      destination: '2025 Garcia Avenue',
      pickupLat: 0,
      pickupLng: 0,
      destLat: 0,
      destLng: 0,
      date: '2026-08-18',
      price: '₱28.17',
      status: 'completed',
      driverId: 'driver-1',
      driverName: 'Driver One',
      vehiclePlate: '',
      vehicleType: '',
    ),
    RideHistory(
      id: 'ride-2',
      pickup: 'Mountain View',
      destination: 'Aikido of Mountain View',
      pickupLat: 0,
      pickupLng: 0,
      destLat: 0,
      destLng: 0,
      date: '2026-08-17',
      price: '₱29.72',
      status: 'completed',
      driverId: 'driver-2',
      driverName: 'Driver Two',
      vehiclePlate: '',
      vehicleType: '',
    ),
    RideHistory(
      id: 'ride-3',
      pickup: 'Mountain View',
      destination: 'Shoreline Park',
      pickupLat: 0,
      pickupLng: 0,
      destLat: 0,
      destLng: 0,
      date: '2026-08-16',
      price: '₱31.00',
      status: 'completed',
      driverId: 'driver-3',
      driverName: 'Driver Three',
      vehiclePlate: '',
      vehicleType: '',
    ),
    RideHistory(
      id: 'ride-4',
      pickup: 'Mountain View',
      destination: 'Googleplex',
      pickupLat: 0,
      pickupLng: 0,
      destLat: 0,
      destLng: 0,
      date: '2026-08-15',
      price: '₱32.00',
      status: 'completed',
      driverId: 'driver-4',
      driverName: 'Driver Four',
      vehiclePlate: '',
      vehicleType: '',
    ),
    RideHistory(
      id: 'ride-5',
      pickup: 'Mountain View',
      destination: 'Charleston Road',
      pickupLat: 0,
      pickupLng: 0,
      destLat: 0,
      destLng: 0,
      date: '2026-08-14',
      price: '₱33.00',
      status: 'completed',
      driverId: 'driver-5',
      driverName: 'Driver Five',
      vehiclePlate: '',
      vehicleType: '',
    ),
  ];

  testWidgets('renders all rides supplied by the activity history preview', (
    tester,
  ) async {
    String? selectedRideId;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            height: 180,
            child: RecentRideHistoryPreview(
              rides: rides,
              onRideTap: (ride) => selectedRideId = ride.id,
            ),
          ),
        ),
      ),
    );

    expect(find.text('2025 Garcia Avenue'), findsOneWidget);
    expect(find.text('Aikido of Mountain View'), findsOneWidget);

    await tester.tap(find.text('Aikido of Mountain View'));
    expect(selectedRideId, 'ride-2');

    await tester.scrollUntilVisible(
      find.text('Charleston Road'),
      120,
      scrollable: find.byType(Scrollable),
    );
    await tester.pumpAndSettle();
    expect(find.text('Charleston Road'), findsOneWidget);

    final rowInk = tester.widget<InkWell>(find.byType(InkWell).first);
    expect(rowInk.enableFeedback, isFalse);
    expect(rowInk.splashFactory, NoSplash.splashFactory);
    expect(
      rowInk.overlayColor?.resolve({WidgetState.pressed}),
      Colors.transparent,
    );
    expect(
      rowInk.overlayColor?.resolve({WidgetState.focused}),
      isNot(Colors.transparent),
    );
  });

  testWidgets('shows the vehicle type under the destination', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: RecentRideHistoryPreview(
            rides: [
              rides[0].copyWith(vehicleType: 'Tricycle'),
              rides[1].copyWith(vehicleType: 'Bao Bao'),
              rides[2].copyWith(driverName: 'Driver Three'),
              rides[3].copyWith(driverName: ''),
            ],
            onRideTap: (_) {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Tricycle'), findsOneWidget);
    expect(find.text('Bao Bao'), findsOneWidget);
    final pictures = find.byType(AppVehiclePicture);
    expect(pictures, findsNWidgets(2));
    expect(tester.getSize(pictures.first), const Size.square(40));
    expect(find.text('Driver Three'), findsOneWidget);
    expect(find.text('Mountain View'), findsNothing);
    expect(find.text(''), findsNothing);
  });
}
