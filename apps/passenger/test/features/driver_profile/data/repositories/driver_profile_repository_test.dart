import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foundation/foundation.dart';
import 'package:mocktail/mocktail.dart';
import 'package:passenger/src/features/driver_profile/data/datasources/driver_profile_remote_data_source.dart';
import 'package:passenger/src/features/driver_profile/data/repositories/driver_profile_repository_impl.dart';
import 'package:passenger/src/features/driver_profile/domain/entities/driver_profile_stats.dart';

class MockDriverProfileRemoteDataSource extends Mock
    implements DriverProfileRemoteDataSource {}

void main() {
  test(
    'keeps forbidden driver profile responses separate from session expiry',
    () async {
      final dataSource = MockDriverProfileRemoteDataSource();
      final request = RequestOptions(path: '/api/v1/drivers/driver-1/summary');
      when(() => dataSource.fetchStats('driver-1')).thenThrow(
        DioException(
          requestOptions: request,
          response: Response<Object?>(requestOptions: request, statusCode: 403),
          type: DioExceptionType.badResponse,
        ),
      );

      final repository = DriverProfileRepositoryImpl(dataSource: dataSource);
      final result = await repository.fetchStats('driver-1');

      result.fold((failure) {
        expect(failure, isA<ServerFailure>());
        expect(failure, isNot(isA<AuthFailure>()));
        expect(
          failure.message,
          'You do not have permission to access driver profiles.',
        );
        expect((failure as ServerFailure).statusCode, 403);
      }, (_) => fail('Expected a permission failure.'));
    },
  );

  test('reads the public summary of a driver', () async {
    final dataSource = MockDriverProfileRemoteDataSource();
    when(() => dataSource.fetchStats('9')).thenAnswer(
      (_) async => const {
        'driver_id': 9,
        'is_verified': true,
        'average_rating': 4.5,
        'rating_count': 2,
        'completed_rides': 7,
        'driving_since': '2026-03-04',
      },
    );

    final result = await DriverProfileRepositoryImpl(dataSource: dataSource)
        .fetchStats('9');

    expect(
      result.fold((_) => null, (stats) => stats),
      DriverProfileStats(
        completedTrips: 7,
        averageRating: 4.5,
        ratingCount: 2,
        isVerified: true,
        drivingSince: DateTime(2026, 3, 4),
      ),
    );
  });
}
