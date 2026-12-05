import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foundation/foundation.dart';
import 'package:maps/maps.dart';
import 'package:mocktail/mocktail.dart';
import 'package:passenger/src/features/home/domain/entities/current_location.dart';
import 'package:passenger/src/features/home/domain/entities/home_data.dart';
import 'package:passenger/src/features/home/domain/entities/recent_location.dart';
import 'package:passenger/src/features/home/domain/failures/current_location_failure.dart';
import 'package:passenger/src/features/home/domain/repositories/current_location_repository.dart';
import 'package:passenger/src/features/home/domain/repositories/home_repository.dart';
import 'package:passenger/src/features/home/presentation/bloc/home/home_cubit.dart';
import 'package:passenger/src/features/home/presentation/bloc/home/home_state.dart';

class MockHomeRepo extends Mock implements HomeRepository {}

class MockCurrentLocationRepo extends Mock
    implements CurrentLocationRepository {}

HomeCubit _makeCubit(
  HomeRepository repo,
  CurrentLocationRepository currentLocationRepo,
) =>
    HomeCubit(repository: repo, currentLocationRepository: currentLocationRepo);

void main() {
  late MockHomeRepo repo;
  late MockCurrentLocationRepo currentLocationRepo;

  setUp(() {
    repo = MockHomeRepo();
    currentLocationRepo = MockCurrentLocationRepo();
    when(
      () => repo.loadNearbyPlaces(
        lat: any(named: 'lat'),
        lng: any(named: 'lng'),
      ),
    ).thenAnswer((_) async => const []);
  });

  group('HomeCubit — initial state', () {
    test('starts with empty address and no locations', () async {
      final cubit = _makeCubit(repo, currentLocationRepo);
      expect(cubit.state.isLoading, isFalse);
      expect(cubit.state.currentAddress, '');
      expect(cubit.state.recentLocations, isEmpty);
      await cubit.close();
    });
  });

  group('HomeCubit — loadHomeData()', () {
    const resolvedAddress = 'Tuburan, Pagadian';
    const mockLocations = <RecentLocation>[
      RecentLocation(
        title: 'Plaza Luz',
        subtitle: 'San Francisco',
        latitude: 7.8275,
        longitude: 123.4365,
      ),
    ];

    blocTest<HomeCubit, HomeState>(
      'emits [loading=true, loaded with address+locations] on success',
      build: () {
        when(
          () => repo.loadHomeData(
            lat: any(named: 'lat'),
            lng: any(named: 'lng'),
          ),
        ).thenAnswer(
          (_) async => const Ok(
            HomeData(
              currentAddress: resolvedAddress,
              recentLocations: mockLocations,
            ),
          ),
        );
        return _makeCubit(repo, currentLocationRepo);
      },
      act: (cubit) => cubit.loadHomeData(lat: 7.828282, lng: 123.434343),
      expect: () => [
        const HomeState(isLoading: true),
        const HomeState(
          isLoading: false,
          currentAddress: resolvedAddress,
          recentLocations: mockLocations,
        ),
      ],
    );

    blocTest<HomeCubit, HomeState>(
      'emits [loading=true, loading=false] gracefully on error',
      build: () {
        when(
          () => repo.loadHomeData(
            lat: any(named: 'lat'),
            lng: any(named: 'lng'),
          ),
        ).thenAnswer((_) async => const Err(ServerFailure('network error')));
        return _makeCubit(repo, currentLocationRepo);
      },
      act: (cubit) => cubit.loadHomeData(lat: 7.828282, lng: 123.434343),
      expect: () => [
        const HomeState(isLoading: true),
        const HomeState(
          isLoading: false,
          locationErrorMessage: 'Something went wrong. Try again.',
        ),
      ],
    );

    blocTest<HomeCubit, HomeState>(
      'exposes an error when the server cannot resolve an otherwise successful location response',
      build: () {
        when(
          () => repo.loadHomeData(
            lat: any(named: 'lat'),
            lng: any(named: 'lng'),
          ),
        ).thenAnswer(
          (_) async =>
              const Ok(HomeData(currentAddress: '', recentLocations: [])),
        );
        return _makeCubit(repo, currentLocationRepo);
      },
      act: (cubit) => cubit.loadHomeData(lat: 7.828282, lng: 123.434343),
      expect: () => const [
        HomeState(isLoading: true),
        HomeState(
          locationErrorMessage:
              'Unable to find your pickup location. Tap to retry.',
        ),
      ],
    );

    test('retries the same pickup after a failed refresh', () async {
      var requests = 0;
      when(
        () => repo.loadHomeData(
          lat: any(named: 'lat'),
          lng: any(named: 'lng'),
        ),
      ).thenAnswer(
        (_) async => switch (++requests) {
          1 => const Ok(
            HomeData(currentAddress: resolvedAddress, recentLocations: []),
          ),
          2 => const Err(ServerFailure('network error')),
          _ => const Ok(
            HomeData(currentAddress: 'Plaza Luz', recentLocations: []),
          ),
        },
      );

      final cubit = _makeCubit(repo, currentLocationRepo);
      addTearDown(cubit.close);
      await cubit.loadHomeData(lat: 7.828282, lng: 123.434343);
      await cubit.loadHomeData(lat: 7.829282, lng: 123.435343);
      expect(cubit.state.currentAddress, resolvedAddress);

      await cubit.loadHomeData(lat: 7.829282, lng: 123.435343);
      expect(cubit.state.currentAddress, 'Plaza Luz');
      expect(cubit.state.locationErrorMessage, isEmpty);

      await cubit.loadHomeData(lat: 7.829282, lng: 123.435343);
      expect(requests, 3);
    });

    test(
      'keeps the last pickup address when a later refresh is unresolved',
      () async {
        var requestCount = 0;
        when(
          () => repo.loadHomeData(
            lat: any(named: 'lat'),
            lng: any(named: 'lng'),
          ),
        ).thenAnswer((_) async {
          requestCount++;
          return Ok(
            HomeData(
              currentAddress: requestCount == 1 ? 'Tuburan, Pagadian' : '',
              recentLocations: const [],
            ),
          );
        });

        final cubit = _makeCubit(repo, currentLocationRepo);
        await cubit.loadHomeData(lat: 7.828282, lng: 123.434343);
        await cubit.loadHomeData(lat: 7.829282, lng: 123.435343);

        expect(requestCount, 2);
        expect(cubit.state.currentAddress, 'Tuburan, Pagadian');
        expect(cubit.state.locationErrorMessage, isEmpty);
        await cubit.close();
      },
    );

    test('populates sanitized deduplicated nearby place names and clears them on clearLocation', () async {
      when(
        () => repo.loadHomeData(
          lat: any(named: 'lat'),
          lng: any(named: 'lng'),
        ),
      ).thenAnswer(
        (_) async => const Ok(
          HomeData(currentAddress: 'Tuburan, Pagadian', recentLocations: []),
        ),
      );

      final cubit = HomeCubit(
        repository: repo,
        currentLocationRepository: currentLocationRepo,
        nearbyPlacesLoader: ({required latitude, required longitude}) async =>
            const [
              Place(
                id: '1',
                name: '  Plaza   Luz  ',
                fullAddress: 'Plaza Luz',
                latitude: 7.827,
                longitude: 123.436,
              ),
              Place(
                id: '2',
                name: 'plaza luz',
                fullAddress: 'Plaza Luz',
                latitude: 7.827,
                longitude: 123.436,
              ),
              Place(
                id: '3',
                name: '7.8275, 123.4365',
                fullAddress: 'Coordinates',
                latitude: 7.8275,
                longitude: 123.4365,
              ),
              Place(
                id: '4',
                name: 'Unnamed Road',
                fullAddress: 'Unnamed Road',
                latitude: 7.828,
                longitude: 123.437,
              ),
              Place(
                id: '5',
                name: 'Gaisano Capital',
                fullAddress: 'Gaisano Capital',
                latitude: 7.829,
                longitude: 123.438,
              ),
            ],
      );

      await cubit.loadHomeData(lat: 7.828282, lng: 123.434343);
      await Future<void>.delayed(Duration.zero);

      expect(cubit.state.nearbyPlaceNames, ['Plaza Luz', 'Gaisano Capital']);

      cubit.clearLocation();
      expect(cubit.state.nearbyPlaceNames, isEmpty);
      await cubit.close();
    });

    test('clearAccountContext drops recent locations and allows reloading at the same coordinates', () async {
      var calls = 0;
      when(
        () => repo.loadHomeData(
          lat: any(named: 'lat'),
          lng: any(named: 'lng'),
        ),
      ).thenAnswer((_) async {
        calls++;
        return Ok(
          HomeData(
            currentAddress: resolvedAddress,
            recentLocations: calls == 1 ? mockLocations : const [],
          ),
        );
      });

      final cubit = _makeCubit(repo, currentLocationRepo);
      await cubit.loadHomeData(lat: 7.828282, lng: 123.434343);
      expect(cubit.state.recentLocations, mockLocations);

      cubit.clearAccountContext();
      expect(cubit.state.recentLocations, isEmpty);
      expect(cubit.state.currentAddress, resolvedAddress);

      await cubit.loadHomeData(lat: 7.828282, lng: 123.434343);
      expect(calls, 2);
      expect(cubit.state.recentLocations, isEmpty);
      await cubit.close();
    });
  });

  group('HomeCubit — updateAddress()', () {
    blocTest<HomeCubit, HomeState>(
      'emits updated address without touching other state',
      build: () => _makeCubit(repo, currentLocationRepo),
      act: (cubit) => cubit.updateAddress('SM City Pagadian'),
      expect: () => [const HomeState(currentAddress: 'SM City Pagadian')],
    );

    blocTest<HomeCubit, HomeState>(
      'clears a stale pickup when location access is lost',
      build: () =>
          _makeCubit(repo, currentLocationRepo)
            ..updateAddress('SM City Pagadian'),
      act: (cubit) => cubit.clearLocation(),
      expect: () => const [HomeState()],
    );
  });

  group('HomeCubit — location tracking', () {
    blocTest<HomeCubit, HomeState>(
      'uses the position stream when the immediate GPS fix is unavailable',
      setUp: () {
        when(() => currentLocationRepo.getCurrentLocation())
            .thenAnswer((_) async => const Err(CurrentLocationFailure()));
        when(() => currentLocationRepo.watchCurrentLocation()).thenAnswer(
          (_) => Stream.value(
            const Ok(
              CurrentLocation(latitude: 7.828282, longitude: 123.434343),
            ),
          ),
        );
        when(
          () => repo.loadHomeData(
            lat: any(named: 'lat'),
            lng: any(named: 'lng'),
          ),
        ).thenAnswer(
          (_) async => const Ok(
            HomeData(currentAddress: 'Tuburan, Pagadian', recentLocations: []),
          ),
        );
      },
      build: () => _makeCubit(repo, currentLocationRepo),
      act: (cubit) => cubit.startLocationTracking(),
      expect: () => const [
        HomeState(isLoading: true),
        HomeState(currentAddress: 'Tuburan, Pagadian'),
      ],
      verify: (_) {
        verify(() => currentLocationRepo.watchCurrentLocation()).called(1);
        verify(() => currentLocationRepo.getCurrentLocation()).called(1);
      },
    );

    blocTest<HomeCubit, HomeState>(
      'reports an immediate GPS failure even while the location stream is open',
      setUp: () {
        when(() => currentLocationRepo.getCurrentLocation())
            .thenAnswer((_) async => const Err(CurrentLocationFailure()));
        when(() => currentLocationRepo.watchCurrentLocation())
            .thenAnswer((_) => const Stream.empty());
      },
      build: () => _makeCubit(repo, currentLocationRepo),
      act: (cubit) => cubit.startLocationTracking(),
      expect: () => const [
        HomeState(isLoading: true),
        HomeState(
          locationErrorMessage: 'The current device location is unavailable.',
        ),
      ],
    );

    test('refreshes an already active location tracking session', () async {
      when(() => currentLocationRepo.getCurrentLocation())
          .thenAnswer((_) async => const Err(CurrentLocationFailure()));
      when(() => currentLocationRepo.watchCurrentLocation())
          .thenAnswer((_) => const Stream.empty());

      final cubit = _makeCubit(repo, currentLocationRepo);
      await cubit.startLocationTracking();
      await cubit.startLocationTracking();

      verify(() => currentLocationRepo.getCurrentLocation()).called(2);
      await cubit.close();
    });

    test(
      'ignores an in-flight GPS fix after location access is lost',
      () async {
        final locationCompleter = Completer<Result<CurrentLocation, Failure>>();
        when(() => currentLocationRepo.watchCurrentLocation())
            .thenAnswer((_) => const Stream.empty());
        when(() => currentLocationRepo.getCurrentLocation())
            .thenAnswer((_) => locationCompleter.future);

        final cubit = _makeCubit(repo, currentLocationRepo)
          ..updateAddress('SM City Pagadian');
        final start = cubit.startLocationTracking();
        await Future<void>.delayed(Duration.zero);

        await cubit.stopLocationTracking(clearAddress: true);
        locationCompleter.complete(
          const Ok(CurrentLocation(latitude: 7.828282, longitude: 123.434343)),
        );
        await start;

        expect(cubit.state.currentAddress, isEmpty);
        verifyNever(
          () => repo.loadHomeData(
            lat: any(named: 'lat'),
            lng: any(named: 'lng'),
          ),
        );
        await cubit.close();
      },
    );

    test('coalesces GPS updates behind one in-flight home request', () async {
      final locationStream =
          StreamController<Result<CurrentLocation, Failure>>();
      final firstRequest = Completer<Result<HomeData, Failure>>();
      final secondRequestStarted = Completer<void>();
      final requestedLatitudes = <double>[];
      var requestCount = 0;

      when(() => currentLocationRepo.watchCurrentLocation())
          .thenAnswer((_) => locationStream.stream);
      when(() => currentLocationRepo.getCurrentLocation())
          .thenAnswer((_) async => const Err(CurrentLocationFailure()));
      when(
        () => repo.loadHomeData(
          lat: any(named: 'lat'),
          lng: any(named: 'lng'),
        ),
      ).thenAnswer((invocation) {
        requestCount++;
        requestedLatitudes.add(invocation.namedArguments[#lat]! as double);
        if (requestCount == 1) return firstRequest.future;
        if (!secondRequestStarted.isCompleted) {
          secondRequestStarted.complete();
        }
        return Future.value(
          const Ok(
            HomeData(currentAddress: 'Latest pickup', recentLocations: []),
          ),
        );
      });

      final cubit = _makeCubit(repo, currentLocationRepo);
      await cubit.startLocationTracking();

      locationStream.add(
        const Ok(CurrentLocation(latitude: 7.8000, longitude: 123.4000)),
      );
      await Future<void>.delayed(Duration.zero);
      locationStream.add(
        const Ok(CurrentLocation(latitude: 7.8100, longitude: 123.4100)),
      );
      locationStream.add(
        const Ok(CurrentLocation(latitude: 7.8200, longitude: 123.4200)),
      );
      await Future<void>.delayed(Duration.zero);

      firstRequest.complete(
        const Ok(HomeData(currentAddress: 'First pickup', recentLocations: [])),
      );
      await secondRequestStarted.future.timeout(const Duration(seconds: 1));
      await Future<void>.delayed(Duration.zero);

      expect(requestedLatitudes, [7.8000, 7.8200]);
      expect(cubit.state.currentAddress, 'Latest pickup');

      await locationStream.close();
      await cubit.close();
    });
  });
}
