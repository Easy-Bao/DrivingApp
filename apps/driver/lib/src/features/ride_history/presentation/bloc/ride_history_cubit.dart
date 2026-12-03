import 'package:driver/src/core/session/session_store.dart';
import 'package:driver/src/features/ride_history/domain/repositories/ride_history_repository.dart';
import 'package:driver/src/features/ride_history/presentation/bloc/ride_history_state.dart';
import 'package:driver/src/features/ride_history/presentation/widgets/ride_history_filter_bar.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:foundation/foundation.dart';

class TripHistoryCubit({
  required this._repository,
  required this._sessionService,
}) extends Cubit<TripHistoryState> {
  static const int pageSize = 25;

  final RideHistoryRepository _repository;
  final SessionStore _sessionService;

  /// Incremented by every first-page load so obsolete pagination responses
  /// cannot merge into, or overwrite the metadata of, a refreshed list.
  int _generation = 0;

  this : super(const TripHistoryState());

  Future<void> load() => _loadTrips();

  /// Shows only trips with [filter], asking the server for them so older
  /// matches can still be paged in.
  Future<void> setFilter(DriverTripHistoryFilter filter) {
    if (filter == state.filter) return Future.value();
    _resetFor(filter: filter);
    return _loadTrips();
  }

  /// Shows only trips whose place or booking reference contains [query].
  Future<void> search(String query) {
    final trimmed = query.trim();
    if (trimmed == state.query) return Future.value();
    _resetFor(query: trimmed);
    return _loadTrips();
  }

  /// Shows every trip again.
  Future<void> clearFilters() {
    if (!state.isFiltered) return Future.value();
    _resetFor(filter: DriverTripHistoryFilter.all, query: '');
    return _loadTrips();
  }

  void _resetFor({DriverTripHistoryFilter? filter, String? query}) {
    // The old list belongs to another filter, so it is dropped rather than
    // shown while the new one loads.
    _generation++;
    emit(
      TripHistoryState(
        filter: filter ?? state.filter,
        query: query ?? state.query,
      ),
    );
  }

  Future<void> loadMore() async {
    final current = state;
    if (!current.hasMore ||
        (current.nextOffset == null && current.nextCursor == null) ||
        current.isLoadingMore ||
        current.isLoading) {
      return;
    }
    await _loadTrips(loadMore: true);
  }

  Future<void> _loadTrips({bool loadMore = false}) async {
    if (isClosed) return;

    final current = state;
    if (loadMore ? current.isLoadingMore : current.isLoading) return;
    final offset = current.nextOffset;
    final cursor = current.nextCursor;
    if (loadMore && offset == null && cursor == null) return;
    final generation = loadMore ? _generation : ++_generation;

    if (loadMore) {
      emit(current.copyWith(isLoadingMore: true, clearLoadMoreError: true));
    } else {
      final hasExistingTrips = current.trips.isNotEmpty;
      emit(
        current.copyWith(
          isLoading: true,
          isLoadingMore: false,
          hasMore: hasExistingTrips ? current.hasMore : false,
          nextOffset: hasExistingTrips ? current.nextOffset : null,
          clearNextOffset: !hasExistingTrips,
          clearNextCursor: !hasExistingTrips,
          clearError: true,
          clearLoadMoreError: true,
        ),
      );
    }

    try {
      final driverId = await _sessionService.readDriverId() ?? '';
      if (isClosed || generation != _generation) return;
      if (driverId.trim().isEmpty) {
        _emitInitialFailure('Your driver session is unavailable.');
        return;
      }

      final result = await _repository.fetchTripHistory(
        driverId,
        limit: pageSize,
        offset: loadMore ? offset ?? 0 : 0,
        cursor: loadMore ? cursor : null,
        status: state.filter.serverStatus,
        search: state.query.isEmpty ? null : state.query,
      );
      if (isClosed || generation != _generation) return;

      result.fold(
        (failure) => _emitLoadFailure(
          ErrorHandler.getErrorMessage(failure),
          loadMore: loadMore,
        ),
        (page) {
          final trips = loadMore
              ? _mergeTrips(state.trips, page.items)
              : page.items;
          emit(
            state.copyWith(
              isLoading: false,
              isLoadingMore: false,
              hasMore: page.hasMore,
              nextOffset: page.nextOffset,
              clearNextOffset: page.nextOffset == null,
              nextCursor: page.nextCursor,
              clearNextCursor: page.nextCursor == null,
              clearError: true,
              clearLoadMoreError: true,
              trips: trips,
            ),
          );
        },
      );
    } catch (error) {
      if (generation != _generation) return;
      _emitLoadFailure(ErrorHandler.getErrorMessage(error), loadMore: loadMore);
    }
  }

  List<Map<String, dynamic>> _mergeTrips(
    List<Map<String, dynamic>> current,
    List<Map<String, dynamic>> incoming,
  ) {
    final tripsById = <String, Map<String, dynamic>>{};
    final withoutId = <Map<String, dynamic>>[];
    for (final trip in [...current, ...incoming]) {
      final rawId = trip['id']?.toString().trim();
      if (rawId == null || rawId.isEmpty) {
        withoutId.add(trip);
      } else {
        tripsById[rawId] = trip;
      }
    }
    return [...tripsById.values, ...withoutId];
  }

  void dismissError() {
    if (isClosed || state.errorMessage == null) return;
    emit(state.copyWith(clearError: true));
  }

  void _emitInitialFailure(String message) {
    if (isClosed) return;
    final hasExistingTrips = state.trips.isNotEmpty;
    emit(
      state.copyWith(
        isLoading: false,
        isLoadingMore: false,
        hasMore: hasExistingTrips ? state.hasMore : false,
        clearNextOffset: !hasExistingTrips,
        clearNextCursor: !hasExistingTrips,
        clearLoadMoreError: true,
        errorMessage: message,
      ),
    );
  }

  void _emitLoadFailure(String message, {required bool loadMore}) {
    if (isClosed) return;
    if (loadMore) {
      emit(state.copyWith(isLoadingMore: false, loadMoreError: message));
      return;
    }
    _emitInitialFailure(message);
  }
}
