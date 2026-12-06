import 'dart:async';

import 'package:chat/chat.dart';
import 'package:driver/src/core/session/session_store.dart';
import 'package:flutter/foundation.dart';
import 'package:foundation/foundation.dart';

final class DriverTripChatTracker {
  DriverTripChatTracker({
    required this._chatRepositoryFactory,
    required this._sessionService,
    required this._lifecycleCoordinator,
  });

  final ChatRepositoryFactory _chatRepositoryFactory;
  final SessionStore _sessionService;
  final AppLifecycleCoordinator _lifecycleCoordinator;

  final ValueNotifier<int> unreadCount = ValueNotifier<int>(0);
  ChatRepository? _chatRepository;
  String? _driverId;
  int _refreshVersion = 0;
  bool _disposed = false;

  Future<String> resolveDriverId() async {
    final cached = _driverId;
    if (cached != null && cached.isNotEmpty) return cached;
    final driverId = await _sessionService.readDriverId() ?? '';
    if (driverId.isNotEmpty) {
      _driverId = driverId;
    }
    return driverId;
  }

  Future<void> initialize() async {
    final driverId = await resolveDriverId();
    if (_disposed || driverId.isEmpty) return;
    _chatRepository ??= _chatRepositoryFactory.create(currentUserId: driverId);
  }

  Future<void> refreshUnreadCount(String? rideId) async {
    if (_disposed || !_lifecycleCoordinator.isForeground) return;
    final refreshVersion = ++_refreshVersion;
    if (rideId == null || rideId.isEmpty) {
      unreadCount.value = 0;
      return;
    }
    try {
      final driverIdentifier = await resolveDriverId();
      if (_disposed || driverIdentifier.isEmpty) return;
      final chatRepository = _chatRepository;
      if (chatRepository == null) return;

      final result = await chatRepository.fetchRoomMessages(rideId);
      if (_disposed || refreshVersion != _refreshVersion) return;
      if (result case Ok(value: final messages)) {
        unreadCount.value = messages.where((message) {
          return message.senderId != driverIdentifier &&
              message.deliveryStatus != ChatMessageDeliveryStatus.seen;
        }).length;
      }
    } catch (_) {}
  }

  Future<void> dispose() async {
    _disposed = true;
    unreadCount.dispose();
    await _chatRepository?.dispose();
    _chatRepository = null;
  }
}
