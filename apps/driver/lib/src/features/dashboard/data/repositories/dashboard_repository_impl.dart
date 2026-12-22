// ignore_for_file: prefer_initializing_formals

import 'dart:async';
import 'dart:developer' as dev;

import 'package:dio/dio.dart';
import 'package:driver/src/core/session/session_store.dart';
import 'package:driver/src/core/session/storage_keys.dart';
import 'package:driver/src/core/telemetry/background_telemetry.dart';
import 'package:driver/src/features/active_ride/active_ride.dart';
import 'package:driver/src/features/active_ride/domain/repositories/ride_repository.dart';
import 'package:driver/src/features/credits/domain/failures/insufficient_credits_failure.dart';
import 'package:driver/src/features/dashboard/data/datasources/availability_remote_data_source.dart';
import 'package:driver/src/features/dashboard/data/datasources/ride_offer_remote_data_source.dart';
import 'package:driver/src/features/dashboard/domain/entities/dashboard_stats.dart';
import 'package:driver/src/features/dashboard/domain/entities/dispatch_snapshot.dart';
import 'package:driver/src/features/dashboard/domain/repositories/dashboard_repository.dart';
import 'package:driver/src/features/performance/domain/repositories/performance_repository.dart';
import 'package:driver/src/features/profile/domain/failures/profile_photo_required_failure.dart';
import 'package:driver/src/features/ride_history/domain/repositories/ride_history_repository.dart';
import 'package:foundation/foundation.dart';

final class DashboardRepositoryImpl implements DashboardRepository {
  DashboardRepositoryImpl({
    required PerformanceRepository performanceRepository,
    required RideHistoryRepository rideHistoryRepository,
    required AvailabilityRemoteDataSource availabilityDataSource,
    required RideOfferRemoteDataSource rideOfferDataSource,
    required RideRepository rideRepository,
    required SessionStore sessionService,
    BackgroundTelemetry? backgroundTelemetryService,
    DateTime Function()? now,
    Duration? maxInactivityDuration,
  }) : _performanceRepository = performanceRepository,
       _rideHistoryRepository = rideHistoryRepository,
       _availabilityDataSource = availabilityDataSource,
       _rideOfferDataSource = rideOfferDataSource,
       _rideRepository = rideRepository,
       _sessionService = sessionService,
       _backgroundTelemetryService = backgroundTelemetryService,
       _now = now ?? DateTime.now,
       _maxInactivityDuration =
           maxInactivityDuration ?? defaultMaxInactivityDuration;

  static const defaultMaxInactivityDuration = Duration(minutes: 3);

  final PerformanceRepository _performanceRepository;
  final RideHistoryRepository _rideHistoryRepository;
  final AvailabilityRemoteDataSource _availabilityDataSource;
  final RideOfferRemoteDataSource _rideOfferDataSource;
  final RideRepository _rideRepository;
  final SessionStore _sessionService;
  final BackgroundTelemetry? _backgroundTelemetryService;
  final DateTime Function() _now;
  final Duration _maxInactivityDuration;

  Failure _mapExceptionToFailure(Object error) => switch (error) {
    final DioException exception => _mapDioFailure(exception),
    final ServerException exception => _mapServerFailure(exception),
    final DataParsingException exception => FailureMapper.fromException(
      exception,
      validationMessage:
          'Driver availability data is invalid. Please try again.',
    ),
    CacheException() => const AuthFailure(
      'Driver session is unavailable. Please sign in again.',
    ),
    _ => const ServerFailure(
      'Unable to update your driver availability. Please try again.',
    ),
  };

  Failure _mapDioFailure(DioException error) {
    final statusCode = error.response?.statusCode;
    if (statusCode == null && _isTimeout(error.type)) {
      return const ServerFailure.withStatusCode(
        'Driver availability request timed out.',
        504,
      );
    }

    return switch (statusCode) {
      401 => const AuthFailure(
        'Session expired or unauthorized. Please sign in again.',
      ),
      402 => const InsufficientCreditsFailure(),
      403 => const ServerFailure.withStatusCode(
        'Driver availability access is restricted.',
        403,
      ),
      409 => const BusinessRuleFailure(
        'Finish your active ride before going offline.',
      ),
      422 when _responseCode(error) == ProfilePhotoRequiredFailure.code =>
        const ProfilePhotoRequiredFailure(),
      400 || 422 => ValidationFailure(
        _safeAvailabilityMessage(error.response?.data) ??
            'The online status request was invalid. Please try again.',
      ),
      404 => const ServerFailure.withStatusCode(
        'Driver availability endpoint was not found. Check that the API services are running.',
        404,
      ),
      null => FailureMapper.fromException(
        error,
        serverMessage:
            'Unable to update your driver availability. Please try again.',
      ),
      final statusCode => ServerFailure.withStatusCode(
        'Unable to update your driver availability. Please try again.',
        statusCode,
      ),
    };
  }

  Failure _mapServerFailure(ServerException error) =>
      switch (error.statusCode) {
        401 => const AuthFailure(
          'Session expired or unauthorized. Please sign in again.',
        ),
        402 => const InsufficientCreditsFailure(),
        403 => const ServerFailure.withStatusCode(
          'Driver availability access is restricted.',
          403,
        ),
        400 || 422 => const ValidationFailure(
          'Unable to update your driver availability. Please try again.',
        ),
        _ => FailureMapper.fromException(
          error,
          serverMessage:
              'Unable to update your driver availability. Please try again.',
        ),
      };

  bool _isTimeout(DioExceptionType type) => switch (type) {
    DioExceptionType.connectionTimeout ||
    DioExceptionType.sendTimeout ||
    DioExceptionType.receiveTimeout => true,
    _ => false,
  };

  Object? _responseCode(DioException error) => switch (error.response?.data) {
    {'code': final Object? code} => code,
    _ => null,
  };

  String? _safeAvailabilityMessage(Object? responseData) {
    if (responseData is! Map) return null;
    final rawMessage = responseData['error'] ?? responseData['message'];
    if (rawMessage is! String) return null;

    return switch (rawMessage.trim().toLowerCase()) {
      'is_online is required' || 'invalid online status' =>
        'The online status request was invalid. Please try again.',
      'driver profile required' =>
        'Your account is not configured as a driver.',
      _ => null,
    };
  }

  Future<String> _getDriverId() async {
    try {
      return await _sessionService.readDriverId() ?? '';
    } catch (error) {
      throw CacheException(
        message: 'Failed to access secure storage session: $error',
      );
    }
  }

  @override
  Future<Result<bool, Failure>> getPersistedOnlineStatus() async {
    try {
      final isOnline = await _sessionService.readDriverOnlineStatus() ?? false;
      if (!isOnline) {
        return const Ok(false);
      }

      final activeRideId = await _sessionService.readActiveRideId();
      if (activeRideId != null && activeRideId.trim().isNotEmpty) {
        await _sessionService.saveDriverLastActive(_now());
        return const Ok(true);
      }

      final lastActive = await _sessionService.readDriverLastActive();
      final now = _now();
      if (lastActive == null ||
          now.difference(lastActive) > _maxInactivityDuration) {
        dev.log(
          'Driver online status expired due to inactivity: '
          'lastActive=$lastActive, now=$now, maxInactivity=$_maxInactivityDuration',
        );
        final driverId = await _getDriverId();
        await _clearOnlinePresence(driverId: driverId, markServerOffline: true);
        return const Ok(false);
      }

      await _sessionService.saveDriverLastActive(now);
      return const Ok(true);
    } catch (error) {
      return Err(_mapExceptionToFailure(error));
    }
  }

  @override
  Future<Result<void, Failure>> recordActivity() async {
    try {
      final isOnline = await _sessionService.readDriverOnlineStatus() ?? false;
      if (isOnline) {
        await _sessionService.saveDriverLastActive(_now());
      }
      return const Ok(null);
    } catch (error) {
      return Err(_mapExceptionToFailure(error));
    }
  }

  Future<void> _clearOnlinePresence({
    required String driverId,
    required bool markServerOffline,
  }) async {
    // Persist offline first so any in-flight background isolate tick observes
    // it before sending another heartbeat.
    try {
      await _sessionService.saveDriverOnlineStatus(false);
      await _sessionService.clearDriverLastActive();
    } catch (error) {
      dev.log('Unable to persist offline driver status: $error');
    }

    if (markServerOffline) {
      try {
        await _availabilityDataSource.updateOnlineStatus(
          driverId: driverId,
          isOnline: false,
        );
      } catch (error) {
        dev.log('Unable to mark driver offline during cleanup: $error');
      }
    }

    try {
      final result = await _rideRepository.clearDriverLocationResult();
      result.fold(
        (failure) => dev.log(
          'Unable to remove driver location during cleanup: ${failure.message}',
        ),
        (_) {},
      );
    } catch (error) {
      dev.log('Unable to remove driver location during cleanup: $error');
    }
    try {
      await _backgroundTelemetryService?.stop();
    } catch (error) {
      dev.log('Unable to stop background telemetry: $error');
    }
  }

  Future<void> _publishInitialLocation({
    required double lat,
    required double lng,
  }) async {
    if (lat == 0 && lng == 0) return;
    try {
      final result = await _rideRepository.publishDriverLocationResult(
        latitude: lat,
        longitude: lng,
      );
      result.fold(
        (failure) => dev.log(
          'Unable to publish initial driver location: ${failure.message}',
        ),
        (_) {},
      );
    } catch (error, stackTrace) {
      dev.log(
        'Unable to publish initial driver location.',
        error: error,
        stackTrace: stackTrace,
      );
    }
  }

  Future<void> _startBackgroundTelemetry() async {
    try {
      await _backgroundTelemetryService?.start();
    } catch (error, stackTrace) {
      dev.log(
        'Unable to start background driver telemetry.',
        error: error,
        stackTrace: stackTrace,
      );
    }
  }

  Future<void> _persistOnlineState() async {
    try {
      await _sessionService.saveDriverOnlineStatus(true);
      await _sessionService.saveDriverLastActive(_now());
    } catch (error) {
      dev.log('Unable to persist driver online status: $error');
    }
  }

  @override
  Future<Result<void, Failure>> updateOnlineStatus({
    required bool isOnline,
    required double lat,
    required double lng,
    bool forceLocalOffline = false,
  }) async {
    final String driverId;
    try {
      driverId = await _getDriverId();
    } catch (error) {
      return Err(_mapExceptionToFailure(error));
    }
    if (driverId.isEmpty) {
      return const Err(
        AuthFailure('Driver session is unavailable. Please sign in again.'),
      );
    }

    if (!isOnline) {
      try {
        await _availabilityDataSource.updateOnlineStatus(
          driverId: driverId,
          isOnline: false,
        );
      } catch (error) {
        if (forceLocalOffline) {
          await _clearOnlinePresence(
            driverId: driverId,
            markServerOffline: false,
          );
        }
        return Err(_mapExceptionToFailure(error));
      }
      await _clearOnlinePresence(driverId: driverId, markServerOffline: false);
      return const Ok(null);
    }

    try {
      await _availabilityDataSource.updateOnlineStatus(
        driverId: driverId,
        isOnline: true,
      );

      await _persistOnlineState();
      unawaited(_publishInitialLocation(lat: lat, lng: lng));
      unawaited(_startBackgroundTelemetry());
      return const Ok(null);
    } catch (error) {
      await _clearOnlinePresence(driverId: driverId, markServerOffline: true);
      return Err(_mapExceptionToFailure(error));
    }
  }

  @override
  Future<Result<void, Failure>> publishDriverLocation({
    required double lat,
    required double lng,
  }) async {
    if (lat == 0 && lng == 0) return const Ok(null);
    return _rideRepository.publishDriverLocation(latitude: lat, longitude: lng);
  }

  @override
  Future<Result<DashboardStats, Failure>> getDashboardStats() async {
    try {
      final driverId = await _getDriverId();
      if (driverId.isEmpty) {
        return const Err(
          AuthFailure('Driver session is unavailable. Please sign in again.'),
        );
      }
      return (await _performanceRepository.fetchStats(driverId)).map(
        (stats) => DashboardStats(
          earnings: stats.todayEarningsAmount / 100,
          completedTrips: stats.todayCompletedTrips,
        ),
      );
    } catch (error) {
      return Err(
        _mapDashboardReadFailure(error, 'Unable to load driver statistics.'),
      );
    }
  }

  @override
  Future<Result<DispatchSnapshot, Failure>> getDispatchSnapshot({
    bool includeOffers = true,
    int limit = 10,
  }) async {
    try {
      final driverId = await _getDriverId();
      if (driverId.isEmpty) {
        return const Err(
          AuthFailure('Driver session is unavailable. Please sign in again.'),
        );
      }
      final (tripResult, offers) = await (
        _rideHistoryRepository.fetchTripHistory(
          driverId,
          limit: limit,
          activeOnly: true,
        ),
        includeOffers
            ? _loadDispatchOffers()
            : Future<List<Map<String, dynamic>>?>.value(),
      ).wait;
      return await tripResult.fold(Err.new, (page) {
        final activeRides = page.items
            .map(RideSnapshot.fromJson)
            .toList(growable: false);
        return Ok(
          DispatchSnapshot(
            activeRides: List.unmodifiable(activeRides),
            rideOffers: offers,
          ),
        );
      });
    } catch (error) {
      return Err(
        _mapDashboardReadFailure(error, 'Unable to load active trips.'),
      );
    }
  }

  Failure _mapDashboardReadFailure(Object error, String message) {
    if (error is CacheException) return _mapExceptionToFailure(error);
    return FailureMapper.fromException(error, serverMessage: message);
  }

  Future<List<Map<String, dynamic>>?> _loadDispatchOffers() async {
    try {
      return await _rideOfferDataSource.fetchActiveBids();
    } catch (error, stackTrace) {
      dev.log(
        'Unable to refresh ride offers.',
        error: error,
        stackTrace: stackTrace,
      );
      return null;
    }
  }

  @override
  Future<Result<void, Failure>> submitRideOffer({
    required String sessionId,
    required double farePesos,
  }) async {
    if (sessionId.trim().isEmpty || !farePesos.isFinite || farePesos <= 0) {
      return const Err(
        ValidationFailure('Unable to send your offer. Try again.'),
      );
    }
    try {
      final driverId = await _sessionService.readDriverId();
      final profile = driverId == null
          ? <String, dynamic>{}
          : await _sessionService.readProfile(driverId);
      final accepted = await _rideOfferDataSource.placeBid(
        sessionId: sessionId,
        driverName: SafeParse.toStringValue(profile[StorageKeys.driverName]),
        plateNumber: SafeParse.toStringValue(profile[StorageKeys.plateNumber]),
        vehicleType: SafeParse.toStringValue(profile[StorageKeys.vehicleType]),
        offerPrice: farePesos,
      );
      return accepted
          ? const Ok(null)
          : const Err(ServerFailure('The ride offer was not accepted.'));
    } catch (error) {
      final status = switch (error) {
        DioException(:final response) => response?.statusCode,
        ServerException(:final statusCode) => statusCode,
        _ => null,
      };
      return Err(switch (status) {
        402 => const InsufficientCreditsFailure(),
        404 => const BusinessRuleFailure(
          'This ride request is no longer available.',
        ),
        409 => const BusinessRuleFailure(
          'This offer conflicts with the current ride request.',
        ),
        _ => FailureMapper.fromException(
          error,
          serverMessage: 'Unable to submit your ride offer. Please try again.',
          validationMessage: 'Check the ride offer and try again.',
        ),
      });
    }
  }

  @override
  Future<Result<void, Failure>> withdrawRideOffer(String sessionId) async {
    if (sessionId.trim().isEmpty) {
      return const Err(
        ValidationFailure('This ride request is no longer available.'),
      );
    }
    try {
      await _rideOfferDataSource.withdrawOffer(sessionId);
      return const Ok(null);
    } catch (error) {
      return Err(
        FailureMapper.fromException(
          error,
          serverMessage: 'Unable to withdraw your offer. Please try again.',
        ),
      );
    }
  }

  @override
  Future<Result<void, Failure>> declineRideRequest(String sessionId) async {
    if (sessionId.trim().isEmpty) {
      return const Err(
        ValidationFailure('This ride request is no longer available.'),
      );
    }
    try {
      await _rideOfferDataSource.declineRequest(sessionId);
      return const Ok(null);
    } catch (error) {
      return Err(
        FailureMapper.fromException(
          error,
          serverMessage:
              'Unable to decline this ride request. Please try again.',
        ),
      );
    }
  }

  @override
  Future<Result<RideSnapshot, Failure>> fetchRide(String rideId) {
    return _rideRepository.fetchRide(rideId);
  }
}
