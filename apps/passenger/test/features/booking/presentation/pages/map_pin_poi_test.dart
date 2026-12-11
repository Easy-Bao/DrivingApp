import 'package:design_system/design_system.dart';
import 'package:flutter_test/flutter_test.dart';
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

Future<Place?> Function() _pumpPinPage(WidgetTester tester, MapPinFlow flow) {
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
          mapBuilder: (_, onPoiTap) => Center(
            child: TextButton(
              key: const ValueKey<String>('fake-poi'),
              onPressed: () => onPoiTap(_poi),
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
    await tester.pumpAndSettle(const Duration(seconds: 2));
    return picked;
  };
}

void main() {
  testWidgets('tapping a POI picks it as the destination right away', (
    tester,
  ) async {
    final picked = await _pumpPinPage(tester, MapPinFlow.destination)();

    expect(picked, isNotNull);
    expect(picked!.name, 'Harbor Coffee');
    expect(picked.latitude, 7.8312);
    expect(picked.longitude, 123.4375);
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
}
