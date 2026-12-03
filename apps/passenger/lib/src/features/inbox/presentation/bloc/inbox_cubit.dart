import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:foundation/foundation.dart';
import 'package:passenger/src/features/inbox/domain/entities/inbox_notification.dart';
import 'package:passenger/src/features/inbox/domain/repositories/inbox_repository.dart';
import 'package:passenger/src/features/inbox/presentation/bloc/inbox_state.dart';

class InboxCubit({required this.inboxRepository}) extends Cubit<InboxState> {
  static const _pageSize = 50;

  final InboxRepository inboxRepository;
  final List<InboxNotification> _localNotifications = [];
  final Set<String> _dismissedNotificationIds = {};
  final Map<
    String,
    ({
      InboxNotification notification,
      bool wasLocal,
      int requestRevision,
      Timer timer,
    })
  >
  _pendingDeletions = {};
  String? _activePassengerId;
  int _sessionRevision = 0;
  int _listGeneration = 0;
  int? _markAllReadRevision;
  final Set<String> _readNotificationIds = {};
  Future<void>? _activeLoad;
  String? _activeLoadPassengerId;

  this : super(const InboxInitialState());

  Future<void> loadNotifications(String passengerId) async {
    final activeLoad = _activeLoad;
    if (activeLoad != null && _activeLoadPassengerId == passengerId) {
      await activeLoad;
      return;
    }

    final load = _loadNotifications(passengerId);
    _activeLoad = load;
    _activeLoadPassengerId = passengerId;
    try {
      await load;
    } finally {
      if (identical(_activeLoad, load)) {
        _activeLoad = null;
        _activeLoadPassengerId = null;
      }
    }
  }

  Future<void> _loadNotifications(String passengerId) async {
    if (_activePassengerId != passengerId) {
      _cancelPendingDeletions();
      _activePassengerId = passengerId;
      _sessionRevision++;
      _markAllReadRevision = null;
      _readNotificationIds.clear();
      _localNotifications.clear();
      _dismissedNotificationIds.clear();
    }
    final requestRevision = _sessionRevision;
    final requestGeneration = ++_listGeneration;
    if (state is! InboxLoadedState) {
      emit(const InboxLoadingState());
    }
    final result = await _fetchPage(passengerId, offset: 0);
    if (isClosed ||
        requestRevision != _sessionRevision ||
        requestGeneration != _listGeneration) {
      return;
    }

    switch (result) {
      case Err(:final failure):
        emit(InboxErrorState(ErrorHandler.getErrorMessage(failure)));
      case Ok(value: final page):
        _emitLoaded(
          InboxLoadedState(
            _mergeLocalNotifications(page.items),
            hasMore: page.hasMore,
            nextOffset: page.nextOffset,
          ),
        );
    }
  }

  Future<void> loadMoreNotifications() async {
    final current = state;
    final passengerId = _activePassengerId;
    if (current is! InboxLoadedState ||
        passengerId == null ||
        !current.hasMore ||
        current.isLoadingMore) {
      return;
    }
    final nextOffset = current.nextOffset;
    if (nextOffset == null) return;

    final requestRevision = _sessionRevision;
    final requestGeneration = _listGeneration;
    _emitLoaded(
      current.copyWith(isLoadingMore: true, clearLoadMoreError: true),
    );
    final result = await _fetchPage(passengerId, offset: nextOffset);
    if (isClosed ||
        requestRevision != _sessionRevision ||
        requestGeneration != _listGeneration) {
      return;
    }

    final latest = switch (state) {
      final InboxLoadedState loaded => loaded,
      _ => current,
    };
    switch (result) {
      case Err(:final failure):
        _emitLoaded(
          latest.copyWith(
            isLoadingMore: false,
            loadMoreError: ErrorHandler.getErrorMessage(failure),
          ),
        );
      case Ok(value: final page):
        _emitLoaded(
          latest.copyWith(
            notifications: [...latest.notifications, ...page.items],
            hasMore: page.hasMore,
            nextOffset: page.nextOffset,
            isLoadingMore: false,
            clearLoadMoreError: true,
          ),
        );
    }
  }

  Future<Result<OffsetPage<InboxNotification>, Failure>> _fetchPage(
    String passengerId, {
    required int offset,
  }) async {
    if (inboxRepository
        case final PaginatedInboxRepository paginatedRepository) {
      return paginatedRepository.fetchPassengerNotificationsPage(
        passengerId,
        limit: _pageSize,
        offset: offset,
      );
    }
    final result = await inboxRepository.fetchPassengerNotifications(
      passengerId,
    );
    return result.map(
      (notifications) => OffsetPage<InboxNotification>(
        items: notifications,
        hasMore: false,
        nextOffset: null,
      ),
    );
  }

  void _emitLoaded(InboxLoadedState value) {
    if (isClosed) return;
    emit(
      value.copyWith(
        notifications: _mergeLocalNotifications(value.notifications),
        isMarkingAllRead: _markAllReadRevision == _sessionRevision,
      ),
    );
  }

  Future<void> markAllNotificationsAsRead() async {
    final current = state;
    final passengerId = _activePassengerId;
    final revision = _sessionRevision;
    // Unread notifications may sit on pages not loaded yet, so a list that
    // has more pages is always sent.
    if (current is! InboxLoadedState ||
        passengerId == null ||
        _markAllReadRevision == revision ||
        (!current.hasMore &&
            !current.notifications.any((item) => !item.isRead))) {
      return;
    }
    final requestedIds = current.notifications.map((item) => item.id).toSet();
    _markAllReadRevision = revision;
    _emitLoaded(current.copyWith(clearMarkAllReadError: true));
    final result = await inboxRepository.markAllPassengerNotificationsAsRead(
      passengerId,
    );
    if (isClosed || revision != _sessionRevision) return;
    _markAllReadRevision = null;
    switch (result) {
      case Err(:final failure):
        if (state case final InboxLoadedState latest) {
          _emitLoaded(
            latest.copyWith(
              markAllReadError: switch (ErrorHandler.getAppFailure(failure)) {
                AppFailure(type: ErrorType.server || ErrorType.unknown) =>
                  'Couldn’t mark notifications as read. Try again.',
                final appFailure => appFailure.userMessage,
              },
            ),
          );
        }
      case Ok():
        _readNotificationIds.addAll(requestedIds);
        if (state case final InboxLoadedState latest) {
          _emitLoaded(latest.copyWith(clearMarkAllReadError: true));
        }
    }
  }

  void addLocalNotification(InboxNotification notification) {
    _pendingDeletions.remove(notification.id)?.timer.cancel();
    _dismissedNotificationIds.remove(notification.id);
    _localNotifications.removeWhere((item) => item.id == notification.id);
    _localNotifications.insert(0, notification);
    final current = state;
    final (
      currentNotifications,
      hasMore,
      nextOffset,
      isLoadingMore,
      loadMoreError,
      markAllReadError,
      dismissError,
    ) = switch (current) {
      InboxLoadedState(
        :final notifications,
        :final hasMore,
        :final nextOffset,
        :final isLoadingMore,
        :final loadMoreError,
        :final markAllReadError,
        :final dismissError,
      ) =>
        (
          notifications,
          hasMore,
          nextOffset,
          isLoadingMore,
          loadMoreError,
          markAllReadError,
          dismissError,
        ),
      _ => (const <InboxNotification>[], false, null, false, null, null, null),
    };
    _emitLoaded(
      InboxLoadedState(
        _mergeLocalNotifications(currentNotifications),
        hasMore: hasMore,
        nextOffset: nextOffset,
        isLoadingMore: isLoadingMore,
        loadMoreError: loadMoreError,
        markAllReadError: markAllReadError,
        dismissError: dismissError,
      ),
    );
  }

  List<InboxNotification> _mergeLocalNotifications(
    List<InboxNotification> remoteNotifications,
  ) {
    final byId = <String, InboxNotification>{};
    for (final remote in remoteNotifications) {
      if (!_dismissedNotificationIds.contains(remote.id)) {
        byId.putIfAbsent(remote.id, () => remote);
      }
    }
    for (final local in _localNotifications.reversed) {
      byId[local.id] = local;
    }
    final notifications = byId.values
        .map(
          (item) => _readNotificationIds.contains(item.id)
              ? item.copyWith(isRead: true)
              : item,
        )
        .toList();
    notifications.sort((a, b) => b.timestamp.compareTo(a.timestamp));
    return notifications;
  }

  void markNotificationAsRead(int index) {
    final current = state;
    if (current is! InboxLoadedState) return;
    if (index < 0 || index >= current.notifications.length) return;
    markNotificationAsReadById(current.notifications[index].id);
  }

  void markNotificationAsReadById(String notificationId) {
    final current = state;
    if (current is! InboxLoadedState) return;
    final index = current.notifications.indexWhere(
      (item) => item.id == notificationId,
    );
    if (index < 0) return;
    final notification = current.notifications[index];
    if (notification.isRead && _readNotificationIds.contains(notificationId)) {
      return;
    }
    final alreadyRead = notification.isRead;
    _readNotificationIds.add(notificationId);
    final currentList = List<InboxNotification>.from(current.notifications);
    currentList[index] = notification.copyWith(isRead: true);
    _emitLoaded(current.copyWith(notifications: currentList));
    if (!alreadyRead) unawaited(_markRemoteNotificationRead(notificationId));
  }

  /// Saves a read so it survives a restart. Notifications that exist only on
  /// this device, such as chat alerts, have no saved copy to update.
  Future<void> _markRemoteNotificationRead(String notificationId) async {
    final passengerId = _activePassengerId;
    final revision = _sessionRevision;
    if (passengerId == null ||
        passengerId.isEmpty ||
        int.tryParse(notificationId) == null) {
      return;
    }
    if (inboxRepository case final ReadableInboxRepository readable) {
      final result = await readable.markPassengerNotificationAsRead(
        passengerId,
        notificationId,
      );
      if (isClosed || revision != _sessionRevision) return;
      if (result is Err) {
        // Show it as unread again so the next refresh agrees with the list.
        _readNotificationIds.remove(notificationId);
        if (state case final InboxLoadedState latest) {
          _emitLoaded(
            latest.copyWith(
              notifications: [
                for (final item in latest.notifications)
                  item.id == notificationId
                      ? item.copyWith(isRead: false)
                      : item,
              ],
            ),
          );
        }
      }
    }
  }

  void dismissNotification(int index) {
    final current = state;
    if (current is! InboxLoadedState) return;
    if (index < 0 || index >= current.notifications.length) return;
    dismissNotificationById(current.notifications[index].id);
  }

  void dismissNotificationById(String notificationId, {Duration? deferDelete}) {
    final current = state;
    if (current is! InboxLoadedState) return;
    final index = current.notifications.indexWhere(
      (item) => item.id == notificationId,
    );
    if (index < 0) return;
    final currentList = List<InboxNotification>.from(current.notifications);
    final notification = currentList.removeAt(index);
    final wasLocal = _localNotifications.any(
      (item) => item.id == notification.id,
    );
    _pendingDeletions.remove(notification.id)?.timer.cancel();
    _localNotifications.removeWhere((item) => item.id == notification.id);
    _dismissedNotificationIds.add(notification.id);
    _emitLoaded(
      current.copyWith(notifications: currentList, clearDismissError: true),
    );
    final requestRevision = _sessionRevision;
    if (deferDelete == null || deferDelete <= Duration.zero) {
      unawaited(
        _deleteRemoteNotification(
          notification,
          requestRevision: requestRevision,
          wasLocal: wasLocal,
        ),
      );
      return;
    }
    final timer = Timer(deferDelete, () {
      final entry = _pendingDeletions.remove(notification.id);
      if (entry == null || isClosed || requestRevision != _sessionRevision) {
        return;
      }
      unawaited(
        _deleteRemoteNotification(
          entry.notification,
          requestRevision: entry.requestRevision,
          wasLocal: entry.wasLocal,
        ),
      );
    });
    _pendingDeletions[notification.id] = (
      notification: notification,
      wasLocal: wasLocal,
      requestRevision: requestRevision,
      timer: timer,
    );
  }

  bool undoDismissNotification(String notificationId) {
    final entry = _pendingDeletions.remove(notificationId);
    if (entry == null) return false;
    entry.timer.cancel();
    _dismissedNotificationIds.remove(notificationId);
    if (entry.wasLocal) {
      _localNotifications
        ..removeWhere((item) => item.id == notificationId)
        ..insert(0, entry.notification);
    }
    if (state case final InboxLoadedState latest) {
      _emitLoaded(
        latest.copyWith(
          notifications: [...latest.notifications, entry.notification],
          clearDismissError: true,
        ),
      );
    }
    return true;
  }

  void flushPendingDeletions() {
    if (_pendingDeletions.isEmpty) return;
    final pending = _pendingDeletions.values.toList(growable: false);
    _pendingDeletions.clear();
    for (final entry in pending) {
      entry.timer.cancel();
      if (isClosed || entry.requestRevision != _sessionRevision) continue;
      unawaited(
        _deleteRemoteNotification(
          entry.notification,
          requestRevision: entry.requestRevision,
          wasLocal: entry.wasLocal,
        ),
      );
    }
  }

  void _cancelPendingDeletions() {
    for (final entry in _pendingDeletions.values) {
      entry.timer.cancel();
    }
    _pendingDeletions.clear();
  }

  Future<void> _deleteRemoteNotification(
    InboxNotification notification, {
    required int requestRevision,
    required bool wasLocal,
  }) async {
    final passengerId = _activePassengerId;
    final notificationId = int.tryParse(notification.id);
    if (passengerId == null || passengerId.isEmpty || notificationId == null) {
      return;
    }
    if (inboxRepository
        case final DismissibleInboxRepository dismissibleRepository) {
      final result = await dismissibleRepository.deletePassengerNotification(
        passengerId,
        notification.id,
      );
      if (isClosed || requestRevision != _sessionRevision) return;
      if (result case Err(:final failure)) {
        _dismissedNotificationIds.remove(notification.id);
        if (wasLocal) {
          _localNotifications.insert(0, notification);
        }
        if (state case final InboxLoadedState latest) {
          _emitLoaded(
            latest.copyWith(
              notifications: [...latest.notifications, notification],
              dismissError: ErrorHandler.getErrorMessage(failure),
            ),
          );
        }
      }
    }
  }

  void clearDismissError() {
    if (state case final InboxLoadedState latest
        when latest.dismissError != null) {
      _emitLoaded(latest.copyWith(clearDismissError: true));
    }
  }

  void clearSessionData() {
    _cancelPendingDeletions();
    _activePassengerId = null;
    _activeLoad = null;
    _activeLoadPassengerId = null;
    _sessionRevision++;
    _listGeneration++;
    _markAllReadRevision = null;
    _readNotificationIds.clear();
    _localNotifications.clear();
    _dismissedNotificationIds.clear();
    emit(const InboxInitialState());
  }

  @override
  Future<void> close() {
    _cancelPendingDeletions();
    return super.close();
  }
}
