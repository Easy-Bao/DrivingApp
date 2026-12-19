import 'dart:async';
import 'dart:developer' as developer;

import 'package:dio/dio.dart';
import 'package:foundation/src/push/push_messaging.dart';

final class PushEndpoints {
  const PushEndpoints._();

  static const String device = '/api/v1/users/me/push-device';
}

final class PushDeviceRegistrar {
  PushDeviceRegistrar({
    required this._dio,
    required this._messaging,
    this._platform = 'android',
    this._timeout = const Duration(seconds: 5),
  });

  final Dio Function() _dio;
  final PushMessaging _messaging;
  final String _platform;
  final Duration _timeout;

  StreamSubscription<String>? _refreshSubscription;
  String? _registeredToken;
  Future<void>? _registering;

  bool get isRegistered => _registeredToken != null;

  Future<void> register() => _registering ??= _register().whenComplete(() {
    _registering = null;
  });

  Future<void> _register() async {
    try {
      if (!await _messaging.requestPermission()) return;
      final token = (await _messaging.token())?.trim() ?? '';
      if (token.isEmpty) return;
      _registeredToken = null;
      await _send(token);
      _refreshSubscription ??= _messaging.tokenRefreshes.listen(
        (token) => unawaited(_sendSafely(token)),
      );
    } catch (error, stackTrace) {
      developer.log(
        'Unable to register this phone for push notifications.',
        error: error,
        stackTrace: stackTrace,
      );
    }
  }

  Future<void> unregister() async {
    await _registering;
    await _refreshSubscription?.cancel();
    _refreshSubscription = null;
    final token = _registeredToken;
    _registeredToken = null;
    if (token == null) return;
    try {
      await _dio()
          .delete<void>(
            PushEndpoints.device,
            data: <String, String>{'token': token},
            options: _options,
          )
          .timeout(_timeout);
    } catch (error, stackTrace) {
      developer.log(
        'Unable to remove this phone from push notifications.',
        error: error,
        stackTrace: stackTrace,
      );
    }
  }

  Future<void> _sendSafely(String token) async {
    try {
      await _send(token.trim());
    } catch (error, stackTrace) {
      developer.log(
        'Unable to update the push notification token.',
        error: error,
        stackTrace: stackTrace,
      );
    }
  }

  Future<void> _send(String token) async {
    if (token.isEmpty || token == _registeredToken) return;
    await _dio()
        .put<void>(
          PushEndpoints.device,
          data: <String, String>{'token': token, 'platform': _platform},
          options: _options,
        )
        .timeout(_timeout);
    _registeredToken = token;
  }

  Options get _options =>
      Options(sendTimeout: _timeout, receiveTimeout: _timeout);
}
