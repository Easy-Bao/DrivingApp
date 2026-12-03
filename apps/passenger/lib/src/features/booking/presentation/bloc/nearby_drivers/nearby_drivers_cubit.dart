import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:foundation/foundation.dart';
import 'package:passenger/src/features/booking/domain/entities/driver.dart';
import 'package:passenger/src/features/booking/domain/repositories/driver_repository.dart';

final class const NearbyDriversState({
  this.drivers = const [],
  this.isLoading = false,
  this.hasLoaded = false,
  this.errorMessage,
}) extends Equatable {
  final List<Driver> drivers;
  final bool isLoading;
  final bool hasLoaded;
  final String? errorMessage;

  @override
  List<Object?> get props => [drivers, isLoading, hasLoaded, errorMessage];
}

class NearbyDriversCubit extends Cubit<NearbyDriversState> {
  NearbyDriversCubit({
    required this._repository,
    required this._lifecycleCoordinator,
    required this._latitude,
    required this._longitude,
  }) : super(const NearbyDriversState()) {
    _refreshTask = _createRefreshTask();
  }

  final DriverRepository _repository;
  final AppLifecycleCoordinator _lifecycleCoordinator;
  final double _latitude;
  final double _longitude;
  late AppLifecyclePeriodicTask _refreshTask;
  bool _stopped = false;

  AppLifecyclePeriodicTask _createRefreshTask() => AppLifecyclePeriodicTask(
    lifecycleCoordinator: _lifecycleCoordinator,
    interval: const Duration(seconds: 10),
    onTick: refresh,
    runImmediately: true,
  );

  void start() {
    if (isClosed) return;
    // A stopped task cannot run again, so a restart needs a fresh one.
    if (_stopped) {
      _stopped = false;
      _refreshTask = _createRefreshTask();
    }
    _refreshTask.start();
  }

  /// Pauses refreshing; the drivers already shown stay on screen.
  void stop() {
    if (_stopped) return;
    _stopped = true;
    unawaited(_refreshTask.dispose());
  }

  Future<void> refresh() async {
    if (isClosed || state.isLoading || !_lifecycleCoordinator.isForeground) {
      return;
    }
    emit(
      NearbyDriversState(
        drivers: state.drivers,
        hasLoaded: state.hasLoaded,
        isLoading: true,
      ),
    );
    final result = await _repository.getNearbyDriversResult(
      lat: _latitude,
      lng: _longitude,
    );
    if (isClosed) return;
    result.fold(
      (failure) => emit(
        NearbyDriversState(
          drivers: state.drivers,
          hasLoaded: state.hasLoaded,
          errorMessage: ErrorHandler.getErrorMessage(failure),
        ),
      ),
      (drivers) {
        final byId = {for (final driver in drivers) driver.id: driver};
        final sorted = byId.values.toList()
          ..sort((a, b) => a.distanceKm.compareTo(b.distanceKm));
        emit(
          NearbyDriversState(
            drivers: List.unmodifiable(sorted),
            hasLoaded: true,
          ),
        );
      },
    );
  }

  @override
  Future<void> close() async {
    await _refreshTask.dispose();
    return super.close();
  }
}
