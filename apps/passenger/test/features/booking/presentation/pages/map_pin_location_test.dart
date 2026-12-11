import 'package:design_system/design_system.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:passenger/src/features/booking/presentation/pages/map_pin_page.dart';

class _NoFixGeolocator extends GeolocatorPlatform {
  bool hasFix = false;

  @override
  Future<LocationPermission> checkPermission() async =>
      LocationPermission.whileInUse;

  @override
  Future<bool> isLocationServiceEnabled() async => true;

  @override
  Future<Position> getCurrentPosition({
    LocationSettings? locationSettings,
  }) async {
    if (!hasFix) throw const PositionUpdateException('No fix');
    return Position(
      longitude: 123.434,
      latitude: 7.828,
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
}

void main() {
  testWidgets('offers Retry instead of spinning when no location is found', (
    tester,
  ) async {
    final original = GeolocatorPlatform.instance;
    final geolocator = _NoFixGeolocator();
    GeolocatorPlatform.instance = geolocator;
    addTearDown(() => GeolocatorPlatform.instance = original);
    final router = GoRouter(
      initialLocation: '/pin',
      routes: [
        GoRoute(
          path: '/pin',
          builder: (_, _) => MapPinPage(
            flow: MapPinFlow.savedPlace,
            mapBuilder: (_, _) => const ColoredBox(color: Colors.transparent),
          ),
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(
      MaterialApp.router(theme: AppTheme.main, routerConfig: router),
    );
    await tester.pump();
    await tester.pump();

    expect(find.text('Location unavailable'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);

    geolocator.hasFix = true;
    await tester.tap(find.text('Retry'));
    await tester.pump();
    await tester.pump();

    expect(find.text('Location unavailable'), findsNothing);
    expect(find.text('Drag map to adjust pin'), findsOneWidget);
  });
}
