import 'package:core_domain/core_domain.dart';
import 'package:driver/src/features/performance/domain/entities/performance_stats.dart';
import 'package:foundation/foundation.dart';

abstract interface class PerformanceRepository {
  Future<Result<PerformanceStats, Failure>> fetchStats(String driverId);

  Future<Result<OffsetPage<DriverReview>, Failure>> fetchRatings(
    String driverId, {
    String? cursor,
  });
}
