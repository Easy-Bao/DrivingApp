import 'dart:async';
import 'dart:developer' as dev;
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show kReleaseMode;
import 'package:foundation/foundation.dart';
import 'package:maps/maps.dart' show GeoMath;
import 'package:passenger/src/core/session/session_store.dart';
import 'package:passenger/src/features/active_ride/active_ride.dart';
import 'package:passenger/src/features/active_ride/domain/repositories/track_repository.dart';
import 'package:passenger/src/features/active_ride/presentation/bloc/track_driver_state.dart';

class TrackDriverSyncSession {
  TrackDriverSyncSession({
    required this.activeRideId,
    required this.fallbackDriverId,
    required this.startLat,
    required this.startLng,
    required this.endLat,
    required this.endLng,
    required this.destinationLat,
    required this.destinationLng,
    required this.generation,
    required this.repository,
    required this.sessionService,
    required this.lifecycleCoordinator,
    required this.isCurrentOperation,
    required this.onEmit,
    required this.onClearTrackingState,
    required this.onStopBackgroundTelemetry,
  }) : _lastDriverLatitude = startLat,
       _lastDriverLongitude = startLng;

  final String activeRideId;
  final String fallbackDriverId;
  final double startLat;
  final double startLng;
  final double endLat;
  final double endLng;
  final double destinationLat;
  final double destinationLng;
  final int generation;
  final TrackRepository repository;
  final SessionStore sessionService;
  final AppLifecycleCoordinator lifecycleCoordinator;
  final bool Function(int generation) isCurrentOperation;
  final void Function(TrackDriverState state) onEmit;
  final void Function(Future<void> Function() expectedResync)
  onClearTrackingState;
  final Future<void> Function() onStopBackgroundTelemetry;

  List<List<double>>? _routePoints;
  Float64List? _routeBuffer;
  RideUpdate? _lastRideUpdate;
  int? _pickupEtaSeconds;
  int? _destinationEtaSeconds;
  double _progress = 0.0;
  double _lastDriverLatitude;
  double _lastDriverLongitude;
  DateTime? _lastDriverLocationObservedAt;
  DateTime? _pickupRouteLastAttempt;
  DateTime? _destinationRouteLastAttempt;
  bool _trackingCompleted = false;
  bool _isSyncing = false;

  bool get isCompleted => _trackingCompleted;

  Future<void> sync() async {
    if (!isCurrentOperation(generation) ||
        !lifecycleCoordinator.isForeground ||
        _isSyncing ||
        _trackingCompleted ||
        activeRideId.isEmpty) {
      return;
    }

    _isSyncing = true;
    try {
      // Status and location are independent; ask for both at once.
      final locationRequest = repository.fetchDriverLocationResult(
        activeRideId,
      );
      final result = await repository.getRideStatusResult(activeRideId);
      if (!isCurrentOperation(generation)) return;
      switch (result) {
        case Err(:final failure):
          dev.log('Error fetching status update: ${failure.message}');
          return;
        case Ok(value: final rideUpdate):
          if (!isCurrentOperation(generation)) return;
          if (rideUpdate.status == RideStatus.completed) {
            await _finishTerminal(
              TrackDriverCompleted(
                driverId: rideUpdate.driverId ?? fallbackDriverId,
                driverName: rideUpdate.driverName.isNotEmpty
                    ? rideUpdate.driverName
                    : 'Driver',
              ),
              logMessage:
                  'Unable to clear the completed passenger ride locally.',
            );
            return;
          }
          if (rideUpdate.status == RideStatus.cancelled) {
            await _finishTerminal(
              const TrackDriverCanceled(canceledByPassenger: false),
              logMessage:
                  'Unable to clear the canceled passenger ride locally.',
            );
            return;
          }

          _lastRideUpdate = rideUpdate;
          await _syncActiveState(
            rideUpdate,
            locationResult: await locationRequest,
          );
      }
    } catch (error, stackTrace) {
      dev.log(
        'Error synchronizing driver tracking',
        error: error,
        stackTrace: stackTrace,
      );
    } finally {
      _isSyncing = false;
    }
  }

  Future<void> _finishTerminal(
    TrackDriverState terminalState, {
    required String logMessage,
  }) async {
    _trackingCompleted = true;
    onClearTrackingState(sync);
    try {
      await sessionService.saveActiveRideId('');
    } catch (error, stackTrace) {
      dev.log(logMessage, error: error, stackTrace: stackTrace);
    }
    if (!isCurrentOperation(generation)) return;
    await onStopBackgroundTelemetry();
    if (!isCurrentOperation(generation)) return;
    onEmit(terminalState);
  }

  /// Shows a driver position pushed over the live connection, without asking
  /// the server for it. Ignored until the first status check has run, and
  /// for positions older than the one already shown.
  Future<void> applyDriverLocation(DriverLocation location) async {
    final rideUpdate = _lastRideUpdate;
    if (rideUpdate == null ||
        _isSyncing ||
        _trackingCompleted ||
        !isCurrentOperation(generation) ||
        !lifecycleCoordinator.isForeground) {
      return;
    }
    final shownAt = _lastDriverLocationObservedAt;
    final observedAt = location.observedAt;
    if (shownAt != null && observedAt != null && observedAt.isBefore(shownAt)) {
      return;
    }
    _isSyncing = true;
    try {
      await _syncActiveState(rideUpdate, locationResult: Ok(location));
    } finally {
      _isSyncing = false;
    }
  }

  Future<void> _syncActiveState(
    RideUpdate rideUpdate, {
    required Result<DriverLocation, DomainFailure> locationResult,
  }) async {
    // A status transition is authoritative even when the location endpoint is
    // temporarily unavailable. Keep the last known coordinate so states such
    // as `arrived` still reach the UI.
    var resolvedDriverLat = _lastDriverLatitude;
    var resolvedDriverLng = _lastDriverLongitude;
    var locationFetched = false;

    switch (locationResult) {
      case Err(:final failure):
        dev.log('Error fetching coordinate location: ${failure.message}');
      case Ok(value: final coordinate):
        resolvedDriverLat = coordinate.latitude;
        resolvedDriverLng = coordinate.longitude;
        _lastDriverLatitude = coordinate.latitude;
        _lastDriverLongitude = coordinate.longitude;
        _lastDriverLocationObservedAt = coordinate.observedAt;
        locationFetched = true;
    }

    final targetLatitude =
        rideUpdate.destinationLat ??
        (destinationLat == 0 ? null : destinationLat);
    final targetLongitude =
        rideUpdate.destinationLng ??
        (destinationLng == 0 ? null : destinationLng);
    final now = DateTime.now();

    if (locationFetched &&
        rideUpdate.status != RideStatus.inTransit &&
        _shouldRefreshRoute(
          _pickupRouteLastAttempt,
          now,
          resolvedDriverLat,
          resolvedDriverLng,
        )) {
      _pickupRouteLastAttempt = now;
      final candidate = await repository.getDriverRoute(
        startLat: resolvedDriverLat,
        startLng: resolvedDriverLng,
        endLat: endLat,
        endLng: endLng,
      );
      if (!isCurrentOperation(generation)) return;
      if (candidate != null && _hasRouteGeometry(candidate.points)) {
        _setRoute(candidate.points);
        _pickupEtaSeconds = candidate.durationSeconds;
      }
    }
    if (locationFetched &&
        rideUpdate.status == RideStatus.inTransit &&
        targetLatitude != null &&
        targetLongitude != null &&
        _shouldRefreshRoute(
          _destinationRouteLastAttempt,
          now,
          resolvedDriverLat,
          resolvedDriverLng,
        )) {
      _destinationRouteLastAttempt = now;
      final candidate = await repository.getDriverRoute(
        startLat: resolvedDriverLat,
        startLng: resolvedDriverLng,
        endLat: targetLatitude,
        endLng: targetLongitude,
      );
      if (!isCurrentOperation(generation)) return;
      if (candidate != null && _hasRouteGeometry(candidate.points)) {
        _setRoute(candidate.points);
        _destinationEtaSeconds = candidate.durationSeconds;
        _progress = 0;
      }
    }

    final eta = _etaLabelFor(rideUpdate.status);
    if (!isCurrentOperation(generation) || !lifecycleCoordinator.isForeground) {
      return;
    }

    if (!kReleaseMode) {
      final observedAt = _lastDriverLocationObservedAt;
      dev.Timeline.instantSync(
        'passenger.active_trip.displayed_location',
        arguments: {
          'location_age_ms': observedAt == null
              ? null
              : DateTime.now().difference(observedAt).inMilliseconds,
        },
      );
    }

    final trackingState = rideUpdate.status == RideStatus.inTransit
        ? TrackDriverTripInProgress(
            driverLat: resolvedDriverLat,
            driverLng: resolvedDriverLng,
            progress: _progress,
            eta: eta,
            routePoints: _routePoints,
            driverName: rideUpdate.driverName,
            vehiclePlate: rideUpdate.vehiclePlate,
            vehicleType: rideUpdate.vehicleType,
          )
        : TrackDriverInProgress(
            driverLat: resolvedDriverLat,
            driverLng: resolvedDriverLng,
            progress: _progress,
            eta: eta,
            routePoints: _routePoints,
            status: rideUpdate.status,
            driverName: rideUpdate.driverName,
            vehiclePlate: rideUpdate.vehiclePlate,
            vehicleType: rideUpdate.vehicleType,
          );
    onEmit(trackingState);
  }

  void _setRoute(List<List<double>> points) {
    _routePoints = points;
    _routeBuffer = Float64List.fromList([
      for (final point in points) ...[point[0], point[1]],
    ]);
  }

  /// A drawn route is redrawn only when the driver leaves it or it is due a
  /// traffic refresh. Without one, a failed request is retried shortly.
  bool _shouldRefreshRoute(
    DateTime? lastAttempt,
    DateTime now,
    double driverLatitude,
    double driverLongitude,
  ) {
    if (lastAttempt == null) return true;
    final age = now.difference(lastAttempt);
    final route = _routeBuffer;
    if (route == null) return age >= routeRetryInterval;
    if (age >= routeRefreshInterval) return true;
    return age >= routeRetryInterval &&
        GeoMath.distanceToPolylineMeters(
              driverLatitude,
              driverLongitude,
              route,
            ) >
            offRouteThresholdMeters;
  }

  static const routeRetryInterval = Duration(seconds: 6);
  static const routeRefreshInterval = Duration(seconds: 30);
  static const offRouteThresholdMeters = 60.0;

  static bool _hasRouteGeometry(List<List<double>>? points) {
    if (points == null || points.length < 2) return false;
    var validCount = 0;
    for (final point in points) {
      if (point.length >= 2 &&
          point[0].isFinite &&
          point[1].isFinite &&
          point[0] >= -180 &&
          point[0] <= 180 &&
          point[1] >= -90 &&
          point[1] <= 90) {
        if (++validCount >= 2) return true;
      }
    }
    return false;
  }

  String _etaLabelFor(RideStatus status) => formatEtaMinutes(switch (status) {
    RideStatus.accepted => _pickupEtaSeconds,
    RideStatus.inTransit => _destinationEtaSeconds,
    _ => null,
  });

  static String formatEtaMinutes(int? seconds) {
    if (seconds == null || seconds <= 0) return '';
    final minutes = (seconds / 60).ceil();
    return '$minutes min';
  }
}
