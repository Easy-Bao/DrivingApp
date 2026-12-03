import 'package:dio/dio.dart';
import 'package:foundation/foundation.dart';

abstract class RideHistoryRemoteDataSource {
  Future<OffsetPage<Map<String, dynamic>>> fetchRideHistory(
    String passengerId, {
    int limit = 25,
    int offset = 0,
    String? cursor,
    String? status,
    String? search,
  });

  Future<Map<String, dynamic>> fetchSummary(String passengerId);
}

class RideHistoryRemoteDataSourceImpl(this._dio)
    implements RideHistoryRemoteDataSource {
  final Dio _dio;

  @override
  Future<OffsetPage<Map<String, dynamic>>> fetchRideHistory(
    String passengerId, {
    int limit = 25,
    int offset = 0,
    String? cursor,
    String? status,
    String? search,
  }) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/api/v1/passengers/${Uri.encodeComponent(passengerId)}/rides',
      queryParameters: {
        'limit': limit,
        if (cursor != null) 'cursor': cursor else 'offset': offset,
        if (status != null && status.isNotEmpty) 'status': status,
        if (search != null && search.trim().isNotEmpty) 'q': search.trim(),
      },
    );
    return OffsetPage<Map<String, dynamic>>.fromJson(
      response.data ?? const <String, dynamic>{},
      (value) =>
          decodeObjectMap(value, message: 'Passenger ride item is invalid.'),
    );
  }

  @override
  Future<Map<String, dynamic>> fetchSummary(String passengerId) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/api/v1/passengers/${Uri.encodeComponent(passengerId)}/activity-summary',
    );
    return response.data ?? const <String, dynamic>{};
  }
}
