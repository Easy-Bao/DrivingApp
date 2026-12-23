import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foundation/foundation.dart';
import 'package:mocktail/mocktail.dart';
import 'package:passenger/src/core/session/session_store.dart';
import 'package:passenger/src/core/telemetry/background_telemetry.dart';
import 'package:passenger/src/features/active_ride/active_ride.dart';
import 'package:passenger/src/features/active_ride/domain/repositories/track_repository.dart';
import 'package:passenger/src/features/active_ride/presentation/bloc/track_driver_cubit.dart';
import 'package:passenger/src/features/active_ride/presentation/bloc/track_driver_state.dart';

class MockTrackRepo extends Mock implements TrackRepository {}

class MockSecureSessionService extends Mock implements SessionStore {}

class MockBackgroundTelemetry extends Mock implements BackgroundTelemetry {}

TrackDriverCubit _makeCubit(TrackRepository repo, SessionStore session) =>
    TrackDriverCubit(
      repository: repo,
      sessionService: session,
      lifecycleCoordinator: AppLifecycleCoordinator(),
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late MockTrackRepo repo;
  late MockSecureSessionService session;

  setUp(() {
    repo = MockTrackRepo();
    session = MockSecureSessionService();
    registerFallbackValue(RideStatus.unknown);
    when(() => session.saveActiveRideId(any())).thenAnswer((_) async {});
    when(() => session.readActiveRideId()).thenAnswer((_) async => null);
    when(() => session.clearSession()).thenAnswer((_) async {});
  });

  group('TrackDriverCubit — initial state', () {
    test('starts with TrackDriverInitial', () async {
      final cubit = _makeCubit(repo, session);
      expect(cubit.state, isA<TrackDriverInitial>());
      await cubit.close();
    });
  });

  group('TrackDriverCubit — cancelTripRequest()', () {
    blocTest<TrackDriverCubit, TrackDriverState>(
      'emits TrackDriverCanceled when no active ride is stored',
      build: () => _makeCubit(repo, session),
      act: (cubit) => cubit.cancelTripRequest(),
      expect: () => [isA<TrackDriverCanceled>()],
    );

    blocTest<TrackDriverCubit, TrackDriverState>(
      'cancels active ride via repo when a stored rideId exists',
      build: () {
        when(() => session.readActiveRideId())
            .thenAnswer((_) async => 'ride-42');
        when(
          () => repo.cancelRide(
            rideId: any(named: 'rideId'),
            reason: any(named: 'reason'),
            details: any(named: 'details'),
          ),
        ).thenAnswer((_) async => const Ok(null));
        return _makeCubit(repo, session);
      },
      act: (cubit) => cubit.cancelTripRequest(),
      expect: () => [isA<TrackDriverCanceled>()],
      verify: (_) {
        verify(
          () => repo.cancelRide(
            rideId: 'ride-42',
            reason: 'passenger_changed_mind',
            details: '',
          ),
        ).called(1);
      },
    );

    test(
      'keeps the current ride state when cancellation is rejected',
      () async {
        when(() => session.readActiveRideId())
            .thenAnswer((_) async => 'ride-42');
        when(
          () => repo.cancelRide(
            rideId: any(named: 'rideId'),
            reason: any(named: 'reason'),
            details: any(named: 'details'),
          ),
        ).thenAnswer((_) async => const Err(NetworkFailure('cancel rejected')));
        final cubit = _makeCubit(repo, session);

        expect(await cubit.cancelTripRequest(), isFalse);
        expect(cubit.state, isA<TrackDriverInitial>());
        verify(
          () => repo.cancelRide(
            rideId: 'ride-42',
            reason: 'passenger_changed_mind',
            details: '',
          ),
        ).called(1);
        await cubit.close();
      },
    );

    test('preserves active polling after cancelTripRequest fails', () async {
      var pollCount = 0;
      when(
        () => repo.getDriverRoute(
          startLat: any(named: 'startLat'),
          startLng: any(named: 'startLng'),
          endLat: any(named: 'endLat'),
          endLng: any(named: 'endLng'),
        ),
      ).thenAnswer(
        (_) async => (
          points: const [
            [120.9842, 14.5995],
            [120.9942, 14.6095],
          ],
          durationSeconds: 300,
        ),
      );
      when(() => repo.getRideStatusUpdate('ride-42')).thenAnswer((_) async {
        return const Ok(
          RideUpdate(
            status: RideStatus.accepted,
            driverName: 'Juan',
            vehiclePlate: 'ABC-123',
            vehicleType: 'Sedan',
          ),
        );
      });
      when(() => repo.fetchDriverLocation('ride-42')).thenAnswer((_) async {
        pollCount += 1;
        return Ok(
          DriverLocation(
            latitude: 14.5995 + pollCount * 0.001,
            longitude: 120.9842 + pollCount * 0.001,
          ),
        );
      });
      when(() => session.readActiveRideId()).thenAnswer((_) async => 'ride-42');
      when(
        () => repo.cancelRide(
          rideId: any(named: 'rideId'),
          reason: any(named: 'reason'),
          details: any(named: 'details'),
        ),
      ).thenAnswer((_) async => const Err(NetworkFailure('cancel rejected')));

      final cubit = _makeCubit(repo, session);
      await cubit.startTracking(
        rideId: 'ride-42',
        driverId: 'driver-1',
        startLat: 14.5995,
        startLng: 120.9842,
        endLat: 14.6045,
        endLng: 120.9892,
        destinationLat: 14.6095,
        destinationLng: 120.9942,
        driverName: 'Juan',
        vehiclePlate: 'ABC-123',
        vehicleType: 'Sedan',
      );

      expect(cubit.state, isA<TrackDriverInProgress>());
      expect(await cubit.cancelTripRequest(), isFalse);
      expect(cubit.state, isA<TrackDriverInProgress>());

      await cubit.resyncActiveTrip();

      verify(() => repo.getRideStatusUpdate('ride-42'))
          .called(greaterThanOrEqualTo(2));
      verify(() => repo.fetchDriverLocation('ride-42'))
          .called(greaterThanOrEqualTo(2));
      final inProgress = cubit.state as TrackDriverInProgress;
      expect(inProgress.driverLat, closeTo(14.5995 + pollCount * 0.001, 1e-6));
      await cubit.close();
    });
  });

  group('TrackDriverCubit — emergencyStop()', () {
    blocTest<TrackDriverCubit, TrackDriverState>(
      'emits a safety terminal state after the server confirms the stop',
      build: () {
        when(() => session.readActiveRideId())
            .thenAnswer((_) async => 'ride-42');
        when(
          () => repo.emergencyStop(
            rideId: any(named: 'rideId'),
            reason: any(named: 'reason'),
            details: any(named: 'details'),
          ),
        ).thenAnswer((_) async => const Ok(null));
        return _makeCubit(repo, session);
      },
      act: (cubit) => cubit.emergencyStop(
        reason: 'accident',
        details: 'Vehicle collision at pickup.',
      ),
      expect: () => [isA<TrackDriverEmergencyStopped>()],
      verify: (_) {
        verify(
          () => repo.emergencyStop(
            rideId: 'ride-42',
            reason: 'accident',
            details: 'Vehicle collision at pickup.',
          ),
        ).called(1);
        verify(() => session.saveActiveRideId('')).called(1);
      },
    );

    test('keeps the active ride when the safety stop is rejected', () async {
      when(() => session.readActiveRideId()).thenAnswer((_) async => 'ride-42');
      when(
        () => repo.emergencyStop(
          rideId: any(named: 'rideId'),
          reason: any(named: 'reason'),
          details: any(named: 'details'),
        ),
      ).thenAnswer((_) async => const Err(NetworkFailure('stop rejected')));
      final cubit = _makeCubit(repo, session);

      expect(
        await cubit.emergencyStopRequest(reason: 'medical_emergency'),
        isFalse,
      );
      expect(cubit.state, isA<TrackDriverInitial>());
      verifyNever(() => session.saveActiveRideId(''));
      await cubit.close();
    });
  });

  group('TrackDriverCubit — live updates', () {
    void stubRide() {
      when(
        () => repo.getDriverRoute(
          startLat: any(named: 'startLat'),
          startLng: any(named: 'startLng'),
          endLat: any(named: 'endLat'),
          endLng: any(named: 'endLng'),
        ),
      ).thenAnswer((_) async => null);
      when(() => repo.getRideStatusUpdate('ride-1')).thenAnswer(
        (_) async => const Ok(
          RideUpdate(
            status: RideStatus.accepted,
            driverId: 'drv-1',
            driverName: 'Driver',
            vehiclePlate: 'ABC-123',
            vehicleType: 'Sedan',
          ),
        ),
      );
      when(() => session.readActiveRideId()).thenAnswer((_) async => 'ride-1');
    }

    Future<void> start(TrackDriverCubit cubit) => cubit.startTracking(
      startLat: 7.828,
      startLng: 123.434,
      endLat: 7.830,
      endLng: 123.436,
      rideId: 'ride-1',
      driverId: 'drv-1',
      driverName: 'Driver',
      vehiclePlate: 'ABC-123',
      vehicleType: 'Sedan',
    );

    test('asks for ride status and driver location at the same time', () async {
      stubRide();
      final location = Completer<Result<DriverLocation, Failure>>();
      when(() => repo.fetchDriverLocation('ride-1'))
          .thenAnswer((_) => location.future);
      final cubit = _makeCubit(repo, session);
      addTearDown(cubit.close);

      final starting = start(cubit);
      await pumpEventQueue();
      verify(() => repo.getRideStatusUpdate('ride-1')).called(1);
      verify(() => repo.fetchDriverLocation('ride-1')).called(1);

      location.complete(
        const Ok(DriverLocation(latitude: 7.828, longitude: 123.434)),
      );
      await starting;
      expect(cubit.state, isA<TrackDriverInProgress>());
    });

    test('moves the driver from a pushed position without asking', () async {
      stubRide();
      when(() => repo.fetchDriverLocation('ride-1')).thenAnswer(
        (_) async => Ok(
          DriverLocation(
            latitude: 7.828,
            longitude: 123.434,
            observedAt: DateTime.utc(2026, 1, 1, 8),
          ),
        ),
      );
      final cubit = _makeCubit(repo, session);
      addTearDown(cubit.close);
      await start(cubit);

      await cubit.applyRealtimeDriverLocation(
        rideId: 'ride-1',
        location: DriverLocation(
          latitude: 7.829,
          longitude: 123.435,
          observedAt: DateTime.utc(2026, 1, 1, 8, 0, 4),
        ),
      );
      final moved = cubit.state as TrackDriverInProgress;
      expect(moved.driverLat, 7.829);

      await cubit.applyRealtimeDriverLocation(
        rideId: 'ride-1',
        location: DriverLocation(
          latitude: 1,
          longitude: 1,
          observedAt: DateTime.utc(2026, 1, 1, 7),
        ),
      );
      await cubit.applyRealtimeDriverLocation(
        rideId: 'ride-2',
        location: const DriverLocation(latitude: 2, longitude: 2),
      );

      expect((cubit.state as TrackDriverInProgress).driverLat, 7.829);
      verify(() => repo.fetchDriverLocation('ride-1')).called(1);
    });

    test('a status change during a route lookup is applied after it', () async {
      stubRide();
      when(() => repo.fetchDriverLocation('ride-1')).thenAnswer(
        (_) async =>
            const Ok(DriverLocation(latitude: 7.828, longitude: 123.434)),
      );
      final cubit = _makeCubit(repo, session);
      addTearDown(cubit.close);

      final location = Completer<Result<DriverLocation, Failure>>();
      when(() => repo.fetchDriverLocation('ride-1'))
          .thenAnswer((_) => location.future);
      final starting = start(cubit);
      await pumpEventQueue();

      when(() => repo.getRideStatusUpdate('ride-1')).thenAnswer(
        (_) async => const Ok(
          RideUpdate(
            status: RideStatus.arrived,
            driverName: 'Driver',
            vehiclePlate: 'ABC-123',
            vehicleType: 'Sedan',
          ),
        ),
      );
      await cubit.onRealtimeRideStatusChanged('ride-1');
      location.complete(
        const Ok(DriverLocation(latitude: 7.828, longitude: 123.434)),
      );
      await starting;

      expect((cubit.state as TrackDriverInProgress).status, RideStatus.arrived);
    });

    test('reads a pushed driver position', () {
      final location = driverLocationFromRealtimePayload({
        'location': {
          'driver_id': 'drv-1',
          'latitude': 7.5,
          'longitude': 123.25,
          'observed_at': '2026-01-01T08:00:00Z',
        },
      });
      expect(location?.latitude, 7.5);
      expect(location?.observedAt, DateTime.utc(2026, 1, 1, 8));
      expect(
        driverLocationFromRealtimePayload({
          'location': {'latitude': 95, 'longitude': 0},
        }),
        isNull,
      );
      expect(driverLocationFromRealtimePayload(const {}), isNull);
    });
  });

  group('TrackDriverCubit — startTracking()', () {
    test(
      'reuses the active synchronization path for a realtime resync',
      () async {
        when(
          () => repo.getDriverRoute(
            startLat: any(named: 'startLat'),
            startLng: any(named: 'startLng'),
            endLat: any(named: 'endLat'),
            endLng: any(named: 'endLng'),
          ),
        ).thenAnswer((_) async => null);
        when(() => repo.getRideStatusUpdate('ride-1')).thenAnswer(
          (_) async => const Ok(
            RideUpdate(
              status: RideStatus.accepted,
              driverId: 'drv-1',
              driverName: 'Driver',
              vehiclePlate: 'ABC-123',
              vehicleType: 'Sedan',
            ),
          ),
        );
        when(() => repo.fetchDriverLocation('ride-1')).thenAnswer(
          (_) async =>
              const Ok(DriverLocation(latitude: 7.828, longitude: 123.434)),
        );
        when(() => session.readActiveRideId())
            .thenAnswer((_) async => 'ride-1');
        final cubit = _makeCubit(repo, session);

        await cubit.startTracking(
          startLat: 7.828,
          startLng: 123.434,
          endLat: 7.830,
          endLng: 123.436,
          rideId: 'ride-1',
          driverId: 'drv-1',
          driverName: 'Driver',
          vehiclePlate: 'ABC-123',
          vehicleType: 'Sedan',
        );
        await cubit.resyncActiveTrip();

        verify(() => repo.getRideStatusUpdate('ride-1')).called(2);
        await cubit.close();
      },
    );

    test('stops periodic reconciliation when the cubit closes', () async {
      final lifecycleCoordinator = AppLifecycleCoordinator();
      final cubit = TrackDriverCubit(
        repository: repo,
        sessionService: session,
        lifecycleCoordinator: lifecycleCoordinator,
        pollInterval: const Duration(milliseconds: 20),
      );
      var cubitClosed = false;
      addTearDown(() async {
        if (!cubitClosed) await cubit.close();
        await lifecycleCoordinator.dispose();
      });

      when(() => repo.getRideStatusUpdate('ride-1')).thenAnswer(
        (_) async => const Ok(
          RideUpdate(
            status: RideStatus.accepted,
            driverId: 'drv-1',
            driverName: 'Driver',
            vehiclePlate: 'ABC-123',
            vehicleType: 'Sedan',
          ),
        ),
      );
      when(() => repo.fetchDriverLocation('ride-1')).thenAnswer(
        (_) async =>
            const Ok(DriverLocation(latitude: 7.828, longitude: 123.434)),
      );
      when(
        () => repo.getDriverRoute(
          startLat: any(named: 'startLat'),
          startLng: any(named: 'startLng'),
          endLat: any(named: 'endLat'),
          endLng: any(named: 'endLng'),
        ),
      ).thenAnswer((_) async => null);
      when(() => session.readActiveRideId()).thenAnswer((_) async => 'ride-1');

      await cubit.startTracking(
        startLat: 7.828,
        startLng: 123.434,
        endLat: 7.830,
        endLng: 123.436,
        rideId: 'ride-1',
        driverId: 'drv-1',
        driverName: 'Driver',
        vehiclePlate: 'ABC-123',
        vehicleType: 'Sedan',
      );
      await cubit.close();
      cubitClosed = true;

      lifecycleCoordinator.update(isForeground: false);
      lifecycleCoordinator.update(isForeground: true);
      await Future<void>.delayed(const Duration(milliseconds: 80));

      verify(() => repo.getRideStatusUpdate('ride-1')).called(1);
    });

    test(
      'restarts background location sharing for a trip in progress',
      () async {
        final lifecycleCoordinator = AppLifecycleCoordinator();
        final telemetry = MockBackgroundTelemetry();
        when(telemetry.start).thenAnswer((_) async {});
        when(telemetry.stop).thenAnswer((_) async {});
        final cubit = TrackDriverCubit(
          repository: repo,
          sessionService: session,
          lifecycleCoordinator: lifecycleCoordinator,
          backgroundTelemetryService: telemetry,
        );
        addTearDown(() async {
          await cubit.close();
          await lifecycleCoordinator.dispose();
        });
        when(() => repo.getRideStatusUpdate('ride-1')).thenAnswer(
          (_) async => const Ok(
            RideUpdate(
              status: RideStatus.accepted,
              driverId: 'drv-1',
              driverName: 'Driver',
              vehiclePlate: 'ABC-123',
              vehicleType: 'Sedan',
            ),
          ),
        );
        when(() => repo.fetchDriverLocation('ride-1')).thenAnswer(
          (_) async =>
              const Ok(DriverLocation(latitude: 7.828, longitude: 123.434)),
        );
        when(
          () => repo.getDriverRoute(
            startLat: any(named: 'startLat'),
            startLng: any(named: 'startLng'),
            endLat: any(named: 'endLat'),
            endLng: any(named: 'endLng'),
          ),
        ).thenAnswer((_) async => null);
        when(() => session.readActiveRideId())
            .thenAnswer((_) async => 'ride-1');

        await cubit.startTracking(
          startLat: 7.828,
          startLng: 123.434,
          endLat: 7.830,
          endLng: 123.436,
          rideId: 'ride-1',
          driverId: 'drv-1',
          driverName: 'Driver',
          vehiclePlate: 'ABC-123',
          vehicleType: 'Sedan',
        );

        verify(telemetry.start).called(1);
      },
    );

    test('ignores a stale synchronization after a newer trip starts', () async {
      final firstStatusStarted = Completer<void>();
      final releaseFirstStatus = Completer<Result<RideUpdate, Failure>>();
      var sessionReads = 0;
      when(() => session.readActiveRideId()).thenAnswer((_) async {
        sessionReads++;
        return sessionReads == 1 ? 'ride-1' : 'ride-2';
      });
      when(() => repo.getRideStatusUpdate(any()))
          .thenAnswer((invocation) async {
            final rideId = invocation.positionalArguments.first as String;
            if (rideId == 'ride-1') {
              firstStatusStarted.complete();
              return releaseFirstStatus.future;
            }
            return const Ok(
              RideUpdate(
                status: RideStatus.accepted,
                driverId: 'driver-2',
                driverName: 'Driver 2',
                vehiclePlate: 'XYZ-2024',
                vehicleType: 'Sedan',
              ),
            );
          });
      when(() => repo.fetchDriverLocation(any()))
          .thenAnswer((invocation) async {
            final rideId = invocation.positionalArguments.first as String;
            return rideId == 'ride-1'
                ? const Ok(DriverLocation(latitude: 1, longitude: 1))
                : const Ok(DriverLocation(latitude: 2, longitude: 2));
          });
      when(
        () => repo.getDriverRoute(
          startLat: any(named: 'startLat'),
          startLng: any(named: 'startLng'),
          endLat: any(named: 'endLat'),
          endLng: any(named: 'endLng'),
        ),
      ).thenAnswer((_) async => null);

      final cubit = _makeCubit(repo, session);
      final states = <TrackDriverState>[];
      final subscription = cubit.stream.listen(states.add);
      final firstStart = cubit.startTracking(
        startLat: 1,
        startLng: 1,
        endLat: 1.1,
        endLng: 1.1,
        rideId: 'ride-1',
        driverId: 'driver-1',
        driverName: 'Driver 1',
        vehiclePlate: 'ABC-1000',
        vehicleType: 'Sedan',
      );
      await firstStatusStarted.future;

      await cubit.startTracking(
        startLat: 2,
        startLng: 2,
        endLat: 2.1,
        endLng: 2.1,
        rideId: 'ride-2',
        driverId: 'driver-2',
        driverName: 'Driver 2',
        vehiclePlate: 'XYZ-2024',
        vehicleType: 'Sedan',
      );
      releaseFirstStatus.complete(
        const Ok(
          RideUpdate(
            status: RideStatus.accepted,
            driverId: 'driver-1',
            driverName: 'Driver 1',
            vehiclePlate: 'ABC-1000',
            vehicleType: 'Sedan',
          ),
        ),
      );
      await firstStart;

      final progressStates = states.whereType<TrackDriverInProgress>().toList();
      expect(progressStates, hasLength(1));
      expect(progressStates.single.driverLat, 2.0);
      expect(progressStates.single.driverLng, 2.0);

      await subscription.cancel();
      await cubit.close();
    });

    blocTest<TrackDriverCubit, TrackDriverState>(
      'emits TrackDriverInProgress when repo returns route polyline',
      build: () {
        when(
          () => repo.getDriverRoute(
            startLat: any(named: 'startLat'),
            startLng: any(named: 'startLng'),
            endLat: any(named: 'endLat'),
            endLng: any(named: 'endLng'),
          ),
        ).thenAnswer(
          (_) async => (
            points: const [
              [123.434, 7.828],
              [123.435, 7.829],
              [123.436, 7.830],
            ],
            durationSeconds: 300,
          ),
        );
        when(() => repo.getRideStatusUpdate(any())).thenAnswer(
          (_) async => const Ok(
            RideUpdate(
              status: RideStatus.accepted,
              driverId: 'drv-1',
              driverName: 'Driver',
              vehiclePlate: 'ABC-123',
              vehicleType: 'Sedan',
            ),
          ),
        );
        when(() => repo.fetchDriverLocation('ride-1')).thenAnswer(
          (_) async =>
              const Ok(DriverLocation(latitude: 7.828, longitude: 123.434)),
        );
        when(() => session.readActiveRideId())
            .thenAnswer((_) async => 'ride-1');
        return _makeCubit(repo, session);
      },
      act: (cubit) => cubit.startTracking(
        startLat: 7.828,
        startLng: 123.434,
        endLat: 7.830,
        endLng: 123.436,
        rideId: 'ride-1',
        driverId: 'drv-1',
        driverName: 'Driver',
        vehiclePlate: 'ABC-123',
        vehicleType: 'Sedan',
      ),
      expect: () => [isA<TrackDriverInProgress>()],
      skip: 0,
    );

    blocTest<TrackDriverCubit, TrackDriverState>(
      'emits TrackDriverInProgress with the server location when route is unavailable',
      build: () {
        when(
          () => repo.getDriverRoute(
            startLat: any(named: 'startLat'),
            startLng: any(named: 'startLng'),
            endLat: any(named: 'endLat'),
            endLng: any(named: 'endLng'),
          ),
        ).thenAnswer((_) async => null);
        when(() => repo.getRideStatusUpdate(any())).thenAnswer(
          (_) async => const Ok(
            RideUpdate(
              status: RideStatus.accepted,
              driverId: 'drv-1',
              driverName: 'driverName',
              vehiclePlate: 'ABC-123',
              vehicleType: 'Sedan',
            ),
          ),
        );
        when(() => repo.fetchDriverLocation('ride-1')).thenAnswer(
          (_) async =>
              const Ok(DriverLocation(latitude: 7.828, longitude: 123.434)),
        );
        when(() => session.readActiveRideId())
            .thenAnswer((_) async => 'ride-1');
        return _makeCubit(repo, session);
      },
      act: (cubit) => cubit.startTracking(
        startLat: 7.828,
        startLng: 123.434,
        endLat: 7.830,
        endLng: 123.436,
        rideId: 'ride-1',
        driverId: 'drv-1',
        driverName: 'driverName',
        vehiclePlate: 'ABC-123',
        vehicleType: 'Sedan',
      ),
      expect: () => [isA<TrackDriverInProgress>()],
      skip: 0,
    );

    blocTest<TrackDriverCubit, TrackDriverState>(
      'keeps an arrived status when driver location is temporarily unavailable',
      build: () {
        when(() => repo.getRideStatusUpdate(any())).thenAnswer(
          (_) async => const Ok(
            RideUpdate(
              status: RideStatus.arrived,
              driverId: 'drv-1',
              driverName: 'Driver',
              vehiclePlate: 'ABC-123',
              vehicleType: 'Sedan',
            ),
          ),
        );
        when(() => repo.fetchDriverLocation('ride-1'))
            .thenAnswer((_) async => const Err(NetworkFailure('offline')));
        when(() => session.readActiveRideId())
            .thenAnswer((_) async => 'ride-1');
        return _makeCubit(repo, session);
      },
      act: (cubit) => cubit.startTracking(
        startLat: 7.828,
        startLng: 123.434,
        endLat: 7.830,
        endLng: 123.436,
        rideId: 'ride-1',
        driverId: 'drv-1',
        driverName: 'Driver',
        vehiclePlate: 'ABC-123',
        vehicleType: 'Sedan',
      ),
      expect: () => [
        isA<TrackDriverInProgress>()
            .having((state) => state.status, 'status', RideStatus.arrived)
            .having((state) => state.driverLat, 'driverLat', 7.828)
            .having((state) => state.driverLng, 'driverLng', 123.434),
      ],
    );

    blocTest<TrackDriverCubit, TrackDriverState>(
      'emits TrackDriverCompleted when server reports RideStatus.completed',
      build: () {
        when(
          () => repo.getDriverRoute(
            startLat: any(named: 'startLat'),
            startLng: any(named: 'startLng'),
            endLat: any(named: 'endLat'),
            endLng: any(named: 'endLng'),
          ),
        ).thenAnswer(
          (_) async => (points: const <List<double>>[], durationSeconds: 0),
        );
        when(() => session.readActiveRideId())
            .thenAnswer((_) async => 'ride-1');
        when(() => repo.getRideStatusUpdate('ride-1')).thenAnswer(
          (_) async => const Ok(
            RideUpdate(
              status: RideStatus.completed,
              driverId: 'drv-1',
              driverName: 'Ali',
              vehiclePlate: 'ABC-123',
              vehicleType: 'Sedan',
            ),
          ),
        );
        return _makeCubit(repo, session);
      },
      act: (cubit) => cubit.startTracking(
        startLat: 7.828,
        driverId: 'drv-1',
        driverName: 'Driver',
        startLng: 123.434,
        endLat: 7.830,
        endLng: 123.436,
        rideId: 'ride-1',
        vehiclePlate: 'ABC-123',
        vehicleType: 'Sedan',
      ),
      expect: () => [isA<TrackDriverCompleted>()],
      skip: 0,
    );

    blocTest<TrackDriverCubit, TrackDriverState>(
      'emits TrackDriverCanceled when server reports RideStatus.cancelled',
      build: () {
        when(() => session.readActiveRideId())
            .thenAnswer((_) async => 'ride-1');
        when(() => repo.getRideStatusUpdate('ride-1')).thenAnswer(
          (_) async => const Ok(
            RideUpdate(
              status: RideStatus.cancelled,
              driverId: 'drv-1',
              driverName: 'Ali',
              vehiclePlate: 'ABC-123',
              vehicleType: 'Sedan',
            ),
          ),
        );
        return _makeCubit(repo, session);
      },
      act: (cubit) => cubit.startTracking(
        startLat: 7.828,
        startLng: 123.434,
        endLat: 7.830,
        endLng: 123.436,
        rideId: 'ride-1',
        driverId: 'drv-1',
        driverName: 'Driver',
        vehiclePlate: 'ABC-123',
        vehicleType: 'Sedan',
      ),
      expect: () => [
        isA<TrackDriverCanceled>().having(
          (state) => state.canceledByPassenger,
          'canceledByPassenger',
          isFalse,
        ),
      ],
      verify: (_) {
        verify(() => session.saveActiveRideId('')).called(1);
      },
    );

    Future<TrackDriverInProgress> trackRoute({
      required String rideId,
      required List<List<double>> route,
    }) async {
      when(() => session.readActiveRideId()).thenAnswer((_) async => rideId);
      when(
        () => repo.getDriverRoute(
          startLat: any(named: 'startLat'),
          startLng: any(named: 'startLng'),
          endLat: any(named: 'endLat'),
          endLng: any(named: 'endLng'),
        ),
      ).thenAnswer((_) async => (points: route, durationSeconds: 300));
      when(() => repo.getRideStatusUpdate(rideId)).thenAnswer(
        (_) async => const Ok(
          RideUpdate(
            status: RideStatus.accepted,
            driverName: 'Juan',
            vehiclePlate: 'ABC-123',
            vehicleType: 'Sedan',
          ),
        ),
      );
      when(() => repo.fetchDriverLocation(rideId)).thenAnswer(
        (_) async =>
            const Ok(DriverLocation(latitude: 14.5995, longitude: 120.9842)),
      );

      final cubit = _makeCubit(repo, session);
      addTearDown(cubit.close);
      await cubit.startTracking(
        rideId: rideId,
        driverId: 'driver-1',
        startLat: 14.5995,
        startLng: 120.9842,
        endLat: 14.6045,
        endLng: 120.9892,
        destinationLat: 14.6095,
        destinationLng: 120.9942,
        driverName: 'Juan',
        vehiclePlate: 'ABC-123',
        vehicleType: 'Sedan',
      );
      return cubit.state as TrackDriverInProgress;
    }

    test(
      'retains route geometry when at least two valid coordinate pairs exist',
      () async {
        const routeWithInvalidLead = [
          [double.nan, 14.5995],
          [120.9842, 14.5995],
          [120.9942, 14.6095],
        ];
        final state = await trackRoute(
          rideId: 'ride-route',
          route: routeWithInvalidLead,
        );
        expect(state.routePoints, equals(routeWithInvalidLead));
        expect(state.eta, '5 min');
      },
    );

    test(
      'ignores route geometry with fewer than two valid coordinate pairs',
      () async {
        final state = await trackRoute(
          rideId: 'ride-route-bad',
          route: const [
            [120.9842, 14.5995],
            [120.9942, 95.0],
          ],
        );
        expect(state.routePoints, isNull);
        expect(state.eta, isEmpty);
      },
    );

    test(
      'clears stored active ride before emitting TrackDriverCompleted',
      () async {
        final clearRideCompleter = Completer<void>();
        when(() => session.saveActiveRideId('ride-complete'))
            .thenAnswer((_) async {});
        when(() => session.saveActiveRideId(''))
            .thenAnswer((_) => clearRideCompleter.future);
        when(() => session.readActiveRideId())
            .thenAnswer((_) async => 'ride-complete');
        when(() => repo.getRideStatusUpdate('ride-complete')).thenAnswer(
          (_) async => const Ok(
            RideUpdate(
              status: RideStatus.completed,
              driverId: 'drv-1',
              driverName: 'Ali',
              vehiclePlate: 'ABC-123',
              vehicleType: 'Sedan',
            ),
          ),
        );

        final cubit = _makeCubit(repo, session);
        addTearDown(cubit.close);

        final startFuture = cubit.startTracking(
          startLat: 7.828,
          startLng: 123.434,
          endLat: 7.830,
          endLng: 123.436,
          rideId: 'ride-complete',
          driverId: 'drv-1',
          driverName: 'Driver',
          vehiclePlate: 'ABC-123',
          vehicleType: 'Sedan',
        );
        await Future<void>.delayed(Duration.zero);

        expect(cubit.state, isNot(isA<TrackDriverCompleted>()));
        clearRideCompleter.complete();
        await startFuture;

        expect(cubit.state, isA<TrackDriverCompleted>());
        verify(() => session.saveActiveRideId('')).called(1);
      },
    );

    test('suppresses in-flight tracking emissions while cancellation is in progress', () async {
      final statusCompleter = Completer<Result<RideUpdate, Failure>>();
      final cancelCompleter = Completer<Result<void, Failure>>();
      when(() => session.readActiveRideId())
          .thenAnswer((_) async => 'ride-cancel-race');
      when(() => repo.getRideStatusUpdate('ride-cancel-race'))
          .thenAnswer((_) => statusCompleter.future);
      when(
        () => repo.cancelRide(
          rideId: 'ride-cancel-race',
          reason: any(named: 'reason'),
          details: any(named: 'details'),
        ),
      ).thenAnswer((_) => cancelCompleter.future);

      final cubit = _makeCubit(repo, session);
      addTearDown(cubit.close);

      final states = <TrackDriverState>[];
      final sub = cubit.stream.listen(states.add);
      addTearDown(sub.cancel);

      final trackingFuture = cubit.startTracking(
        startLat: 7.828,
        startLng: 123.434,
        endLat: 7.830,
        endLng: 123.436,
        rideId: 'ride-cancel-race',
        driverId: 'drv-1',
        driverName: 'Driver',
        vehiclePlate: 'ABC-123',
        vehicleType: 'Sedan',
      );
      await Future<void>.delayed(Duration.zero);

      final cancelFuture = cubit.cancelTripRequest();
      await Future<void>.delayed(Duration.zero);

      statusCompleter.complete(
        const Ok(
          RideUpdate(
            status: RideStatus.accepted,
            driverId: 'drv-1',
            driverName: 'Driver',
            vehiclePlate: 'ABC-123',
            vehicleType: 'Sedan',
          ),
        ),
      );
      await trackingFuture;

      expect(states.whereType<TrackDriverInProgress>(), isEmpty);

      cancelCompleter.complete(const Ok(null));
      expect(await cancelFuture, isTrue);
      expect(cubit.state, isA<TrackDriverCanceled>());
    });
  });

  group('TrackDriverCubit — driverCallUri()', () {
    late MockTrackRepo repo;
    late MockSecureSessionService session;

    setUp(() {
      repo = MockTrackRepo();
      session = MockSecureSessionService();
    });

    test(
      'returns a cleaned dialer link and looks it up once per ride',
      () async {
        when(() => repo.fetchCounterparty('ride-1')).thenAnswer(
          (_) async => const Ok(
            RideCounterparty(
              userId: '9',
              name: 'Ali',
              phone: '0917-555-0101',
              contactAllowed: true,
            ),
          ),
        );
        final cubit = _makeCubit(repo, session);
        addTearDown(cubit.close);

        expect(
          (await cubit.driverCallUri('ride-1')).toString(),
          'tel:09175550101',
        );
        await cubit.driverCallUri('ride-1');
        verify(() => repo.fetchCounterparty('ride-1')).called(1);
      },
    );

    test('returns nothing when contact is not allowed', () async {
      when(() => repo.fetchCounterparty('ride-1')).thenAnswer(
        (_) async => const Ok(
          RideCounterparty(
            userId: '9',
            name: 'Ali',
            phone: '0917-555-0101',
            contactAllowed: false,
          ),
        ),
      );
      final cubit = _makeCubit(repo, session);
      addTearDown(cubit.close);

      expect(await cubit.driverCallUri('ride-1'), isNull);
    });
  });
}
