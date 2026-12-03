import 'dart:async';

import 'package:chat/chat.dart';
import 'package:flutter/foundation.dart';
import 'package:foundation/foundation.dart';
import 'package:passenger/src/core/session/session_store.dart';

class TrackDriverChatTracker {
  TrackDriverChatTracker({
    required this.rideId,
    required this.chatRepositoryFactory,
    required this.sessionService,
    required this.lifecycleCoordinator,
  }) {
    _pollingTask = _createPollingTask(runImmediately: true);
  }

  /// While the live connection is up, new messages trigger a refresh as they
  /// arrive, so the regular check only catches anything that was missed.
  static const disconnectedPollInterval = Duration(seconds: 4);
  static const connectedPollInterval = Duration(seconds: 30);

  final String rideId;
  final ChatRepositoryFactory chatRepositoryFactory;
  final SessionStore sessionService;
  final AppLifecycleCoordinator lifecycleCoordinator;

  final ValueNotifier<int> unreadCount = ValueNotifier<int>(0);

  late AppLifecyclePeriodicTask _pollingTask;
  bool _realtimeConnected = false;
  bool _started = false;
  ChatRepository? _chatRepository;
  DateTime? _chatReadAt;
  String _passengerIdentifier = '';
  bool _isPollingChat = false;
  bool _isDisposed = false;

  void start() {
    _started = true;
    unawaited(_initialize());
    _pollingTask.start();
  }

  AppLifecyclePeriodicTask _createPollingTask({bool runImmediately = false}) {
    return AppLifecyclePeriodicTask(
      lifecycleCoordinator: lifecycleCoordinator,
      interval: _realtimeConnected
          ? connectedPollInterval
          : disconnectedPollInterval,
      onTick: refreshUnreadCount,
      runImmediately: runImmediately,
    );
  }

  void setRealtimeConnected(bool connected) {
    if (_isDisposed || _realtimeConnected == connected) return;
    _realtimeConnected = connected;
    unawaited(_pollingTask.dispose());
    _pollingTask = _createPollingTask();
    if (_started) _pollingTask.start();
  }

  /// Called for each live chat message; refreshes only for this ride.
  void onChatMessage(String? roomId) {
    if (_isDisposed || roomId != rideId) return;
    unawaited(refreshUnreadCount());
  }

  Future<void> _initialize() async {
    final passengerIdentifier = await sessionService.readPassengerId() ?? '';
    if (_isDisposed || passengerIdentifier.isEmpty) return;
    _passengerIdentifier = passengerIdentifier;
    final readAt = await sessionService.readChatReadAt(rideId);
    if (_isDisposed) return;
    _chatReadAt = readAt;
    _chatRepository = chatRepositoryFactory.create(
      currentUserId: passengerIdentifier,
    );
    unawaited(refreshUnreadCount());
  }

  Future<void> markMessagesRead() async {
    final chatRepository = _chatRepository;
    if (_isDisposed || chatRepository == null) return;

    var readAt = DateTime.now().toUtc();
    final result = await chatRepository.fetchRoomMessages(rideId);
    if (result case Ok(value: final messages)) {
      for (final message in messages) {
        if (message.senderId == _passengerIdentifier) continue;
        final createdAt = message.createdAt.toUtc();
        if (createdAt.isAfter(readAt)) readAt = createdAt;
      }
    }
    if (_isDisposed) return;
    _chatReadAt = readAt;
    await sessionService.saveChatReadAt(rideId, readAt);
    if (_isDisposed) return;
    unreadCount.value = 0;
  }

  Future<void> refreshUnreadCount() async {
    if (_isDisposed || _isPollingChat) return;
    _isPollingChat = true;
    try {
      final chatRepository = _chatRepository;
      final passengerIdentifier = _passengerIdentifier;
      if (chatRepository == null || passengerIdentifier.isEmpty) return;

      final result = await chatRepository.fetchRoomMessages(rideId);
      if (_isDisposed) return;

      if (result case Ok(value: final messages)) {
        final readAt = _chatReadAt;
        var nextUnread = 0;
        for (final message in messages) {
          if (message.senderId == passengerIdentifier) continue;
          if (readAt == null || message.createdAt.toUtc().isAfter(readAt)) {
            nextUnread++;
          }
        }
        if (unreadCount.value != nextUnread) {
          unreadCount.value = nextUnread;
        }
      }
    } catch (_) {
      // A later bounded refresh can recover from a transient chat failure.
    } finally {
      _isPollingChat = false;
    }
  }

  void dispose() {
    _isDisposed = true;
    unawaited(_pollingTask.dispose());
    unawaited(_chatRepository?.dispose());
    unreadCount.dispose();
  }
}
