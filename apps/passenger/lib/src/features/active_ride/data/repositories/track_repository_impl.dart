import 'package:dio/dio.dart';
import 'package:foundation/foundation.dart';
import 'package:maps/maps.dart';
import 'package:passenger/src/features/active_ride/active_ride.dart';
import 'package:passenger/src/features/active_ride/data/datasources/ride_remote_data_source.dart';
import 'package:passenger/src/features/active_ride/data/dto/ride_dto.dart';
import 'package:passenger/src/features/active_ride/data/dto/ride_update_dto.dart';
import 'package:passenger/src/features/active_ride/domain/repositories/track_repository.dart';

final class TrackRepositoryImpl({required this._remoteDataSource})
    implements TrackRepository {
  final RideRemoteDataSource _remoteDataSource;

  @override
  Future<DriverRoute?> getDriverRoute({
    required double startLat,
    required double startLng,
    required double endLat,
    required double endLng,
  }) async {
    try {
      final route = await MapProvider.getRoute(
        startLat,
        startLng,
        endLat,
        endLng,
      );
      if (route != null && route.hasGeometry) {
        return (
          points: route.validPolylinePoints,
          durationSeconds: route.durationSeconds,
        );
      }
      return null;
    } catch (error) {
      return null;
    }
  }

  @override
  Future<Result<RideUpdate, Failure>> getRideStatusUpdate(String rideId) async {
    try {
      final data = await _remoteDataSource.fetchRide(rideId);
      if (data != null) {
        return Ok(RideUpdateDto.fromJson(data).toDomain());
      }
      return const Err(ServerFailure('Unable to load your ride. Try again.'));
    } catch (error) {
      return Err(
        FailureMapper.fromException(
          error,
          serverMessage: 'Ride status unavailable. Try again.',
        ),
      );
    }
  }

  @override
  Future<Result<RideSnapshot, Failure>> fetchRide(String rideId) async {
    try {
      final data = await _remoteDataSource.fetchRide(rideId);
      if (data == null) {
        return const Err(ServerFailure('Unable to load your ride. Try again.'));
      }
      final ride = RideDto.fromJson(data, fallbackId: rideId).toDomain();
      if (ride.id.isEmpty || ride.status.isEmpty) {
        return const Err(
          ValidationFailure('Unable to load your ride. Try again.'),
        );
      }
      return Ok(ride);
    } catch (error) {
      return Err(
        FailureMapper.fromException(
          error,
          serverMessage: 'Unable to load ride details. Try again.',
        ),
      );
    }
  }

  @override
  Future<Result<RideCounterparty, Failure>> fetchCounterparty(
    String rideId,
  ) async {
    try {
      return Ok(
        RideCounterparty.fromJson(
          await _remoteDataSource.fetchCounterparty(rideId),
        ),
      );
    } catch (error) {
      return Err(
        FailureMapper.fromException(
          error,
          serverMessage: 'Unable to load driver details. Try again.',
        ),
      );
    }
  }

  @override
  Future<Result<DriverLocation, Failure>> fetchDriverLocation(
    String rideId,
  ) async {
    try {
      final locationData = await _remoteDataSource.fetchDriverLocation(rideId);
      final latitude = SafeParse.toNullableDouble(
        locationData?['latitude'] ?? locationData?['lat'],
      );
      final longitude = SafeParse.toNullableDouble(
        locationData?['longitude'] ?? locationData?['lng'],
      );
      if (latitude != null && longitude != null) {
        final rawObservedAt = locationData?['observed_at'];
        final observedAt = rawObservedAt is String
            ? DateTime.tryParse(rawObservedAt)
            : null;
        return Ok(
          DriverLocation(
            latitude: latitude.toDouble(),
            longitude: longitude.toDouble(),
            observedAt: observedAt,
          ),
        );
      }
      return const Err(
        ServerFailure('Driver location unavailable. Try again.'),
      );
    } catch (error) {
      return Err(
        FailureMapper.fromException(
          error,
          serverMessage: 'Driver location unavailable. Try again.',
        ),
      );
    }
  }

  @override
  Future<Result<void, Failure>> updateRideStatus(
    String rideId,
    RideStatus status,
  ) async {
    try {
      final success = await _remoteDataSource.updateStatus(
        rideId,
        status.value,
      );
      if (success) {
        return const Ok(null);
      }
      return const Err(ServerFailure('Unable to update the ride. Try again.'));
    } catch (error) {
      return Err(
        FailureMapper.fromException(
          error,
          serverMessage: 'Unable to update the ride. Try again.',
        ),
      );
    }
  }

  @override
  Future<Result<void, Failure>> cancelRide({
    required String rideId,
    required String reason,
    String details = '',
  }) async {
    try {
      final success = await _remoteDataSource.cancelRide(
        rideId: rideId,
        reason: reason,
        details: details,
      );
      if (success) {
        return const Ok(null);
      }
      return const Err(ServerFailure('The ride could not be cancelled.'));
    } catch (error) {
      return Err(
        FailureMapper.fromException(
          error,
          serverMessage: 'Unable to cancel the ride. Try again.',
        ),
      );
    }
  }

  @override
  Future<Result<void, Failure>> emergencyStop({
    required String rideId,
    required String reason,
    String details = '',
  }) async {
    try {
      final data = await _remoteDataSource.emergencyStop(
        rideId: rideId,
        reason: reason,
        details: details,
      );
      final status = SafeParse.toStringValue(data['status']).toLowerCase();
      final responseReason = SafeParse.toStringValue(
        data['cancellation_reason'],
      ).toLowerCase();
      final responsibility = SafeParse.toStringValue(
        data['cancellation_responsibility'],
      ).toLowerCase();
      if (status != 'cancelled' ||
          responseReason != reason.trim().toLowerCase() ||
          responsibility != 'safety_related') {
        return const Err(
          ValidationFailure('Unable to send the emergency stop. Try again.'),
        );
      }
      return const Ok(null);
    } catch (error) {
      return Err(
        FailureMapper.fromException(
          error,
          serverMessage: 'Unable to end the ride. Try again.',
        ),
      );
    }
  }

  @override
  Future<Result<void, Failure>> createSafetyReport({
    required String rideId,
    required String category,
    required String description,
  }) async {
    try {
      final data = await _remoteDataSource.createSafetyReport(
        rideId: rideId,
        category: category,
        description: description,
      );
      final reportId = SafeParse.toNullableDouble(data['id']);
      final status = SafeParse.toStringValue(data['status']).toLowerCase();
      if (reportId == null || reportId <= 0 || status != 'submitted') {
        return const Err(
          ValidationFailure('Unable to send the safety report. Try again.'),
        );
      }
      return const Ok(null);
    } catch (error) {
      return Err(
        FailureMapper.fromException(
          error,
          serverMessage: 'Unable to submit the safety report right now.',
          validationMessage: 'Choose a reason and describe what happened.',
        ),
      );
    }
  }

  @override
  Future<Result<LostItemReport, Failure>> reportLostItem({
    required String rideId,
    required String description,
  }) async {
    try {
      final data = await _remoteDataSource.reportLostItem(
        rideId: rideId,
        description: description,
      );
      final report = LostItemReport.fromJson(data);
      if (report.id.isEmpty) {
        return const Err(
          ServerFailure('Unable to send the report. Try again.'),
        );
      }
      return Ok(report);
    } catch (error) {
      final message = switch (error) {
        DioException(response: Response(statusCode: 403)) =>
          'Lost items can be reported within 7 days of a completed trip.',
        DioException(response: Response(statusCode: 409)) =>
          'You already reported a lost item for this trip.',
        _ => null,
      };
      if (message != null) return Err(BusinessRuleFailure(message));
      return Err(
        FailureMapper.fromException(
          error,
          serverMessage: 'Unable to send the report. Try again.',
          validationMessage: 'Describe the item in 500 characters or fewer.',
        ),
      );
    }
  }

  @override
  Future<Result<LostItemReport?, Failure>> fetchLostItem(String rideId) async {
    try {
      final data = await _remoteDataSource.fetchLostItem(rideId);
      if (data == null) return const Ok(null);
      return Ok(LostItemReport.fromJson(data));
    } catch (error) {
      return Err(
        FailureMapper.fromException(
          error,
          serverMessage: 'Lost item status is unavailable.',
        ),
      );
    }
  }

  @override
  Future<Result<void, Failure>> publishPassengerLocation({
    required String rideId,
    required double latitude,
    required double longitude,
  }) async {
    try {
      final sent = await _remoteDataSource.sendPassengerLocation(
        rideId: rideId,
        latitude: latitude,
        longitude: longitude,
      );
      return sent
          ? const Ok(null)
          : const Err(
              NetworkFailure('Unable to share your current trip location.'),
            );
    } catch (error) {
      return Err(
        FailureMapper.fromException(
          error,
          serverMessage: 'Unable to share your current trip location.',
        ),
      );
    }
  }
}
