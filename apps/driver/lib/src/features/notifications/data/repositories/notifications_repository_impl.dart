import 'package:driver/src/features/notifications/data/datasources/notifications_remote_data_source.dart';
import 'package:driver/src/features/notifications/domain/entities/driver_notification.dart';
import 'package:driver/src/features/notifications/domain/repositories/notifications_repository.dart';
import 'package:foundation/foundation.dart';

final class NotificationsRepositoryImpl({required this._dataSource})
    implements NotificationsRepository {
  static const pageSize = 30;

  final NotificationsRemoteDataSource _dataSource;

  @override
  Future<Result<OffsetPage<DriverNotification>, Failure>> fetchPage({
    int offset = 0,
  }) async {
    try {
      final page = await _dataSource.fetchPage(limit: pageSize, offset: offset);
      return Ok(
        OffsetPage(
          items: [for (final raw in page.items) ?_parse(raw)],
          hasMore: page.hasMore,
          nextOffset: page.nextOffset,
        ),
      );
    } catch (error) {
      return Err(
        FailureMapper.fromException(
          error,
          serverMessage: 'Notifications are unavailable. Try again.',
        ),
      );
    }
  }

  @override
  Future<Result<void, Failure>> markRead(int notificationId) =>
      _run(() => _dataSource.markRead(notificationId));

  @override
  Future<Result<void, Failure>> markAllRead() => _run(_dataSource.markAllRead);

  Future<Result<void, Failure>> _run(Future<void> Function() call) async {
    try {
      await call();
      return const Ok(null);
    } catch (error) {
      return Err(
        FailureMapper.fromException(
          error,
          serverMessage: 'Notifications could not be updated. Try again.',
        ),
      );
    }
  }

  static DriverNotification? _parse(Map<String, dynamic> raw) {
    final id = SafeParse.toInt(raw['id']);
    if (id <= 0) return null;
    return DriverNotification(
      id: id,
      title: SafeParse.toStringValue(raw['title']),
      body: SafeParse.toStringValue(raw['body']),
      isRead: raw['is_read'] == true,
      type: SafeParse.toStringValue(raw['type']).trim(),
      createdAt: DateTime.tryParse(SafeParse.toStringValue(raw['created_at']))
          ?.toLocal(),
    );
  }
}
