import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foundation/foundation.dart';
import 'package:maps/maps.dart';
import 'package:mocktail/mocktail.dart';
import 'package:passenger/src/features/booking/booking.dart';
import 'package:passenger/src/features/booking/data/datasources/driver_discovery_remote_data_source.dart';
import 'package:passenger/src/features/booking/data/repositories/driver_repository_impl.dart';
import 'package:passenger/src/features/booking/domain/repositories/driver_repository.dart';

class MockDriverDiscoveryRemoteDataSource extends Mock
    implements DriverDiscoveryRemoteDataSource {}

class MockLocationRepository extends Mock implements LocationRepository {}

void main() {
  test(
    'connects an online driver to a passenger at the same location',
    () async {
      const latitude = 7.828;
      const longitude = 123.434;
      final dataSource = MockDriverDiscoveryRemoteDataSource();
      final locationRepository = MockLocationRepository();

      when(() => dataSource.fetchOnlineDrivers(any())).thenAnswer(
        (_) async => [
          {
            'id': 42,
            'name': 'Nearby Driver',
            'vehicle_type': 'Sedan',
            'plate_number': 'ABC 1234',
            'rating': 4.8,
          },
        ],
      );
      when(
        () => dataSource.fetchNearbyDrivers(
          latitude: latitude,
          longitude: longitude,
        ),
      ).thenAnswer(
        (_) async => [
          {'driver_id': '42', 'latitude': latitude, 'longitude': longitude},
        ],
      );
      when(() => locationRepository.getTravelMatrix(body: any(named: 'body')))
          .thenAnswer(
            (_) async => {
              'distances_km': [0.0],
              'durations_min': [1.0],
            },
          );

      final repository = DriverRepositoryImpl(
        discoveryDataSource: dataSource,
        locationRepository: locationRepository,
      );
      final DriverRepository contract = repository;
      final result = await contract.getNearbyDriversResult(
        lat: latitude,
        lng: longitude,
      );

      expect(result, isA<Ok<List<Driver>, DomainFailure>>());
      final drivers = result.fold((_) => const <Driver>[], (value) => value);
      expect(drivers, hasLength(1));
      expect(drivers.single.id, '42');
      expect(drivers.single.lat, latitude);
      expect(drivers.single.lng, longitude);
      expect(drivers.single.distanceKm, 0.0);
      verify(() => dataSource.fetchOnlineDrivers(any())).called(1);
      verify(
        () => dataSource.fetchNearbyDrivers(
          latitude: latitude,
          longitude: longitude,
        ),
      ).called(1);
    },
  );

  test(
    'coalesces concurrent lookups and normalizes server field types',
    () async {
      const latitude = 7.828;
      const longitude = 123.434;
      final dataSource = MockDriverDiscoveryRemoteDataSource();
      final locationRepository = MockLocationRepository();
      final onlineDrivers = Completer<List<Map<String, dynamic>>>();
      final nearbyDrivers = Completer<List<Map<String, dynamic>>>();

      when(() => dataSource.fetchOnlineDrivers(any()))
          .thenAnswer((_) => onlineDrivers.future);
      when(
        () => dataSource.fetchNearbyDrivers(
          latitude: latitude,
          longitude: longitude,
        ),
      ).thenAnswer((_) => nearbyDrivers.future);
      when(() => locationRepository.getTravelMatrix(body: any(named: 'body')))
          .thenAnswer(
            (_) async => {
              'distances_km': [0.0],
              'durations_min': [1.0],
            },
          );

      final repository = DriverRepositoryImpl(
        discoveryDataSource: dataSource,
        locationRepository: locationRepository,
      );
      final firstLookup = repository.getNearbyDrivers(
        lat: latitude,
        lng: longitude,
      );
      final secondLookup = repository.getNearbyDrivers(
        lat: latitude,
        lng: longitude,
      );

      onlineDrivers.complete([
        {
          'id': '42',
          'name': 'Nearby Driver',
          'vehicle_type': 'Sedan',
          'plate_number': 'ABC 1234',
          'rating': '4.8',
          'onboard_passenger_count': '2',
        },
      ]);
      nearbyDrivers.complete([
        {'driverId': 42, 'lat': '7.828', 'lng': '123.434'},
      ]);

      final results = await Future.wait([firstLookup, secondLookup]);

      expect(results[0].isOk, isTrue);
      expect(results[1].isOk, isTrue);
      final drivers = results[0].getOrElse((_) => const []);
      expect(drivers.single.id, '42');
      expect(drivers.single.rating, 4.8);
      expect(drivers.single.onboardPassengerCount, 2);
      verify(() => dataSource.fetchOnlineDrivers(any())).called(1);
      verify(
        () => dataSource.fetchNearbyDrivers(
          latitude: latitude,
          longitude: longitude,
        ),
      ).called(1);
    },
  );

  test(
    'keeps forbidden driver discovery responses separate from session expiry',
    () async {
      const latitude = 7.828;
      const longitude = 123.434;
      final dataSource = MockDriverDiscoveryRemoteDataSource();
      final locationRepository = MockLocationRepository();
      final request = RequestOptions(path: '/api/v1/telemetry/location/nearby');
      when(
        () => dataSource.fetchNearbyDrivers(
          latitude: latitude,
          longitude: longitude,
        ),
      ).thenThrow(
        DioException(
          requestOptions: request,
          response: Response<Object?>(requestOptions: request, statusCode: 403),
          type: DioExceptionType.badResponse,
        ),
      );

      final repository = DriverRepositoryImpl(
        discoveryDataSource: dataSource,
        locationRepository: locationRepository,
      );
      final result = await repository.getNearbyDrivers(
        lat: latitude,
        lng: longitude,
      );

      result.fold((failure) {
        expect(failure, isA<ServerFailure>());
        expect(failure, isNot(isA<AuthFailure>()));
        expect(
          failure.message,
          'You do not have permission to view nearby drivers.',
        );
        expect((failure as ServerFailure).statusCode, 403);
      }, (_) => fail('Expected a permission failure.'));
    },
  );

  test(
    'deduplicates driver ids before applying the 10-point nearby candidate cap',
    () async {
      const latitude = 7.828;
      const longitude = 123.434;
      final dataSource = MockDriverDiscoveryRemoteDataSource();
      final locationRepository = MockLocationRepository();

      final nearbyFeed = <Map<String, dynamic>>[
        for (var i = 0; i < 10; i++)
          {'driver_id': '1', 'latitude': latitude, 'longitude': longitude},
        {'driver_id': '2', 'latitude': latitude, 'longitude': longitude},
      ];

      when(
        () => dataSource.fetchNearbyDrivers(
          latitude: latitude,
          longitude: longitude,
        ),
      ).thenAnswer((_) async => nearbyFeed);
      when(() => dataSource.fetchOnlineDrivers(any())).thenAnswer(
        (_) async => [
          {
            'id': 1,
            'name': 'Driver One',
            'vehicle_type': 'Tricycle',
            'plate_number': 'AAA 111',
            'rating': 4.8,
          },
          {
            'id': 2,
            'name': 'Driver Two',
            'vehicle_type': 'Tricycle',
            'plate_number': 'BBB 222',
            'rating': 4.9,
          },
        ],
      );
      when(() => locationRepository.getTravelMatrix(body: any(named: 'body')))
          .thenAnswer(
            (_) async => {
              'distances_km': [0.2, 0.1],
              'durations_min': [2.0, 1.0],
            },
          );

      final repository = DriverRepositoryImpl(
        discoveryDataSource: dataSource,
        locationRepository: locationRepository,
      );
      final result = await repository.getNearbyDrivers(
        lat: latitude,
        lng: longitude,
      );

      final drivers = result.getOrElse((_) => const []);
      expect(drivers.map((driver) => driver.id), containsAll(['1', '2']));
    },
  );

  test('stops a background search only after it has started', () async {
    final dataSource = MockDriverDiscoveryRemoteDataSource();
    final started = Completer<void>();
    when(() => dataSource.continueSearch(latitude: 7.8, longitude: 123.4))
        .thenAnswer((_) => started.future);
    when(() => dataSource.stopSearch()).thenAnswer((_) async {});
    final repository = DriverRepositoryImpl(
      discoveryDataSource: dataSource,
      locationRepository: MockLocationRepository(),
    );

    unawaited(repository.continueSearchInBackground(lat: 7.8, lng: 123.4));
    final stopped = repository.stopBackgroundSearch();
    await pumpEventQueue();
    verify(() => dataSource.continueSearch(latitude: 7.8, longitude: 123.4))
        .called(1);
    verifyNever(() => dataSource.stopSearch());

    started.completeError(Exception('offline'));
    await stopped;
    verify(() => dataSource.stopSearch()).called(1);
  });
}
