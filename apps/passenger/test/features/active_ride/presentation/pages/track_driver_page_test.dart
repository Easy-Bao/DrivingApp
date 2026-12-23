import 'dart:async';

import 'package:chat/chat.dart';
import 'package:core_domain/core_domain.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foundation/foundation.dart';
import 'package:go_router/go_router.dart';
import 'package:mapbox_maps_flutter_platform_interface/mapbox_maps_flutter_platform_interface_internal.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:passenger/src/core/session/session_store.dart';
import 'package:passenger/src/features/active_ride/domain/repositories/track_repository.dart';
import 'package:passenger/src/features/active_ride/presentation/bloc/track_driver_cubit.dart';
import 'package:passenger/src/features/active_ride/presentation/bloc/track_driver_state.dart';
import 'package:passenger/src/features/active_ride/presentation/pages/track_driver_page.dart';
import 'package:passenger/src/features/chat/chat_routes.dart';
import 'package:passenger/src/features/driver_profile/domain/repositories/driver_profile_repository.dart';
import 'package:passenger/src/features/home/home_routes.dart';

class _Session extends Mock implements SessionStore {}

class _Repository extends Mock implements TrackRepository {}

class _ChatFactory extends Mock implements ChatRepositoryFactory {}

class _ChatRepository extends Mock implements ChatRepository {}

final class _MapPlatform extends MapboxMapsFlutterPlatform {
  @override
  Widget buildView({
    required String styleUri,
    PlatformMapCreatedCallback? onMapCreated,
    ViewportState? viewport,
    ViewportTransition? viewportTransition,
    void Function(bool)? viewportTransitionCompletion,
    void Function(MapEvent)? onMapEvent,
    MapOptions? mapOptions,
    bool? textureView,
    // ignore: experimental_member_use
    required AndroidPlatformViewHostingMode androidHostingMode,
    Set<Factory<OneSequenceGestureRecognizer>>? gestureRecognizers,
    bool? isOpaque = true,
  }) => const SizedBox.expand();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

// Tracking starts after the first frame whether or not a map appears; these
// chat tests keep it pending so it does not reach the unstubbed repository.
void _holdTracking(_Session session) {
  when(() => session.saveActiveRideId(any()))
      .thenAnswer((_) => Completer<void>().future);
}

class _DriverProfiles extends Mock implements DriverProfileRepository {}

void main() {
  testWidgets('starts trip tracking without waiting for the map', (
    tester,
  ) async {
    MapboxMapsFlutterPlatform.instance = _MapPlatform();
    final session = _Session();
    _holdTracking(session);
    when(() => session.readPassengerId()).thenAnswer((_) async => '7');
    when(() => session.readChatReadAt('ride-1'))
        .thenAnswer((_) => Completer<DateTime?>().future);
    final lifecycle = AppLifecycleCoordinator();
    final cubit = TrackDriverCubit(
      repository: _Repository(),
      sessionService: session,
      lifecycleCoordinator: lifecycle,
    );
    addTearDown(cubit.close);
    addTearDown(lifecycle.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: BlocProvider.value(
          value: cubit,
          child: TrackDriverPage(
            driverProfileRepository: _DriverProfiles(),
            ride: const RideSnapshot(
              id: 'ride-1',
              status: 'accepted',
              pickupName: 'Pickup',
              dropoffName: 'Dropoff',
              pickupLatitude: 14.6,
              pickupLongitude: 120.9,
            ),
            trackRepository: _Repository(),
            chatRepositoryFactory: _ChatFactory(),
            sessionService: session,
            lifecycleCoordinator: lifecycle,
            onRideTerminated: () {},
          ),
        ),
      ),
    );
    await tester.pump();

    verify(() => session.saveActiveRideId('ride-1')).called(1);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets(
    'leaving during chat initialization cannot create a leaked repository',
    (tester) async {
      MapboxMapsFlutterPlatform.instance = _MapPlatform();
      final session = _Session();
      final factory = _ChatFactory();
      final readAt = Completer<DateTime?>();
      when(() => session.readPassengerId()).thenAnswer((_) async => '7');
      _holdTracking(session);
      when(() => session.readChatReadAt('ride-1'))
          .thenAnswer((_) => readAt.future);
      final lifecycle = AppLifecycleCoordinator();
      final cubit = TrackDriverCubit(
        repository: _Repository(),
        sessionService: session,
        lifecycleCoordinator: lifecycle,
      );
      addTearDown(cubit.close);
      addTearDown(lifecycle.dispose);
      await tester.pumpWidget(
        MaterialApp(
          home: BlocProvider.value(
            value: cubit,
            child: TrackDriverPage(
              driverProfileRepository: _DriverProfiles(),
              ride: const RideSnapshot(
                id: 'ride-1',
                status: 'accepted',
                pickupName: 'Pickup',
                dropoffName: 'Dropoff',
                pickupLatitude: 14.6,
                pickupLongitude: 120.9,
              ),
              trackRepository: _Repository(),
              chatRepositoryFactory: factory,
              sessionService: session,
              lifecycleCoordinator: lifecycle,
              onRideTerminated: () {},
            ),
          ),
        ),
      );
      await tester.pump();
      verify(() => session.readChatReadAt('ride-1')).called(1);
      await tester.pumpWidget(const SizedBox());
      readAt.complete(null);
      await tester.pump();
      verifyNever(() => factory.create(currentUserId: '7'));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'marks messages received while viewing chat as read after returning',
    (tester) async {
      MapboxMapsFlutterPlatform.instance = _MapPlatform();
      final session = _Session();
      final factory = _ChatFactory();
      final chatRepo = _ChatRepository();
      final messages = <ChatMessage>[];
      DateTime? savedReadAt;

      when(() => session.readPassengerId()).thenAnswer((_) async => '7');
      _holdTracking(session);
      when(() => session.readChatReadAt('ride-1'))
          .thenAnswer((_) async => savedReadAt);
      when(() => session.saveChatReadAt('ride-1', any()))
          .thenAnswer((invocation) async {
            savedReadAt = invocation.positionalArguments[1] as DateTime;
          });
      when(() => factory.create(currentUserId: '7')).thenReturn(chatRepo);
      ChatUnreadSummary summary(DateTime? after) => ChatUnreadSummary(
        count: messages
            .where(
              (message) => after == null || message.createdAt.isAfter(after),
            )
            .length,
        latestPeerMessageAt: messages.lastOrNull?.createdAt,
      );
      when(() => chatRepo.fetchUnreadSummary('ride-1'))
          .thenAnswer((_) async => Ok(summary(null)));
      when(
        () => chatRepo.fetchUnreadSummary('ride-1', after: any(named: 'after')),
      ).thenAnswer(
        (invocation) async =>
            Ok(summary(invocation.namedArguments[#after] as DateTime?)),
      );
      when(() => chatRepo.dispose()).thenAnswer((_) async {});

      final lifecycle = AppLifecycleCoordinator();
      final cubit = TrackDriverCubit(
        repository: _Repository(),
        sessionService: session,
        lifecycleCoordinator: lifecycle,
      );
      addTearDown(cubit.close);
      addTearDown(lifecycle.dispose);

      final router = GoRouter(
        initialLocation: '/track',
        routes: [
          GoRoute(
            path: '/track',
            builder: (_, _) => BlocProvider.value(
              value: cubit,
              child: TrackDriverPage(
                driverProfileRepository: _DriverProfiles(),
                ride: const RideSnapshot(
                  id: 'ride-1',
                  status: 'accepted',
                  pickupName: 'Pickup',
                  dropoffName: 'Dropoff',
                  pickupLatitude: 14.6,
                  pickupLongitude: 120.9,
                  driverId: 'driver-1',
                  driverName: 'Alex',
                ),
                trackRepository: _Repository(),
                chatRepositoryFactory: factory,
                sessionService: session,
                lifecycleCoordinator: lifecycle,
                onRideTerminated: () {},
              ),
            ),
          ),
          GoRoute(
            path: const DriverChatRoute().location,
            builder: (context, _) {
              if (messages.isEmpty) {
                messages.add(
                  ChatMessage(
                    id: 'msg-1',
                    senderId: 'driver-1',
                    text: 'Arriving now',
                    isFromPeer: true,
                    createdAt: DateTime.now().toUtc().add(
                      const Duration(seconds: 5),
                    ),
                  ),
                );
              }
              return Scaffold(
                body: TextButton(
                  onPressed: () => context.pop(),
                  child: const Text('Back from chat'),
                ),
              );
            },
          ),
        ],
      );
      addTearDown(router.dispose);

      await tester.pumpWidget(
        MaterialApp.router(theme: AppTheme.main, routerConfig: router),
      );
      await tester.pump();
      await tester.pump();

      await tester.tap(find.byTooltip('Message driver'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.text('Back from chat'), findsOneWidget);

      await tester.tap(find.text('Back from chat'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pump();

      expect(savedReadAt, isNotNull);
      expect(savedReadAt!.isBefore(messages.single.createdAt), isFalse);
      final badge = tester.widget<Badge>(find.byType(Badge));
      expect(badge.isLabelVisible, isFalse);
    },
  );

  for (final (label, state, title) in [
    (
      'the driver cancels',
      const TrackDriverCanceled(canceledByPassenger: false),
      'Trip cancelled',
    ),
    (
      'the trip stops being active',
      const TrackDriverFailed('This trip is no longer active.'),
      'Trip unavailable',
    ),
  ]) {
    testWidgets('explains in a dialog when $label, then returns home', (
      tester,
    ) async {
      MapboxMapsFlutterPlatform.instance = _MapPlatform();
      final session = _Session();
      _holdTracking(session);
      when(() => session.readPassengerId()).thenAnswer((_) async => '7');
      when(() => session.readChatReadAt('ride-1'))
          .thenAnswer((_) => Completer<DateTime?>().future);
      final lifecycle = AppLifecycleCoordinator();
      final cubit = TrackDriverCubit(
        repository: _Repository(),
        sessionService: session,
        lifecycleCoordinator: lifecycle,
      );
      addTearDown(cubit.close);
      addTearDown(lifecycle.dispose);
      var terminated = 0;

      final router = GoRouter(
        initialLocation: '/track',
        routes: [
          GoRoute(
            path: const HomeRoute().location,
            builder: (_, _) => const Scaffold(body: Text('Home screen')),
          ),
          GoRoute(
            path: '/track',
            builder: (_, _) => BlocProvider.value(
              value: cubit,
              child: TrackDriverPage(
                driverProfileRepository: _DriverProfiles(),
                ride: const RideSnapshot(
                  id: 'ride-1',
                  status: 'accepted',
                  pickupName: 'Pickup',
                  dropoffName: 'Dropoff',
                  pickupLatitude: 14.6,
                  pickupLongitude: 120.9,
                  vehicleType: 'tricycle',
                ),
                trackRepository: _Repository(),
                chatRepositoryFactory: _ChatFactory(),
                sessionService: session,
                lifecycleCoordinator: lifecycle,
                onRideTerminated: () => terminated++,
              ),
            ),
          ),
        ],
      );
      addTearDown(router.dispose);

      await tester.pumpWidget(
        MaterialApp.router(theme: AppTheme.main, routerConfig: router),
      );
      await tester.pump();

      // ignore: invalid_use_of_protected_member, invalid_use_of_visible_for_testing_member
      cubit.emit(state);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.text(title), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(AppConfirmDialog),
          matching: find.byType(AppVehiclePicture),
        ),
        title == 'Trip cancelled' ? findsOneWidget : findsNothing,
      );
      expect(find.byType(SnackBar), findsNothing);
      expect(find.text('Home screen'), findsNothing);
      expect(terminated, 1);

      await tester.tap(
        find.byKey(const ValueKey<String>('passenger-trip-ended-home')),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.text(title), findsNothing);
      expect(find.text('Home screen'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    });
  }
}
