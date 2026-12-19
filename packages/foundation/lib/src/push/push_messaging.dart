import 'dart:async';

import 'package:firebase_messaging/firebase_messaging.dart';

final class ForegroundPush {
  const ForegroundPush({
    required this.title,
    required this.body,
    this.channelId,
    this.tag,
    this.data = const {},
  });

  final String title;
  final String body;
  final String? channelId;
  final String? tag;
  final Map<String, String> data;
}

abstract interface class PushMessaging {
  Future<bool> requestPermission();

  Future<String?> token();

  Stream<String> get tokenRefreshes;

  Future<Map<String, String>?> initialOpenedData();

  Stream<Map<String, String>> get openedData;

  Stream<ForegroundPush> get foregroundMessages;
}

final class FirebasePushMessaging implements PushMessaging {
  FirebasePushMessaging([this._override]);

  final FirebaseMessaging? _override;

  FirebaseMessaging get _messaging => _override ?? FirebaseMessaging.instance;

  @override
  Future<bool> requestPermission() async {
    final settings = await _messaging.requestPermission();
    return switch (settings.authorizationStatus) {
      AuthorizationStatus.authorized || AuthorizationStatus.provisional => true,
      _ => false,
    };
  }

  @override
  Future<String?> token() => _messaging.getToken();

  @override
  Stream<String> get tokenRefreshes => _messaging.onTokenRefresh;

  @override
  Future<Map<String, String>?> initialOpenedData() async {
    final message = await _messaging.getInitialMessage();
    return message == null ? null : _stringData(message);
  }

  @override
  Stream<Map<String, String>> get openedData =>
      FirebaseMessaging.onMessageOpenedApp.map(_stringData);

  @override
  Stream<ForegroundPush> get foregroundMessages => FirebaseMessaging.onMessage
      .where((message) => message.notification != null)
      .map((message) {
        final notification = message.notification!;
        return ForegroundPush(
          title: notification.title?.trim() ?? '',
          body: notification.body?.trim() ?? '',
          channelId: notification.android?.channelId,
          tag: notification.android?.tag,
          data: _stringData(message),
        );
      });

  static Map<String, String> _stringData(RemoteMessage message) => {
    for (final entry in message.data.entries) entry.key: '${entry.value}',
  };
}
