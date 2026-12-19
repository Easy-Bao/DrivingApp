import 'package:driver/src/features/notifications/domain/entities/driver_notification.dart';
import 'package:driver/src/features/notifications/domain/entities/lost_item_request.dart';
import 'package:equatable/equatable.dart';

final class const NotificationsState({
  this.items = const [],
  this.lostItems = const [],
  this.answeringLostItemId,
  this.isLoading = false,
  this.isLoadingMore = false,
  this.hasLoaded = false,
  this.hasMore = false,
  this.nextOffset,
  this.errorMessage,
}) extends Equatable {
  final List<DriverNotification> items;
  final List<LostItemRequest> lostItems;
  final int? answeringLostItemId;
  final bool isLoading;
  final bool isLoadingMore;
  final bool hasLoaded;
  final bool hasMore;
  final int? nextOffset;
  final String? errorMessage;

  bool get hasUnread => items.any((item) => !item.isRead);

  NotificationsState copyWith({
    List<DriverNotification>? items,
    List<LostItemRequest>? lostItems,
    int? answeringLostItemId,
    bool clearAnsweringLostItem = false,
    bool? isLoading,
    bool? isLoadingMore,
    bool? hasLoaded,
    bool? hasMore,
    int? nextOffset,
    bool clearNextOffset = false,
    String? errorMessage,
    bool clearError = false,
  }) => NotificationsState(
    items: items ?? this.items,
    lostItems: lostItems ?? this.lostItems,
    answeringLostItemId: clearAnsweringLostItem
        ? null
        : answeringLostItemId ?? this.answeringLostItemId,
    isLoading: isLoading ?? this.isLoading,
    isLoadingMore: isLoadingMore ?? this.isLoadingMore,
    hasLoaded: hasLoaded ?? this.hasLoaded,
    hasMore: hasMore ?? this.hasMore,
    nextOffset: clearNextOffset ? null : nextOffset ?? this.nextOffset,
    errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
  );

  @override
  List<Object?> get props => [
    items,
    lostItems,
    answeringLostItemId,
    isLoading,
    isLoadingMore,
    hasLoaded,
    hasMore,
    nextOffset,
    errorMessage,
  ];
}
