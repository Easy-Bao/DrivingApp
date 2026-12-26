import 'package:design_system/design_system.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:passenger/src/features/ride_history/presentation/widgets/ride_history_controls.dart';
import 'package:passenger/src/features/ride_history/presentation/widgets/ride_history_list_view.dart';
import 'package:passenger/src/features/ride_history/presentation/widgets/ride_history_status_views.dart';
import 'package:passenger/src/features/ride_history/ride_history.dart';

void main() {
  final referenceTime = DateTime(2026, 8, 22, 18);

  final rides = [
    _ride(
      id: 'completed-today',
      destination: 'Aikido of Mountain View',
      date: 'Aug 22, 2:57 PM',
      price: '₱79.72',
      status: 'completed',
    ),
    _ride(
      id: 'completed-yesterday',
      destination: 'Vista Slope',
      date: 'Aug 21, 5:02 PM',
      price: '₱27.64',
      status: 'completed',
    ),
    _ride(
      id: 'cancelled-yesterday',
      destination: 'Grand Terrace Homes',
      date: 'Aug 21, 6:40 PM',
      price: '₱25.00',
      status: 'canceled',
    ),
    _ride(
      id: 'completed-prior-week',
      destination: 'Shoreline Park',
      date: '2026-08-14T15:44:00',
      price: '₱10.00',
      status: 'completed',
    ),
  ];

  testWidgets(
    'summarizes this week and groups dates without repeated driver labels',
    (tester) async {
      await _pumpHistory(tester, rides: rides, referenceTime: referenceTime);

      expect(find.text('₱107.36'), findsOneWidget);
      final rideCount = tester.widget<Text>(
        find.byKey(const ValueKey<String>('activity-weekly-ride-count')),
      );
      expect(rideCount.data, '2');
      expect(find.text('Today · Aug 22'), findsOneWidget);
      expect(find.text('Yesterday · Aug 21'), findsOneWidget);
      expect(find.text('2:57 PM'), findsOneWidget);
      expect(find.text('Driver'), findsNothing);
      expect(find.text('Cash'), findsNothing);
    },
  );

  testWidgets('respects the system 24-hour time preference', (tester) async {
    await _pumpHistory(
      tester,
      rides: [rides.first],
      referenceTime: referenceTime,
      alwaysUse24HourFormat: true,
    );

    expect(find.text('14:57'), findsOneWidget);
    expect(find.text('2:57 PM'), findsNothing);
  });

  testWidgets(
    'filters history inline while keeping the weekly summary stable',
    (tester) async {
      await _pumpHistory(tester, rides: rides, referenceTime: referenceTime);

      await tester.tap(
        find.byKey(const ValueKey<String>('activity-filter-cancelled')),
      );
      await tester.pumpAndSettle();

      expect(find.text('Grand Terrace Homes'), findsOneWidget);
      expect(find.text('Aikido of Mountain View'), findsNothing);
      expect(find.text('Vista Slope'), findsNothing);
      expect(
        tester.getSize(find.byType(AppVehiclePicture)),
        const Size.square(40),
      );
      expect(find.byIcon(AppIcons.close), findsNothing);
      expect(find.text('₱107.36'), findsOneWidget);

      await tester.tap(
        find.byKey(const ValueKey<String>('activity-filter-completed')),
      );
      await tester.pumpAndSettle();

      expect(find.text('Grand Terrace Homes'), findsNothing);
      expect(find.text('Aikido of Mountain View'), findsOneWidget);
      expect(
        tester.getSize(find.byType(AppVehiclePicture).first),
        const Size.square(40),
      );
      expect(find.byIcon(AppIcons.check), findsNothing);
    },
  );

  testWidgets('an empty filtered page keeps load more reachable', (
    tester,
  ) async {
    var loadMoreCalls = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.main,
        home: Scaffold(
          body: RideHistoryListView(
            activeRides: const [],
            pastRides: const [],
            referenceTime: referenceTime,
            onRideTap: (_) {},
            filter: RideHistoryFilter.cancelled,
            hasMore: true,
            onLoadMore: () => loadMoreCalls++,
          ),
        ),
      ),
    );

    expect(find.text('Load more rides'), findsOneWidget);
    await tester.tap(find.text('Load more rides'));
    expect(loadMoreCalls, greaterThan(0));
  });

  testWidgets('compact card remains tappable without overflowing at 320px', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    RideHistory? selectedRide;
    final narrowRide = _ride(
      id: 'narrow-ride',
      destination:
          'A very long destination that must remain inside the compact card',
      date: 'Aug 22, 2:57 PM',
      price: '₱123456789.00',
      status: 'completed',
    ).copyWith(bookingReference: '701612345678901');

    await _pumpHistory(
      tester,
      rides: [narrowRide],
      referenceTime: referenceTime,
      onRideTap: (ride) => selectedRide = ride,
    );

    await tester.tap(
      find.byKey(const ValueKey<String>('past-ride-narrow-ride')),
    );
    await tester.pump();

    expect(find.text(narrowRide.destination), findsOneWidget);
    expect(selectedRide?.id, 'narrow-ride');
    expect(selectedRide?.bookingReference, narrowRide.bookingReference);
    expect(tester.takeException(), isNull);
  });

  testWidgets('uses a larger readable scale for Activity content', (
    tester,
  ) async {
    await _pumpHistory(
      tester,
      rides: [
        _ride(
          id: 'readable-ride',
          destination: 'Shoreline Park',
          date: 'Aug 22, 2:57 PM',
          price: '₱26',
          status: 'completed',
        ),
      ],
      referenceTime: referenceTime,
    );

    final header = tester.widget<Text>(find.text('Activity'));
    expect(header.style?.fontSize, 28);
    expect(
      tester
          .getSize(
            find.byKey(const ValueKey<String>('past-ride-readable-ride')),
          )
          .height,
      greaterThanOrEqualTo(68),
    );
    expect(
      tester
          .getSize(find.byKey(const ValueKey<String>('activity-filter-all')))
          .height,
      greaterThanOrEqualTo(38),
    );

    final filterInk = tester.widget<InkWell>(
      find.byKey(const ValueKey<String>('activity-filter-all')),
    );
    expect(filterInk.enableFeedback, isFalse);
    expect(filterInk.splashFactory, NoSplash.splashFactory);
    expect(
      filterInk.overlayColor?.resolve({WidgetState.pressed}),
      Colors.transparent,
    );
    expect(
      filterInk.overlayColor?.resolve({WidgetState.focused}),
      isNot(Colors.transparent),
    );

    final rowInk = tester.widget<InkWell>(
      find.byKey(const ValueKey<String>('past-ride-readable-ride')),
    );
    expect(rowInk.enableFeedback, isFalse);
    expect(rowInk.splashFactory, NoSplash.splashFactory);
  });

  testWidgets('keeps an active ride prominent and actionable', (tester) async {
    String? selectedRideId;
    final activeRide = _ride(
      id: 'active-ride',
      destination: 'Vista Slope',
      date: 'Aug 22, 5:15 PM',
      price: '₱27.64',
      status: 'accepted',
    );

    await _pumpHistory(
      tester,
      rides: const [],
      activeRides: [activeRide],
      referenceTime: referenceTime,
      onRideTap: (ride) => selectedRideId = ride.id,
    );

    expect(find.text('Active ride'), findsOneWidget);
    expect(find.text('Driver confirmed'), findsOneWidget);
    expect(find.text('Vista Slope'), findsOneWidget);

    await tester.tap(
      find.byKey(const ValueKey<String>('active-ride-active-ride')),
    );
    await tester.pump();

    expect(selectedRideId, 'active-ride');
  });

  testWidgets(
    'shows skeleton rows instead of a spinner while loading a category or more rides',
    (tester) async {
      tester.view.physicalSize = const Size(400, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.main,
          home: Scaffold(
            body: RideHistoryListView(
              activeRides: const [],
              pastRides: const [],
              referenceTime: referenceTime,
              onRideTap: (_) {},
              filter: RideHistoryFilter.completed,
              isFiltering: true,
            ),
          ),
        ),
      );
      await tester.pump();

      expect(
        find.byKey(const ValueKey<String>('activity-filter-loading')),
        findsOneWidget,
      );
      expect(find.byType(ActivitySkeletonRideRows), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.main,
          home: Scaffold(
            body: RideHistoryListView(
              activeRides: const [],
              pastRides: [
                _ride(
                  id: 'r-1',
                  destination: 'City Mall',
                  date: 'Aug 22, 2:00 PM',
                  price: '₱90.00',
                  status: 'completed',
                ),
              ],
              referenceTime: referenceTime,
              onRideTap: (_) {},
              hasMore: true,
              isLoadingMore: true,
            ),
          ),
        ),
      );
      await tester.pump();

      expect(
        find.byKey(const ValueKey<String>('activity-load-more-loading')),
        findsOneWidget,
      );
      expect(find.byType(ActivitySkeletonRideRow), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);
    },
  );
}

Future<void> _pumpHistory(
  WidgetTester tester, {
  required List<RideHistory> rides,
  required DateTime referenceTime,
  List<RideHistory> activeRides = const [],
  ValueChanged<RideHistory>? onRideTap,
  bool alwaysUse24HourFormat = false,
}) {
  return tester.pumpWidget(
    MediaQuery(
      data: MediaQueryData(alwaysUse24HourFormat: alwaysUse24HourFormat),
      child: MaterialApp(
        theme: AppTheme.main,
        home: Scaffold(
          body: _FilterHolder(
            builder: (filter, onFilterChanged) => RideHistoryListView(
              activeRides: activeRides,
              pastRides: rides,
              referenceTime: referenceTime,
              onRideTap: onRideTap ?? (_) {},
              filter: filter,
              onFilterChanged: onFilterChanged,
            ),
          ),
        ),
      ),
    ),
  );
}

RideHistory _ride({
  required String id,
  required String destination,
  required String date,
  required String price,
  required String status,
}) {
  return RideHistory(
    id: id,
    pickup: 'Mountain View',
    destination: destination,
    pickupLat: 0,
    pickupLng: 0,
    destLat: 0,
    destLng: 0,
    date: date,
    price: price,
    status: status,
    driverId: 'driver-1',
    driverName: 'Driver',
    vehiclePlate: 'ABC-123',
    vehicleType: 'Tricycle',
  );
}

class const _FilterHolder({required this.builder}) extends StatefulWidget {
  final Widget Function(
    RideHistoryFilter filter,
    ValueChanged<RideHistoryFilter> onFilterChanged,
  )
  builder;

  @override
  State<_FilterHolder> createState() => _FilterHolderState();
}

class _FilterHolderState extends State<_FilterHolder> {
  RideHistoryFilter _filter = RideHistoryFilter.all;

  @override
  Widget build(BuildContext context) =>
      widget.builder(_filter, (next) => setState(() => _filter = next));
}
