import 'dart:async';
import 'dart:developer' as dev;

import 'package:foundation/foundation.dart';
import 'package:maps/src/data/datasources/location_service.dart';
import 'package:maps/src/data/services/map_http_service.dart';
import 'package:maps/src/data/services/nearby_place_resolver.dart';
import 'package:maps/src/data/services/route_request_key.dart';
import 'package:maps/src/domain/entities/place.dart';
import 'package:maps/src/domain/entities/route.dart';
import 'package:maps/src/domain/failures/place_failure.dart';

class MapLookupService._() {
  static const double nearbyRadiusKm = 5.0;
  static const _lookupCacheTtl = Duration(seconds: 15);
  static const _routeCacheTtl = Duration(seconds: 20);
  static const _addressCacheTtl = Duration(seconds: 60);

  static MapNativeService? _nativeService;
  static final AsyncTtlCache<String, List<Place>> _searchCache = AsyncTtlCache(
    ttl: _lookupCacheTtl,
    maxEntries: 24,
  );
  static final AsyncTtlCache<String, List<Place>> _nearbyCache = AsyncTtlCache(
    ttl: _lookupCacheTtl,
    maxEntries: 24,
  );
  static final AsyncTtlCache<String, List<double>?> _drivingDistanceCache =
      AsyncTtlCache(ttl: _lookupCacheTtl, maxEntries: 24);
  static final AsyncTtlCache<RouteRequestKey, Route?> _routeCache =
      AsyncTtlCache(ttl: _routeCacheTtl, maxEntries: 24);
  static final AsyncTtlCache<String, Place?> _addressCache = AsyncTtlCache(
    ttl: _addressCacheTtl,
    maxEntries: 24,
  );

  static void configure(MapNativeService nativeService) {
    _nativeService = nativeService;
    clearLookupCaches();
  }

  static void clearLookupCaches() {
    _searchCache.clear();
    _nearbyCache.clear();
    _drivingDistanceCache.clear();
    _routeCache.clear();
    _addressCache.clear();
  }

  static MapNativeService _requireNativeService() {
    final nativeService = _nativeService;
    if (nativeService == null) {
      throw StateError('MapProvider not initialized.');
    }
    return nativeService;
  }

  static Future<Result<List<Place>, PlaceFailure>> searchPlacesResult(
    String query, {
    double? latitude,
    double? longitude,
  }) async {
    if (query.trim().isEmpty) return const Ok([]);

    final nativeService = _requireNativeService();
    final userLatitude = latitude ?? LocationService.lastPosition?.latitude;
    final userLongitude = longitude ?? LocationService.lastPosition?.longitude;
    final key = _searchRequestKey(query, userLatitude, userLongitude);

    try {
      final places = await _searchCache.getOrLoad(key, () async {
        final result = await nativeService.searchPlaces(
          query: query,
          proximityLatitude: latitude,
          proximityLongitude: longitude,
          userLatitude: userLatitude,
          userLongitude: userLongitude,
        );

        return switch (result) {
          Err(:final failure) => () {
            _log('MapProvider.searchPlaces failure: ${failure.runtimeType}');
            throw _MapLookupFailure(failure);
          }(),
          Ok(value: final places) =>
            places
                .where((p) {
                  final distance = p.distanceKm;
                  return distance == null || distance <= 30.0;
                })
                .toList(growable: false),
        };
      });
      return Ok(places);
    } on _MapLookupFailure catch (error) {
      return Err(error.failure);
    } catch (_) {
      _log('MapProvider.searchPlaces error.');
      return const Err(PlaceNetworkError());
    }
  }

  static Future<List<Place>> searchPlaces(
    String query, {
    double? latitude,
    double? longitude,
  }) async {
    final result = await searchPlacesResult(
      query,
      latitude: latitude,
      longitude: longitude,
    );
    return result.getOrElse((_) => const []);
  }

  static Future<Place?> getPlaceFromCoordinates(
    double latitude,
    double longitude,
  ) async {
    final nativeService = _requireNativeService();
    final key =
        '${_coordinateCacheKey(latitude, _routeKeyDigits)}|'
        '${_coordinateCacheKey(longitude, _routeKeyDigits)}';

    try {
      return await _addressCache.getOrLoad(key, () async {
        final result = await nativeService.reverseGeocode(
          latitude: latitude,
          longitude: longitude,
        );
        return switch (result) {
          Ok(:final value) => value,
          Err(:final failure) => () {
            _log(
              'MapProvider.getPlaceFromCoordinates failure: ${failure.runtimeType}',
            );
            return null;
          }(),
        };
      }, shouldCache: (place) => place != null);
    } catch (_) {
      _log('MapProvider.getPlaceFromCoordinates error.');
      return null;
    }
  }

  static Future<Route?> getRoute(
    double originLatitude,
    double originLongitude,
    double destinationLatitude,
    double destinationLongitude, {
    RoutePreference preference = RoutePreference.fastest,
    RouteProfile profile = RouteProfile.driving,
    List<({double latitude, double longitude})> excludePoints = const [],
  }) async {
    final nativeService = _requireNativeService();

    final key = RouteRequestKey.forRequest(
      originLatitude: originLatitude,
      originLongitude: originLongitude,
      destinationLatitude: destinationLatitude,
      destinationLongitude: destinationLongitude,
      preference: preference,
      profile: profile,
      excludePoints: excludePoints,
    );

    return traceTimelineStage(
      'maps.route.cache_lookup',
      () => _routeCache.getOrLoad(
        key,
        () => _requestRoute(
          nativeService,
          originLatitude: originLatitude,
          originLongitude: originLongitude,
          destinationLatitude: destinationLatitude,
          destinationLongitude: destinationLongitude,
          preference: preference,
          profile: profile,
          excludePoints: excludePoints,
        ),
        shouldCache: (route) => route != null,
      ),
    );
  }

  static Future<Route?> _requestRoute(
    MapNativeService nativeService, {
    required double originLatitude,
    required double originLongitude,
    required double destinationLatitude,
    required double destinationLongitude,
    required RoutePreference preference,
    required RouteProfile profile,
    required List<({double latitude, double longitude})> excludePoints,
  }) async {
    // The HTTP client already retries transient failures for this request;
    // retrying here as well multiplied the attempts.
    try {
      final result = await traceTimelineStage(
        'maps.route.provider_request',
        () => nativeService.getRoute(
          originLatitude: originLatitude,
          originLongitude: originLongitude,
          destinationLatitude: destinationLatitude,
          destinationLongitude: destinationLongitude,
          preference: preference,
          profile: profile,
          excludePoints: excludePoints,
        ),
      );
      return switch (result) {
        Ok(:final value) => value,
        Err(:final failure) => () {
          _log('MapProvider.getRoute failure: ${failure.runtimeType}');
          return null;
        }(),
      };
    } catch (_) {
      _log('MapProvider.getRoute error.');
      return null;
    }
  }

  static Future<List<double>?> getDrivingDistances({
    required double originLatitude,
    required double originLongitude,
    required List<({double latitude, double longitude})> destinations,
  }) async {
    final nativeService = _requireNativeService();
    if (destinations.isEmpty) return const [];

    final key = _drivingDistanceRequestKey(
      originLatitude,
      originLongitude,
      destinations,
    );
    try {
      return await _drivingDistanceCache.getOrLoad(key, () async {
        final result = await nativeService.getDrivingDistances(
          originLatitude: originLatitude,
          originLongitude: originLongitude,
          destinations: destinations,
        );
        return switch (result) {
          Ok(value: final distances) => distances,
          Err(:final failure) => () {
            _log(
              'MapProvider.getDrivingDistances failure: ${failure.runtimeType}',
            );
            return null;
          }(),
        };
      }, shouldCache: (distances) => distances != null);
    } catch (_) {
      _log('MapProvider.getDrivingDistances error.');
      return null;
    }
  }

  static Future<Result<List<Place>, PlaceFailure>> getNearbyPOIsResult({
    required double latitude,
    required double longitude,
    int page = 1,
  }) async {
    final nativeService = _requireNativeService();
    final key = _nearbyRequestKey(latitude, longitude, page);
    try {
      final places = await _nearbyCache.getOrLoad(key, () async {
        final result = await nativeService.getNearbyPois(
          latitude: latitude,
          longitude: longitude,
          page: page,
        );
        return switch (result) {
          Err(:final failure) => () {
            _log('MapProvider.getNearbyPOIs failure: ${failure.runtimeType}');
            throw _MapLookupFailure(failure);
          }(),
          Ok(value: final pois) => NearbyPlaceResolver.withinRadius(
            places: pois,
            latitude: latitude,
            longitude: longitude,
            radiusKm: nearbyRadiusKm,
          ),
        };
      });
      return Ok(places);
    } on _MapLookupFailure catch (error) {
      return Err(error.failure);
    } catch (_) {
      _log('MapProvider.getNearbyPOIs error.');
      return const Err(PlaceNetworkError());
    }
  }

  static Future<List<Place>> getNearbyPOIs({
    required double latitude,
    required double longitude,
    int page = 1,
  }) async {
    final result = await getNearbyPOIsResult(
      latitude: latitude,
      longitude: longitude,
      page: page,
    );
    return result.getOrElse((_) => const []);
  }
}

// Search and nearby results cover kilometres, so about a hundred metres is
// precise enough; routes and distances use about ten metres.
const _areaKeyDigits = 3;
const _routeKeyDigits = 4;

String _searchRequestKey(String query, double? latitude, double? longitude) =>
    '${query.trim().toLowerCase()}|'
    '${_coordinateCacheKey(latitude, _areaKeyDigits)}|'
    '${_coordinateCacheKey(longitude, _areaKeyDigits)}';

String _nearbyRequestKey(double latitude, double longitude, int page) =>
    '${_coordinateCacheKey(latitude, _areaKeyDigits)}|'
    '${_coordinateCacheKey(longitude, _areaKeyDigits)}|$page';

String _drivingDistanceRequestKey(
  double originLatitude,
  double originLongitude,
  List<({double latitude, double longitude})> destinations,
) {
  final destinationKey = destinations
      .map(
        (destination) =>
            '${_coordinateCacheKey(destination.latitude, _routeKeyDigits)},'
            '${_coordinateCacheKey(destination.longitude, _routeKeyDigits)}',
      )
      .join(';');
  return '${_coordinateCacheKey(originLatitude, _routeKeyDigits)},'
      '${_coordinateCacheKey(originLongitude, _routeKeyDigits)}|$destinationKey';
}

String _coordinateCacheKey(double? value, int digits) =>
    value?.toStringAsFixed(digits) ?? 'none';

class const _MapLookupFailure(this.failure) implements Exception {
  final PlaceFailure failure;
}

void _log(String message) => dev.log(message, name: 'maps');
