import 'dart:async';

import 'package:driver/src/features/notifications/domain/entities/driver_notification.dart';
import 'package:driver/src/features/notifications/domain/repositories/notifications_repository.dart';
import 'package:driver/src/features/notifications/presentation/bloc/notifications_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:foundation/foundation.dart';

class NotificationsCubit extends Cubit<NotificationsState> {
  NotificationsCubit({required this._repository})
    : super(const NotificationsState());

  final NotificationsRepository _repository;
  int _generation = 0;

  Future<void> load() async {
    final generation = ++_generation;
    emit(state.copyWith(isLoading: true, clearError: true));
    final lostItemsRequest = _repository.fetchLostItems();
    final result = await _repository.fetchPage();
    final lostItems = (await lostItemsRequest).getOrElse(
      (_) => state.lostItems,
    );
    if (isClosed || generation != _generation) return;
    switch (result) {
      case Ok(value: final page):
        emit(
          NotificationsState(
            items: page.items,
            lostItems: lostItems,
            hasLoaded: true,
            hasMore: page.hasMore,
            nextOffset: page.nextOffset,
          ),
        );
      case Err(:final failure):
        emit(
          state.copyWith(
            lostItems: lostItems,
            isLoading: false,
            errorMessage: ErrorHandler.getErrorMessage(failure),
          ),
        );
    }
  }

  Future<String?> answerLostItem(
    int reportId, {
    required bool found,
    String note = '',
  }) async {
    if (state.answeringLostItemId != null) return null;
    emit(state.copyWith(answeringLostItemId: reportId));
    final result = await _repository.answerLostItem(
      reportId: reportId,
      found: found,
      note: note,
    );
    if (isClosed) return null;
    switch (result) {
      case Ok():
        emit(
          state.copyWith(
            lostItems: [
              for (final item in state.lostItems)
                if (item.id != reportId) item,
            ],
            clearAnsweringLostItem: true,
          ),
        );
        return null;
      case Err(:final failure):
        emit(state.copyWith(clearAnsweringLostItem: true));
        return ErrorHandler.getErrorMessage(failure);
    }
  }

  Future<void> loadMore() async {
    final offset = state.nextOffset;
    if (!state.hasMore || offset == null || state.isLoadingMore) return;
    final generation = _generation;
    emit(state.copyWith(isLoadingMore: true, clearError: true));
    final result = await _repository.fetchPage(offset: offset);
    if (isClosed || generation != _generation) return;
    switch (result) {
      case Ok(value: final page):
        final known = {for (final item in state.items) item.id};
        emit(
          state.copyWith(
            items: [
              ...state.items,
              ...page.items.where((item) => !known.contains(item.id)),
            ],
            isLoadingMore: false,
            hasMore: page.hasMore,
            nextOffset: page.nextOffset,
            clearNextOffset: page.nextOffset == null,
          ),
        );
      case Err(:final failure):
        emit(
          state.copyWith(
            isLoadingMore: false,
            errorMessage: ErrorHandler.getErrorMessage(failure),
          ),
        );
    }
  }

  Future<void> markRead(int notificationId) async {
    final target = _find(notificationId);
    if (target == null || target.isRead) return;
    _replace(target.markedRead());
    final result = await _repository.markRead(notificationId);
    if (isClosed || result is Ok) return;
    if (_find(notificationId) != null) _replace(target);
  }

  Future<void> markAllRead() async {
    if (!state.hasMore && !state.hasUnread) return;
    final before = state.items;
    emit(state.copyWith(items: [for (final item in before) item.markedRead()]));
    final result = await _repository.markAllRead();
    if (isClosed) return;
    if (result case Err(:final failure)) {
      emit(
        state.copyWith(
          items: before,
          errorMessage: ErrorHandler.getErrorMessage(failure),
        ),
      );
    }
  }

  void dismissError() => emit(state.copyWith(clearError: true));

  DriverNotification? _find(int notificationId) {
    for (final item in state.items) {
      if (item.id == notificationId) return item;
    }
    return null;
  }

  void _replace(DriverNotification notification) {
    emit(
      state.copyWith(
        items: [
          for (final item in state.items)
            item.id == notification.id ? notification : item,
        ],
      ),
    );
  }
}
