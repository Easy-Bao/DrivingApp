import 'package:foundation/foundation.dart';
import 'package:passenger/src/features/inbox/data/datasources/inbox_remote_data_source.dart';
import 'package:passenger/src/features/inbox/domain/entities/inbox_notification.dart';
import 'package:passenger/src/features/inbox/domain/repositories/inbox_repository.dart';

final class InboxRepositoryImpl({required this.remoteDataSource})
    implements
        InboxRepository,
        PaginatedInboxRepository,
        ReadableInboxRepository,
        DismissibleInboxRepository {
  final InboxRemoteDataSource remoteDataSource;

  static const _maxPagesPerRequest = 3;
  static const _shownTypes = {'ride', 'driver', 'chat'};

  static List<InboxNotification> _shownNotifications(
    List<Map<String, dynamic>> items,
  ) => [
    for (final item in items)
      if (InboxNotification.fromJson(item) case final notification
          when _shownTypes.contains(notification.type))
        notification,
  ];

  @override
  Future<Result<List<InboxNotification>, Failure>> fetchPassengerNotifications(
    String passengerId,
  ) async {
    final result = await fetchPassengerNotificationsPage(passengerId);
    return result.map((page) => page.items);
  }

  @override
  Future<Result<OffsetPage<InboxNotification>, Failure>>
  fetchPassengerNotificationsPage(
    String passengerId, {
    int limit = 50,
    int offset = 0,
  }) async {
    try {
      var notificationPage = await remoteDataSource.fetchNotifications(
        passengerId,
        limit: limit,
        offset: offset,
      );
      var list = _shownNotifications(notificationPage.items);
      // A page holding only kinds this screen does not show would look like
      // the end of the inbox, so a few more pages are read before giving up.
      for (
        var pagesRead = 1;
        list.isEmpty &&
            notificationPage.hasMore &&
            pagesRead < _maxPagesPerRequest;
        pagesRead++
      ) {
        final nextOffset = notificationPage.nextOffset;
        if (nextOffset == null) break;
        notificationPage = await remoteDataSource.fetchNotifications(
          passengerId,
          limit: limit,
          offset: nextOffset,
        );
        list = _shownNotifications(notificationPage.items);
      }

      list.sort((a, b) => b.timestamp.compareTo(a.timestamp));
      return Ok(
        OffsetPage<InboxNotification>(
          items: list,
          hasMore: notificationPage.hasMore,
          nextOffset: notificationPage.nextOffset,
        ),
      );
    } catch (error) {
      return Err(
        FailureMapper.fromException(
          error,
          serverMessage: 'Notifications are temporarily unavailable.',
        ),
      );
    }
  }

  @override
  Future<Result<void, Failure>> markAllPassengerNotificationsAsRead(
    String passengerId,
  ) async {
    try {
      await remoteDataSource.markAllNotificationsAsRead(passengerId);
      return const Ok(null);
    } catch (error) {
      return Err(
        FailureMapper.fromException(
          error,
          serverMessage: 'Notifications could not be marked as read.',
        ),
      );
    }
  }

  @override
  Future<Result<void, Failure>> markPassengerNotificationAsRead(
    String passengerId,
    String notificationId,
  ) async {
    try {
      await remoteDataSource.markNotificationAsRead(
        passengerId,
        notificationId,
      );
      return const Ok(null);
    } catch (error) {
      return Err(
        FailureMapper.fromException(
          error,
          serverMessage: 'The notification could not be marked as read.',
        ),
      );
    }
  }

  @override
  Future<Result<void, Failure>> deletePassengerNotification(
    String passengerId,
    String notificationId,
  ) async {
    try {
      await remoteDataSource.deleteNotification(passengerId, notificationId);
      return const Ok(null);
    } catch (error) {
      return Err(
        FailureMapper.fromException(
          error,
          serverMessage: 'The message could not be deleted.',
        ),
      );
    }
  }
}
