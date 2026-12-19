import 'package:driver/src/features/notifications/domain/entities/driver_notification.dart';
import 'package:driver/src/features/notifications/domain/entities/lost_item_request.dart';
import 'package:foundation/foundation.dart';

abstract interface class NotificationsRepository {
  Future<Result<OffsetPage<DriverNotification>, Failure>> fetchPage({
    int offset = 0,
  });

  Future<Result<void, Failure>> markRead(int notificationId);

  Future<Result<void, Failure>> markAllRead();

  Future<Result<List<LostItemRequest>, Failure>> fetchLostItems();

  Future<Result<void, Failure>> answerLostItem({
    required int reportId,
    required bool found,
    String note = '',
  });
}
