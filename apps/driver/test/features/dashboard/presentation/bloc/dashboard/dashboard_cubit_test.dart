import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:core_domain/core_domain.dart';
import 'package:driver/src/features/dashboard/domain/entities/dashboard_stats.dart';
import 'package:driver/src/features/dashboard/domain/entities/dispatch_snapshot.dart';
import 'package:driver/src/features/dashboard/domain/repositories/dashboard_repository.dart';
import 'package:driver/src/features/dashboard/presentation/bloc/dashboard/dashboard_cubit.dart';
import 'package:driver/src/features/dashboard/presentation/bloc/dashboard/dashboard_state.dart';
import 'package:driver/src/features/profile/domain/failures/driver_documents_failure.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foundation/foundation.dart';
import 'package:mocktail/mocktail.dart';

class MockDashboardRepo extends Mock implements DashboardRepository {}

DashboardCubit _makeCubit(DashboardRepository repo) =>
    DashboardCubit(repository: repo);

void main() {
  late MockDashboardRepo repo;

  setUp(() {
    repo = MockDashboardRepo();
  });

  test('keeps the vehicle type of the signed-in driver', () async {
    when(() => repo.getDashboardStats()).thenAnswer(
      (_) async => const Err(ServerFailure('Unable to load your stats.')),
    );
    final cubit = DashboardCubit(
      repository: repo,
      readVehicleType: () async => 'baobao',
    );
    addTearDown(cubit.close);

    await cubit.loadStats();
    await pumpEventQueue();
    expect(cubit.state.vehicleType, 'baobao');

    cubit.resetForSignOut();
    expect(cubit.state.vehicleType, isNull);
  });

  group('DashboardCubit — decline selected request', () {
    const request = <String, dynamic>{
      'id': 'selected-request',
      'target_driver_id': 42,
    };
    blocTest<DashboardCubit, DashboardState>(
      'removes the request after a successful decline',
      build: () {
        when(() => repo.declineRideRequest('selected-request'))
            .thenAnswer((_) async => const Ok(null));
        return _makeCubit(repo);
      },
      seed: () => const DashboardState(activeBids: [request]),
      act: (cubit) async =>
          expect(await cubit.declineRideRequest('selected-request'), isTrue),
      expect: () => [const DashboardState()],
    );
    blocTest<DashboardCubit, DashboardState>(
      'retains the request when the decline fails',
      build: () {
        when(() => repo.declineRideRequest('selected-request'))
            .thenAnswer((_) async => const Err(ServerFailure('unavailable')));
        return _makeCubit(repo);
      },
      seed: () => const DashboardState(activeBids: [request]),
      act: (cubit) async =>
          expect(await cubit.declineRideRequest('selected-request'), isFalse),
      expect: () => [
        isA<DashboardState>()
            .having((state) => state.activeBids, 'retained request', [request])
            .having(
              (state) => state.errorMessage,
              'failure message',
              isNotNull,
            ),
      ],
    );
  });

  group('DashboardCubit — initial state', () {
    test('starts with all defaults', () async {
      final cubit = _makeCubit(repo);
      expect(cubit.state, const DashboardState());
      await cubit.close();
    });
  });

  group('DashboardCubit — resetForSignOut()', () {
    test('clears totals and ignores a load still in flight', () async {
      final releaseStats = Completer<Result<DashboardStats, Failure>>();
      var statsCalls = 0;
      when(() => repo.getDashboardStats()).thenAnswer((_) async {
        if (++statsCalls == 1) {
          return const Ok(DashboardStats(earnings: 120, completedTrips: 3));
        }
        return releaseStats.future;
      });
      final cubit = _makeCubit(repo);
      addTearDown(cubit.close);
      await cubit.loadStats();
      expect(cubit.state.earnings, 120);

      final pendingLoad = cubit.loadStats();
      cubit.resetForSignOut();
      releaseStats.complete(
        const Ok(DashboardStats(earnings: 42, completedTrips: 2)),
      );
      await pendingLoad;

      expect(cubit.state, const DashboardState());
    });
  });

  group('DashboardCubit — loadStats()', () {
    test('ignores a statistics result after the cubit closes', () async {
      final statsStarted = Completer<void>();
      final releaseStats = Completer<Result<DashboardStats, Failure>>();
      when(() => repo.getDashboardStats()).thenAnswer((_) {
        statsStarted.complete();
        return releaseStats.future;
      });

      final cubit = _makeCubit(repo);
      final states = <DashboardState>[];
      final subscription = cubit.stream.listen(states.add);
      final pendingLoad = cubit.loadStats();
      await statsStarted.future;

      await cubit.close();
      releaseStats.complete(
        const Ok(DashboardStats(earnings: 42, completedTrips: 2)),
      );
      await pendingLoad;

      expect(states, [const DashboardState(isLoadingStats: true)]);
      await subscription.cancel();
    });

    blocTest<DashboardCubit, DashboardState>(
      'emits [loading=true, loaded with values] on success',
      build: () {
        when(
          () => repo.updateOnlineStatus(
            isOnline: any(named: 'isOnline'),
            lat: any(named: 'lat'),
            lng: any(named: 'lng'),
          ),
        ).thenAnswer((_) async => const Ok(null));
        when(() => repo.getDashboardStats()).thenAnswer(
          (_) async =>
              const Ok(DashboardStats(earnings: 385.50, completedTrips: 7)),
        );
        return _makeCubit(repo);
      },
      act: (cubit) => cubit.loadStats(),
      expect: () => [
        const DashboardState(isLoadingStats: true),
        const DashboardState(
          isLoadingStats: false,
          hasLoadedStats: true,
          earnings: 385.50,
          completedTrips: 7,
        ),
      ],
      verify: (_) {
        verify(() => repo.getDashboardStats()).called(1);
      },
    );

    blocTest<DashboardCubit, DashboardState>(
      'emits [loading=true, loading=false] on repository error',
      build: () {
        when(
          () => repo.updateOnlineStatus(
            isOnline: any(named: 'isOnline'),
            lat: any(named: 'lat'),
            lng: any(named: 'lng'),
          ),
        ).thenAnswer((_) async => const Ok(null));
        when(() => repo.getDashboardStats())
            .thenAnswer((_) async => const Err(ServerFailure('network')));
        return _makeCubit(repo);
      },
      act: (cubit) => cubit.loadStats(),
      expect: () => [
        const DashboardState(isLoadingStats: true),
        const DashboardState(
          isLoadingStats: false,
          statsErrorMessage: 'Something went wrong. Try again.',
        ),
      ],
    );

    blocTest<DashboardCubit, DashboardState>(
      'keeps loaded statistics when a refresh fails',
      build: () {
        var requestCount = 0;
        when(() => repo.getDashboardStats()).thenAnswer((_) async {
          requestCount++;
          if (requestCount == 1) {
            return const Ok(
              DashboardStats(earnings: 385.50, completedTrips: 7),
            );
          }
          return const Err(ServerFailure('network'));
        });
        return _makeCubit(repo);
      },
      act: (cubit) async {
        await cubit.loadStats();
        await cubit.loadStats();
      },
      expect: () => [
        const DashboardState(isLoadingStats: true),
        const DashboardState(
          isLoadingStats: false,
          hasLoadedStats: true,
          earnings: 385.50,
          completedTrips: 7,
        ),
        const DashboardState(
          isLoadingStats: true,
          hasLoadedStats: true,
          earnings: 385.50,
          completedTrips: 7,
        ),
        const DashboardState(
          isLoadingStats: false,
          hasLoadedStats: true,
          earnings: 385.50,
          completedTrips: 7,
          statsErrorMessage: 'Something went wrong. Try again.',
        ),
      ],
      verify: (_) {
        verify(() => repo.getDashboardStats()).called(2);
      },
    );

    blocTest<DashboardCubit, DashboardState>(
      'coalesces concurrent statistics loads',
      build: () {
        when(() => repo.getDashboardStats()).thenAnswer((_) async {
          await Future<void>.delayed(const Duration(milliseconds: 10));
          return const Ok(DashboardStats(earnings: 12.50, completedTrips: 1));
        });
        return _makeCubit(repo);
      },
      act: (cubit) async {
        await Future.wait([cubit.loadStats(), cubit.loadStats()]);
      },
      expect: () => [
        const DashboardState(isLoadingStats: true),
        const DashboardState(
          isLoadingStats: false,
          hasLoadedStats: true,
          earnings: 12.50,
          completedTrips: 1,
        ),
      ],
      verify: (_) {
        verify(() => repo.getDashboardStats()).called(1);
      },
    );
  });

  group('DashboardCubit — initialize()', () {
    test(
      'restores the persisted online choice before loading statistics',
      () async {
        when(() => repo.getPersistedOnlineStatus())
            .thenAnswer((_) async => const Ok(true));
        when(() => repo.getDashboardStats()).thenAnswer(
          (_) async => const Ok(DashboardStats(earnings: 0, completedTrips: 0)),
        );

        final cubit = _makeCubit(repo);
        await cubit.initialize();

        expect(cubit.state.isOnline, isTrue);
        verify(() => repo.getPersistedOnlineStatus()).called(1);
        await cubit.close();
      },
    );

    test('restores offline status when persisted online status expired due to inactivity', () async {
      when(() => repo.getPersistedOnlineStatus())
          .thenAnswer((_) async => const Ok(false));
      when(() => repo.getDashboardStats()).thenAnswer(
        (_) async => const Ok(DashboardStats(earnings: 0, completedTrips: 0)),
      );

      final cubit = _makeCubit(repo);
      await cubit.initialize();

      expect(cubit.state.isOnline, isFalse);
      verify(() => repo.getPersistedOnlineStatus()).called(1);
      await cubit.close();
    });

    test('coalesces concurrent initialization requests', () async {
      when(() => repo.getPersistedOnlineStatus()).thenAnswer((_) async {
        await Future<void>.delayed(const Duration(milliseconds: 10));
        return const Ok(false);
      });
      when(() => repo.getDashboardStats()).thenAnswer(
        (_) async => const Ok(DashboardStats(earnings: 0, completedTrips: 0)),
      );

      final cubit = _makeCubit(repo);
      await Future.wait([cubit.initialize(), cubit.initialize()]);

      verify(() => repo.getPersistedOnlineStatus()).called(1);
      verify(() => repo.getDashboardStats()).called(1);
      await cubit.close();
    });
  });

  group('DashboardCubit — checkOnlineInactivity()', () {
    test(
      'returns false without calling repository when state is offline',
      () async {
        final cubit = _makeCubit(repo);
        expect(cubit.state.isOnline, isFalse);

        final wasExpired = await cubit.checkOnlineInactivity();

        expect(wasExpired, isFalse);
        verifyNever(() => repo.getPersistedOnlineStatus());
        await cubit.close();
      },
    );

    test(
      'emits offline and returns true when online session has expired',
      () async {
        when(() => repo.getPersistedOnlineStatus())
            .thenAnswer((_) async => const Ok(false));

        final cubit = _makeCubit(repo);
        cubit.emit(cubit.state.copyWith(isOnline: true));

        final wasExpired = await cubit.checkOnlineInactivity();

        expect(wasExpired, isTrue);
        expect(cubit.state.isOnline, isFalse);
        verify(() => repo.getPersistedOnlineStatus()).called(1);
        await cubit.close();
      },
    );

    test(
      'stays online and returns false when session is still active',
      () async {
        when(() => repo.getPersistedOnlineStatus())
            .thenAnswer((_) async => const Ok(true));

        final cubit = _makeCubit(repo);
        cubit.emit(cubit.state.copyWith(isOnline: true));

        final wasExpired = await cubit.checkOnlineInactivity();

        expect(wasExpired, isFalse);
        expect(cubit.state.isOnline, isTrue);
        verify(() => repo.getPersistedOnlineStatus()).called(1);
        await cubit.close();
      },
    );
  });

  group('DashboardCubit — recordActivity()', () {
    test('delegates to repository when online', () async {
      when(() => repo.recordActivity()).thenAnswer((_) async => const Ok(null));

      final cubit = _makeCubit(repo);
      cubit.emit(cubit.state.copyWith(isOnline: true));

      await cubit.recordActivity();

      verify(() => repo.recordActivity()).called(1);
      await cubit.close();
    });

    test('does not delegate to repository when offline', () async {
      final cubit = _makeCubit(repo);
      expect(cubit.state.isOnline, isFalse);

      await cubit.recordActivity();

      verifyNever(() => repo.recordActivity());
      await cubit.close();
    });
  });

  group('DashboardCubit — dispatch feed', () {
    test('resync bypasses the silent polling cooldown', () async {
      var requestCount = 0;
      when(() => repo.getDispatchSnapshot(includeOffers: true))
          .thenAnswer((_) async {
            requestCount++;
            if (requestCount == 1) {
              return const Err(NetworkFailure('service unavailable'));
            }
            return const Ok(
              DispatchSnapshot(
                activeRides: [
                  RideSnapshot(
                    id: 'trip-1',
                    status: 'in_transit',
                    pickupName: 'Pickup',
                    dropoffName: 'Dropoff',
                  ),
                ],
                rideOffers: [],
              ),
            );
          });
      final cubit = DashboardCubit(
        repository: repo,
        now: () => DateTime.utc(2026, 8, 28, 8),
      );

      expect(await cubit.loadDispatchSnapshot(silent: true), isFalse);
      await cubit.resyncActiveTrip();

      expect(cubit.state.activeRide?.id, 'trip-1');
      verify(() => repo.getDispatchSnapshot(includeOffers: true)).called(2);
      await cubit.close();
    });

    test(
      'cools down silent polling after the service becomes unreachable',
      () async {
        var now = DateTime.utc(2026, 8, 28, 8);
        when(() => repo.getDispatchSnapshot(includeOffers: true)).thenAnswer(
          (_) async => const Err(NetworkFailure('service unavailable')),
        );
        final cubit = DashboardCubit(repository: repo, now: () => now);

        expect(await cubit.loadDispatchSnapshot(silent: true), isFalse);
        expect(await cubit.loadDispatchSnapshot(silent: true), isFalse);
        verify(() => repo.getDispatchSnapshot(includeOffers: true)).called(1);

        now = now.add(const Duration(seconds: 16));
        expect(await cubit.loadDispatchSnapshot(silent: true), isFalse);
        verify(() => repo.getDispatchSnapshot(includeOffers: true)).called(1);
        await cubit.close();
      },
    );

    blocTest<DashboardCubit, DashboardState>(
      'keeps active bookings and offers while below capacity',
      build: () {
        when(() => repo.getDispatchSnapshot(includeOffers: true)).thenAnswer(
          (_) async => const Ok(
            DispatchSnapshot(
              activeRides: [
                RideSnapshot(
                  id: 'transit-trip',
                  status: 'in_transit',
                  pickupName: 'Pickup',
                  dropoffName: 'Dropoff',
                ),
              ],
              rideOffers: [
                {'id': 'offer-1', 'expires_at': '2099-01-01T00:00:00Z'},
              ],
            ),
          ),
        );
        return _makeCubit(repo);
      },
      act: (cubit) => cubit.loadDispatchSnapshot(),
      expect: () => [
        const DashboardState(isLoadingDispatch: true),
        const DashboardState(
          activeRides: [
            RideSnapshot(
              id: 'transit-trip',
              status: 'in_transit',
              pickupName: 'Pickup',
              dropoffName: 'Dropoff',
            ),
          ],
          activeBids: [
            {'id': 'offer-1', 'expires_at': '2099-01-01T00:00:00Z'},
          ],
        ),
      ],
    );

    test('realtime assignments preserve other bookings and offers', () async {
      when(() => repo.getDispatchSnapshot(includeOffers: true)).thenAnswer(
        (_) async => const Ok(
          DispatchSnapshot(
            rideOffers: [
              {'id': 'offer-1', 'expires_at': '2099-01-01T00:00:00Z'},
            ],
          ),
        ),
      );
      final cubit = _makeCubit(repo);
      await cubit.loadDispatchSnapshot();

      cubit.mergeActiveRide(
        const RideSnapshot(
          id: 'trip-1',
          status: 'accepted',
          pickupName: 'Pickup',
          dropoffName: 'Dropoff',
        ),
      );
      cubit.mergeActiveRide(
        const RideSnapshot(
          id: 'trip-2',
          status: 'arrived',
          pickupName: 'Pickup 2',
          dropoffName: 'Dropoff 2',
        ),
      );

      expect(cubit.state.activeRides.map((ride) => ride.id), [
        'trip-1',
        'trip-2',
      ]);
      expect(cubit.state.activeBids, hasLength(1));
      await cubit.close();
    });

    test('continues fetching offers while below capacity', () async {
      when(() => repo.getDispatchSnapshot(includeOffers: true)).thenAnswer(
        (_) async => const Ok(
          DispatchSnapshot(
            activeRides: [
              RideSnapshot(
                id: 'trip-1',
                status: 'in_transit',
                pickupName: 'Pickup',
                dropoffName: 'Dropoff',
              ),
            ],
            rideOffers: [
              {'id': 'offer-1', 'expires_at': '2099-01-01T00:00:00Z'},
            ],
          ),
        ),
      );
      final cubit = _makeCubit(repo);
      cubit.mergeActiveRide(
        const RideSnapshot(
          id: 'trip-1',
          status: 'accepted',
          pickupName: 'Pickup',
          dropoffName: 'Dropoff',
        ),
      );

      await cubit.loadDispatchSnapshot();

      verify(() => repo.getDispatchSnapshot(includeOffers: true)).called(1);
      verifyNever(() => repo.getDispatchSnapshot(includeOffers: false));
      expect(cubit.state.activeBids, hasLength(1));
      await cubit.close();
    });

    test(
      'fifth booking clears offers and completing one frees capacity',
      () async {
        final cubit = _makeCubit(repo);
        for (var i = 0; i < 5; i++) {
          cubit.mergeActiveRide(
            RideSnapshot(
              id: 'trip-$i',
              status: i == 0 ? 'in_transit' : 'accepted',
              pickupName: 'Pickup',
              dropoffName: 'Dropoff',
            ),
          );
        }
        expect(cubit.state.activeRides, hasLength(5));
        expect(cubit.state.isAtBookingCapacity, isTrue);
        expect(cubit.state.activeBids, isEmpty);
        cubit.removeActiveRide('trip-0');
        expect(cubit.state.activeRides, hasLength(4));
        expect(cubit.state.isAtBookingCapacity, isFalse);
        expect(
          cubit.state.activeRides.any((ride) => ride.id == 'trip-4'),
          isTrue,
        );
        await cubit.close();
      },
    );

    RideSnapshot rideWith(int people, {String id = 'trip'}) => RideSnapshot(
      id: id,
      status: 'accepted',
      pickupName: 'Pickup',
      dropoffName: 'Dropoff',
      passengerCount: people,
    );

    test('one group of five fills the vehicle', () async {
      final cubit = _makeCubit(repo)..mergeActiveRide(rideWith(5));
      expect(cubit.state.peopleOnBoard, 5);
      expect(cubit.state.isAtBookingCapacity, isTrue);
      await cubit.close();
    });

    const pair = {'id': 'pair', 'passenger_count': 2};
    const trio = {'id': 'trio', 'passenger_count': 3};
    blocTest<DashboardCubit, DashboardState>(
      'hides requests with more people than free seats after a new booking',
      build: () => _makeCubit(repo),
      seed: () => const DashboardState(
        isOnline: true,
        activeBids: [pair, trio],
        submittedOffers: [trio],
      ),
      act: (cubit) => cubit.mergeActiveRide(rideWith(3)),
      expect: () => [
        DashboardState(
          isOnline: true,
          activeRides: [rideWith(3)],
          activeBids: const [pair],
        ),
      ],
    );

    blocTest<DashboardCubit, DashboardState>(
      'loads only the requests that fit in the free seats',
      build: () {
        when(() => repo.getDispatchSnapshot(includeOffers: true)).thenAnswer(
          (_) async => Ok(
            DispatchSnapshot(
              activeRides: [rideWith(3)],
              rideOffers: const [pair, trio],
            ),
          ),
        );
        return _makeCubit(repo);
      },
      seed: () => const DashboardState(isOnline: true),
      act: (cubit) => cubit.loadDispatchSnapshot(silent: true),
      expect: () => [
        DashboardState(
          isOnline: true,
          activeRides: [rideWith(3)],
          activeBids: const [pair],
        ),
      ],
    );

    const retainedBid = {'id': 'pending-bid'};
    const restoredTrip = RideSnapshot(
      id: 'restored-trip',
      status: 'accepted',
      pickupName: 'Pickup',
      dropoffName: 'Dropoff',
    );
    blocTest<DashboardCubit, DashboardState>(
      'restores an active trip without clearing offers when the offer refresh failed',
      build: () {
        when(() => repo.getDispatchSnapshot(includeOffers: true)).thenAnswer(
          (_) async => const Ok(
            DispatchSnapshot(activeRides: [restoredTrip], rideOffers: null),
          ),
        );
        return _makeCubit(repo);
      },
      seed: () =>
          const DashboardState(isOnline: true, activeBids: [retainedBid]),
      act: (cubit) => cubit.loadDispatchSnapshot(silent: true),
      expect: () => const [
        DashboardState(
          isOnline: true,
          activeBids: [retainedBid],
          activeRides: [restoredTrip],
        ),
      ],
    );

    test('refreshes offers after a realtime match invalidates the dispatch snapshot', () async {
      final response = Completer<Result<DispatchSnapshot, Failure>>();
      const matchedRide = RideSnapshot(
        id: 'matched-trip',
        status: 'accepted',
        pickupName: 'Pickup',
        dropoffName: 'Dropoff',
      );
      const freshOffer = {'id': 'fresh-offer'};
      var requests = 0;
      when(() => repo.getDispatchSnapshot(includeOffers: true)).thenAnswer(
        (_) async => ++requests == 1
            ? response.future
            : const Ok(
                DispatchSnapshot(
                  activeRides: [matchedRide],
                  rideOffers: [freshOffer],
                ),
              ),
      );
      final cubit = _makeCubit(repo);
      addTearDown(cubit.close);
      final pendingSnapshot = cubit.loadDispatchSnapshot();

      cubit.mergeActiveRide(matchedRide);
      response.complete(
        const Ok(
          DispatchSnapshot(
            rideOffers: [
              {'id': 'stale-offer'},
            ],
          ),
        ),
      );
      await pendingSnapshot;

      expect(cubit.state.activeRide, matchedRide);
      expect(cubit.state.activeBids, [freshOffer]);
      expect(requests, 2);
    });

    test(
      'a request that arrives during a refresh is loaded after it',
      () async {
        final firstResponse = Completer<Result<DispatchSnapshot, Failure>>();
        const newOffer = {'id': 'new-offer'};
        var requests = 0;
        when(() => repo.getDispatchSnapshot(includeOffers: true)).thenAnswer(
          (_) async => ++requests == 1
              ? firstResponse.future
              : const Ok(DispatchSnapshot(rideOffers: [newOffer])),
        );
        final cubit = _makeCubit(repo);
        addTearDown(cubit.close);
        final refresh = cubit.loadDispatchSnapshot(silent: true);

        expect(await cubit.loadDispatchSnapshot(silent: true), isFalse);
        expect(
          await cubit.loadDispatchSnapshot(silent: true, force: true),
          isFalse,
        );
        firstResponse.complete(const Ok(DispatchSnapshot(rideOffers: [])));
        await refresh;
        await pumpEventQueue();

        expect(cubit.state.activeBids, [newOffer]);
        expect(requests, 2);
      },
    );

    test('clears the matched session from submitted offers when realtime ride is matched', () async {
      final now = DateTime.utc(2026, 10, 12, 10);
      final expiresAt = now.add(const Duration(seconds: 90)).toIso8601String();
      when(() => repo.getDispatchSnapshot(includeOffers: true)).thenAnswer(
        (_) async => Ok(
          DispatchSnapshot(
            rideOffers: [
              {
                'id': 'session-1',
                'offered_fare': 25000,
                'expires_at': expiresAt,
              },
              {
                'id': 'session-2',
                'offered_fare': 30000,
                'expires_at': expiresAt,
              },
            ],
          ),
        ),
      );
      when(() => repo.submitRideOffer(sessionId: 'session-1', farePesos: 250))
          .thenAnswer((_) async => const Ok(null));
      final cubit = DashboardCubit(repository: repo, now: () => now);

      await cubit.loadDispatchSnapshot();
      expect(
        await cubit.submitRideOffer(sessionId: 'session-1', farePesos: 250),
        isTrue,
      );
      expect(cubit.state.submittedOffers, hasLength(1));

      cubit.mergeActiveRide(
        const RideSnapshot(
          id: 'ride-1',
          status: 'accepted',
          pickupName: 'Pickup',
          dropoffName: 'Dropoff',
        ),
        sessionId: 'session-1',
      );

      expect(cubit.state.submittedOffers, isEmpty);
      expect(cubit.state.activeBids.map((bid) => bid['id']), ['session-2']);

      await cubit.loadDispatchSnapshot();
      expect(cubit.state.submittedOffers, isEmpty);
      expect(cubit.state.activeBids.map((bid) => bid['id']), ['session-2']);
      await cubit.close();
    });

    test(
      'does not restore a ride removed while a snapshot is pending',
      () async {
        final response = Completer<Result<DispatchSnapshot, Failure>>();
        when(() => repo.getDispatchSnapshot(includeOffers: false))
            .thenAnswer((_) => response.future);
        final cubit = _makeCubit(repo);
        const activeRide = RideSnapshot(
          id: 'finished-trip',
          status: 'in_transit',
          pickupName: 'Pickup',
          dropoffName: 'Dropoff',
        );
        cubit.mergeActiveRide(activeRide);
        final pendingSnapshot = cubit.loadDispatchSnapshot();

        cubit.removeActiveRide(activeRide.id);
        response.complete(
          const Ok(DispatchSnapshot(activeRides: [activeRide], rideOffers: [])),
        );
        await pendingSnapshot;

        expect(cubit.state.activeRide, isNull);
        expect(cubit.state.activeBids, isEmpty);
        await cubit.close();
      },
    );

    test(
      'ignores a terminal ride in later realtime and snapshot updates',
      () async {
        const finishedRide = RideSnapshot(
          id: 'finished-trip',
          status: 'in_transit',
          pickupName: 'Pickup',
          dropoffName: 'Dropoff',
        );
        when(() => repo.getDispatchSnapshot(includeOffers: true)).thenAnswer(
          (_) async => const Ok(
            DispatchSnapshot(activeRides: [finishedRide], rideOffers: []),
          ),
        );
        final cubit = _makeCubit(repo);
        cubit.mergeActiveRide(finishedRide);

        cubit.removeActiveRide(finishedRide.id);
        cubit.mergeActiveRide(finishedRide);
        await cubit.loadDispatchSnapshot();

        expect(cubit.state.activeRide, isNull);
        await cubit.close();
      },
    );

    test('removes only the matching active ride', () async {
      final cubit = _makeCubit(repo);
      cubit.mergeActiveRide(
        const RideSnapshot(
          id: 'trip-1',
          status: 'accepted',
          pickupName: 'Pickup',
          dropoffName: 'Dropoff',
        ),
      );

      cubit.removeActiveRide('stale-trip');
      expect(cubit.state.activeRide?.id, 'trip-1');

      cubit.removeActiveRide('trip-1');

      expect(cubit.state.activeRide, isNull);
      expect(cubit.state.activeBids, isEmpty);
      await cubit.close();
    });

    test(
      'keeps submitted offers pending and ignores stale snapshots',
      () async {
        final now = DateTime.utc(2026, 10, 12, 10);
        final expiresAt = now
            .add(const Duration(seconds: 90))
            .toIso8601String();
        var snapshot = DispatchSnapshot(
          rideOffers: [
            {'id': 'session-1', 'offered_fare': 25000, 'expires_at': expiresAt},
          ],
        );
        final staleResponse = Completer<Result<DispatchSnapshot, Failure>>();
        final staleRequestStarted = Completer<void>();
        var snapshotRequestCount = 0;
        when(() => repo.getDispatchSnapshot(includeOffers: true))
            .thenAnswer((_) {
              snapshotRequestCount++;
              if (snapshotRequestCount == 2) {
                staleRequestStarted.complete();
                return staleResponse.future;
              }
              return Future.value(Ok(snapshot));
            });
        when(() => repo.submitRideOffer(sessionId: 'session-1', farePesos: 250))
            .thenAnswer((_) async => const Ok(null));
        final cubit = DashboardCubit(repository: repo, now: () => now);

        await cubit.loadDispatchSnapshot();
        expect(cubit.state.activeBids, hasLength(1));

        final staleLoad = cubit.loadDispatchSnapshot();
        await staleRequestStarted.future;
        expect(
          await cubit.submitRideOffer(sessionId: 'session-1', farePesos: 250),
          isTrue,
        );
        expect(cubit.state.activeBids, isEmpty);
        expect(
          cubit.state.submittedOffers.single['local_offer_submitted'],
          isTrue,
        );
        staleResponse.complete(
          Ok(
            DispatchSnapshot(
              rideOffers: [
                {
                  'id': 'session-1',
                  'offered_fare': 25000,
                  'expires_at': expiresAt,
                },
              ],
            ),
          ),
        );
        await staleLoad;
        expect(cubit.state.submittedOffers, hasLength(1));
        expect(cubit.state.activeBids, isEmpty);

        snapshot = DispatchSnapshot(
          rideOffers: [
            {
              'id': 'session-1',
              'offered_fare': 25000,
              'expires_at': expiresAt,
              'offers': [
                {'status': 'pending', 'proposed_fare': 25000},
              ],
            },
          ],
        );
        await cubit.loadDispatchSnapshot();
        expect(cubit.state.submittedOffers, hasLength(1));
        expect(cubit.state.activeBids, isEmpty);

        expect(cubit.resolveSubmittedOffer('session-1'), isTrue);
        expect(cubit.state.submittedOffers, isEmpty);

        await cubit.loadDispatchSnapshot();
        expect(cubit.state.submittedOffers, isEmpty);
        expect(cubit.state.activeBids, isEmpty);
        await cubit.close();
      },
    );

    test('reports when a submitted offer expires', () async {
      var now = DateTime.utc(2026, 10, 12, 10);
      final expiresAt = now.add(const Duration(seconds: 30));
      when(() => repo.getDispatchSnapshot(includeOffers: true)).thenAnswer(
        (_) async => Ok(
          DispatchSnapshot(
            rideOffers: [
              {
                'id': 'session-2',
                'expires_at': expiresAt.toIso8601String(),
                'offers': [
                  {'status': 'pending', 'proposed_fare': 20000},
                ],
              },
            ],
          ),
        ),
      );
      final cubit = DashboardCubit(repository: repo, now: () => now);

      await cubit.loadDispatchSnapshot();
      expect(cubit.state.submittedOffers, hasLength(1));

      now = expiresAt.add(const Duration(seconds: 1));
      expect(cubit.removeExpiredRideOffers(), isTrue);
      expect(cubit.state.submittedOffers, isEmpty);
      expect(cubit.removeExpiredRideOffers(), isFalse);
      await cubit.close();
    });
  });

  group('DashboardCubit — toggleOnline()', () {
    const lat = 7.828282;
    const lng = 123.434343;

    blocTest<DashboardCubit, DashboardState>(
      'going online emits the confirmed online state',
      build: () {
        when(
          () => repo.updateOnlineStatus(
            isOnline: any(named: 'isOnline'),
            lat: any(named: 'lat'),
            lng: any(named: 'lng'),
          ),
        ).thenAnswer((_) async => const Ok(null));
        return _makeCubit(repo);
      },
      act: (cubit) => cubit.toggleOnline(lat: lat, lng: lng),
      expect: () => [const DashboardState(isOnline: true)],
    );

    blocTest<DashboardCubit, DashboardState>(
      'going offline clears online flag and surge cells',
      build: () {
        when(
          () => repo.updateOnlineStatus(
            isOnline: any(named: 'isOnline'),
            lat: any(named: 'lat'),
            lng: any(named: 'lng'),
          ),
        ).thenAnswer((_) async => const Ok(null));
        return _makeCubit(repo);
      },
      seed: () => const DashboardState(isOnline: true),
      act: (cubit) => cubit.toggleOnline(lat: lat, lng: lng),
      expect: () => [const DashboardState(isOnline: false)],
    );

    blocTest<DashboardCubit, DashboardState>(
      'honors the switch value instead of inferring it from stale state',
      build: () {
        when(() => repo.updateOnlineStatus(isOnline: false, lat: lat, lng: lng))
            .thenAnswer((_) async => const Ok(null));
        return _makeCubit(repo);
      },
      act: (cubit) =>
          cubit.toggleOnline(requestedOnline: false, lat: lat, lng: lng),
      expect: () => [const DashboardState(isOnline: false)],
      verify: (_) {
        verify(
          () => repo.updateOnlineStatus(isOnline: false, lat: lat, lng: lng),
        ).called(1);
      },
    );

    blocTest<DashboardCubit, DashboardState>(
      'failed online transition keeps the rendered driver offline',
      build: () {
        when(() => repo.updateOnlineStatus(isOnline: true, lat: lat, lng: lng))
            .thenAnswer(
              (_) async => const Err(NetworkFailure('location unavailable')),
            );
        return _makeCubit(repo);
      },
      act: (cubit) => cubit.toggleOnline(lat: lat, lng: lng),
      expect: () => [
        const DashboardState(
          errorMessage: 'Check your internet and try again.',
        ),
      ],
    );

    blocTest<DashboardCubit, DashboardState>(
      'stays online without losing pending offers when the server rejects going offline',
      build: () {
        when(() => repo.updateOnlineStatus(isOnline: false, lat: lat, lng: lng))
            .thenAnswer(
              (_) async => const Err(NetworkFailure('offline update failed')),
            );
        return _makeCubit(repo);
      },
      seed: () => const DashboardState(
        isOnline: true,
        activeBids: [
          {'id': 'bid-1'},
        ],
      ),
      act: (cubit) =>
          cubit.toggleOnline(requestedOnline: false, lat: lat, lng: lng),
      expect: () => [
        const DashboardState(
          isOnline: true,
          activeBids: [
            {'id': 'bid-1'},
          ],
          errorMessage: 'Check your internet and try again.',
        ),
      ],
    );

    blocTest<DashboardCubit, DashboardState>(
      'forces the driver offline when location access is lost',
      build: () {
        when(
          () => repo.updateOnlineStatus(
            isOnline: false,
            lat: lat,
            lng: lng,
            forceLocalOffline: true,
          ),
        ).thenAnswer((_) async => const Ok(null));
        return _makeCubit(repo);
      },
      seed: () => const DashboardState(isOnline: true),
      act: (cubit) => cubit.forceOffline(lat: lat, lng: lng),
      expect: () => [const DashboardState(isOnline: false)],
    );

    blocTest<DashboardCubit, DashboardState>(
      'failed presence refresh preserves the driver online preference',
      build: () {
        when(() => repo.updateOnlineStatus(isOnline: true, lat: lat, lng: lng))
            .thenAnswer(
              (_) async => const Err(NetworkFailure('presence unavailable')),
            );
        return _makeCubit(repo);
      },
      seed: () => const DashboardState(isOnline: true),
      act: (cubit) => cubit.refreshOnlinePresence(lat: lat, lng: lng),
      expect: () => <DashboardState>[],
    );

    blocTest<DashboardCubit, DashboardState>(
      'reconciles a rejected online lease to offline',
      build: () {
        when(() => repo.updateOnlineStatus(isOnline: true, lat: lat, lng: lng))
            .thenAnswer(
              (_) async => const Err(
                ServerFailure.withStatusCode('availability restricted', 403),
              ),
            );
        when(
          () => repo.updateOnlineStatus(
            isOnline: false,
            lat: lat,
            lng: lng,
            forceLocalOffline: true,
          ),
        ).thenAnswer((_) async => const Ok(null));
        return _makeCubit(repo);
      },
      seed: () => const DashboardState(isOnline: true),
      act: (cubit) => cubit.refreshOnlinePresence(lat: lat, lng: lng),
      expect: () => [
        const DashboardState(
          errorMessage: 'This is not available for your account.',
        ),
      ],
      verify: (_) {
        verify(
          () => repo.updateOnlineStatus(
            isOnline: false,
            lat: lat,
            lng: lng,
            forceLocalOffline: true,
          ),
        ).called(1);
      },
    );

    blocTest<DashboardCubit, DashboardState>(
      'goes offline when the documents are no longer complete',
      build: () {
        when(() => repo.updateOnlineStatus(isOnline: true, lat: lat, lng: lng))
            .thenAnswer(
              (_) async => const Err(DriverDocumentsFailure.documentsRequired),
            );
        when(
          () => repo.updateOnlineStatus(
            isOnline: false,
            lat: lat,
            lng: lng,
            forceLocalOffline: true,
          ),
        ).thenAnswer((_) async => const Ok(null));
        return _makeCubit(repo);
      },
      seed: () => const DashboardState(isOnline: true),
      act: (cubit) => cubit.refreshOnlinePresence(lat: lat, lng: lng),
      expect: () => [const DashboardState()],
    );

    blocTest<DashboardCubit, DashboardState>(
      'forces offline even when offline reconciliation request fails',
      build: () {
        when(() => repo.updateOnlineStatus(isOnline: true, lat: lat, lng: lng))
            .thenAnswer(
              (_) async => const Err(
                ServerFailure.withStatusCode('availability restricted', 403),
              ),
            );
        when(
          () => repo.updateOnlineStatus(
            isOnline: false,
            lat: lat,
            lng: lng,
            forceLocalOffline: true,
          ),
        ).thenAnswer(
          (_) async => const Err(ServerFailure('offline sync failed')),
        );
        return _makeCubit(repo);
      },
      seed: () => const DashboardState(isOnline: true),
      act: (cubit) => cubit.refreshOnlinePresence(lat: lat, lng: lng),
      expect: () => [
        const DashboardState(
          errorMessage: 'This is not available for your account.',
        ),
      ],
      verify: (_) {
        verify(
          () => repo.updateOnlineStatus(
            isOnline: false,
            lat: lat,
            lng: lng,
            forceLocalOffline: true,
          ),
        ).called(1);
      },
    );

    test(
      'forceOffline reconciles the server even from local offline state',
      () async {
        when(
          () => repo.updateOnlineStatus(
            isOnline: false,
            lat: lat,
            lng: lng,
            forceLocalOffline: true,
          ),
        ).thenAnswer((_) async => const Ok(null));
        final cubit = _makeCubit(repo);

        await cubit.forceOffline(lat: lat, lng: lng);

        verify(
          () => repo.updateOnlineStatus(
            isOnline: false,
            lat: lat,
            lng: lng,
            forceLocalOffline: true,
          ),
        ).called(1);
        await cubit.close();
      },
    );
  });

  group('DashboardCubit — requests the driver turned down', () {
    const broadcast = <String, dynamic>{
      'id': 'broadcast-1',
      'expires_at': '2099-01-01T00:00:00Z',
    };

    void stubOpenBroadcast() {
      when(() => repo.getDispatchSnapshot(includeOffers: true)).thenAnswer(
        (_) async => const Ok(DispatchSnapshot(rideOffers: [broadcast])),
      );
    }

    test('a declined broadcast stays hidden on later refreshes', () async {
      stubOpenBroadcast();
      final cubit = _makeCubit(repo);
      addTearDown(cubit.close);
      await cubit.loadDispatchSnapshot();
      expect(cubit.state.activeBids, [broadcast]);

      cubit.dismissRideRequest('broadcast-1');
      await cubit.loadDispatchSnapshot(silent: true);
      await cubit.loadDispatchSnapshot(silent: true);

      expect(cubit.state.activeBids, isEmpty);
    });

    test('a declined broadcast stays hidden after going offline', () async {
      stubOpenBroadcast();
      final cubit = _makeCubit(repo);
      addTearDown(cubit.close);
      await cubit.loadDispatchSnapshot();

      cubit
        ..dismissRideRequest('broadcast-1')
        ..clearActiveBids();
      await cubit.loadDispatchSnapshot(silent: true);

      expect(cubit.state.activeBids, isEmpty);
    });

    test('withdrawing an offer removes it and keeps it hidden', () async {
      stubOpenBroadcast();
      when(() => repo.withdrawRideOffer('broadcast-1'))
          .thenAnswer((_) async => const Ok(null));
      final cubit = _makeCubit(repo);
      addTearDown(cubit.close);
      await cubit.loadDispatchSnapshot();
      cubit.markOfferSubmitted('broadcast-1');
      expect(cubit.state.submittedOffers, hasLength(1));

      expect(await cubit.withdrawRideOffer('broadcast-1'), isTrue);
      await cubit.loadDispatchSnapshot(silent: true);

      expect(cubit.state.submittedOffers, isEmpty);
      expect(cubit.state.activeBids, isEmpty);
    });

    test('a failed withdrawal keeps the offer and reports why', () async {
      when(() => repo.withdrawRideOffer('broadcast-1')).thenAnswer(
        (_) async => const Err(ServerFailure('Offer already confirmed.')),
      );
      final cubit = _makeCubit(repo);
      addTearDown(cubit.close);
      cubit.emit(
        const DashboardState(
          submittedOffers: [
            {...broadcast, 'local_offer_submitted': true},
          ],
        ),
      );

      expect(await cubit.withdrawRideOffer('broadcast-1'), isFalse);

      expect(cubit.state.submittedOffers, hasLength(1));
      expect(cubit.state.errorMessage, isNotNull);
    });
  });
}
