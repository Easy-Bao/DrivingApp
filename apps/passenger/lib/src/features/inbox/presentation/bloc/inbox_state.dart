import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:passenger/src/features/inbox/domain/entities/inbox_notification.dart';

part 'inbox_state.freezed.dart';

@freezed
sealed class InboxState with _$InboxState {
  const factory InboxState.initial() = InboxInitialState;

  const factory InboxState.loading() = InboxLoadingState;

  const factory InboxState.loaded(
    List<InboxNotification> notifications, {
    @Default(false) bool hasMore,
    int? nextOffset,
    @Default(false) bool isLoadingMore,
    String? loadMoreError,
    @Default(false) bool isMarkingAllRead,
    String? markAllReadError,
    String? dismissError,
    String? refreshError,
  }) = InboxLoadedState;

  const factory InboxState.error(
    String message, {
    @Default(false) bool isConnectionError,
  }) = InboxErrorState;
}
