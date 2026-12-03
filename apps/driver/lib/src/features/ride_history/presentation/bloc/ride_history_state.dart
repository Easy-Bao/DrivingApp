import 'package:driver/src/features/ride_history/presentation/widgets/ride_history_filter_bar.dart';
import 'package:equatable/equatable.dart';

class const TripHistoryState({
  this.isLoading = false,
  this.isLoadingMore = false,
  this.hasMore = false,
  this.nextOffset,
  this.nextCursor,
  this.errorMessage,
  this.loadMoreError,
  this.trips = const [],
  this.filter = DriverTripHistoryFilter.all,
  this.query = '',
}) extends Equatable {
  final bool isLoading;
  final bool isLoadingMore;
  final bool hasMore;
  final int? nextOffset;
  final String? nextCursor;
  final String? errorMessage;
  final String? loadMoreError;
  final List<Map<String, dynamic>> trips;

  /// The status the list was asked for. The server returns only matches.
  final DriverTripHistoryFilter filter;

  /// The search text the list was asked for.
  final String query;

  bool get isFiltered =>
      filter != DriverTripHistoryFilter.all || query.isNotEmpty;

  TripHistoryState copyWith({
    bool? isLoading,
    bool? isLoadingMore,
    bool? hasMore,
    int? nextOffset,
    String? nextCursor,
    bool clearNextCursor = false,
    bool clearNextOffset = false,
    String? errorMessage,
    bool clearError = false,
    String? loadMoreError,
    bool clearLoadMoreError = false,
    List<Map<String, dynamic>>? trips,
    DriverTripHistoryFilter? filter,
    String? query,
  }) {
    return TripHistoryState(
      isLoading: isLoading ?? this.isLoading,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      hasMore: hasMore ?? this.hasMore,
      nextOffset: clearNextOffset ? null : nextOffset ?? this.nextOffset,
      nextCursor: clearNextCursor ? null : nextCursor ?? this.nextCursor,
      errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
      loadMoreError: clearLoadMoreError
          ? null
          : loadMoreError ?? this.loadMoreError,
      trips: trips ?? this.trips,
      filter: filter ?? this.filter,
      query: query ?? this.query,
    );
  }

  @override
  List<Object?> get props => [
    isLoading,
    isLoadingMore,
    hasMore,
    nextOffset,
    nextCursor,
    errorMessage,
    loadMoreError,
    trips,
    filter,
    query,
  ];
}
