import 'dart:async';

import 'package:driver/src/core/session/session_store.dart';
import 'package:driver/src/core/telemetry/background_telemetry.dart';
import 'package:flutter_background_service/flutter_background_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foundation/foundation.dart';
import 'package:mocktail/mocktail.dart';

class _MockSessionStore extends Mock implements SessionStore {}

/// Stands in for the plugin: the background isolate ignores events until it
/// has booted, then announces itself and acknowledges each configuration.
class _SlowBootingService extends Fake implements FlutterBackgroundService {
  _SlowBootingService({required this.acknowledges});

  final bool acknowledges;
  final _events = <String, StreamController<Map<String, dynamic>?>>{};
  final configures = <Map<String, dynamic>?>[];
  bool booted = false;
  bool running = true;
  int stopRequests = 0;

  StreamController<Map<String, dynamic>?> _controller(String method) =>
      _events.putIfAbsent(method, StreamController.broadcast);

  void boot() {
    booted = true;
    _controller(backgroundTelemetryReadyEvent).add(null);
  }

  @override
  Stream<Map<String, dynamic>?> on(String method) => _controller(method).stream;

  @override
  void invoke(String method, [Map<String, dynamic>? args]) {
    if (method == 'stopService') {
      stopRequests++;
      running = false;
      return;
    }
    if (method != 'configure') return;
    configures.add(args);
    if (booted && acknowledges) {
      scheduleMicrotask(
        () => _controller(backgroundTelemetryConfiguredEvent).add(null),
      );
    }
  }

  @override
  Future<bool> isRunning() async => running;
}

BackgroundTelemetry _telemetry(
  FlutterBackgroundService service, {
  Duration timeout = const Duration(seconds: 2),
}) => BackgroundTelemetry(
  apiBaseUri: Uri.parse('https://api.example.com'),
  lifecycleCoordinator: AppLifecycleCoordinator(),
  service: service,
  enabled: true,
  configureTimeout: timeout,
  configureRetryInterval: const Duration(milliseconds: 50),
);

void main() {
  test('configures a slow-booting service once it reports ready', () async {
    final service = _SlowBootingService(acknowledges: true);
    Timer(const Duration(milliseconds: 300), service.boot);

    await _telemetry(service).configureService(
      serviceWasStarted: true,
      batteryOptimizationWarning: false,
    );

    expect(service.booted, isTrue);
    expect(service.configures.length, greaterThan(1));
    expect(
      service.configures.last?['baseUrl'],
      Uri.parse('https://api.example.com').toString(),
    );
  });

  test('reports a service that never acknowledges', () async {
    final service = _SlowBootingService(acknowledges: false)..boot();

    await expectLater(
      _telemetry(
        service,
        timeout: const Duration(milliseconds: 200),
      ).configureService(
        serviceWasStarted: true,
        batteryOptimizationWarning: false,
      ),
      throwsStateError,
    );
  });

  group('startup cleanup', () {
    late _MockSessionStore session;

    setUp(() {
      session = _MockSessionStore();
      when(() => session.readActiveRideId()).thenAnswer((_) async => null);
      when(() => session.readDriverOnlineStatus())
          .thenAnswer((_) async => false);
    });

    test('keeps the service running during a trip', () async {
      when(() => session.readActiveRideId()).thenAnswer((_) async => 'ride-1');
      final service = _SlowBootingService(acknowledges: true);

      await BackgroundTelemetry.stopIdleService(
        service: service,
        session: session,
      );

      expect(service.stopRequests, 0);
    });

    test('keeps the service running while the driver is online', () async {
      when(() => session.readDriverOnlineStatus())
          .thenAnswer((_) async => true);
      final service = _SlowBootingService(acknowledges: true);

      await BackgroundTelemetry.stopIdleService(
        service: service,
        session: session,
      );

      expect(service.stopRequests, 0);
    });

    test('stops a service left running for an offline driver', () async {
      final service = _SlowBootingService(acknowledges: true);

      await BackgroundTelemetry.stopIdleService(
        service: service,
        session: session,
      );

      expect(service.stopRequests, 1);
    });
  });
}
