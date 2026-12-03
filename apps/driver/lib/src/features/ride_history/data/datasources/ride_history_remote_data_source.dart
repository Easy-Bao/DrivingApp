import 'package:dio/dio.dart';
import 'package:foundation/foundation.dart';

abstract class RideHistoryRemoteDataSource {
  Future<OffsetPage<Map<String, dynamic>>> fetchTripHistory(
    String driverId, {
    int limit = 25,
    int offset = 0,
    String? cursor,
    bool activeOnly = false,
    String? status,
    String? search,
  });

  /// One trip by id, for opening a trip without the history list.
  Future<Map<String, dynamic>> fetchTrip(String tripId);
}

class RideHistoryRemoteDataSourceImpl(this._dio)
    implements RideHistoryRemoteDataSource {
  final Dio _dio;

  @override
  Future<OffsetPage<Map<String, dynamic>>> fetchTripHistory(
    String driverId, {
    int limit = 25,
    int offset = 0,
    String? cursor,
    bool activeOnly = false,
    String? status,
    String? search,
  }) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/api/v1/drivers/${Uri.encodeComponent(driverId)}/trips',
      queryParameters: {
        'limit': limit,
        if (cursor != null && cursor.isNotEmpty)
          'cursor': cursor
        else
          'offset': offset,
        if (activeOnly) 'scope': 'active',
        if (status != null && status.isNotEmpty) 'status': status,
        if (search != null && search.trim().isNotEmpty) 'q': search.trim(),
      },
    );
    return OffsetPage<Map<String, dynamic>>.fromJson(
      response.data ?? const <String, dynamic>{},
      (value) =>
          decodeObjectMap(value, message: 'Driver trip item is invalid.'),
    );
  }

  @override
  Future<Map<String, dynamic>> fetchTrip(String tripId) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/api/v1/rides/${Uri.encodeComponent(tripId)}',
    );
    return response.data ?? const <String, dynamic>{};
  }
}
