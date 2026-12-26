import 'dart:async';

import 'package:design_system/design_system.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foundation/foundation.dart';
import 'package:go_router/go_router.dart';
import 'package:maps/maps.dart';
import 'package:material_ui/material_ui.dart';
import 'package:passenger/src/features/booking/presentation/pages/map_pin_page.dart';
import 'package:passenger/src/features/booking/presentation/widgets/map_pin_map.dart';

void main() {
  for (final flow in [MapPinFlow.savedPlace, MapPinFlow.destination]) {
    testWidgets(
      'the ${flow.name} pin page searches a place and keeps the picked address',
      (tester) async {
        Place? pickedPlace;
        final slowLookup = Completer<Place?>();
        const resultPlace = Place(
          id: 'cafe-1',
          name: 'Harbor Coffee',
          fullAddress: 'Harbor Coffee, Rizal Avenue, Pagadian City',
          latitude: 7.8312,
          longitude: 123.4375,
        );

        final router = GoRouter(
          initialLocation: '/',
          routes: [
            GoRoute(
              path: '/',
              builder: (context, state) => Scaffold(
                body: Center(
                  child: TextButton(
                    onPressed: () async {
                      pickedPlace = await context.push<Place>('/pin');
                    },
                    child: const Text('Pick place'),
                  ),
                ),
              ),
            ),
            GoRoute(
              path: '/pin',
              builder: (context, state) => MapPinPage(
                flow: flow,
                placeFromCoordinates: (_, _) => slowLookup.future,
                initialLatitude: 7.828,
                initialLongitude: 123.434,
                mapBuilder: (_, _) =>
                    const ColoredBox(color: Colors.transparent),
                searchPlaces: (query, {latitude, longitude}) async =>
                    const Ok<List<Place>, PlaceFailure>([resultPlace]),
              ),
            ),
          ],
        );
        addTearDown(router.dispose);

        await tester.pumpWidget(
          MaterialApp.router(theme: AppTheme.main, routerConfig: router),
        );
        await tester.tap(find.text('Pick place'));
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey<String>('map-pin-search')),
          findsOneWidget,
        );

        await tester.enterText(
          find.byKey(const ValueKey<String>('map-pin-search')),
          'Harbor',
        );
        await tester.pump(const Duration(milliseconds: 350));
        await tester.pumpAndSettle();

        final suggestion = find.byKey(
          const ValueKey<String>('map-pin-search-result-cafe-1'),
        );
        expect(suggestion, findsOneWidget);

        await tester.tap(suggestion);
        await tester.pumpAndSettle();
        slowLookup.complete(null);
        await tester.pumpAndSettle();

        expect(find.text('Harbor Coffee'), findsOneWidget);
        expect(
          find.byKey(const ValueKey<String>('map-pin-results')),
          findsNothing,
        );

        await tester.tap(find.byKey(const ValueKey<String>('map-pin-confirm')));
        await tester.pumpAndSettle();

        expect(pickedPlace, isNotNull);
        expect(pickedPlace!.name, 'Harbor Coffee');
        expect(pickedPlace!.latitude, 7.8312);
        expect(pickedPlace!.longitude, 123.4375);
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets(
    'keeps the clear button visible and shows one spinner while searching',
    (tester) async {
      final pendingSearch = Completer<Result<List<Place>, PlaceFailure>>();
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.main,
          home: MapPinPage(
            flow: MapPinFlow.destination,
            initialLatitude: 7.828,
            initialLongitude: 123.434,
            placeFromCoordinates: (_, _) async => null,
            mapBuilder: (_, _) => const ColoredBox(color: Colors.transparent),
            searchPlaces: (query, {latitude, longitude}) =>
                pendingSearch.future,
          ),
        ),
      );
      await tester.pump();

      final search = find.byKey(const ValueKey<String>('map-pin-search'));
      await tester.enterText(search, 'Harbor');
      await tester.pump(const Duration(milliseconds: 350));

      final clear = find.byKey(const ValueKey<String>('map-pin-clear'));
      expect(clear, findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const ValueKey<String>('map-pin-results')),
          matching: find.byType(CircularProgressIndicator),
        ),
        findsOneWidget,
      );

      await tester.tap(clear);
      await tester.pump();
      expect(tester.widget<TextField>(search).controller!.text, isEmpty);
      expect(
        find.byKey(const ValueKey<String>('map-pin-results')),
        findsNothing,
      );

      pendingSearch.complete(const Ok<List<Place>, PlaceFailure>([]));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey<String>('map-pin-results')),
        findsNothing,
      );
    },
  );

  testWidgets('shows the illustrated empty view when no places match', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.main,
        home: MapPinPage(
          flow: MapPinFlow.destination,
          initialLatitude: 7.828,
          initialLongitude: 123.434,
          placeFromCoordinates: (_, _) async => null,
          mapBuilder: (_, _) => const ColoredBox(color: Colors.transparent),
          searchPlaces: (query, {latitude, longitude}) async =>
              const Ok<List<Place>, PlaceFailure>(<Place>[]),
        ),
      ),
    );
    await tester.pump();

    await tester.enterText(
      find.byKey(const ValueKey<String>('map-pin-search')),
      'NoSuchPlaceXYZ',
    );
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();

    final emptyView = tester.widget<AppEmptyView>(find.byType(AppEmptyView));
    expect(emptyView.illustration, AppIllustration.search);
    expect(emptyView.alignment, Alignment.topCenter);
    expect(find.text('No places found'), findsOneWidget);
    expect(
      find.text('Check the spelling or try another name.'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('the search keeps focus when the keyboard opens and the map '
      'reports a camera change', (tester) async {
    addTearDown(tester.view.resetViewInsets);
    late MapPinMapConfig map;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.main,
        home: MapPinPage(
          flow: MapPinFlow.savedPlace,
          initialLatitude: 7.828,
          initialLongitude: 123.434,
          placeFromCoordinates: (_, _) async => null,
          mapBuilder: (_, config) {
            map = config;
            return const ColoredBox(
              key: ValueKey<String>('fake-map'),
              color: Colors.transparent,
              child: SizedBox.expand(),
            );
          },
        ),
      ),
    );
    await tester.pump();
    final search = find.byKey(const ValueKey<String>('map-pin-search'));
    final mapView = find.byKey(const ValueKey<String>('fake-map'));
    final mapSize = tester.getSize(mapView);

    await tester.tap(search);
    tester.view.viewInsets = FakeViewPadding(
      bottom: 280 * tester.view.devicePixelRatio,
    );
    await tester.pump();
    expect(tester.getSize(mapView), mapSize);

    map.onCameraChanged!(_FakeMapController());
    await tester.pump();
    expect(tester.widget<TextField>(search).focusNode!.hasFocus, isTrue);
    expect(tester.testTextInput.isVisible, isTrue);

    await tester.tapAt(const Offset(40, 200));
    await tester.pump();
    expect(tester.widget<TextField>(search).focusNode!.hasFocus, isFalse);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 1));
  });
}

class _FakeMapController extends Fake implements AppMapController {}
