import 'package:core_domain/core_domain.dart';
import 'package:dio/dio.dart';
import 'package:foundation/foundation.dart';
import 'package:passenger/src/features/driver_profile/data/datasources/driver_profile_remote_data_source.dart';
import 'package:passenger/src/features/driver_profile/domain/entities/driver_profile_stats.dart';
import 'package:passenger/src/features/driver_profile/domain/repositories/driver_profile_repository.dart';

final class DriverProfileRepositoryImpl({required this._dataSource})
    implements DriverProfileRepository {
  final DriverProfileRemoteDataSource _dataSource;

  @override
  Future<Result<DriverProfileStats, Failure>> fetchStats(
    String driverId,
  ) async {
    try {
      final summary = await _dataSource.fetchStats(driverId);
      final completedTrips = SafeParse.toNullableDouble(
        summary['completed_rides'],
      );
      if (completedTrips == null || completedTrips < 0) {
        return const Err(
          ValidationFailure('Unable to load driver details. Try again.'),
        );
      }
      return Ok(
        DriverProfileStats(
          completedTrips: completedTrips.toInt(),
          averageRating:
              SafeParse.toNullableDouble(summary['average_rating']) ?? 0,
          ratingCount:
              SafeParse.toNullableDouble(summary['rating_count'])?.toInt() ?? 0,
          isVerified: summary['is_verified'] == true,
          drivingSince: DateTime.tryParse(
            SafeParse.toStringValue(summary['driving_since']),
          ),
        ),
      );
    } catch (error) {
      return Err(_mapFailure(error));
    }
  }

  @override
  Future<Result<OffsetPage<DriverReview>, Failure>> fetchReviews(
    String driverId, {
    int page = 1,
    String? cursor = '',
    int limit = 20,
  }) async {
    try {
      final raw = await _dataSource.fetchReviews(
        driverId,
        page: page,
        cursor: cursor,
        limit: limit,
      );
      return Ok(
        OffsetPage<DriverReview>(
          items: raw.items
              .map(DriverReview.fromJson)
              .where((review) => review.hasValidRating)
              .toList(growable: false),
          hasMore: raw.hasMore,
          nextOffset: raw.nextOffset,
          nextCursor: raw.nextCursor,
        ),
      );
    } catch (error) {
      return Err(_mapFailure(error));
    }
  }

  @override
  Future<Result<DriverReview?, Failure>> fetchMyRideReview(
    String rideId,
  ) async {
    try {
      final raw = await _dataSource.fetchMyRideReview(rideId);
      if (raw == null) return const Ok(null);
      final review = DriverReview.fromJson(raw);
      if (review.rating < 1 || review.rating > 5) {
        return const Err(
          ValidationFailure('Unable to load your rating. Try again.'),
        );
      }
      return Ok(review);
    } catch (error) {
      return Err(_mapFailure(error));
    }
  }

  @override
  Future<Result<void, Failure>> submitReview({
    required String driverId,
    required String rideId,
    required double rating,
    required String comment,
  }) async {
    if (!rating.isFinite || rating < 1 || rating > 5) {
      return const Err(ValidationFailure('Rating must be between 1 and 5.'));
    }
    try {
      final submitted = await _dataSource.submitReview(
        driverId: driverId,
        rideId: rideId,
        rating: rating,
        comment: comment.trim(),
      );
      return submitted
          ? const Ok(null)
          : const Err(ServerFailure('The rating was not accepted.'));
    } catch (error) {
      return Err(_mapFailure(error));
    }
  }
}

Failure _mapFailure(Object error) {
  if (error is DioException) {
    final statusCode = error.response?.statusCode;
    if (statusCode == 401) {
      return const AuthFailure(
        'Your passenger session has ended. Sign in again.',
      );
    }
    if (statusCode == 403) {
      return const ServerFailure.withStatusCode(
        'You do not have permission to access driver profiles.',
        403,
      );
    }
    if (statusCode == 400 || statusCode == 409 || statusCode == 422) {
      return const ValidationFailure('Unable to send your rating. Try again.');
    }
    if (statusCode == null) {
      return const NetworkFailure(
        'Unable to load driver profiles. Check your connection.',
      );
    }
    return ServerFailure.withStatusCode(
      'Driver profiles are temporarily unavailable.',
      statusCode,
    );
  }
  if (error is ServerException) {
    return FailureMapper.fromException(
      error,
      serverMessage: 'Driver profiles are temporarily unavailable.',
    );
  }
  if (error is FormatException || error is DataParsingException) {
    return const ValidationFailure('Unable to load driver details. Try again.');
  }
  return const ServerFailure('Driver profiles are temporarily unavailable.');
}
