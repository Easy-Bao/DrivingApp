import 'package:driver/src/features/ride_history/data/datasources/ride_history_remote_data_source.dart';
import 'package:driver/src/features/ride_history/domain/repositories/ride_history_repository.dart';
import 'package:foundation/foundation.dart';

final class RideHistoryRepositoryImpl({required this._dataSource})
    implements RideHistoryRepository {
  final RideHistoryRemoteDataSource _dataSource;

  @override
  Future<Result<OffsetPage<Map<String, dynamic>>, Failure>> fetchTripHistory(
    String driverId, {
    int limit = 25,
    int offset = 0,
    String? cursor,
    bool activeOnly = false,
    String? status,
    String? search,
  }) async {
    try {
      return Ok(
        await _dataSource.fetchTripHistory(
          driverId,
          limit: limit,
          offset: offset,
          cursor: cursor,
          activeOnly: activeOnly,
          status: status,
          search: search,
        ),
      );
    } catch (error) {
      return Err(_mapExceptionToFailure(error));
    }
  }

  @override
  Future<Result<Map<String, dynamic>, Failure>> fetchTrip(String tripId) async {
    try {
      final trip = await _dataSource.fetchTrip(tripId);
      if (trip['id'] == null) {
        return const Err(ValidationFailure('This trip could not be found.'));
      }
      return Ok(trip);
    } catch (error) {
      return Err(_mapExceptionToFailure(error));
    }
  }

  Failure _mapExceptionToFailure(Object error) {
    if (error is DataParsingException) {
      return const ValidationFailure(
        'Driver trip history data is invalid. Please try again.',
      );
    }
    return FailureMapper.fromException(
      error,
      serverMessage:
          'Driver trip history is temporarily unavailable. Please try again.',
      validationMessage: 'Invalid driver trip history request.',
    );
  }
}
