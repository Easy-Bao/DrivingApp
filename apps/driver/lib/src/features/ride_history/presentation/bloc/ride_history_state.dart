import 'package:driver/src/features/ride_history/presentation/widgets/ride_history_filter_bar.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'ride_history_state.freezed.dart';

@freezed
abstract class TripHistoryState with _$TripHistoryState {
  const factory TripHistoryState({
    @Default(false) bool isLoading,
    @Default(false) bool isLoadingMore,
    @Default(false) bool hasMore,
    int? nextOffset,
    String? nextCursor,
    String? errorMessage,
    String? loadMoreError,
    @Default(<Map<String, dynamic>>[]) List<Map<String, dynamic>> trips,
    @Default(DriverTripHistoryFilter.all) DriverTripHistoryFilter filter,
  }) = _TripHistoryState;

  const TripHistoryState._();

  bool get isFiltered => filter != DriverTripHistoryFilter.all;
}
