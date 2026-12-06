import 'package:flutter/services.dart';

/// Asks for permission to show notifications where the platform requires it.
final class NotificationPermission {
  NotificationPermission._();

  static const _channel = MethodChannel('easyride/driver_alerts');

  /// Returns whether notifications are allowed now. When they are not, the
  /// system prompt is shown once and its answer applies from then on.
  static Future<bool> request() async {
    try {
      return await _channel.invokeMethod<bool>(
            'requestNotificationPermission',
          ) ??
          true;
    } on MissingPluginException {
      return true;
    } on PlatformException {
      return true;
    }
  }
}
