import 'package:driver/src/features/notifications/domain/entities/driver_notification.dart';
import 'package:equatable/equatable.dart';

final class const NotificationsState({
  this.items = const [],
  this.isLoading = false,
  this.isLoadingMore = false,
  this.hasLoaded = false,
  this.hasMore = false,
  this.nextOffset,
  this.errorMessage,
}) extends Equatable {
  final List<DriverNotification> items;
  final bool isLoading;
  final bool isLoadingMore;
  final bool hasLoaded;
  final bool hasMore;
  final int? nextOffset;
  final String? errorMessage;

  bool get hasUnread => items.any((item) => !item.isRead);

  NotificationsState copyWith({
    List<DriverNotification>? items,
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
    isLoading,
    isLoadingMore,
    hasLoaded,
    hasMore,
    nextOffset,
    errorMessage,
  ];
}
