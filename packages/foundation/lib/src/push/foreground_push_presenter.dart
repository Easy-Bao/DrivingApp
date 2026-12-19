import 'dart:async';
import 'dart:convert';
import 'dart:developer' as developer;

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:foundation/src/push/push_messaging.dart';
import 'package:foundation/src/push/push_open_handler.dart';

typedef ForegroundPushFilter = bool Function(Map<String, String> data);

abstract interface class LocalNotifications {
  Future<void> initialize(void Function(String? payload) onTap);

  Future<void> show(ForegroundPush push);
}

final class PluginLocalNotifications implements LocalNotifications {
  PluginLocalNotifications([FlutterLocalNotificationsPlugin? plugin])
    : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin _plugin;

  @override
  Future<void> initialize(void Function(String? payload) onTap) async {
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      ),
      onDidReceiveNotificationResponse: (response) => onTap(response.payload),
    );
  }

  @override
  Future<void> show(ForegroundPush push) {
    final channelId = push.channelId?.trim().isNotEmpty == true
        ? push.channelId!.trim()
        : 'general';
    final urgent = channelId == 'rides' || channelId == 'messages';
    return _plugin.show(
      id:
          (push.tag ?? '$channelId:${push.title}:${push.body}').hashCode &
          0x7fffffff,
      title: push.title,
      body: push.body,
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          channelId,
          _channelName(channelId),
          importance: urgent ? Importance.high : Importance.defaultImportance,
          priority: urgent ? Priority.high : Priority.defaultPriority,
          tag: push.tag,
        ),
      ),
      payload: jsonEncode(push.data),
    );
  }

  static String _channelName(String channelId) => switch (channelId) {
    'rides' => 'Trips',
    'messages' => 'Messages',
    _ => 'Updates',
  };
}

final class ForegroundPushPresenter {
  ForegroundPushPresenter({
    required this._messaging,
    LocalNotifications? notifications,
  }) : _notifications = notifications ?? PluginLocalNotifications();

  final PushMessaging _messaging;
  final LocalNotifications _notifications;
  StreamSubscription<ForegroundPush>? _subscription;
  bool _initialized = false;

  Future<void> start({
    required PushOpenCallback onOpened,
    ForegroundPushFilter? shouldShow,
  }) async {
    await stop();
    try {
      if (!_initialized) {
        await _notifications.initialize((payload) {
          final data = _decode(payload);
          if (data.isNotEmpty) onOpened(data);
        });
        _initialized = true;
      }
      _subscription = _messaging.foregroundMessages.listen((push) {
        if (push.title.isEmpty && push.body.isEmpty) return;
        if (shouldShow != null && !shouldShow(push.data)) return;
        unawaited(_show(push));
      });
    } catch (error, stackTrace) {
      developer.log(
        'Unable to show notifications while the app is open.',
        error: error,
        stackTrace: stackTrace,
      );
    }
  }

  Future<void> stop() async {
    await _subscription?.cancel();
    _subscription = null;
  }

  Future<void> _show(ForegroundPush push) async {
    try {
      await _notifications.show(push);
    } catch (error, stackTrace) {
      developer.log(
        'Unable to show a notification while the app is open.',
        error: error,
        stackTrace: stackTrace,
      );
    }
  }

  static Map<String, String> _decode(String? payload) {
    if (payload == null || payload.isEmpty) return const {};
    try {
      final decoded = jsonDecode(payload);
      if (decoded is! Map) return const {};
      return {
        for (final entry in decoded.entries) '${entry.key}': '${entry.value}',
      };
    } on FormatException {
      return const {};
    }
  }
}
