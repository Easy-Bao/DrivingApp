import 'package:freezed_annotation/freezed_annotation.dart';

part 'performance_stats.freezed.dart';

@freezed
abstract class PerformanceStats with _$PerformanceStats {
  const factory PerformanceStats({
    required int todayEarningsAmount,
    required int todayCompletedTrips,
    required int totalTrips,
    required int completedTrips,
    required int totalEarningsAmount,
    required double averageRating,
    @Default(DriverStanding()) DriverStanding standing,
    @Default([0, 0, 0, 0, 0]) List<int> ratingDistribution,
  }) = _PerformanceStats;
}

@freezed
abstract class DriverStanding with _$DriverStanding {
  const factory DriverStanding({
    @Default(0) int settledTrips,
    @Default(0) int driverFaultCancellations,
    @Default(0) int passengerFaultCancellations,
    @Default(0) int systemFaultCancellations,
    @Default(0) int noFaultCancellations,
    @Default(0) int safetyRelatedCancellations,
    @Default(0) int pendingReviewCancellations,
    @Default(0) int adminOverrideCancellations,
    @Default(0) double completionRatePercent,
    @Default(0) double driverFaultCancellationRatePercent,
  }) = _DriverStanding;
}
