import 'package:dio/dio.dart';

abstract class DriverDiscoveryRemoteDataSource() {
  Future<List<Map<String, dynamic>>> fetchOnlineDrivers(List<String> driverIds);

  Future<List<Map<String, dynamic>>> fetchNearbyDrivers({
    required double latitude,
    required double longitude,
    double radiusKm,
  });

  Future<void> continueSearch({
    required double latitude,
    required double longitude,
  });

  Future<void> stopSearch();
}

class DriverDiscoveryRemoteDataSourceImpl(this._dio)
    implements DriverDiscoveryRemoteDataSource {
  static const _currentSearchPath = '/api/v1/driver-searches/current';

  final Dio _dio;

  @override
  Future<List<Map<String, dynamic>>> fetchOnlineDrivers(
    List<String> driverIds,
  ) async {
    if (driverIds.isEmpty || driverIds.length > 20) {
      throw const FormatException('Nearby driver identifiers are invalid.');
    }
    final response = await _dio.get<List<dynamic>>(
      '/api/v1/drivers/online',
      queryParameters: {'ids': driverIds.join(',')},
    );
    return _normalizeObjects(response.data);
  }

  @override
  Future<List<Map<String, dynamic>>> fetchNearbyDrivers({
    required double latitude,
    required double longitude,
    double radiusKm = 5,
  }) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/api/v1/telemetry/location/nearby',
      queryParameters: {
        'latitude': latitude,
        'longitude': longitude,
        'radius_km': radiusKm,
      },
    );
    final drivers = response.data?['drivers'];
    return drivers is List ? _normalizeObjects(drivers) : const [];
  }

  @override
  Future<void> continueSearch({
    required double latitude,
    required double longitude,
  }) => _dio.put<void>(
    _currentSearchPath,
    data: {'pickup_latitude': latitude, 'pickup_longitude': longitude},
  );

  @override
  Future<void> stopSearch() => _dio.delete<void>(_currentSearchPath);

  List<Map<String, dynamic>> _normalizeObjects(Iterable<dynamic>? values) {
    return [
      for (final value in values ?? const <dynamic>[])
        if (value is Map) Map<String, dynamic>.from(value),
    ];
  }
}
