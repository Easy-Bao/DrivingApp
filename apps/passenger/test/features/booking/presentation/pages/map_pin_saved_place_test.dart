import 'package:design_system/design_system.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foundation/foundation.dart';
import 'package:go_router/go_router.dart';
import 'package:maps/maps.dart';
import 'package:material_ui/material_ui.dart';
import 'package:passenger/src/features/booking/presentation/pages/map_pin_page.dart';

void main() {
  testWidgets(
    'saved-place pin page supports searching a place and confirming the selected location',
    (tester) async {
      Place? pickedPlace;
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
              flow: MapPinFlow.savedPlace,
              initialLatitude: 7.828,
              initialLongitude: 123.434,
              mapBuilder: (_, _) => const ColoredBox(color: Colors.transparent),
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
        find.byKey(const ValueKey<String>('map-pin-saved-place-search')),
        findsOneWidget,
      );
      expect(find.text('Drag map to adjust pin'), findsOneWidget);

      await tester.enterText(
        find.byKey(const ValueKey<String>('map-pin-saved-place-search')),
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

      expect(find.text('Harbor Coffee'), findsOneWidget);
      expect(
        find.byKey(const ValueKey<String>('map-pin-saved-place-results')),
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
