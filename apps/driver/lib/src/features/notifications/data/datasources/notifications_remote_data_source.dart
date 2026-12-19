import 'package:dio/dio.dart';
import 'package:foundation/foundation.dart';

abstract interface class NotificationsRemoteDataSource {
  Future<OffsetPage<Map<String, dynamic>>> fetchPage({
    required int limit,
    required int offset,
  });

  Future<void> markRead(int notificationId);

  Future<void> markAllRead();

  Future<List<Map<String, dynamic>>> fetchLostItems();

  Future<void> answerLostItem({
    required int reportId,
    required bool found,
    required String note,
  });
}

final class NotificationsRemoteDataSourceImpl(this._dio)
    implements NotificationsRemoteDataSource {
  static const _path = '/api/v1/users/me/notifications';

  final Dio _dio;

  @override
  Future<OffsetPage<Map<String, dynamic>>> fetchPage({
    required int limit,
    required int offset,
  }) async {
    final response = await _dio.get<Map<String, dynamic>>(
      _path,
      queryParameters: {'limit': limit, 'offset': offset},
    );
    return OffsetPage<Map<String, dynamic>>.fromJson(
      response.data ?? const <String, dynamic>{},
      (value) =>
          decodeObjectMap(value, message: 'Notification item is invalid.'),
    );
  }

  @override
  Future<void> markRead(int notificationId) async {
    await _dio.patch<void>('$_path/$notificationId/read');
  }

  @override
  Future<void> markAllRead() async {
    await _dio.post<void>('$_path/read-all');
  }

  @override
  Future<List<Map<String, dynamic>>> fetchLostItems() async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/api/v1/drivers/me/lost-items',
    );
    final items = response.data?['items'];
    if (items is! List) return const [];
    return [
      for (final item in items)
        decodeObjectMap(item, message: 'Lost item report is invalid.'),
    ];
  }

  @override
  Future<void> answerLostItem({
    required int reportId,
    required bool found,
    required String note,
  }) async {
    await _dio.post<void>(
      '/api/v1/lost-items/$reportId/answer',
      data: {'found': found, 'note': note},
    );
  }
}
