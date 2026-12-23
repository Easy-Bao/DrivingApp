import 'package:chat/chat.dart';
import 'package:core_domain/core_domain.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foundation/foundation.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:passenger/src/core/session/session_store.dart';
import 'package:passenger/src/features/active_ride/domain/repositories/track_repository.dart';
import 'package:passenger/src/features/active_ride/presentation/pages/track_driver_page_loader.dart';
import 'package:passenger/src/features/driver_profile/domain/repositories/driver_profile_repository.dart';
import 'package:passenger/src/features/home/home_routes.dart';
import 'package:passenger/src/features/ride_history/ride_history_routes.dart';

class _Session extends Mock implements SessionStore {}

class _Repository extends Mock implements TrackRepository {}

class _ChatFactory extends Mock implements ChatRepositoryFactory {}

Future<GoRouter> _pumpLoader(
  WidgetTester tester, {
  required String status,
  required VoidCallback onRideTerminated,
}) async {
  final session = _Session();
  final repository = _Repository();
  final lifecycle = AppLifecycleCoordinator();
  addTearDown(lifecycle.dispose);
  when(() => session.readActiveRideId()).thenAnswer((_) async => 'ride-1');
  when(() => session.saveActiveRideId(any())).thenAnswer((_) async {});
  when(() => repository.fetchRideResult('ride-1')).thenAnswer(
    (_) async => Ok(
      RideSnapshot(
        id: 'ride-1',
        status: status,
        pickupName: 'Pickup',
        dropoffName: 'Dropoff',
        vehicleType: 'Bao Bao',
      ),
    ),
  );
  final router = GoRouter(
    initialLocation: '/track',
    routes: [
      GoRoute(
        path: const HomeRoute().location,
        builder: (_, _) => const Text('home'),
      ),
      GoRoute(
        path: const TripCompletionRoute().location,
        builder: (_, state) => Text(
          'receipt ${(state.extra! as TripCompletionRouteExtra).ride.id}',
        ),
      ),
      GoRoute(
        path: '/track',
        builder: (_, _) => TrackDriverPageLoader(
          driverProfileRepository: _DriverProfiles(),
          trackRepository: repository,
          chatRepositoryFactory: _ChatFactory(),
          sessionService: session,
          lifecycleCoordinator: lifecycle,
          onRideTerminated: onRideTerminated,
        ),
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(MaterialApp.router(routerConfig: router));
  await tester.pumpAndSettle();
  return router;
}

class _DriverProfiles extends Mock implements DriverProfileRepository {}

void main() {
  testWidgets('opens the receipt for a trip that finished while away', (
    tester,
  ) async {
    var terminated = false;
    await _pumpLoader(
      tester,
      status: 'completed',
      onRideTerminated: () => terminated = true,
    );

    expect(find.text('receipt ride-1'), findsOneWidget);
    expect(find.text('Unable to load trip'), findsNothing);
    expect(terminated, isTrue);
  });

  testWidgets('explains a trip cancelled while away, then returns home', (
    tester,
  ) async {
    await _pumpLoader(tester, status: 'cancelled', onRideTerminated: () {});

    expect(find.text('Trip cancelled'), findsOneWidget);
    final picture = tester.getRect(find.byType(AppVehiclePicture));
    final title = tester.getRect(find.text('Trip cancelled'));
    expect(picture.left, greaterThan(title.left));
    expect(picture.top, title.top);
    expect(find.text('home'), findsNothing);
    expect(find.byType(SnackBar), findsNothing);

    await tester.tap(
      find.byKey(const ValueKey<String>('passenger-trip-ended-home')),
    );
    await tester.pumpAndSettle();

    expect(find.text('Trip cancelled'), findsNothing);
    expect(find.text('home'), findsOneWidget);
    expect(find.text('Unable to load trip'), findsNothing);
  });
}
