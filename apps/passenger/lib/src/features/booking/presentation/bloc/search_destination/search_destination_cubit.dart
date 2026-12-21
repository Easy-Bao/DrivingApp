import 'dart:async';
import 'dart:developer' as developer;

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:foundation/foundation.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:maps/maps.dart';
import 'package:passenger/src/features/booking/presentation/formatters/search_destination_formatters.dart';

part 'search_destination_cubit.freezed.dart';

const _nearbyUnavailableMessage =
    'Unable to load nearby places right now. Try again.';
const _searchUnavailableMessage =
    'Unable to search places right now. Try again.';

@freezed
abstract class SearchDestinationState with _$SearchDestinationState {
  const factory SearchDestinationState({
    @Default(<Place>[]) List<Place> results,
    @Default(<Place>[]) List<Place> allNearbyPlaces,
    @Default(10) int displayedCount,
    @Default(1) int currentNearbyPage,
    @Default(false) bool isLoadingMoreNearby,
    @Default(true) bool hasMoreNearbyPages,
    @Default(false) bool isSearching,
    @Default(false) bool isLoadingNearby,
    @Default(<String, double>{}) Map<String, double> drivingDistances,
    @Default(<String>{}) Set<String> drivingDistanceRequests,
    double? userLatitude,
    double? userLongitude,
    String? nearbyError,
    String? searchError,
  }) = _SearchDestinationState;

  const SearchDestinationState._();

  List<Place> visiblePlaces({required bool hasQuery}) {
    if (hasQuery) return results;
    if (displayedCount >= allNearbyPlaces.length) return allNearbyPlaces;
    return allNearbyPlaces.sublist(
      0,
      displayedCount.clamp(0, allNearbyPlaces.length),
    );
  }
}

class SearchDestinationCubit extends Cubit<SearchDestinationState> {
  SearchDestinationCubit({double? initialLatitude, double? initialLongitude})
    : super(
        SearchDestinationState(
          userLatitude: initialLatitude,
          userLongitude: initialLongitude,
          isLoadingNearby: initialLatitude != null && initialLongitude != null,
        ),
      );

  int _nearbyRequestId = 0;
  int _searchRequestId = 0;

  void updateUserLocation({
    required double latitude,
    required double longitude,
    bool markLoadingNearby = true,
  }) {
    if (isClosed) return;
    emit(
      state.copyWith(
        userLatitude: latitude,
        userLongitude: longitude,
        isLoadingNearby: markLoadingNearby ? true : state.isLoadingNearby,
        nearbyError: markLoadingNearby ? null : state.nearbyError,
      ),
    );
  }

  void markNearbyLoadStopped() {
    if (isClosed || !state.isLoadingNearby) return;
    emit(state.copyWith(isLoadingNearby: false));
  }

  void markNearbyRefreshing() {
    if (isClosed) return;
    emit(state.copyWith(isLoadingNearby: true, nearbyError: null));
  }

  Future<void> loadNearbyPlaces() async {
    final requestId = ++_nearbyRequestId;
    final latitude = state.userLatitude;
    final longitude = state.userLongitude;
    if (latitude == null || longitude == null) {
      markNearbyLoadStopped();
      return;
    }

    try {
      final result = await MapProvider.getNearbyPOIsResult(
        latitude: latitude,
        longitude: longitude,
        page: 1,
      );
      if (isClosed || requestId != _nearbyRequestId) return;
      switch (result) {
        case Err(:final failure):
          developer.log(
            'Unable to load nearby places for destination search: ${failure.runtimeType}',
          );
          emit(
            state.copyWith(
              isLoadingNearby: false,
              nearbyError: state.allNearbyPlaces.isEmpty
                  ? _formatLookupFailure(
                      failure,
                      fallback: _nearbyUnavailableMessage,
                    )
                  : state.nearbyError,
            ),
          );
        case Ok(value: final results):
          emit(
            state.copyWith(
              allNearbyPlaces: List<Place>.unmodifiable(results),
              displayedCount: results.length,
              currentNearbyPage: 1,
              hasMoreNearbyPages: results.length == 10,
              isLoadingNearby: false,
              nearbyError: null,
            ),
          );
      }
    } catch (error, stackTrace) {
      developer.log(
        'Unable to load nearby places for destination search.',
        error: error,
        stackTrace: stackTrace,
      );
      if (!isClosed && requestId == _nearbyRequestId) {
        emit(
          state.copyWith(
            isLoadingNearby: false,
            nearbyError: state.allNearbyPlaces.isEmpty
                ? _nearbyUnavailableMessage
                : state.nearbyError,
          ),
        );
      }
    }
  }

  void loadNextNearbyBatch() {
    if (state.displayedCount < state.allNearbyPlaces.length) {
      emit(
        state.copyWith(
          displayedCount: (state.displayedCount + 10).clamp(
            0,
            state.allNearbyPlaces.length,
          ),
        ),
      );
      return;
    }

    if (!state.isLoadingMoreNearby && state.hasMoreNearbyPages) {
      unawaited(fetchMoreNearbyFromApi());
    }
  }

  Future<void> fetchMoreNearbyFromApi() async {
    final latitude = state.userLatitude;
    final longitude = state.userLongitude;
    if (latitude == null || longitude == null || state.isLoadingMoreNearby) {
      return;
    }
    final requestId = _nearbyRequestId;
    emit(state.copyWith(isLoadingMoreNearby: true));

    final nextPage = state.currentNearbyPage + 1;
    try {
      final result = await MapProvider.getNearbyPOIsResult(
        latitude: latitude,
        longitude: longitude,
        page: nextPage,
      );
      if (isClosed || requestId != _nearbyRequestId) return;

      switch (result) {
        case Err(:final failure):
          developer.log(
            'Unable to load additional nearby places: ${failure.runtimeType}',
          );
          emit(state.copyWith(isLoadingMoreNearby: false));
          return;
        case Ok(value: final moreResults):
          if (moreResults.isEmpty) {
            emit(
              state.copyWith(
                currentNearbyPage: nextPage,
                hasMoreNearbyPages: false,
                isLoadingMoreNearby: false,
              ),
            );
            return;
          }

          final previousCount = state.allNearbyPlaces.length;
          final merged =
              mergeUniqueDestinationResults(state.allNearbyPlaces, moreResults)
                ..sort((a, b) {
                  final distA = a.distanceKm ?? double.maxFinite;
                  final distB = b.distanceKm ?? double.maxFinite;
                  return distA.compareTo(distB);
                });
          final addedCount = merged.length - previousCount;

          emit(
            state.copyWith(
              allNearbyPlaces: List<Place>.unmodifiable(merged),
              displayedCount: merged.length,
              currentNearbyPage: nextPage,
              hasMoreNearbyPages: addedCount > 0 && moreResults.length >= 10,
              isLoadingMoreNearby: false,
            ),
          );
      }
    } catch (error, stackTrace) {
      developer.log(
        'Unable to load additional nearby places.',
        error: error,
        stackTrace: stackTrace,
      );
      if (!isClosed && requestId == _nearbyRequestId) {
        emit(state.copyWith(isLoadingMoreNearby: false));
      }
    }
  }

  int startSearchPending() {
    final requestId = ++_searchRequestId;
    if (!isClosed) {
      emit(state.copyWith(isSearching: true, searchError: null));
    }
    return requestId;
  }

  void clearSearch() {
    _searchRequestId++;
    if (isClosed) return;
    emit(
      state.copyWith(results: const [], isSearching: false, searchError: null),
    );
  }

  Future<void> performSearch(
    String rawQuery, {
    required bool isAuthenticated,
    int? requestId,
  }) async {
    final query = rawQuery.trim();
    if (query.isEmpty) {
      clearSearch();
      return;
    }
    final activeRequestId = requestId ?? ++_searchRequestId;

    final localMatches = state.allNearbyPlaces
        .where((place) => destinationMatchesSearchQuery(place, query))
        .toList();

    try {
      final result = await MapProvider.searchPlacesResult(
        query,
        latitude: state.userLatitude,
        longitude: state.userLongitude,
      );
      if (isClosed || activeRequestId != _searchRequestId) return;

      switch (result) {
        case Err(:final failure):
          developer.log('Destination search failed: ${failure.runtimeType}');
          final fallback = sortDestinationsByDistance(
            localMatches,
            state.drivingDistances,
          );
          emit(
            state.copyWith(
              results: List<Place>.unmodifiable(fallback),
              isSearching: false,
              searchError: fallback.isEmpty
                  ? _formatLookupFailure(
                      failure,
                      fallback: _searchUnavailableMessage,
                    )
                  : state.searchError,
            ),
          );
        case Ok(value: final apiResults):
          final mergedResults = mergeUniqueDestinationResults(
            localMatches,
            apiResults.where(
              (place) => destinationMatchesSearchQuery(place, query),
            ),
            compareCoordinates: true,
          );

          final sorted = sortDestinationsByDistance(
            mergedResults,
            state.drivingDistances,
          );
          emit(
            state.copyWith(
              results: List<Place>.unmodifiable(sorted),
              isSearching: false,
              searchError: null,
            ),
          );

          if (isAuthenticated) {
            unawaited(_loadDrivingDistances(mergedResults, activeRequestId));
          }
      }
    } catch (error, stackTrace) {
      developer.log(
        'Destination search failed.',
        error: error,
        stackTrace: stackTrace,
      );
      if (isClosed || activeRequestId != _searchRequestId) return;
      final fallback = sortDestinationsByDistance(
        localMatches,
        state.drivingDistances,
      );
      emit(
        state.copyWith(
          results: List<Place>.unmodifiable(fallback),
          isSearching: false,
          searchError: fallback.isEmpty
              ? _searchUnavailableMessage
              : state.searchError,
        ),
      );
    }
  }

  Future<void> _loadDrivingDistances(List<Place> places, int requestId) async {
    final originLat = state.userLatitude;
    final originLng = state.userLongitude;
    if (isClosed || originLat == null || originLng == null) return;

    final pendingPlaces = <Place>[];
    final pendingKeys = <String>[];
    final nextInFlight = Set<String>.of(state.drivingDistanceRequests);
    for (final place in places) {
      final key = destinationPlaceKey(place);
      if (state.drivingDistances.containsKey(key) || !nextInFlight.add(key)) {
        continue;
      }
      pendingPlaces.add(place);
      pendingKeys.add(key);
    }

    if (pendingPlaces.isEmpty) return;
    emit(
      state.copyWith(
        drivingDistanceRequests: Set<String>.unmodifiable(nextInFlight),
      ),
    );

    try {
      final distances = await MapProvider.getDrivingDistances(
        originLatitude: originLat,
        originLongitude: originLng,
        destinations: [
          for (final place in pendingPlaces)
            (latitude: place.latitude, longitude: place.longitude),
        ],
      );
      if (isClosed || distances == null) return;

      final resolvedDistances = Map<String, double>.of(state.drivingDistances);
      var addedAny = false;
      for (var index = 0; index < pendingKeys.length; index++) {
        if (index >= distances.length) break;
        final distance = distances[index];
        if (distance.isFinite && distance >= 0) {
          resolvedDistances[pendingKeys[index]] = distance;
          addedAny = true;
        }
      }
      if (!addedAny) return;

      final updatedResults = requestId == _searchRequestId
          ? List<Place>.unmodifiable(
              sortDestinationsByDistance(state.results, resolvedDistances),
            )
          : state.results;
      emit(
        state.copyWith(
          drivingDistances: Map<String, double>.unmodifiable(resolvedDistances),
          results: updatedResults,
        ),
      );
    } catch (error, stackTrace) {
      developer.log(
        'Unable to load driving distances for destination results.',
        error: error,
        stackTrace: stackTrace,
      );
    } finally {
      if (!isClosed) {
        final remaining = Set<String>.of(state.drivingDistanceRequests)
          ..removeAll(pendingKeys);
        emit(
          state.copyWith(
            drivingDistanceRequests: Set<String>.unmodifiable(remaining),
          ),
        );
      }
    }
  }
}

String _formatLookupFailure(PlaceFailure failure, {required String fallback}) {
  if (failure is PlaceNetworkError) {
    final message = failure.message.trim();
    if (message.isNotEmpty && message != const PlaceNetworkError().message) {
      return message;
    }
  }
  return fallback;
}
