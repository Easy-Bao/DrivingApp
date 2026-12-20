import 'package:driver/src/features/notifications/domain/entities/driver_notification.dart';
import 'package:driver/src/features/notifications/domain/entities/lost_item_request.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'notifications_state.freezed.dart';

@freezed
abstract class NotificationsState with _$NotificationsState {
  const factory NotificationsState({
    @Default(<DriverNotification>[]) List<DriverNotification> items,
    @Default(<LostItemRequest>[]) List<LostItemRequest> lostItems,
    int? answeringLostItemId,
    @Default(false) bool isLoading,
    @Default(false) bool isLoadingMore,
    @Default(false) bool hasLoaded,
    @Default(false) bool hasMore,
    int? nextOffset,
    String? errorMessage,
  }) = _NotificationsState;

  const NotificationsState._();

  bool get hasUnread => items.any((item) => !item.isRead);
}
