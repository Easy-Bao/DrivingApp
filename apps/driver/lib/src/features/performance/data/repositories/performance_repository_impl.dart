import 'package:core_domain/core_domain.dart';
import 'package:driver/src/features/performance/data/datasources/performance_remote_data_source.dart';
import 'package:driver/src/features/performance/domain/entities/performance_stats.dart';
import 'package:driver/src/features/performance/domain/repositories/performance_repository.dart';
import 'package:foundation/foundation.dart';

final class PerformanceRepositoryImpl({required this._dataSource})
    implements PerformanceRepository {
  static const int _ratingsPageSize = 20;

  final PerformanceRemoteDataSource _dataSource;

  @override
  Future<Result<PerformanceStats, Failure>> fetchStats(String driverId) async {
    try {
      final raw = await _dataSource.fetchStats(driverId);
      final values = raw['data'] is Map
          ? Map<String, dynamic>.from(raw['data'] as Map)
          : raw;
      return Ok(
        PerformanceStats(
          todayEarningsAmount: _readSignedInt(values, 'today_earnings_amount'),
          todayCompletedTrips: _readNonNegativeInt(
            values,
            'today_completed_trips',
          ),
          totalTrips: _readNonNegativeInt(values, 'total_trips'),
          completedTrips: _readNonNegativeInt(values, 'completed_trips'),
          totalEarningsAmount: _readSignedInt(values, 'total_earnings_amount'),
          averageRating: _readNonNegativeDouble(values, 'average_rating'),
          standing: _readStanding(values),
          ratingDistribution: _readRatingDistribution(values),
        ),
      );
    } catch (error) {
      return Err(_mapExceptionToFailure(error));
    }
  }

  @override
  Future<Result<OffsetPage<DriverReview>, Failure>> fetchRatings(
    String driverId, {
    String? cursor,
  }) async {
    try {
      final page = await _dataSource.fetchRatings(
        driverId,
        cursor: cursor ?? '',
        limit: _ratingsPageSize,
      );
      return Ok(
        OffsetPage<DriverReview>(
          items: page.items
              .map(DriverReview.fromJson)
              .where((review) => review.hasValidRating)
              .toList(growable: false),
          hasMore: page.hasMore,
          nextOffset: page.nextOffset,
          nextCursor: page.nextCursor,
        ),
      );
    } catch (error) {
      return Err(_mapExceptionToFailure(error));
    }
  }

  Failure _mapExceptionToFailure(Object error) {
    if (error is DataParsingException || error is FormatException) {
      return const ValidationFailure(
        'Unable to load your performance. Try again.',
      );
    }
    return FailureMapper.fromException(
      error,
      serverMessage:
          'Driver performance is temporarily unavailable. Please try again.',
      validationMessage: 'Invalid driver performance request.',
    );
  }
}

DriverStanding _readStanding(Map<String, dynamic> values) {
  final raw = values['standing'];
  if (raw == null) return const DriverStanding();
  if (raw is! Map) {
    throw const DataParsingException(message: 'Driver standing is invalid.');
  }
  final standing = <String, dynamic>{
    for (final entry in raw.entries) entry.key.toString(): entry.value,
  };
  return DriverStanding(
    settledTrips: _readNonNegativeInt(standing, 'settled_trips'),
    driverFaultCancellations: _readNonNegativeInt(
      standing,
      'driver_fault_cancellations',
    ),
    passengerFaultCancellations: _readNonNegativeInt(
      standing,
      'passenger_fault_cancellations',
    ),
    systemFaultCancellations: _readNonNegativeInt(
      standing,
      'system_fault_cancellations',
    ),
    noFaultCancellations: _readNonNegativeInt(
      standing,
      'no_fault_cancellations',
    ),
    safetyRelatedCancellations: _readNonNegativeInt(
      standing,
      'safety_related_cancellations',
    ),
    pendingReviewCancellations: _readNonNegativeInt(
      standing,
      'pending_review_cancellations',
    ),
    adminOverrideCancellations: _readNonNegativeInt(
      standing,
      'admin_override_cancellations',
    ),
    completionRatePercent: _readNonNegativeDouble(
      standing,
      'completion_rate_percent',
    ),
    driverFaultCancellationRatePercent: _readNonNegativeDouble(
      standing,
      'driver_fault_cancellation_rate_percent',
    ),
  );
}

List<int> _readRatingDistribution(Map<String, dynamic> values) {
  final raw = values['rating_distribution'];
  if (raw == null) return const [0, 0, 0, 0, 0];
  if (raw is! List || raw.length != 5) {
    throw const DataParsingException(
      message: 'Driver rating distribution is invalid.',
    );
  }

  return [for (final value in raw) _readRatingCount(value)];
}

int _readRatingCount(Object? value) {
  final parsed = SafeParse.toNullableDouble(value);
  if (parsed == null ||
      !parsed.isFinite ||
      parsed < 0 ||
      parsed != parsed.roundToDouble()) {
    throw const DataParsingException(
      message: 'Driver rating count is invalid.',
    );
  }
  return parsed.toInt();
}

int _readSignedInt(Map<String, dynamic> values, String key) {
  final raw = values[key];
  if (raw == null) return 0;
  final value = SafeParse.toNullableDouble(raw);
  if (value == null || !value.isFinite || value != value.roundToDouble()) {
    throw DataParsingException(message: 'Driver statistic $key is invalid.');
  }
  return value.toInt();
}

int _readNonNegativeInt(Map<String, dynamic> values, String key) {
  final raw = values[key];
  if (raw == null) return 0;
  final value = SafeParse.toNullableDouble(raw);
  if (value == null ||
      !value.isFinite ||
      value < 0 ||
      value != value.roundToDouble()) {
    throw DataParsingException(message: 'Driver statistic $key is invalid.');
  }
  return value.toInt();
}

double _readNonNegativeDouble(Map<String, dynamic> values, String key) {
  final raw = values[key];
  if (raw == null) return 0.0;
  final value = SafeParse.toNullableDouble(raw);
  if (value == null || !value.isFinite || value < 0) {
    throw DataParsingException(message: 'Driver statistic $key is invalid.');
  }
  return value;
}
