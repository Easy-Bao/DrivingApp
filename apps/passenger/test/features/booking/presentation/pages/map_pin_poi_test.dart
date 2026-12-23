import 'dart:async';

import 'package:design_system/design_system.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foundation/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';
import 'package:maps/maps.dart';
import 'package:material_ui/material_ui.dart';
import 'package:passenger/src/features/booking/presentation/pages/map_pin_page.dart';

const _poi = Place(
  id: 'poi_42',
  name: 'Harbor Coffee',
  fullAddress: 'Harbor Coffee',
  latitude: 7.8312,
  longitude: 123.4375,
  category: 'Cafe',
);

const _searchResult = Place(
  id: 'cafe-2',
  name: 'Plaza Luz',
  fullAddress: 'Plaza Luz, Rizal Avenue, Pagadian City',
  latitude: 7.84,
  longitude: 123.44,
);

const _staleArea = Place(
  id: 'area',
  name: '',
  fullAddress: '',
  latitude: 7.8312,
  longitude: 123.4375,
  context: {'city': 'Stale City', 'barangay': 'Stale Barangay'},
);

class _FixedGeolocator extends GeolocatorPlatform {
  @override
  Future<LocationPermission> checkPermission() async =>
      LocationPermission.whileInUse;

  @override
  Future<bool> isLocationServiceEnabled() async => true;

  @override
  Future<Position> getCurrentPosition({
    LocationSettings? locationSettings,
  }) async => Position(
    latitude: 7.9,
    longitude: 123.5,
    timestamp: DateTime(2026),
    accuracy: 1,
    altitude: 0,
    altitudeAccuracy: 1,
    heading: 0,
    headingAccuracy: 1,
    speed: 0,
    speedAccuracy: 1,
  );
}

Future<Place?> Function() _pumpPinPage(
  WidgetTester tester,
  MapPinFlow flow, {
  Future<Place?> Function(double latitude, double longitude)?
  placeFromCoordinates,
}) {
  Place? picked;
  final router = GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(
        path: '/',
        builder: (context, state) => Scaffold(
          body: Center(
            child: TextButton(
              onPressed: () async {
                picked = await context.push<Place>('/pin');
              },
              child: const Text('Open pin'),
            ),
          ),
        ),
      ),
      GoRoute(
        path: '/pin',
        builder: (context, state) => MapPinPage(
          flow: flow,
          initialLatitude: 7.828,
          initialLongitude: 123.434,
          placeFromCoordinates: placeFromCoordinates,
          searchPlaces: (query, {latitude, longitude}) async =>
              const Ok<List<Place>, PlaceFailure>([_searchResult]),
          mapBuilder: (_, config) => Center(
            child: TextButton(
              key: const ValueKey<String>('fake-poi'),
              onPressed: () => config.onPoiTap!(_poi),
              child: const Text('POI'),
            ),
          ),
        ),
      ),
    ],
  );
  addTearDown(router.dispose);
  return () async {
    await tester.pumpWidget(
      MaterialApp.router(theme: AppTheme.main, routerConfig: router),
    );
    await tester.tap(find.text('Open pin'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey<String>('fake-poi')));
    await tester.pump();
    if (placeFromCoordinates == null) {
      await tester.pumpAndSettle(const Duration(seconds: 2));
    }
    return picked;
  };
}

void main() {
  testWidgets('tapping a POI selects the destination without booking it', (
    tester,
  ) async {
    final result = _pumpPinPage(tester, MapPinFlow.destination);
    expect(await result(), isNull);
    expect(find.text('Open pin'), findsNothing);
    expect(find.text('Harbor Coffee'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey<String>('fake-poi')));
    await tester.pumpAndSettle(const Duration(seconds: 2));
    expect(find.text('Open pin'), findsNothing);

    await tester.tap(find.byKey(const ValueKey<String>('map-pin-confirm')));
    await tester.pumpAndSettle();
    expect(find.text('Open pin'), findsOneWidget);
  });

  testWidgets('tapping a POI fills the saved place pin for confirmation', (
    tester,
  ) async {
    final picked = await _pumpPinPage(tester, MapPinFlow.savedPlace)();

    expect(picked, isNull);
    expect(find.text('Harbor Coffee'), findsOneWidget);
    expect(find.text('Cafe'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey<String>('map-pin-confirm')));
    await tester.pumpAndSettle();
    expect(find.text('Open pin'), findsOneWidget);
  });

  testWidgets('a newer POI tap is not blocked by a slow area lookup', (
    tester,
  ) async {
    final slowLookup = Completer<Place?>();
    var lookups = 0;
    await _pumpPinPage(
      tester,
      MapPinFlow.savedPlace,
      placeFromCoordinates: (latitude, longitude) {
        if (latitude != _poi.latitude) return Future<Place?>.value();
        lookups++;
        return lookups == 1
            ? slowLookup.future
            : Future<Place?>.value(
                const Place(
                  id: 'fresh',
                  name: '',
                  fullAddress: '',
                  latitude: 7.8312,
                  longitude: 123.4375,
                  context: {'city': 'Fresh City', 'barangay': 'Fresh Barangay'},
                ),
              );
      },
    )();

    await tester.tap(find.byKey(const ValueKey<String>('fake-poi')));
    await tester.pumpAndSettle();
    expect(lookups, 2);
    expect(find.text('Fresh City, Fresh Barangay'), findsOneWidget);

    slowLookup.complete(_staleArea);
    await tester.pumpAndSettle();
    expect(find.text('Fresh City, Fresh Barangay'), findsOneWidget);
    expect(find.text('Stale City, Stale Barangay'), findsNothing);
  });

  testWidgets('a pending place lookup does not overwrite a newer search pick', (
    tester,
  ) async {
    final staleLookup = Completer<Place?>();
    await _pumpPinPage(
      tester,
      MapPinFlow.savedPlace,
      placeFromCoordinates: (latitude, longitude) => latitude == _poi.latitude
          ? staleLookup.future
          : Future<Place?>.value(),
    )();

    await tester.enterText(
      find.byKey(const ValueKey<String>('map-pin-saved-place-search')),
      'Plaza',
    );
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const ValueKey<String>('map-pin-search-result-cafe-2')),
    );
    await tester.pumpAndSettle();

    staleLookup.complete(_staleArea);
    await tester.pumpAndSettle();

    expect(find.text('Plaza Luz'), findsOneWidget);
    expect(find.text('Rizal Avenue, Pagadian City'), findsOneWidget);
    expect(find.text('Stale City, Stale Barangay'), findsNothing);
  });

  testWidgets(
    'a pending place lookup does not confirm after using my location',
    (tester) async {
      final original = GeolocatorPlatform.instance;
      GeolocatorPlatform.instance = _FixedGeolocator();
      addTearDown(() => GeolocatorPlatform.instance = original);
      final staleLookup = Completer<Place?>();
      await _pumpPinPage(
        tester,
        MapPinFlow.destination,
        placeFromCoordinates: (latitude, longitude) => latitude == _poi.latitude
            ? staleLookup.future
            : Future<Place?>.value(
                const Place(
                  id: 'here',
                  name: 'Current Spot',
                  fullAddress: 'Current Spot',
                  latitude: 7.9,
                  longitude: 123.5,
                ),
              ),
      )();

      await tester.tap(find.byKey(const ValueKey<String>('map-pin-locate')));
      await tester.pumpAndSettle();
      staleLookup.complete(_staleArea);
      await tester.pumpAndSettle(const Duration(seconds: 2));

      expect(find.text('Open pin'), findsNothing);
      expect(find.text('Current Spot'), findsOneWidget);
    },
  );
}
