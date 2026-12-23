import 'package:freezed_annotation/freezed_annotation.dart';

part 'driver_profile_stats.freezed.dart';

@freezed
abstract class DriverProfileStats with _$DriverProfileStats {
  const factory DriverProfileStats({
    required int completedTrips,
    @Default(0) double averageRating,
    @Default(0) int ratingCount,
    @Default(false) bool isVerified,
    DateTime? drivingSince,
  }) = _DriverProfileStats;
}
