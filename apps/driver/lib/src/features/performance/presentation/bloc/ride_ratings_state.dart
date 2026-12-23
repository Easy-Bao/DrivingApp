import 'package:core_domain/core_domain.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'ride_ratings_state.freezed.dart';

@freezed
abstract class RideRatingsState with _$RideRatingsState {
  const factory RideRatingsState({
    @Default(<DriverReview>[]) List<DriverReview> ratings,
    @Default(false) bool isLoading,
    String? nextCursor,
    String? errorMessage,
  }) = _RideRatingsState;

  const RideRatingsState._();

  bool get hasMore => nextCursor != null;
}
