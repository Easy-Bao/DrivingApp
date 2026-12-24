import 'package:design_system/design_system.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:passenger/src/features/booking/domain/entities/booking_offer.dart';
import 'package:passenger/src/features/booking/domain/entities/driver.dart';
import 'package:passenger/src/features/booking/presentation/bloc/nearby_drivers/nearby_drivers_cubit.dart';
import 'package:passenger/src/features/booking/presentation/widgets/finding_driver_nearby_panel.dart';

const _driver = Driver(
  id: '1',
  name: 'Nearby driver',
  vehicleType: 'Tricycle',
  plateNumber: 'ABC 123',
  rating: 4.8,
  lat: 14.6,
  lng: 120.9,
  distanceKm: 0.3,
  etaMinutes: 2,
  score: 1,
);
const _offer = BookingOffer(
  offerId: 'offer',
  sessionId: 'session',
  driverId: '1',
  driverName: 'Nearby driver',
  vehicleType: 'Tricycle',
  plateNumber: 'ABC 123',
  status: 'pending',
  proposedFareAmount: 2788,
);

Future<void> _pump(
  WidgetTester tester, {
  NearbyDriversState availability = const NearbyDriversState(
    drivers: [_driver],
    hasLoaded: true,
  ),
  List<BookingOffer> offers = const [],
  ValueChanged<BookingOffer>? onChoose,
  double scale = 1,
  bool isChoosingDriver = false,
  ValueChanged<Driver>? onSelectDriver,
  VoidCallback? onBackPressed,
  VoidCallback? onCancelPressed,
  String? acceptingOfferId,
  Driver? requestedDriver,
  void Function(Driver? driver, BookingOffer? offer)? onViewProfile,
  int passengerCount = 1,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.main,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(scale)),
        child: child!,
      ),
      home: Scaffold(
        body: Align(
          alignment: Alignment.bottomCenter,
          child: FindingDriverNearbyPanel(
            availability: availability,
            requestedDriver: requestedDriver,
            onViewProfile: onViewProfile,
            offers: offers,
            fare: 27.88,
            passengerCount: passengerCount,
            onRetry: () {},
            isChoosingDriver: isChoosingDriver,
            onSelectDriver: onSelectDriver ?? (_) {},
            onAcceptOfferPressed: onChoose ?? (_) {},
            onBackPressed: onBackPressed,
            onCancelPressed: onCancelPressed ?? () {},
            acceptingOfferId: acceptingOfferId,
          ),
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('loading does not claim zero drivers or an active request', (
    tester,
  ) async {
    await _pump(
      tester,
      isChoosingDriver: true,
      availability: const NearbyDriversState(isLoading: true),
    );
    expect(find.text('Nearby drivers (0)'), findsNothing);
    expect(find.text('Looking for drivers'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('nearby-drivers-loading')),
      findsOneWidget,
    );
    expect(find.text('Back to trip'), findsOneWidget);
    expect(find.text('Cancel request'), findsNothing);
  });

  testWidgets(
    'empty discovery keeps searching and hides unavailable request actions',
    (tester) async {
      await _pump(
        tester,
        isChoosingDriver: true,
        availability: const NearbyDriversState(hasLoaded: true),
      );
      expect(
        find.byKey(const ValueKey('nearby-drivers-loading')),
        findsOneWidget,
      );
      expect(find.text('Looking for drivers'), findsOneWidget);
      expect(find.text('Request driver'), findsNothing);
      expect(find.text('No drivers nearby yet.'), findsOneWidget);
    },
  );

  testWidgets(
    'driver choices replace the ongoing empty search when availability changes',
    (tester) async {
      await _pump(
        tester,
        isChoosingDriver: true,
        availability: const NearbyDriversState(hasLoaded: true),
      );
      expect(
        find.byKey(const ValueKey('nearby-drivers-loading')),
        findsOneWidget,
      );
      expect(find.widgetWithText(FilledButton, 'Back to trip'), findsOneWidget);
      await _pump(tester, isChoosingDriver: true);
      expect(
        find.byKey(const ValueKey('nearby-drivers-loading')),
        findsNothing,
      );
      expect(find.text('Nearby driver'), findsOneWidget);
      expect(find.text('Request driver'), findsOneWidget);
    },
  );

  testWidgets(
    'shows available drivers in one container before anyone accepts',
    (tester) async {
      Driver? selected;
      await _pump(
        tester,
        isChoosingDriver: true,
        onSelectDriver: (driver) => selected = driver,
      );
      expect(
        find.byKey(const ValueKey('finding-driver-nearby-panel')),
        findsOneWidget,
      );
      expect(find.text('Nearby drivers'), findsOneWidget);
      expect(find.text('Nearby driver'), findsOneWidget);
      await tester.tap(find.text('Nearby driver'));
      expect(selected, isNull);
      await tester.pump();
      await tester.ensureVisible(find.text('Request driver'));
      await tester.tap(find.text('Request driver'));
      expect(selected, same(_driver));
      expect(find.text('Book'), findsNothing);
      expect(find.text('₱27.88'), findsOneWidget);

      final driverInk = tester.widget<InkWell>(
        find.descendant(
          of: find.byKey(const ValueKey('nearby-driver-1')),
          matching: find.byType(InkWell),
        ),
      );
      expect(driverInk.enableFeedback, isFalse);
      expect(driverInk.splashFactory, NoSplash.splashFactory);
      expect(
        driverInk.overlayColor?.resolve({WidgetState.pressed}),
        Colors.transparent,
      );
      expect(
        driverInk.overlayColor?.resolve({WidgetState.focused}),
        isNot(Colors.transparent),
      );
    },
  );

  testWidgets(
    'waiting names only the requested driver and uses a visible cancel action',
    (tester) async {
      await _pump(tester, requestedDriver: _driver);
      expect(find.text('Waiting for driver'), findsOneWidget);
      expect(find.text('Your request was sent.'), findsOneWidget);
      expect(find.byTooltip('Refresh nearby drivers'), findsNothing);
      final button = tester.widget<OutlinedButton>(
        find.widgetWithText(OutlinedButton, 'Cancel request'),
      );
      expect(button.onPressed, isNotNull);
    },
  );

  testWidgets(
    'driver selection needs an explicit request and prevents duplicate sends',
    (tester) async {
      var requests = 0;
      await _pump(
        tester,
        isChoosingDriver: true,
        onSelectDriver: (_) => requests++,
      );
      expect(find.byTooltip('Refresh nearby drivers'), findsNothing);
      expect(
        tester
            .widget<FilledButton>(
              find.widgetWithText(FilledButton, 'Request driver'),
            )
            .onPressed,
        isNull,
      );
      await tester.tap(find.text('Nearby driver'));
      await tester.pump();
      expect(requests, 0);
      await tester.ensureVisible(find.text('Request driver'));
      await tester.tap(find.text('Request driver'));
      await tester.pump();
      await tester.tap(find.text('Sending request…'));
      expect(requests, 1);
    },
  );

  testWidgets('adds a confirm action to the same row after fare acceptance', (
    tester,
  ) async {
    BookingOffer? chosen;
    await _pump(tester, offers: [_offer], onChoose: (offer) => chosen = offer);
    expect(find.text('Driver accepted'), findsOneWidget);
    expect(find.text('Nearby driver'), findsOneWidget);
    expect(find.text('Fare ₱27.88'), findsOneWidget);
    expect(find.text('₱27.88'), findsNothing);
    await tester.tap(find.text('Confirm'));
    expect(chosen, same(_offer));
  });

  testWidgets('retains an actionable response when availability lookup fails', (
    tester,
  ) async {
    await _pump(
      tester,
      availability: const NearbyDriversState(errorMessage: 'Unavailable'),
      offers: [_offer],
    );
    expect(find.byKey(const ValueKey('nearby-drivers-error')), findsOneWidget);
    expect(find.text('Nearby driver'), findsOneWidget);
    expect(find.text('Confirm'), findsOneWidget);
  });

  testWidgets('keeps the list scrollable with large text on a short phone', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 480);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await _pump(tester, offers: [_offer], scale: 2);
    expect(tester.takeException(), isNull);
    await tester.scrollUntilVisible(find.text('Confirm'), 100);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.scrollUntilVisible(find.text('Cancel request'), 100);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('blocks another choice while confirmation is in flight', (
    tester,
  ) async {
    var selections = 0;
    await _pump(
      tester,
      offers: [_offer],
      acceptingOfferId: 'offer',
      onChoose: (_) => selections++,
    );
    await tester.tap(find.text('Confirming…'));
    expect(selections, 0);
    expect(
      tester
          .widget<OutlinedButton>(
            find.widgetWithText(OutlinedButton, 'Cancel request'),
          )
          .onPressed,
      isNull,
    );
  });

  testWidgets('resets submission state when requestedDriver becomes null', (
    tester,
  ) async {
    await _pump(
      tester,
      isChoosingDriver: true,
      requestedDriver: null,
      onSelectDriver: (_) {},
    );
    await tester.tap(find.text('Nearby driver'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Request driver'));
    await tester.pump();
    expect(find.text('Sending request…'), findsOneWidget);

    await _pump(
      tester,
      isChoosingDriver: true,
      requestedDriver: null,
      onSelectDriver: (_) {},
    );
    await tester.pumpAndSettle();
    expect(find.text('Request driver'), findsOneWidget);
  });

  testWidgets(
    'separates Back to trip from Cancel search while choosing a driver',
    (tester) async {
      var backTaps = 0;
      var cancelTaps = 0;

      await _pump(
        tester,
        isChoosingDriver: true,
        availability: const NearbyDriversState(hasLoaded: true),
        onBackPressed: () => backTaps++,
        onCancelPressed: () => cancelTaps++,
      );

      await tester.tap(find.text('Back to trip'));
      expect(backTaps, 1);
      expect(cancelTaps, 0);

      await tester.tap(find.text('Cancel search'));
      expect(backTaps, 1);
      expect(cancelTaps, 1);

      await _pump(
        tester,
        isChoosingDriver: true,
        onBackPressed: () => backTaps++,
        onCancelPressed: () => cancelTaps++,
      );
      await tester.ensureVisible(find.text('Back to trip'));
      await tester.tap(find.text('Back to trip'));
      await tester.tap(find.text('Cancel search'));
      expect(backTaps, 2);
      expect(cancelTaps, 2);
    },
  );

  testWidgets('the driver icon opens the profile without choosing the driver', (
    tester,
  ) async {
    final viewed = <String?>[];
    final selected = <Driver>[];
    await _pump(
      tester,
      isChoosingDriver: true,
      onSelectDriver: selected.add,
      onViewProfile: (driver, _) => viewed.add(driver?.id),
    );

    await tester.tap(find.bySemanticsLabel('View profile of Nearby driver'));
    await tester.pumpAndSettle();

    expect(viewed, ['1']);
    expect(selected, isEmpty);
    expect(
      tester.widgetList<AppIcon>(find.byType(AppIcon)).map((icon) => icon.icon),
      isNot(contains(AppIcons.checkCircle)),
    );
  });

  testWidgets('lists the name, distance, people on board and the vehicle', (
    tester,
  ) async {
    final farther = _driver.copyWith(
      id: '2',
      name: 'Farther driver with a long name',
      distanceKm: 1.2,
      onboardPassengerCount: 2,
    );
    final otherVehicle = _driver.copyWith(
      id: '3',
      name: 'Other driver',
      vehicleType: '',
      distanceKm: 2.4,
      onboardPassengerCount: 1,
    );
    await _pump(
      tester,
      isChoosingDriver: true,
      availability: NearbyDriversState(
        drivers: [_driver, farther, otherVehicle],
        hasLoaded: true,
      ),
    );

    expect(find.text('300 m away'), findsOneWidget);
    expect(find.text('1.2 km away'), findsOneWidget);
    expect(find.text('0/5'), findsOneWidget);
    expect(find.text('2/5'), findsOneWidget);
    expect(find.textContaining('Tricycle'), findsNothing);
    expect(find.textContaining('ABC 123'), findsNothing);
    expect(find.textContaining('rating'), findsNothing);
    expect(find.byType(AppVehiclePicture), findsNWidgets(2));
    expect(
      tester.getTopRight(find.text('0/5')).dx,
      tester.getTopRight(find.text('2/5')).dx,
    );
    expect(
      tester.getTopRight(find.text('0/5')).dx,
      tester.getTopRight(find.text('1/5')).dx,
    );
    expect(
      tester.getSize(find.byKey(const ValueKey('nearby-driver-1'))).height,
      lessThanOrEqualTo(60),
    );
  });

  testWidgets('gives the name room when the text is large', (tester) async {
    tester.view.physicalSize = const Size(360, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await _pump(tester, isChoosingDriver: true, scale: 1.8);

    expect(find.text('0/5 on board'), findsOneWidget);
    expect(find.text('0/5'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('keeps the vehicle details once the driver has accepted', (
    tester,
  ) async {
    await _pump(tester, offers: [_offer]);

    expect(find.textContaining('ABC 123'), findsOneWidget);
    expect(find.byType(AppVehiclePicture), findsOneWidget);
  });

  group('free seats', () {
    final carryingFour = _driver.copyWith(
      id: '4',
      name: 'Almost full driver',
      onboardPassengerCount: 4,
      distanceKm: 0.1,
    );
    final carryingTwo = _driver.copyWith(
      id: '2',
      name: 'Roomy driver',
      onboardPassengerCount: 2,
      distanceKm: 0.5,
    );

    FilledButton requestButton(WidgetTester tester) =>
        tester.widget<FilledButton>(
          find.widgetWithText(FilledButton, 'Request driver'),
        );

    testWidgets('a group of three cannot choose a driver carrying four', (
      tester,
    ) async {
      await _pump(
        tester,
        isChoosingDriver: true,
        passengerCount: 3,
        availability: NearbyDriversState(
          drivers: [carryingFour, carryingTwo],
          hasLoaded: true,
        ),
      );

      expect(find.text('4/5'), findsOneWidget);
      expect(find.text('1 seat left'), findsOneWidget);
      expect(
        tester.getTopLeft(find.text('Roomy driver')).dy,
        lessThan(tester.getTopLeft(find.text('Almost full driver')).dy),
      );

      await tester.tap(find.text('Almost full driver'));
      await tester.pump();
      expect(requestButton(tester).onPressed, isNull);

      await tester.tap(find.text('Roomy driver'));
      await tester.pump();
      expect(requestButton(tester).onPressed, isNotNull);
    });

    testWidgets('one person can still join a driver carrying four', (
      tester,
    ) async {
      await _pump(
        tester,
        isChoosingDriver: true,
        availability: NearbyDriversState(
          drivers: [carryingFour],
          hasLoaded: true,
        ),
      );

      expect(find.textContaining('seat left'), findsNothing);
      await tester.tap(find.text('Almost full driver'));
      await tester.pump();
      expect(requestButton(tester).onPressed, isNotNull);
    });

    testWidgets('drops the choice when that driver fills up', (tester) async {
      Future<void> show(Driver driver) => _pump(
        tester,
        isChoosingDriver: true,
        passengerCount: 3,
        availability: NearbyDriversState(drivers: [driver], hasLoaded: true),
      );

      await show(carryingTwo);
      await tester.tap(find.text('Roomy driver'));
      await tester.pump();
      expect(requestButton(tester).onPressed, isNotNull);

      await show(carryingTwo.copyWith(onboardPassengerCount: 4));
      expect(requestButton(tester).onPressed, isNull);
      expect(
        find.text('No driver nearby has enough free seats yet.'),
        findsOneWidget,
      );
    });
  });
}
