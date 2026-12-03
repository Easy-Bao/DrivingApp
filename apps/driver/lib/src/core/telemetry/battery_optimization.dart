import 'package:flutter/services.dart';

final class BatteryOptimization {
  BatteryOptimization._();

  static const _channel = MethodChannel('easyride/driver_battery');

  static Future<bool> isOptimizationEnabled() async {
    try {
      final isIgnoring = await _channel.invokeMethod<bool>(
        'isIgnoringBatteryOptimizations',
      );
      return !(isIgnoring ?? true);
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  /// Opens the system screen where battery optimization can be turned off
  /// for this app. Returns false when no such screen could be opened.
  static Future<bool> openSettings() async {
    try {
      return await _channel.invokeMethod<bool>(
            'openBatteryOptimizationSettings',
          ) ??
          false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }
}
