import 'dart:developer' as developer;

import 'package:foundation/foundation.dart';
import 'package:maps/maps.dart';
import 'package:passenger/src/features/booking/booking.dart';
import 'package:passenger/src/features/booking/data/datasources/driver_discovery_remote_data_source.dart';
import 'package:passenger/src/features/booking/data/repositories/booking_failure_mapper.dart';
import 'package:passenger/src/features/booking/domain/repositories/driver_repository.dart';

final class DriverRepositoryImpl({
  required this._discoveryDataSource,
  required this._locationRepository,
}) implements DriverRepository {
  final DriverDiscoveryRemoteDataSource _discoveryDataSource;
  final LocationRepository _locationRepository;

  Future<Result<List<Driver>, Failure>>? _activeNearbyLookup;
  ({double lat, double lng})? _activeNearbyCoordinates;
  Future<void> _backgroundSearchUpdate = Future.value();

  Failure _mapExceptionToFailure(Object error) => mapBookingFailure(
    error,
    permissionMessage: 'You do not have permission to view nearby drivers.',
    timeoutMessage: 'Driver availability request timed out.',
    networkMessage: 'Unable to check nearby drivers. Check your connection.',
    serverMessage: 'Unable to check drivers. Try again.',
    validationFailure: const ValidationFailure(
      'Unable to load nearby drivers. Try again.',
    ),
    parsingMessage: 'Unable to load nearby drivers. Try again.',
    handleCache: true,
  );

  @override
  Future<Result<List<Driver>, Failure>> getNearbyDrivers({
    required double lat,
    required double lng,
  }) async {
    if (!_isValidCoordinate(lat, lng)) {
      return const Err(
        ValidationFailure('Set your pickup location and try again.'),
      );
    }

    final activeLookup = _activeNearbyLookup;
    final activeCoordinates = _activeNearbyCoordinates;
    if (activeLookup != null &&
        activeCoordinates?.lat == lat &&
        activeCoordinates?.lng == lng) {
      return activeLookup;
    }

    final lookup = _loadNearbyDrivers(lat: lat, lng: lng);
    _activeNearbyLookup = lookup;
    _activeNearbyCoordinates = (lat: lat, lng: lng);
    try {
      return await lookup;
    } catch (error) {
      return Err(_mapExceptionToFailure(error));
    } finally {
      if (identical(_activeNearbyLookup, lookup)) {
        _activeNearbyLookup = null;
        _activeNearbyCoordinates = null;
      }
    }
  }

  @override
  Future<void> continueSearchInBackground({
    required double lat,
    required double lng,
  }) => _updateBackgroundSearch(
    () => _discoveryDataSource.continueSearch(latitude: lat, longitude: lng),
  );

  @override
  Future<void> stopBackgroundSearch() =>
      _updateBackgroundSearch(_discoveryDataSource.stopSearch);

  Future<void> _updateBackgroundSearch(Future<void> Function() update) {
    return _backgroundSearchUpdate = _backgroundSearchUpdate.then((_) async {
      try {
        await update();
      } catch (error) {
        developer.log('Background driver search update failed: $error');
      }
    });
  }

  Future<Result<List<Driver>, Failure>> _loadNearbyDrivers({
    required double lat,
    required double lng,
  }) async {
    try {
      final nearbyPoints = await _discoveryDataSource.fetchNearbyDrivers(
        latitude: lat,
        longitude: lng,
      );
      final validPoints = <Map<String, dynamic>>[];
      final seenDriverIds = <String>{};
      for (final rawPoint in nearbyPoints) {
        final driverId = _stringValue(
          rawPoint['driver_id'] ?? rawPoint['driverId'],
        );
        final pointLat = SafeParse.toNullableDouble(
          rawPoint['latitude'] ?? rawPoint['lat'],
        );
        final pointLng = SafeParse.toNullableDouble(
          rawPoint['longitude'] ?? rawPoint['lng'],
        );
        if (driverId.isEmpty ||
            pointLat == null ||
            pointLng == null ||
            !_isValidCoordinate(pointLat, pointLng)) {
          continue;
        }
        if (!seenDriverIds.add(driverId)) {
          continue;
        }
        validPoints.add({
          'driver_id': driverId,
          'lat': pointLat,
          'lng': pointLng,
        });
        if (validPoints.length >= 10) {
          break;
        }
      }
      if (validPoints.isEmpty) return const Ok([]);

      final driverIds = validPoints
          .map((point) => point['driver_id']! as String)
          .toList(growable: false);
      final profileFuture = _discoveryDataSource.fetchOnlineDrivers(driverIds);
      final matrixFuture = _fetchTravelMetrics(lat, lng, validPoints);
      final profiles = await profileFuture;
      final travelMetrics = await matrixFuture;
      final pointsByDriverId = <String, Map<String, dynamic>>{
        for (var index = 0; index < validPoints.length; index++)
          validPoints[index]['driver_id']! as String: {
            ...validPoints[index],
            if (travelMetrics != null && index < travelMetrics.length)
              'travel_metric': travelMetrics[index],
          },
      };
      final rawList = profiles
          .map((profile) {
            final profileId = _stringValue(profile['id'] ?? profile['user_id']);
            final point = pointsByDriverId[profileId];
            if (point == null) return null;
            return {...profile, ...point};
          })
          .whereType<Map<String, dynamic>>()
          .toList(growable: false);
      return Ok(_processNearbyDrivers(rawList, lat, lng));
    } catch (error) {
      return Err(_mapExceptionToFailure(error));
    }
  }

  Future<List<_TravelMetric>?> _fetchTravelMetrics(
    double originLat,
    double originLng,
    List<Map<String, dynamic>> points,
  ) async {
    try {
      final response = await _locationRepository.getTravelMatrix(
        body: {
          'origin': {'lat': originLat, 'lng': originLng},
          'destinations': [
            for (final point in points)
              {'lat': point['lat'], 'lng': point['lng']},
          ],
        },
      );
      final distances = response['distances_km'];
      final durations = response['durations_min'];
      if (distances is! List ||
          durations is! List ||
          distances.length != points.length ||
          durations.length != points.length) {
        return null;
      }
      return [
        for (var index = 0; index < points.length; index++)
          _TravelMetric(
            distanceKm: SafeParse.toNullableDouble(distances[index]),
            durationMinutes: SafeParse.toNullableDouble(durations[index]),
          ),
      ];
    } catch (_) {
      return null;
    }
  }

  List<Driver> _processNearbyDrivers(
    List<Map<String, dynamic>> rawDrivers,
    double userLat,
    double userLng,
  ) {
    final drivers = <Driver>[];
    for (final d in rawDrivers) {
      final driverLat = SafeParse.toNullableDouble(d['lat']);
      final driverLng = SafeParse.toNullableDouble(d['lng']);
      if (driverLat == null ||
          driverLng == null ||
          !_isValidCoordinate(driverLat, driverLng)) {
        continue;
      }

      final fallbackDistance = _calculateDistance(
        userLat,
        userLng,
        driverLat,
        driverLng,
      );
      if (fallbackDistance > 5.0) continue;

      final travelMetric = d['travel_metric'] as _TravelMetric?;
      final matrixDistance = travelMetric?.distanceKm;
      final distanceKm =
          matrixDistance != null &&
              matrixDistance.isFinite &&
              matrixDistance >= 0
          ? matrixDistance
          : fallbackDistance;
      final matrixDuration = travelMetric?.durationMinutes;
      final etaMinutes =
          matrixDuration != null &&
              matrixDuration.isFinite &&
              matrixDuration >= 0
          ? matrixDuration.clamp(1.0, 30.0)
          : _calculateEta(distanceKm);
      final rating = SafeParse.toNullableDouble(d['rating']) ?? 0;
      final score = _calculateMatchingScore(distanceKm, rating, etaMinutes);

      final driver = _mapToDriver(d, distanceKm, etaMinutes, score);
      if (driver != null) drivers.add(driver);
    }

    drivers.sort((a, b) => a.score.compareTo(b.score));
    return drivers.take(5).toList();
  }

  double _calculateDistance(
    double userLat,
    double userLng,
    double driverLat,
    double driverLng,
  ) {
    return MapNativeService.calculateHaversine(
      userLat,
      userLng,
      driverLat,
      driverLng,
    );
  }

  double _calculateEta(double distanceKm) {
    return (distanceKm / 20.0 * 60.0).clamp(1.0, 30.0);
  }

  double _calculateMatchingScore(
    double distanceKm,
    double rating,
    double etaMinutes,
  ) {
    return (0.5 * distanceKm) + (0.3 * (5.0 - rating)) + (0.2 * etaMinutes);
  }

  Driver? _mapToDriver(
    Map<String, dynamic> data,
    double distanceKm,
    double etaMinutes,
    double score,
  ) {
    final driverId = _stringValue(data['id'] ?? data['user_id']);
    if (driverId.isEmpty) return null;

    return Driver(
      id: driverId,
      name: _stringValue(
        data['name'] ?? data['driver_name'] ?? data['driverName'],
      ),
      vehicleType: _stringValue(data['vehicleType'] ?? data['vehicle_type']),
      plateNumber: _stringValue(data['plateNumber'] ?? data['plate_number']),
      rating: SafeParse.toNullableDouble(data['rating']) ?? 0,
      lat: SafeParse.toNullableDouble(data['lat']) ?? 0,
      lng: SafeParse.toNullableDouble(data['lng']) ?? 0,
      distanceKm: distanceKm,
      etaMinutes: etaMinutes,
      score: score,
      onboardPassengerCount: _nullableInt(
        data['onboardPassengerCount'] ?? data['onboard_passenger_count'],
      ),
      avatarUrl: _nullableString(data['avatarUrl'] ?? data['avatar_url']),
      recentFeedback: _nullableString(
        data['recentFeedback'] ?? data['recent_feedback'],
      ),
    );
  }

  static String _stringValue(Object? value) {
    return value?.toString().trim() ?? '';
  }

  static String? _nullableString(Object? value) {
    final normalized = _stringValue(value);
    return normalized.isEmpty ? null : normalized;
  }

  static int? _nullableInt(Object? value) {
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value.trim());
    return null;
  }

  static bool _isValidCoordinate(double lat, double lng) {
    return lat.isFinite &&
        lng.isFinite &&
        lat >= -90 &&
        lat <= 90 &&
        lng >= -180 &&
        lng <= 180;
  }
}

class const _TravelMetric({this.distanceKm, this.durationMinutes}) {
  final double? distanceKm;
  final double? durationMinutes;
}
