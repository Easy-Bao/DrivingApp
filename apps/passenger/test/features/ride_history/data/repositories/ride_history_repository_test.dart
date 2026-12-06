import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foundation/foundation.dart';
import 'package:mocktail/mocktail.dart';
import 'package:passenger/src/features/ride_history/data/datasources/ride_history_remote_data_source.dart';
import 'package:passenger/src/features/ride_history/data/repositories/ride_history_repository_impl.dart';
import 'package:passenger/src/features/ride_history/domain/repositories/ride_history_repository.dart';
import 'package:passenger/src/features/ride_history/presentation/formatters/ride_history_presenter.dart';

class MockRideHistoryRemoteDataSource extends Mock
    implements RideHistoryRemoteDataSource {}

void main() {
  late MockRideHistoryRemoteDataSource remoteDataSource;
  late RideHistoryRepository repository;

  setUp(() {
    remoteDataSource = MockRideHistoryRemoteDataSource();
    repository = RideHistoryRepositoryImpl(remoteDataSource: remoteDataSource);
  });

  test(
    'maps unauthorized responses to a safe authentication failure',
    () async {
      final request = RequestOptions(
        path: '/api/v1/passengers/private-id/rides',
      );
      when(
        () => remoteDataSource.fetchRideHistory(
          'private-id',
          limit: any(named: 'limit'),
          offset: any(named: 'offset'),
          cursor: any(named: 'cursor'),
        ),
      ).thenThrow(
        DioException(
          requestOptions: request,
          response: Response<Object?>(requestOptions: request, statusCode: 401),
          type: DioExceptionType.badResponse,
        ),
      );

      final result = await repository.fetchRideHistory('private-id');

      result.fold((failure) {
        expect(failure, isA<AuthFailure>());
        expect(failure.message, contains('Sign in again'));
        expect(failure.message, isNot(contains('DioException')));
        expect(failure.message, isNot(contains('401')));
        expect(failure.message, isNot(contains('private-id')));
      }, (_) => fail('Expected an authentication failure.'));
    },
  );

  test('keeps forbidden responses separate from session expiry', () async {
    final request = RequestOptions(path: '/api/v1/passengers/private-id/rides');
    when(
      () => remoteDataSource.fetchRideHistory(
        'private-id',
        limit: any(named: 'limit'),
        offset: any(named: 'offset'),
        cursor: any(named: 'cursor'),
      ),
    ).thenThrow(
      DioException(
        requestOptions: request,
        response: Response<Object?>(requestOptions: request, statusCode: 403),
        type: DioExceptionType.badResponse,
      ),
    );

    final result = await repository.fetchRideHistory('private-id');

    result.fold((failure) {
      expect(failure, isA<ServerFailure>());
      expect(failure, isNot(isA<AuthFailure>()));
      expect(
        failure.message,
        'You do not have permission to view this activity.',
      );
      expect((failure as ServerFailure).statusCode, 403);
    }, (_) => fail('Expected a permission failure.'));
  });

  test('does not expose unexpected exception diagnostics', () async {
    when(
      () => remoteDataSource.fetchRideHistory(
        'passenger-1',
        limit: any(named: 'limit'),
        offset: any(named: 'offset'),
        cursor: any(named: 'cursor'),
      ),
    ).thenThrow(StateError('database-password-leak'));

    final result = await repository.fetchRideHistory('passenger-1');

    result.fold((failure) {
      expect(failure, isA<ServerFailure>());
      expect(failure.message, 'Unable to load activity. Try again.');
      expect(failure.message, isNot(contains('database-password-leak')));
    }, (_) => fail('Expected a server failure.'));
  });

  test(
    'maps fare amounts and alternate driver fields from ride history',
    () async {
      when(
        () => remoteDataSource.fetchRideHistory(
          'passenger-1',
          limit: any(named: 'limit'),
          offset: any(named: 'offset'),
          cursor: any(named: 'cursor'),
        ),
      ).thenAnswer(
        (_) async => OffsetPage<Map<String, dynamic>>(
          items: [
            <String, dynamic>{
              'id': 7,
              'pickup_name': 'Pickup, City',
              'dropoff_name': 'Destination, City',
              'created_at': '2026-08-18T08:00:00Z',
              'completed_at': DateTime(
                2026,
                8,
                18,
                17,
                30,
              ).toUtc().toIso8601String(),
              'fare_amount': 2817,
              'status': 'completed',
              'driver_id': 2,
              'driverName': 'Demo Driver',
              'vehicleType': 'Motorcycle',
              'plateNumber': 'ABC-123',
            },
          ],
          hasMore: false,
          nextOffset: null,
        ),
      );

      final result = await repository.fetchRideHistory('passenger-1');

      result.fold((_) => fail('Expected ride history to load.'), (page) {
        expect(page.items, hasLength(1));
        expect(page.items.single.price, '₱28.17');
        expect(page.items.single.driverName, 'Demo Driver');
        expect(page.items.single.vehicleType, 'Motorcycle');
        expect(page.items.single.vehiclePlate, 'ABC-123');
        expect(page.items.single.date, contains('5:30 PM'));
      });
    },
  );

  test('combines page one with the authoritative weekly summary', () async {
    when(
      () => remoteDataSource.fetchRideHistory(
        'passenger-1',
        limit: 25,
        offset: 0,
        cursor: '',
      ),
    ).thenAnswer(
      (_) async => const OffsetPage<Map<String, dynamic>>(
        items: [],
        hasMore: false,
        nextOffset: null,
      ),
    );
    when(() => remoteDataSource.fetchSummary('passenger-1')).thenAnswer(
      (_) async => const {
        'this_week_fare_amount': 21426,
        'this_week_completed_rides': 6,
      },
    );

    final result = await repository.fetchRideHistoryOverview('passenger-1');

    result.fold((_) => fail('Expected activity overview to load.'), (overview) {
      expect(overview.weeklyFareAmount, 21426);
      expect(overview.weeklyRideCount, 6);
      expect(overview.rides.items, isEmpty);
    });
  });

  test('keeps the loaded rides when the weekly summary fails', () async {
    when(
      () => remoteDataSource.fetchRideHistory(
        'passenger-1',
        limit: 25,
        offset: 0,
        cursor: '',
      ),
    ).thenAnswer(
      (_) async => const OffsetPage<Map<String, dynamic>>(
        items: [
          <String, dynamic>{
            'id': 4,
            'pickup_name': 'Pickup, City',
            'dropoff_name': 'Destination, City',
            'completed_at': '2026-12-01T09:30:00Z',
            'fare_amount': 1500,
            'status': 'completed',
          },
        ],
        hasMore: false,
        nextOffset: null,
      ),
    );
    when(() => remoteDataSource.fetchSummary('passenger-1')).thenAnswer(
      (_) => Future<Map<String, dynamic>>.error(
        DioException(
          requestOptions: RequestOptions(
            path: '/api/v1/passengers/passenger-1/activity-summary',
          ),
          type: DioExceptionType.badResponse,
          response: Response<Object?>(
            requestOptions: RequestOptions(
              path: '/api/v1/passengers/passenger-1/activity-summary',
            ),
            statusCode: 500,
          ),
        ),
      ),
    );

    final result = await repository.fetchRideHistoryOverview('passenger-1');

    result.fold((_) => fail('Expected the rides to load.'), (overview) {
      expect(overview.rides.items, hasLength(1));
      expect(overview.weeklyFareAmount, isNull);
      expect(overview.weeklyRideCount, isNull);
    });
  });

  test('handles concurrent failures in fetchRideHistoryOverview without unhandled errors', () async {
    when(
      () => remoteDataSource.fetchRideHistory(
        'passenger-1',
        limit: 25,
        offset: 0,
        cursor: '',
      ),
    ).thenAnswer(
      (_) => Future<OffsetPage<Map<String, dynamic>>>.error(
        DioException(
          requestOptions: RequestOptions(
            path: '/api/v1/passengers/passenger-1/rides',
          ),
          type: DioExceptionType.connectionError,
        ),
      ),
    );
    when(() => remoteDataSource.fetchSummary('passenger-1')).thenAnswer(
      (_) => Future<Map<String, dynamic>>.delayed(
        const Duration(milliseconds: 10),
        () => throw const NetworkCircuitOpenException(),
      ),
    );

    final result = await repository.fetchRideHistoryOverview('passenger-1');

    result.fold(
      (failure) => expect(failure, isA<NetworkFailure>()),
      (_) => fail('Expected a network failure.'),
    );
    await Future<void>.delayed(const Duration(milliseconds: 20));
  });

  test(
    'preserves recordedAt year for rides older than twelve months',
    () async {
      final oldTimestamp = DateTime(2024, 8, 18, 17, 30);
      when(
        () => remoteDataSource.fetchRideHistory(
          'passenger-1',
          limit: any(named: 'limit'),
          offset: any(named: 'offset'),
          cursor: any(named: 'cursor'),
        ),
      ).thenAnswer(
        (_) async => OffsetPage<Map<String, dynamic>>(
          items: [
            <String, dynamic>{
              'id': 9,
              'pickup_name': 'Pickup, City',
              'dropoff_name': 'Destination, City',
              'completed_at': oldTimestamp.toUtc().toIso8601String(),
              'fare_amount': 1500,
              'status': 'completed',
            },
          ],
          hasMore: false,
          nextOffset: null,
        ),
      );

      final result = await repository.fetchRideHistory('passenger-1');

      result.fold((_) => fail('Expected ride history to load.'), (page) {
        final ride = page.items.single;
        expect(ride.recordedAt, oldTimestamp);
        final presenter = RideHistoryPresenter(DateTime(2026, 8, 22, 18));
        expect(presenter.dateGroupLabelForRide(ride), 'Aug 18, 2024');
      });
    },
  );
}
