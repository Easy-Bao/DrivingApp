import 'dart:async';

import 'package:firebase_messaging/firebase_messaging.dart';

abstract interface class PushMessaging {
  Future<bool> requestPermission();

  Future<String?> token();

  Stream<String> get tokenRefreshes;

  Future<Map<String, String>?> initialOpenedData();

  Stream<Map<String, String>> get openedData;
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

  static Map<String, String> _stringData(RemoteMessage message) => {
    for (final entry in message.data.entries) entry.key: '${entry.value}',
  };
}
