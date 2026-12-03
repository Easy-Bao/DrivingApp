import 'dart:async';
import 'dart:developer' as dev;
import 'dart:ui';

import 'package:driver/src/core/session/session_store.dart';
import 'package:driver/src/core/telemetry/background_telemetry_session.dart';
import 'package:driver/src/core/telemetry/battery_optimization.dart';
import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:flutter_background_service/flutter_background_service.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:foundation/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';

export 'package:driver/src/core/telemetry/background_telemetry_session.dart';

const _notificationChannelId = 'easyride_driver_location';
const _notificationId = 4801;

class BackgroundTelemetry({
  required this._apiBaseUri,
  required this._lifecycleCoordinator,
  FlutterBackgroundService? service,
  bool? enabled,
  this._configureTimeout = const Duration(seconds: 10),
  this._configureRetryInterval = const Duration(milliseconds: 500),
}) {
  final Uri _apiBaseUri;
  final FlutterBackgroundService _service;
  final bool _isEnabled;
  final AppLifecycleCoordinator _lifecycleCoordinator;
  final Duration _configureTimeout;
  final Duration _configureRetryInterval;
  bool _configured = false;

  this
    : _service = service ?? FlutterBackgroundService(),
      _isEnabled = enabled ?? false;

  bool get isEnabled => _isEnabled;

  /// Stops a tracking service left running at launch, unless the driver is
  /// still online or on a trip. Android keeps the service alive when it
  /// closes the app screen to free memory, and tracking must survive that.
  /// The Android activity separately stops a service left from an older
  /// install of the app.
  static Future<void> stopIdleServiceForStartup(SessionStore session) async {
    await stopIdleService(
      service: FlutterBackgroundService(),
      session: session,
    );
  }

  @visibleForTesting
  static Future<void> stopIdleService({
    required FlutterBackgroundService service,
    required SessionStore session,
  }) async {
    try {
      final activeRideId = (await session.readActiveRideId())?.trim();
      if (activeRideId != null && activeRideId.isNotEmpty) return;
      if (await session.readDriverOnlineStatus() == true) return;
    } catch (error) {
      // Without the stored state, keep the service; the dashboard stops it
      // once it restores the driver's availability.
      dev.log('Unable to read driver state before startup: $error');
      return;
    }
    await _stopRunningService(service);
  }

  Future<void> initialize() async {
    if (!_isEnabled || _configured) return;

    final configured = await _service.configure(
      androidConfiguration: AndroidConfiguration(
        onStart: backgroundTelemetryOnStart,
        autoStart: false,
        autoStartOnBoot: false,
        isForegroundMode: true,
        initialNotificationTitle: 'EasyRide Driver',
        initialNotificationContent: 'Starting location sharing.',
        notificationChannelId: _notificationChannelId,
        foregroundServiceNotificationId: _notificationId,
        foregroundServiceTypes: [AndroidForegroundType.location],
      ),
      iosConfiguration: IosConfiguration(
        autoStart: false,
        onForeground: backgroundTelemetryOnStart,
        onBackground: backgroundTelemetryOnIosBackground,
      ),
    );
    if (!configured) {
      throw StateError('Background telemetry service could not be configured.');
    }
    _configured = true;
  }

  Future<void> start() async {
    if (!_isEnabled) return;
    await initialize();
    await _waitForResumedActivity();
    await _ensureLocationAccess();
    final batteryOptimizationWarning =
        await BatteryOptimization.isOptimizationEnabled();
    var serviceWasStarted = false;
    if (!await _service.isRunning()) {
      final started = await _service.startService();
      if (!started) {
        throw StateError('Background telemetry service could not be started.');
      }
      serviceWasStarted = true;
    }
    await configureService(
      serviceWasStarted: serviceWasStarted,
      batteryOptimizationWarning: batteryOptimizationWarning,
    );
  }

  /// Sends the configuration until the background isolate acknowledges it.
  ///
  /// A newly started isolate can take a while to boot on slow phones and
  /// misses events sent before it listens. It announces itself when ready,
  /// which triggers an immediate resend; periodic resends cover an
  /// announcement sent before this listener existed. Configuration is
  /// idempotent in the isolate.
  @visibleForTesting
  Future<void> configureService({
    required bool serviceWasStarted,
    required bool batteryOptimizationWarning,
  }) async {
    final configuration = <String, dynamic>{
      'baseUrl': _apiBaseUri.toString(),
      'appVisible': _lifecycleCoordinator.isForeground,
      'batteryOptimizationWarning': batteryOptimizationWarning,
    };
    final acknowledged = Completer<void>();
    final acknowledgement = _service
        .on(backgroundTelemetryConfiguredEvent)
        .listen((_) {
          if (!acknowledged.isCompleted) acknowledged.complete();
        });
    final readiness = _service.on(backgroundTelemetryReadyEvent).listen((_) {
      if (!acknowledged.isCompleted) {
        _service.invoke('configure', configuration);
      }
    });
    try {
      final deadline = DateTime.now().add(_configureTimeout);
      _service.invoke('configure', configuration);
      if (!serviceWasStarted) {
        // A running isolate is already listening; ask it to confirm.
        _service.invoke(backgroundTelemetryPingEvent);
      }
      while (!acknowledged.isCompleted) {
        final remaining = deadline.difference(DateTime.now());
        if (remaining <= Duration.zero) {
          throw StateError('Background telemetry service did not respond.');
        }
        final wait = remaining < _configureRetryInterval
            ? remaining
            : _configureRetryInterval;
        await Future.any<void>([
          acknowledged.future,
          Future<void>.delayed(wait),
        ]);
        if (acknowledged.isCompleted) break;
        if (!await _service.isRunning()) {
          throw StateError('Background telemetry service stopped.');
        }
        _service.invoke('configure', configuration);
      }
    } finally {
      await acknowledgement.cancel();
      await readiness.cancel();
    }
  }

  static Future<void> _stopRunningService(
    FlutterBackgroundService service,
  ) async {
    try {
      if (!await service.isRunning()) return;

      service.invoke('stopService');
      final deadline = DateTime.now().add(const Duration(seconds: 2));
      while (await service.isRunning() && DateTime.now().isBefore(deadline)) {
        await Future<void>.delayed(const Duration(milliseconds: 100));
      }
    } catch (error) {
      dev.log('Unable to stop an existing telemetry service: $error');
    }
  }

  Future<void> _waitForResumedActivity() async {
    if (_lifecycleCoordinator.isForeground) return;

    final resumed = Completer<void>();
    late final StreamSubscription<AppLifecycleStatus> subscription;
    subscription = _lifecycleCoordinator.changes.listen((status) {
      if (status != AppLifecycleStatus.foreground) return;
      if (!resumed.isCompleted) resumed.complete();
    });
    if (_lifecycleCoordinator.isForeground && !resumed.isCompleted) {
      resumed.complete();
    }
    try {
      await resumed.future.timeout(const Duration(seconds: 15));
    } finally {
      await subscription.cancel();
    }
  }

  Future<void> _ensureLocationAccess() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      throw StateError('Location services are disabled.');
    }
    final permission = await Geolocator.checkPermission();
    if (permission != LocationPermission.whileInUse &&
        permission != LocationPermission.always) {
      throw StateError('Location permission is not granted.');
    }
  }

  Future<void> stop() async {
    if (!_isEnabled) return;
    if (await _service.isRunning()) {
      _service.invoke('stopService');
    }
  }

  Future<void> setAppVisible(bool isVisible) async {
    if (!_isEnabled) return;
    try {
      if (await _service.isRunning()) {
        _service.invoke('setAppVisible', {'visible': isVisible});
      }
    } catch (error) {
      dev.log('Unable to update telemetry visibility: $error');
    }
  }
}

@pragma('vm:entry-point')
void backgroundTelemetryOnStart(ServiceInstance service) {
  DartPluginRegistrant.ensureInitialized();

  final storage = const FlutterSecureStorage();
  final sessionStore = SessionStore(storage: storage);
  DriverBackgroundTelemetrySession(
    service: service,
    sessionStore: sessionStore,
    clearSessionFallback: () async {
      SharedPreferences? preferences;
      try {
        preferences = await SharedPreferences.getInstance();
      } catch (_) {}
      await SessionStore(
        storage: storage,
        preferences: preferences,
      ).clearSession();
    },
  ).start();
}

@pragma('vm:entry-point')
bool backgroundTelemetryOnIosBackground(ServiceInstance service) {
  return true;
}
