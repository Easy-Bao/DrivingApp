import 'package:dio/dio.dart';
import 'package:foundation/foundation.dart';

abstract class PerformanceRemoteDataSource {
  Future<Map<String, dynamic>> fetchStats(String driverId);

  Future<OffsetPage<Map<String, dynamic>>> fetchRatings(
    String driverId, {
    required String cursor,
    required int limit,
  });
}

class PerformanceRemoteDataSourceImpl(this._dio)
    implements PerformanceRemoteDataSource {
  final Dio _dio;

  @override
  Future<Map<String, dynamic>> fetchStats(String driverId) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/api/v1/drivers/${Uri.encodeComponent(driverId)}/stats',
    );
    return response.data ?? const <String, dynamic>{};
  }

  @override
  Future<OffsetPage<Map<String, dynamic>>> fetchRatings(
    String driverId, {
    required String cursor,
    required int limit,
  }) async {
    final response = await _dio.get<Object?>(
      '/api/v1/drivers/${Uri.encodeComponent(driverId)}/reviews',
      queryParameters: {'cursor': cursor, 'limit': limit},
    );
    return OffsetPage<Map<String, dynamic>>.fromJson(
      decodeObjectMap(response.data),
      decodeObjectMap,
    );
  }
}
