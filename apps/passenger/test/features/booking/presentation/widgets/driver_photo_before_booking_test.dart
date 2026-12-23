import 'dart:convert';
import 'dart:typed_data';

import 'package:design_system/design_system.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:maps/maps.dart';
import 'package:material_ui/material_ui.dart';
import 'package:passenger/src/features/booking/domain/entities/bid_session_trip.dart';
import 'package:passenger/src/features/booking/domain/entities/driver.dart';
import 'package:passenger/src/features/booking/presentation/bloc/booking/booking_bloc.dart';
import 'package:passenger/src/features/booking/presentation/bloc/nearby_drivers/nearby_drivers_cubit.dart';
import 'package:passenger/src/features/booking/presentation/widgets/finding_driver_nearby_panel.dart';
import 'package:passenger/src/features/booking/presentation/widgets/finding_driver_nearest_panel.dart';
import 'package:passenger/src/features/driver_profile/domain/repositories/driver_photo_repository.dart';

final _picture = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+jRZkAAAAASUVORK5CYII=',
);

const _driver = Driver(
  id: '9',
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

class _Photos implements DriverPhotoRepository {
  @override
  Uint8List? cached(String driverId) => null;

  @override
  void clear() {}

  @override
  Future<Uint8List?> fetch(String driverId) async =>
      driverId == _driver.id ? _picture : null;
}

void main() {
  final panels = <String, Widget>{
    'nearby drivers': FindingDriverNearbyPanel(
      availability: const NearbyDriversState(
        drivers: [_driver],
        hasLoaded: true,
      ),
      offers: const [],
      fare: 45,
      onRetry: () {},
      isChoosingDriver: true,
      onSelectDriver: (_) {},
      onAcceptOfferPressed: (_) {},
      onCancelPressed: () {},
    ),
    'nearest driver': FindingDriverNearestPanel(
      state: const NearestDriverFound(
        driver: _driver,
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
      ),
      fare: 45,
      onViewFullProfilePressed: () {},
      onBookDirectPressed: () {},
      onSearchAllDriversPressed: () {},
      onCancelRidePressed: () {},
    ),
  };

  for (final MapEntry(key: name, value: panel) in panels.entries) {
    testWidgets('$name shows the photo before a request is sent', (
      tester,
    ) async {
      await tester.pumpWidget(
        RepositoryProvider<DriverPhotoRepository>.value(
          value: _Photos(),
          child: MaterialApp(
            theme: AppTheme.main,
            home: Scaffold(
              body: Align(alignment: Alignment.bottomCenter, child: panel),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey<String>('driver-photo')),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });
  }
}
