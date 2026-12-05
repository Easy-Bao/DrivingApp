import 'dart:async';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_background_service/flutter_background_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foundation/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:mocktail/mocktail.dart';
import 'package:passenger/src/core/session/session_store.dart';
import 'package:passenger/src/core/telemetry/background_telemetry.dart';

class _MockServiceInstance extends Mock implements ServiceInstance {}

class _MockBackgroundService extends Mock implements FlutterBackgroundService {}

class _MockSessionStore extends Mock implements SessionStore {}

class _EnabledLocation extends GeolocatorPlatform {
  @override
  Future<bool> isLocationServiceEnabled() async => true;

  @override
  Future<LocationPermission> checkPermission() async =>
      LocationPermission.whileInUse;
}

class _CapturedTelemetryRequest {
  const _CapturedTelemetryRequest({
    required this.uri,
    required this.headers,
    required this.data,
  });

  final Uri uri;
  final Map<String, Object?> headers;
  final Object? data;
}

class _FakeHttpClientAdapter implements HttpClientAdapter {
  final List<_CapturedTelemetryRequest> requests = [];
  int closeCount = 0;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(
      _CapturedTelemetryRequest(
        uri: options.uri,
        headers: Map<String, Object?>.from(options.headers),
        data: options.data,
      ),
    );
    return ResponseBody.fromString('{"status":"ok"}', 200);
  }

  @override
  void close({bool force = false}) => closeCount += 1;
}

Position _testPosition({
  double latitude = 14.5995,
  double longitude = 120.9842,
}) => Position(
  longitude: longitude,
  latitude: latitude,
  timestamp: DateTime.utc(2026),
  accuracy: 5,
  altitude: 0,
  altitudeAccuracy: 1,
  heading: 0,
  headingAccuracy: 1,
  speed: 0,
  speedAccuracy: 1,
);

void main() {
  late _MockServiceInstance service;
  late _MockSessionStore sessionStore;
  late _FakeHttpClientAdapter adapter;
  var gpsReadCount = 0;
  var clientCount = 0;

  test('temporary sessions do not start the background service', () async {
    final store = _MockSessionStore();
    when(() => store.isPersistent).thenReturn(false);
    final backgroundService = _MockBackgroundService();
    final telemetry = BackgroundTelemetry(
      apiBaseUri: Uri.parse('https://api.example.com'),
      lifecycleCoordinator: AppLifecycleCoordinator(),
      sessionStore: store,
      service: backgroundService,
    );

    await telemetry.start();

    verifyZeroInteractions(backgroundService);
  });

  test(
    'configures a newly started service once after its ready signal',
    () async {
      final previousLocation = GeolocatorPlatform.instance;
      GeolocatorPlatform.instance = _EnabledLocation();
      addTearDown(() => GeolocatorPlatform.instance = previousLocation);
      final ready = StreamController<Map<String, dynamic>?>.broadcast();
      addTearDown(ready.close);
      final nativeStart = Completer<void>();
      final store = _MockSessionStore();
      when(() => store.isPersistent).thenReturn(true);
      final backgroundService = _MockBackgroundService();
      registerFallbackValue(IosConfiguration());
      registerFallbackValue(
        AndroidConfiguration(onStart: (_) {}, isForegroundMode: true),
      );
      when(() => backgroundService.isRunning()).thenAnswer((_) async => false);
      when(
        () => backgroundService.configure(
          iosConfiguration: any(named: 'iosConfiguration'),
          androidConfiguration: any(named: 'androidConfiguration'),
        ),
      ).thenAnswer((_) async => true);
      when(() => backgroundService.on('ready')).thenAnswer((_) => ready.stream);
      when(() => backgroundService.startService()).thenAnswer((_) async {
        nativeStart.complete();
        return true;
      });
      final coordinator = AppLifecycleCoordinator();
      addTearDown(coordinator.dispose);
      final telemetry = BackgroundTelemetry(
        apiBaseUri: Uri.parse('https://api.example.com'),
        lifecycleCoordinator: coordinator,
        sessionStore: store,
        service: backgroundService,
      );

      final first = telemetry.start();
      final second = telemetry.start();
      await nativeStart.future.timeout(const Duration(seconds: 2));
      verifyNever(() => backgroundService.invoke('configure', any()));
      ready.add(null);
      await Future.wait([first, second]);

      verify(() => backgroundService.startService()).called(1);
      verify(
        () => backgroundService.invoke('configure', {
          'baseUrl': 'https://api.example.com',
        }),
      ).called(1);
    },
  );

  setUp(() {
    service = _MockServiceInstance();
    sessionStore = _MockSessionStore();
    adapter = _FakeHttpClientAdapter();
    gpsReadCount = 0;
    clientCount = 0;

    when(() => service.on(any()))
        .thenAnswer((_) => const Stream<Map<String, dynamic>?>.empty());
    when(() => service.stopSelf()).thenAnswer((_) async {});

    when(() => sessionStore.readToken()).thenAnswer((_) async => 'token-123');
    when(() => sessionStore.readRefreshToken()).thenAnswer((_) async => null);
    when(() => sessionStore.readActiveRideId())
        .thenAnswer((_) async => 'ride-42');
    when(() => sessionStore.saveToken(any())).thenAnswer((_) async {});
    when(() => sessionStore.saveRefreshToken(any())).thenAnswer((_) async {});
    when(() => sessionStore.clearSession()).thenAnswer((_) async {});
  });

  BackgroundTelemetrySession createSession({
    Future<Position> Function()? readCurrentPosition,
  }) => BackgroundTelemetrySession(
    service: service,
    sessionStore: sessionStore,
    createHttpClient: (baseUri) {
      clientCount += 1;
      return Dio(BaseOptions(baseUrl: baseUri.toString()))
        ..httpClientAdapter = adapter;
    },
    readCurrentPosition:
        readCurrentPosition ??
        () async {
          gpsReadCount += 1;
          return _testPosition();
        },
    clearProfileCache: () async {},
  );

  group('BackgroundTelemetrySession', () {
    test(
      'signals ready only after listening for configuration and stop',
      () async {
        final session = createSession();
        session.start();
        await session.shutdown();

        verifyInOrder([
          () => service.on('configure'),
          () => service.on('stopService'),
          () => service.invoke('ready'),
        ]);
        expect(adapter.requests, isEmpty);
      },
    );

    test(
      'posts passenger coordinates immediately after configuration',
      () async {
        final session = createSession();
        await session.configure({'baseUrl': 'https://api.example.com'});

        expect(adapter.requests, hasLength(1));
        final request = adapter.requests.single;
        expect(request.uri.path, '/api/v1/telemetry/passenger/ride-42');
        expect(request.headers['Authorization'], 'Bearer token-123');
        expect(
          request.data,
          equals({'latitude': 14.5995, 'longitude': 120.9842}),
        );
      },
    );

    test('duplicate configuration keeps the initial send in flight', () async {
      final position = Completer<Position>();
      final readingPosition = Completer<void>();
      final session = createSession(
        readCurrentPosition: () {
          readingPosition.complete();
          return position.future;
        },
      );
      const config = {'baseUrl': 'https://api.example.com'};

      final first = session.configure(config);
      await readingPosition.future;
      await session.configure(config);
      await session.configure(config);
      expect(clientCount, 2);
      expect(adapter.closeCount, 0);

      position.complete(_testPosition());
      await first;
      expect(adapter.requests, hasLength(1));
      await session.shutdown();
    });

    test(
      'drops concurrent sendLocation call while token lookup is in flight',
      () async {
        final tokenCompleter = Completer<String?>();
        when(() => sessionStore.readToken())
            .thenAnswer((_) => tokenCompleter.future);

        final session = createSession();
        final firstSend = session.configure({
          'baseUrl': 'https://api.example.com',
        });
        await Future<void>.delayed(Duration.zero);
        await session.sendLocation();

        verify(() => sessionStore.readToken()).called(1);
        expect(gpsReadCount, 0);
        expect(adapter.requests, isEmpty);

        tokenCompleter.complete('token-123');
        await firstSend;

        expect(gpsReadCount, 1);
        expect(adapter.requests, hasLength(1));
      },
    );

    test(
      'skips POST when shutdown completes while token lookup is in flight',
      () async {
        final tokenCompleter = Completer<String?>();
        when(() => sessionStore.readToken())
            .thenAnswer((_) => tokenCompleter.future);

        final session = createSession();
        final firstSend = session.configure({
          'baseUrl': 'https://api.example.com',
        });
        await Future<void>.delayed(Duration.zero);

        await session.shutdown();
        tokenCompleter.complete('token-123');
        await firstSend;

        verify(() => service.stopSelf()).called(1);
        expect(gpsReadCount, 0);
        expect(adapter.requests, isEmpty);
      },
    );

    test(
      'skips POST when shutdown occurs while position lookup is in flight',
      () async {
        final positionCompleter = Completer<Position>();
        final session = createSession(
          readCurrentPosition: () {
            gpsReadCount += 1;
            return positionCompleter.future;
          },
        );
        final firstSend = session.configure({
          'baseUrl': 'https://api.example.com',
        });
        await Future<void>.delayed(Duration.zero);

        await session.shutdown();
        positionCompleter.complete(_testPosition());
        await firstSend;

        verify(() => service.stopSelf()).called(1);
        expect(gpsReadCount, 1);
        expect(adapter.requests, isEmpty);
      },
    );

    test(
      'disables sending when configure receives a non-HTTP baseUrl',
      () async {
        final session = createSession();
        await session.configure({'baseUrl': 'ftp://bad'});

        await session.sendLocation();

        verifyNever(() => sessionStore.readToken());
        expect(gpsReadCount, 0);
        expect(adapter.requests, isEmpty);
      },
    );
  });
}
