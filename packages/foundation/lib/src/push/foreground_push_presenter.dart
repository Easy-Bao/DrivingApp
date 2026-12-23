import 'dart:async';
import 'dart:convert';
import 'dart:developer' as developer;
import 'dart:ui' show Color;

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:foundation/src/push/push_messaging.dart';
import 'package:foundation/src/push/push_open_handler.dart';

typedef ForegroundPushFilter = bool Function(Map<String, String> data);

abstract interface class LocalNotifications {
  Future<void> initialize(void Function(String? payload) onTap);

  Future<void> show(ForegroundPush push);

  Future<void> clear(String tag);
}

final class PluginLocalNotifications implements LocalNotifications {
  PluginLocalNotifications({
    FlutterLocalNotificationsPlugin? plugin,
    this.androidIcon = '@mipmap/ic_launcher',
    this.accentColor,
  }) : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin _plugin;
  final String androidIcon;
  final Color? accentColor;

  @override
  Future<void> initialize(void Function(String? payload) onTap) async {
    await _plugin.initialize(
      settings: InitializationSettings(
        android: AndroidInitializationSettings(androidIcon),
      ),
      onDidReceiveNotificationResponse: (response) => onTap(response.payload),
    );
  }

  @override
  Future<void> show(ForegroundPush push) {
    final channelId = _channelId(push);
    return _plugin.show(
      id: notificationId(push),
      title: push.title,
      body: push.body,
      notificationDetails: NotificationDetails(android: androidDetails(push)),
      payload: jsonEncode(push.data),
    );
  }

  @override
  Future<void> clear(String tag) => _plugin.cancel(id: _taggedId, tag: tag);

  /// Notifications the system shows for a push with a tag use this id, so the
  /// same id lets a newer one replace it.
  static const _taggedId = 0;

  static int notificationId(ForegroundPush push) => push.tag == null
      ? '${_channelId(push)}:${push.title}:${push.body}'.hashCode & 0x7fffffff
      : _taggedId;

  AndroidNotificationDetails androidDetails(ForegroundPush push) {
    final channelId = _channelId(push);
    final urgent = channelId == 'rides' || channelId == 'messages';
    return AndroidNotificationDetails(
      channelId,
      _channelName(channelId),
      importance: urgent ? Importance.high : Importance.defaultImportance,
      priority: urgent ? Priority.high : Priority.defaultPriority,
      tag: push.tag,
      icon: androidIcon,
      color: accentColor,
      styleInformation: BigTextStyleInformation(push.body),
      category: channelId == 'messages'
          ? AndroidNotificationCategory.message
          : null,
    );
  }

  static String _channelId(ForegroundPush push) {
    final channelId = push.channelId?.trim() ?? '';
    return channelId.isEmpty ? 'general' : channelId;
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

  Future<void> clear(String tag) async {
    try {
      await _notifications.clear(tag);
    } catch (error, stackTrace) {
      developer.log(
        'Unable to clear a notification.',
        error: error,
        stackTrace: stackTrace,
      );
    }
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
