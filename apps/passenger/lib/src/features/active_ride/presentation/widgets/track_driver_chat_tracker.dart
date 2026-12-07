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
    // The server clock stamps messages, so a device running behind it still
    // covers the newest message it has seen.
    final result = await chatRepository.fetchUnreadSummary(rideId);
    if (result case Ok(value: ChatUnreadSummary(:final latestPeerMessageAt?))
        when latestPeerMessageAt.isAfter(readAt)) {
      readAt = latestPeerMessageAt;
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

      final result = await chatRepository.fetchUnreadSummary(
        rideId,
        after: _chatReadAt,
      );
      if (_isDisposed) return;

      if (result case Ok(value: final summary)
          when unreadCount.value != summary.count) {
        unreadCount.value = summary.count;
      }
    } catch (_) {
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
