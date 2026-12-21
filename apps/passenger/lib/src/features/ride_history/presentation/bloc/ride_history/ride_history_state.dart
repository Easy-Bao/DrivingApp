part of 'ride_history_bloc.dart';

enum RideHistoryFailureKind { connection, server, other }

@freezed
sealed class RideHistoryState with _$RideHistoryState {
  const factory RideHistoryState.initial() = RideHistoryInitial;

  const factory RideHistoryState.loading({@Default(0) int existingRideCount}) =
      RideHistoryLoading;

  const factory RideHistoryState.loaded({
    required List<RideHistory> past,
    required List<RideHistory> upcoming,
    @Default(false) bool hasMore,
    int? nextOffset,
    String? nextCursor,
    @Default(false) bool isLoadingMore,
    String? loadMoreError,
    @Default(0) int? weeklyFareAmount,
    @Default(0) int? weeklyRideCount,
    @Default(RideHistoryFilter.all) RideHistoryFilter filter,
    @Default(false) bool isFiltering,
  }) = RideHistoryLoaded;

  const factory RideHistoryState.error({
    required String message,
    @Default(RideHistoryFailureKind.other) RideHistoryFailureKind failureKind,
    @Default(false) bool retryAutomatically,
  }) = RideHistoryError;
}

extension RideHistoryLoadingValues on RideHistoryLoading {
  bool get hasExistingRides => existingRideCount > 0;
}

extension RideHistoryLoadedValues on RideHistoryLoaded {
  bool get isFiltered => filter != RideHistoryFilter.all;

  List<RideHistory> get rides => [...upcoming, ...past];
}
