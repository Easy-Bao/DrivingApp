import 'package:dio/dio.dart';

abstract interface class CreditsRemoteDataSource {
  Future<Map<String, dynamic>> fetchSummary();

  Future<Map<String, dynamic>> fetchEntries({int? before, int limit});
}

class CreditsRemoteDataSourceImpl(this._dio)
    implements CreditsRemoteDataSource {
  static const _basePath = '/api/v1/drivers/me/credits';

  final Dio _dio;

  @override
  Future<Map<String, dynamic>> fetchSummary() async {
    final response = await _dio.get<Map<String, dynamic>>(_basePath);
    return response.data ?? const <String, dynamic>{};
  }

  @override
  Future<Map<String, dynamic>> fetchEntries({
    int? before,
    int limit = 20,
  }) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '$_basePath/entries',
      queryParameters: {'limit': limit, 'before': ?before},
    );
    return response.data ?? const <String, dynamic>{};
  }
}
