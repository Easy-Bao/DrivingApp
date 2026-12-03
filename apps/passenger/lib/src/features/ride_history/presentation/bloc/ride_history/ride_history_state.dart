part of 'ride_history_bloc.dart';

enum RideHistoryFailureKind { connection, server, other }

sealed class const RideHistoryState() extends Equatable {
  @override
  List<Object?> get props => [];
}

final class const RideHistoryInitial() extends RideHistoryState {}

final class const RideHistoryLoading({this.existingRideCount = 0})
    extends RideHistoryState {
  final int existingRideCount;

  bool get hasExistingRides => existingRideCount > 0;

  @override
  List<Object?> get props => [existingRideCount];
}

final class const RideHistoryLoaded({
  required this.past,
  required this.upcoming,
  this.hasMore = false,
  this.nextOffset,
  this.nextCursor,
  this.isLoadingMore = false,
  this.loadMoreError,
  this.weeklyFareAmount = 0,
  this.weeklyRideCount = 0,
  this.filter = RideHistoryFilter.all,
  this.isFiltering = false,
}) extends RideHistoryState {
  final List<RideHistory> past;
  final List<RideHistory> upcoming;
  final bool hasMore;
  final int? nextOffset;
  final String? nextCursor;
  final bool isLoadingMore;
  final String? loadMoreError;
  final int weeklyFareAmount;
  final int weeklyRideCount;

  /// The status the past rides were fetched for.
  final RideHistoryFilter filter;

  /// Whether the first page for a new filter is loading.
  final bool isFiltering;

  bool get isFiltered => filter != RideHistoryFilter.all;

  List<RideHistory> get rides => [...upcoming, ...past];

  RideHistoryLoaded copyWith({
    List<RideHistory>? past,
    List<RideHistory>? upcoming,
    bool? hasMore,
    int? nextOffset,
    String? nextCursor,
    bool? isLoadingMore,
    String? loadMoreError,
    bool clearLoadMoreError = false,
    int? weeklyFareAmount,
    int? weeklyRideCount,
    RideHistoryFilter? filter,
    bool? isFiltering,
  }) {
    return RideHistoryLoaded(
      past: past ?? this.past,
      upcoming: upcoming ?? this.upcoming,
      hasMore: hasMore ?? this.hasMore,
      nextOffset: nextOffset ?? this.nextOffset,
      nextCursor: nextCursor ?? this.nextCursor,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      loadMoreError: clearLoadMoreError
          ? null
          : loadMoreError ?? this.loadMoreError,
      weeklyFareAmount: weeklyFareAmount ?? this.weeklyFareAmount,
      weeklyRideCount: weeklyRideCount ?? this.weeklyRideCount,
      filter: filter ?? this.filter,
      isFiltering: isFiltering ?? this.isFiltering,
    );
  }

  @override
  List<Object?> get props => [
    past,
    upcoming,
    hasMore,
    nextOffset,
    nextCursor,
    isLoadingMore,
    loadMoreError,
    weeklyFareAmount,
    weeklyRideCount,
    filter,
    isFiltering,
  ];
}

final class const RideHistoryError({
  required this.message,
  this.failureKind = RideHistoryFailureKind.other,
  this.retryAutomatically = false,
}) extends RideHistoryState {
  final String message;
  final RideHistoryFailureKind failureKind;
  final bool retryAutomatically;

  @override
  List<Object?> get props => [message, failureKind, retryAutomatically];
}
