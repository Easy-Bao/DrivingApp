import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:core_domain/core_domain.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foundation/foundation.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:passenger/src/core/session/session_store.dart';
import 'package:passenger/src/features/active_ride/domain/entities/lost_item_report.dart';
import 'package:passenger/src/features/active_ride/domain/repositories/track_repository.dart';
import 'package:passenger/src/features/chat/chat_routes.dart';
import 'package:passenger/src/features/driver_profile/domain/entities/driver_review.dart';
import 'package:passenger/src/features/driver_profile/domain/repositories/driver_profile_repository.dart';
import 'package:passenger/src/features/ride_history/presentation/bloc/ride_details/ride_details_cubit.dart';
import 'package:passenger/src/features/ride_history/presentation/pages/ride_details_page.dart';
import 'package:passenger/src/features/ride_history/ride_history.dart';

class _DetailsCubit extends MockCubit<RideDetailsState>
    implements RideDetailsCubit {}

class _TrackRepository extends Mock implements TrackRepository {
  _TrackRepository() {
    when(() => fetchLostItem(any())).thenAnswer((_) async => const Ok(null));
  }
}

class _SessionStore extends Mock implements SessionStore {}

class _ProfileRepository extends Mock implements DriverProfileRepository {}

void main() {
  testWidgets('a completed trip lets the passenger report a lost item', (
    tester,
  ) async {
    final cubit = _DetailsCubit();
    final trackRepository = _TrackRepository();
    when(() => cubit.state).thenReturn(const RideDetailsState());
    when(() => cubit.load('receipt')).thenAnswer((_) async {});
    when(
      () => trackRepository.reportLostItem(
        rideId: 'receipt',
        description: 'Black umbrella',
      ),
    ).thenAnswer(
      (_) async => const Ok(
        LostItemReport(
          id: '4',
          description: 'Black umbrella',
          status: LostItemStatus.pending,
        ),
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.main,
        home: RideDetailsPage(
          trackRepository: trackRepository,
          sessionService: _SessionStore(),
          profileRepository: _ProfileRepository(),
          detailsCubit: cubit,
          initialRide: const RideSnapshot(
            id: 'receipt',
            status: 'completed',
            pickupName: 'Receipt pickup',
            dropoffName: 'Receipt destination',
            fareAmount: 2860,
          ),
        ),
      ),
    );
    await tester.pump();
    verify(() => trackRepository.fetchLostItem('receipt')).called(1);

    await tester.ensureVisible(
      find.byKey(const ValueKey('passenger-report-lost-item')),
    );
    await tester.tap(find.byKey(const ValueKey('passenger-report-lost-item')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('lost-item-description')),
      'Black umbrella',
    );
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('lost-item-submit')));
    await tester.pumpAndSettle();
    expect(find.text('Report sent'), findsOneWidget);
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();

    expect(
      find.text('Lost item reported. Waiting for your driver.'),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('passenger-report-lost-item')),
      findsNothing,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'receipt shows route and fare directly without redundant completion controls',
    (tester) async {
      final cubit = _DetailsCubit();
      when(() => cubit.state).thenReturn(const RideDetailsState());
      when(() => cubit.load('receipt')).thenAnswer((_) async {});
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.main,
          home: RideDetailsPage(
            trackRepository: _TrackRepository(),
            sessionService: _SessionStore(),
            profileRepository: _ProfileRepository(),
            detailsCubit: cubit,
            initialRide: const RideSnapshot(
              id: 'receipt',
              status: 'completed',
              pickupName: 'Receipt pickup',
              dropoffName: 'Receipt destination',
              fareAmount: 2860,
            ),
          ),
        ),
      );
      expect(find.text('Receipt pickup'), findsOneWidget);
      expect(find.text('Receipt destination'), findsOneWidget);
      expect(find.text('₱28.60'), findsOneWidget);
      expect(find.byType(ExpansionTile), findsNothing);
      expect(find.text('Done'), findsNothing);
      expect(find.text('Report an issue'), findsOneWidget);
      expect(find.byTooltip('Chat history'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'chat history opens from the driver details when the ride failed to load',
    (tester) async {
      final cubit = _DetailsCubit();
      when(() => cubit.state).thenReturn(
        const RideDetailsState(
          passengerId: 'passenger',
          counterparty: RideCounterparty(
            userId: 'driver',
            name: 'Ada Driver',
            phone: '',
            contactAllowed: false,
          ),
        ),
      );
      when(() => cubit.load('receipt')).thenAnswer((_) async {});
      DriverChatRouteExtra? openedChat;
      final router = GoRouter(
        initialLocation: '/receipt',
        routes: [
          GoRoute(
            path: '/receipt',
            builder: (_, _) => RideDetailsPage(
              trackRepository: _TrackRepository(),
              sessionService: _SessionStore(),
              profileRepository: _ProfileRepository(),
              detailsCubit: cubit,
              initialRide: const RideSnapshot(
                id: 'receipt',
                status: 'completed',
                pickupName: 'Pickup',
                dropoffName: 'Destination',
                fareAmount: 2300,
              ),
            ),
          ),
          GoRoute(
            path: ChatRoutes.fullDriverChatPath,
            builder: (_, state) {
              openedChat = state.extra as DriverChatRouteExtra?;
              return const Scaffold(body: Text('Chat opened'));
            },
          ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        MaterialApp.router(theme: AppTheme.main, routerConfig: router),
      );

      await tester.tap(find.byTooltip('Chat history'));
      await tester.pumpAndSettle();

      expect(find.text('Chat opened'), findsOneWidget);
      expect(openedChat?.roomId, 'receipt');
      expect(openedChat?.userId, 'passenger');
      expect(openedChat?.peerId, 'driver');
      expect(openedChat?.peerName, 'Ada Driver');
    },
  );
  testWidgets(
    'chat history falls back to the cached driver when details fail to load',
    (tester) async {
      final cubit = _DetailsCubit();
      when(() => cubit.state)
          .thenReturn(const RideDetailsState(passengerId: 'passenger'));
      when(() => cubit.load('receipt')).thenAnswer((_) async {});
      when(() => cubit.loadMyReview('receipt')).thenAnswer((_) async {});
      DriverChatRouteExtra? openedChat;
      final router = GoRouter(
        initialLocation: '/receipt',
        routes: [
          GoRoute(
            path: '/receipt',
            builder: (_, _) => RideDetailsPage(
              trackRepository: _TrackRepository(),
              sessionService: _SessionStore(),
              profileRepository: _ProfileRepository(),
              detailsCubit: cubit,
              initialRide: const RideSnapshot(
                id: 'receipt',
                status: 'completed',
                pickupName: 'Pickup',
                dropoffName: 'Destination',
                fareAmount: 2300,
                driverId: 'cached-driver',
                driverName: 'Cached Driver',
              ),
            ),
          ),
          GoRoute(
            path: ChatRoutes.fullDriverChatPath,
            builder: (_, state) {
              openedChat = state.extra as DriverChatRouteExtra?;
              return const Scaffold(body: Text('Chat opened'));
            },
          ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        MaterialApp.router(theme: AppTheme.main, routerConfig: router),
      );

      await tester.tap(find.byTooltip('Chat history'));
      await tester.pumpAndSettle();

      expect(openedChat?.peerId, 'cached-driver');
      expect(openedChat?.peerName, 'Cached Driver');
    },
  );
  test('only a finished ride with a destination can be booked again', () {
    RideHistory ride({double destLat = 14.51}) => RideHistory(
      id: 'again',
      pickup: 'Home',
      destination: 'Airport',
      pickupLat: 14.5,
      pickupLng: 121.0,
      destLat: destLat,
      destLng: destLat == 0 ? 0 : 121.01,
      date: 'Aug 22',
      price: '₱120.00',
      status: 'completed',
      driverId: '9',
      driverName: 'Driver',
      vehiclePlate: 'ABC 123',
      vehicleType: 'Sedan',
    );

    expect(canBookRideAgain(ride(), 'completed'), isTrue);
    expect(canBookRideAgain(ride(), 'cancelled'), isTrue);
    expect(canBookRideAgain(ride(), 'in_transit'), isFalse);
    expect(canBookRideAgain(ride(destLat: 0), 'completed'), isFalse);
  });
  for (final allowed in [false, true]) {
    testWidgets(
      'receipt fits large text and respects contact access $allowed',
      (tester) async {
        tester.view.physicalSize = const Size(320, 640);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final cubit = _DetailsCubit();
        when(() => cubit.state).thenReturn(
          RideDetailsState(
            passengerId: 'passenger',
            counterparty: RideCounterparty(
              userId: 'driver',
              name: 'Xyrel D. Tenefrancia',
              phone: '+639171234567',
              contactAllowed: allowed,
            ),
          ),
        );
        when(() => cubit.load('receipt')).thenAnswer((_) async {});
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.main,
            home: MediaQuery(
              data: const MediaQueryData(textScaler: TextScaler.linear(2)),
              child: RideDetailsPage(
                trackRepository: _TrackRepository(),
                sessionService: _SessionStore(),
                profileRepository: _ProfileRepository(),
                detailsCubit: cubit,
                initialRide: const RideSnapshot(
                  id: 'receipt',
                  bookingReference: '701629644613868',
                  status: 'completed',
                  pickupName: 'Mountain View',
                  dropoffName: 'Google Cafe',
                  fareAmount: 2759,
                  distanceKm: 0.578,
                  durationMinutes: 7,
                ),
              ),
            ),
          ),
        );
        expect(find.text('701629644613868'), findsOneWidget);
        expect(find.text('Completed'), findsOneWidget);
        expect(find.text('578 m · 7 min'), findsOneWidget);
        expect(
          find.byTooltip('Call driver'),
          allowed ? findsOneWidget : findsNothing,
        );
        expect(
          find.byTooltip('Message driver'),
          allowed ? findsOneWidget : findsNothing,
        );
        expect(
          find.byTooltip('Chat history'),
          allowed ? findsNothing : findsOneWidget,
        );
        expect(find.text('+639171234567'), findsNothing);
        await tester.ensureVisible(find.text('Report an issue'));
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets(
    'keeps existing rating instead of showing Rate this ride when review resolves before ride details',
    (tester) async {
      final trackRepository = _TrackRepository();
      final sessionStore = _SessionStore();
      final profileRepository = _ProfileRepository();
      final rideCompleter = Completer<Result<RideSnapshot, Failure>>();
      final counterpartyCompleter =
          Completer<Result<RideCounterparty, Failure>>();

      when(() => sessionStore.readPassengerId())
          .thenAnswer((_) async => 'passenger-1');
      when(() => trackRepository.fetchRide('901'))
          .thenAnswer((_) => rideCompleter.future);
      when(() => trackRepository.fetchCounterparty('901'))
          .thenAnswer((_) => counterpartyCompleter.future);
      when(() => profileRepository.fetchMyRideReview('901')).thenAnswer(
        (_) async => const Ok(
          DriverReview(
            passengerName: 'Passenger',
            comment: 'Great ride',
            rating: 5,
          ),
        ),
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.main,
          home: RideDetailsPage(
            trackRepository: trackRepository,
            sessionService: sessionStore,
            profileRepository: profileRepository,
            initialRide: const RideSnapshot(
              id: '901',
              status: 'completed',
              pickupName: 'Mountain View',
              dropoffName: 'Cafe',
              driverId: 'driver-1',
              driverName: 'Xyrel D. Tenefrancia',
              fareAmount: 2631,
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.text('Rate this ride'), findsNothing);

      rideCompleter.complete(
        const Ok(
          RideSnapshot(
            id: '901',
            status: 'completed',
            pickupName: 'Mountain View',
            dropoffName: 'Cafe',
            driverId: 'driver-1',
            driverName: 'Xyrel D. Tenefrancia',
            fareAmount: 2631,
          ),
        ),
      );
      counterpartyCompleter.complete(
        const Err(ServerFailure('Contact unavailable')),
      );
      await tester.pumpAndSettle();

      expect(find.text('Ride rating'), findsOneWidget);
      expect(find.text('5'), findsOneWidget);
      expect(find.text('Rate this ride'), findsNothing);
    },
  );

  testWidgets(
    'shows Rate this ride only after unrated review status finishes loading',
    (tester) async {
      final trackRepository = _TrackRepository();
      final sessionStore = _SessionStore();
      final profileRepository = _ProfileRepository();
      final reviewCompleter = Completer<Result<DriverReview?, Failure>>();

      when(() => sessionStore.readPassengerId())
          .thenAnswer((_) async => 'passenger-1');
      when(() => trackRepository.fetchRide('902')).thenAnswer(
        (_) async => const Ok(
          RideSnapshot(
            id: '902',
            status: 'completed',
            pickupName: 'Mountain View',
            dropoffName: 'Cafe',
            driverId: 'driver-1',
            driverName: 'Xyrel D. Tenefrancia',
            fareAmount: 2631,
          ),
        ),
      );
      when(() => trackRepository.fetchCounterparty('902')).thenAnswer(
        (_) async => const Err(ServerFailure('Contact unavailable')),
      );
      when(() => profileRepository.fetchMyRideReview('902'))
          .thenAnswer((_) => reviewCompleter.future);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.main,
          home: RideDetailsPage(
            trackRepository: trackRepository,
            sessionService: sessionStore,
            profileRepository: profileRepository,
            initialRide: const RideSnapshot(
              id: '902',
              status: 'completed',
              pickupName: 'Mountain View',
              dropoffName: 'Cafe',
              driverId: 'driver-1',
              driverName: 'Xyrel D. Tenefrancia',
              fareAmount: 2631,
            ),
          ),
        ),
      );
      await tester.pump();
      expect(find.text('Rate this ride'), findsNothing);

      reviewCompleter.complete(const Ok(null));
      await tester.pumpAndSettle();
      expect(find.text('Rate this ride'), findsOneWidget);
    },
  );

  testWidgets(
    'fetches review once on failure without looping and preserves caller cubit lifecycle',
    (tester) async {
      final trackRepository = _TrackRepository();
      final sessionStore = _SessionStore();
      final profileRepository = _ProfileRepository();

      when(() => sessionStore.readPassengerId())
          .thenAnswer((_) async => 'passenger-1');
      when(() => trackRepository.fetchRide('903')).thenAnswer(
        (_) async => const Ok(
          RideSnapshot(
            id: '903',
            status: 'completed',
            pickupName: 'Mountain View',
            dropoffName: 'Cafe',
            driverId: 'driver-1',
            driverName: 'Xyrel D. Tenefrancia',
            fareAmount: 2631,
          ),
        ),
      );
      when(() => trackRepository.fetchCounterparty('903')).thenAnswer(
        (_) async => const Err(ServerFailure('Contact unavailable')),
      );
      when(() => profileRepository.fetchMyRideReview('903')).thenAnswer(
        (_) async => const Err(NetworkFailure('Review fetch failed')),
      );

      final injectedCubit = RideDetailsCubit(
        repository: trackRepository,
        sessionService: sessionStore,
        profileRepository: profileRepository,
      );
      addTearDown(injectedCubit.close);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.main,
          home: RideDetailsPage(
            trackRepository: trackRepository,
            sessionService: sessionStore,
            profileRepository: profileRepository,
            detailsCubit: injectedCubit,
            initialRide: const RideSnapshot(
              id: '903',
              status: 'completed',
              pickupName: 'Mountain View',
              dropoffName: 'Cafe',
              driverId: 'driver-1',
              driverName: 'Xyrel D. Tenefrancia',
              fareAmount: 2631,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      verify(() => profileRepository.fetchMyRideReview('903')).called(1);
      expect(find.text('Rate this ride'), findsNothing);

      await tester.pumpWidget(const MaterialApp(home: SizedBox.shrink()));
      await tester.pump();
      expect(injectedCubit.isClosed, isFalse);
    },
  );

  testWidgets(
    'replaces Report an issue with Issue reported after submitting a safety report',
    (tester) async {
      final cubit = _DetailsCubit();
      final trackRepository = _TrackRepository();
      when(() => cubit.state).thenReturn(const RideDetailsState());
      when(() => cubit.load('receipt-report')).thenAnswer((_) async {});
      when(
        () => trackRepository.createSafetyReport(
          rideId: 'receipt-report',
          category: 'unsafe_driving',
          description: 'Driver sped through the intersection.',
        ),
      ).thenAnswer((_) async => const Ok(null));

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.main,
          home: RideDetailsPage(
            trackRepository: trackRepository,
            sessionService: _SessionStore(),
            profileRepository: _ProfileRepository(),
            detailsCubit: cubit,
            initialRide: const RideSnapshot(
              id: 'receipt-report',
              status: 'completed',
              pickupName: 'Receipt pickup',
              dropoffName: 'Receipt destination',
              driverName: 'Alex Driver',
              fareAmount: 2860,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Report an issue'));
      await tester.tap(find.text('Report an issue'));
      await tester.pumpAndSettle();

      final reason = find.byKey(const ValueKey('report-reason-unsafe_driving'));
      await tester.ensureVisible(reason);
      await tester.tap(reason);
      await tester.enterText(
        find.byType(TextField),
        'Driver sped through the intersection.',
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Submit report'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey('passenger-safety-issue-reported')),
        findsOneWidget,
      );
      expect(find.text('Issue reported'), findsOneWidget);
      expect(find.text('Report an issue'), findsNothing);
    },
  );
}
