import 'dart:async';

import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:foundation/foundation.dart';
import 'package:passenger/src/features/active_ride/active_ride.dart';
import 'package:passenger/src/features/auth/presentation/bloc/session/session_bloc.dart';
import 'package:passenger/src/features/ride_history/domain/repositories/ride_history_repository.dart';
import 'package:passenger/src/features/ride_history/presentation/widgets/ride_history_controls.dart';
import 'package:passenger/src/features/ride_history/ride_history.dart';

part 'ride_history_event.dart';
part 'ride_history_state.dart';

class RideHistoryBloc({
  required this._repository,
  SessionBloc? sessionBloc,
  AppLifecycleCoordinator? lifecycleCoordinator,
}) extends Bloc<RideHistoryEvent, RideHistoryState> {
  final RideHistoryRepository _repository;
  final AppLifecycleCoordinator _lifecycleCoordinator =
      lifecycleCoordinator ?? AppLifecycleCoordinator();
  final bool _ownsLifecycleCoordinator = lifecycleCoordinator == null;

  final SessionBloc? _sessionBloc = sessionBloc;
  StreamSubscription<String?>? _sessionSubscription;
  AppLifecyclePeriodicTask? _automaticRetryTask;
  final Map<RideHistoryFilter, _CachedFilterPage> _filterCache = {};
  int _generation = 0;

  static const _automaticRetryInterval = Duration(seconds: 15);

  static String? _sessionOwner(SessionState state) => switch (state) {
    AuthenticatedSession(:final passengerId) => passengerId,
    _ => null,
  };

  bool _canLoad(String passengerId) =>
      _sessionBloc == null || _sessionOwner(_sessionBloc.state) == passengerId;

  @override
  Future<void> close() async {
    await _sessionSubscription?.cancel();
    await _stopAutomaticRetry();
    if (_ownsLifecycleCoordinator) await _lifecycleCoordinator.dispose();
    await super.close();
  }

  static const _pageSize = 25;

  static const _pastStatuses = {RideStatus.completed, RideStatus.cancelled};

  static const _upcomingStatuses = {
    RideStatus.requested,
    RideStatus.accepted,
    RideStatus.arrived,
    RideStatus.inTransit,
  };

  this : super(const RideHistoryInitial()) {
    on<_RideHistorySessionChanged>((event, emit) {
      unawaited(_stopAutomaticRetry());
      _filterCache.clear();
      emit(const RideHistoryInitial());
    });
    var owner = sessionBloc == null ? null : _sessionOwner(sessionBloc.state);
    _sessionSubscription = sessionBloc?.stream
        .map(_sessionOwner)
        .distinct()
        .listen((nextOwner) {
          if (nextOwner == owner) return;
          owner = nextOwner;
          _generation++;
          add(const _RideHistorySessionChanged());
        });
    on<LoadRideHistoryEvent>(_onLoad);
    on<RefreshRideHistoryEvent>(_onRefresh, transformer: droppable());
    on<LoadMoreRideHistoryEvent>(_onLoadMore, transformer: droppable());
    on<ChangeRideHistoryFilterEvent>(
      _onFilterChanged,
      transformer: restartable(),
    );
  }

  Future<void> _onFilterChanged(
    ChangeRideHistoryFilterEvent event,
    Emitter<RideHistoryState> emit,
  ) async {
    if (!_canLoad(event.passengerId)) return;
    final current = state;
    if (current is! RideHistoryLoaded) return;
    if (event.filter == current.filter) return;

    if (!current.isFiltering && current.loadMoreError == null) {
      _cacheFilterPage(current);
    }

    final cached = _cachedOrDerivedPage(event.filter);
    if (cached != null) {
      _generation++;
      emit(
        RideHistoryLoaded(
          past: cached.past,
          upcoming: current.upcoming,
          hasMore: cached.hasMore,
          nextOffset: cached.nextOffset,
          nextCursor: cached.nextCursor,
          weeklyFareAmount: current.weeklyFareAmount,
          weeklyRideCount: current.weeklyRideCount,
          filter: event.filter,
        ),
      );
      return;
    }

    await _fetchFiltered(
      event.passengerId,
      current.copyWith(filter: event.filter),
      emit,
    );
  }

  /// Loads the first page of past rides for the filter in [base]. Active
  /// rides do not depend on the filter, so they are kept.
  Future<void> _fetchFiltered(
    String passengerId,
    RideHistoryLoaded base,
    Emitter<RideHistoryState> emit,
  ) async {
    final generation = ++_generation;
    final pending = RideHistoryLoaded(
      past: const [],
      upcoming: base.upcoming,
      weeklyFareAmount: base.weeklyFareAmount,
      weeklyRideCount: base.weeklyRideCount,
      filter: base.filter,
      isFiltering: true,
    );
    emit(pending);
    final result = await _repository.fetchRideHistory(
      passengerId,
      limit: _pageSize,
      cursor: '',
      status: base.filter.serverStatus,
    );
    if (emit.isDone || generation != _generation || !_canLoad(passengerId)) {
      return;
    }
    result.fold(
      // An empty cursor asks for the first page again, so Retry works.
      (failure) {
        _filterCache.remove(base.filter);
        emit(
          pending.copyWith(
            isFiltering: false,
            hasMore: true,
            nextCursor: '',
            loadMoreError: ErrorHandler.getErrorMessage(failure),
          ),
        );
      },
      (page) {
        final loaded = _loadedState(page, base: pending);
        _cacheFilterPage(loaded);
        emit(loaded);
      },
    );
  }

  Future<void> _onLoad(
    LoadRideHistoryEvent event,
    Emitter<RideHistoryState> emit,
  ) async {
    if (!_canLoad(event.passengerId)) return;
    unawaited(_stopAutomaticRetry());
    _filterCache.clear();
    var existingRideCount = 0;
    final currentState = state;
    if (currentState is RideHistoryLoaded) {
      existingRideCount =
          currentState.past.length + currentState.upcoming.length;
    }
    emit(RideHistoryLoading(existingRideCount: existingRideCount));
    await _fetchAndEmit(event.passengerId, emit);
  }

  Future<void> _onRefresh(
    RefreshRideHistoryEvent event,
    Emitter<RideHistoryState> emit,
  ) async {
    try {
      final current = state;
      if (current is RideHistoryLoaded && current.isFiltered) {
        if (_canLoad(event.passengerId)) {
          _filterCache.clear();
          await _fetchFiltered(event.passengerId, current, emit);
        }
        return;
      }
      if (_canLoad(event.passengerId)) {
        _filterCache.clear();
      }
      await _fetchAndEmit(event.passengerId, emit);
    } finally {
      final completer = event.completer;
      if (completer != null && !completer.isCompleted) {
        completer.complete();
      }
    }
  }

  Future<void> _fetchAndEmit(
    String passengerId,
    Emitter<RideHistoryState> emit,
  ) async {
    if (!_canLoad(passengerId)) return;
    final generation = ++_generation;
    final result = await _repository.fetchRideHistoryOverview(
      passengerId,
      limit: _pageSize,
    );
    if (emit.isDone || generation != _generation || !_canLoad(passengerId)) {
      return;
    }
    result.fold(
      (failure) {
        final retryAutomatically = _shouldRetryAutomatically(failure);
        emit(
          RideHistoryError(
            message: ErrorHandler.getErrorMessage(failure),
            failureKind: _failureKind(failure),
            retryAutomatically: retryAutomatically,
          ),
        );
        if (retryAutomatically) {
          _startAutomaticRetry(passengerId);
        } else {
          unawaited(_stopAutomaticRetry());
        }
      },
      (overview) {
        unawaited(_stopAutomaticRetry());
        final loaded = _loadedState(
          overview.rides,
          base: RideHistoryLoaded(
            past: const [],
            upcoming: const [],
            weeklyFareAmount: overview.weeklyFareAmount,
            weeklyRideCount: overview.weeklyRideCount,
          ),
        );
        _cacheFilterPage(loaded);
        emit(loaded);
      },
    );
  }

  bool _shouldRetryAutomatically(Failure failure) {
    if (failure is NetworkFailure) return true;
    if (failure is! ServerFailure) return false;
    final statusCode = failure.statusCode;
    return statusCode == null ||
        statusCode == 408 ||
        statusCode == 429 ||
        statusCode >= 500;
  }

  RideHistoryFailureKind _failureKind(Failure failure) => switch (failure) {
    NetworkFailure() => RideHistoryFailureKind.connection,
    ServerFailure() => RideHistoryFailureKind.server,
    _ => RideHistoryFailureKind.other,
  };

  void _startAutomaticRetry(String passengerId) {
    if (_automaticRetryTask != null || isClosed) return;
    final task = AppLifecyclePeriodicTask(
      lifecycleCoordinator: _lifecycleCoordinator,
      interval: _automaticRetryInterval,
      onTick: () {
        final currentState = state;
        if (isClosed ||
            currentState is! RideHistoryError ||
            !currentState.retryAutomatically ||
            !_canLoad(passengerId)) {
          return;
        }
        add(RefreshRideHistoryEvent(passengerId: passengerId));
      },
    );
    _automaticRetryTask = task;
    task.start();
  }

  Future<void> _stopAutomaticRetry() async {
    final task = _automaticRetryTask;
    _automaticRetryTask = null;
    await task?.dispose();
  }

  Future<void> _onLoadMore(
    LoadMoreRideHistoryEvent event,
    Emitter<RideHistoryState> emit,
  ) async {
    if (!_canLoad(event.passengerId)) return;
    final generation = _generation;
    final current = state;
    if (current is! RideHistoryLoaded ||
        !current.hasMore ||
        (current.nextOffset == null && current.nextCursor == null) ||
        current.isLoadingMore) {
      return;
    }
    emit(current.copyWith(isLoadingMore: true, clearLoadMoreError: true));
    final result = await _repository.fetchRideHistory(
      event.passengerId,
      limit: _pageSize,
      offset: current.nextOffset ?? 0,
      cursor: current.nextCursor,
      status: current.filter.serverStatus,
    );
    if (emit.isDone ||
        generation != _generation ||
        !_canLoad(event.passengerId)) {
      return;
    }
    result.fold(
      (failure) => emit(
        current.copyWith(
          loadMoreError: ErrorHandler.getErrorMessage(failure),
          isLoadingMore: false,
        ),
      ),
      (page) {
        final ridesById = <String, RideHistory>{
          for (final ride in current.isFiltered ? current.past : current.rides)
            ride.id: ride,
          for (final ride in page.items) ride.id: ride,
        };
        final loaded = _loadedState(
          page,
          rides: ridesById.values.toList(),
          base: current,
        );
        _cacheFilterPage(loaded);
        emit(loaded);
      },
    );
  }

  /// Builds the loaded state from [page], keeping the summary, filter and,
  /// when filtered, the active rides of [base].
  RideHistoryLoaded _loadedState(
    OffsetPage<RideHistory> page, {
    List<RideHistory>? rides,
    required RideHistoryLoaded base,
  }) {
    final allRides = rides ?? page.items;
    final past = allRides
        .where((r) => _pastStatuses.contains(RideStatus.fromString(r.status)))
        .toList();
    final upcoming = base.isFiltered
        ? base.upcoming
        : allRides
              .where(
                (r) =>
                    _upcomingStatuses.contains(RideStatus.fromString(r.status)),
              )
              .toList();
    return RideHistoryLoaded(
      past: past,
      upcoming: upcoming,
      hasMore: page.hasMore,
      nextOffset: page.nextOffset,
      nextCursor: page.nextCursor,
      weeklyFareAmount: base.weeklyFareAmount,
      weeklyRideCount: base.weeklyRideCount,
      filter: base.filter,
    );
  }

  void _cacheFilterPage(RideHistoryLoaded loaded) {
    _filterCache[loaded.filter] = _CachedFilterPage(
      past: List<RideHistory>.unmodifiable(loaded.past),
      hasMore: loaded.hasMore,
      nextOffset: loaded.nextOffset,
      nextCursor: loaded.nextCursor,
    );
  }

  _CachedFilterPage? _cachedOrDerivedPage(RideHistoryFilter filter) {
    final direct = _filterCache[filter];
    if (direct != null) return direct;
    if (filter == RideHistoryFilter.all) return null;
    final allPage = _filterCache[RideHistoryFilter.all];
    if (allPage == null || allPage.hasMore) return null;
    final derived = _CachedFilterPage(
      past: List<RideHistory>.unmodifiable(
        _filterPastRides(allPage.past, filter),
      ),
      hasMore: false,
      nextOffset: null,
      nextCursor: null,
    );
    _filterCache[filter] = derived;
    return derived;
  }

  List<RideHistory> _filterPastRides(
    List<RideHistory> past,
    RideHistoryFilter filter,
  ) => switch (filter) {
    RideHistoryFilter.all => past,
    RideHistoryFilter.completed =>
      past
          .where((r) => RideStatus.fromString(r.status) == RideStatus.completed)
          .toList(growable: false),
    RideHistoryFilter.cancelled =>
      past
          .where((r) => RideStatus.fromString(r.status) == RideStatus.cancelled)
          .toList(growable: false),
  };
}

final class const _CachedFilterPage({
  required this.past,
  required this.hasMore,
  required this.nextOffset,
  required this.nextCursor,
}) {
  final List<RideHistory> past;
  final bool hasMore;
  final int? nextOffset;
  final String? nextCursor;
}
