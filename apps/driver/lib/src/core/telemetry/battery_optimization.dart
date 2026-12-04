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
