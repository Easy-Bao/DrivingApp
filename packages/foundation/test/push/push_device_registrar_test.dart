import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foundation/foundation.dart';

class _FakeMessaging implements PushMessaging {
  _FakeMessaging({this.allowed = true});

  final bool allowed;
  String? currentToken = 'token-1';
  final refreshes = StreamController<String>.broadcast();
  final opened = StreamController<Map<String, String>>.broadcast();
  final foreground = StreamController<ForegroundPush>.broadcast();
  Map<String, String>? initial;
  int permissionRequests = 0;

  Future<void> close() async {
    await refreshes.close();
    await opened.close();
    await foreground.close();
  }

  @override
  Future<bool> requestPermission() async {
    permissionRequests++;
    return allowed;
  }

  @override
  Future<String?> token() async => currentToken;

  @override
  Stream<String> get tokenRefreshes => refreshes.stream;

  @override
  Future<Map<String, String>?> initialOpenedData() async => initial;

  @override
  Stream<Map<String, String>> get openedData => opened.stream;

  @override
  Stream<ForegroundPush> get foregroundMessages => foreground.stream;
}

class _UnavailableMessaging implements PushMessaging {
  @override
  Future<bool> requestPermission() async => throw StateError('no firebase');

  @override
  Future<String?> token() async => throw StateError('no firebase');

  @override
  Stream<String> get tokenRefreshes => throw StateError('no firebase');

  @override
  Future<Map<String, String>?> initialOpenedData() async =>
      throw StateError('no firebase');

  @override
  Stream<Map<String, String>> get openedData => throw StateError('no firebase');

  @override
  Stream<ForegroundPush> get foregroundMessages =>
      throw StateError('no firebase');
}

class _RecordingAdapter implements HttpClientAdapter {
  final List<RequestOptions> requests = <RequestOptions>[];
  bool fail = false;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    if (fail) {
      throw DioException.connectionError(
        requestOptions: options,
        reason: 'offline',
      );
    }
    return ResponseBody.fromString('', 204);
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  late _RecordingAdapter adapter;
  late Dio dio;

  setUp(() {
    adapter = _RecordingAdapter();
    dio = Dio()..httpClientAdapter = adapter;
  });

  test('registers the token once and follows token refreshes', () async {
    final messaging = _FakeMessaging();
    addTearDown(messaging.close);
    final registrar = PushDeviceRegistrar(dio: () => dio, messaging: messaging);

    await Future.wait([registrar.register(), registrar.register()]);
    expect(adapter.requests, hasLength(1));
    expect(adapter.requests.single.method, 'PUT');
    expect(adapter.requests.single.path, PushEndpoints.device);
    expect(adapter.requests.single.data, {
      'token': 'token-1',
      'platform': 'android',
    });
    expect(registrar.isRegistered, isTrue);

    messaging.refreshes.add('token-2');
    await pumpEventQueue();
    expect(adapter.requests, hasLength(2));
    expect(adapter.requests.last.data, {
      'token': 'token-2',
      'platform': 'android',
    });
  });

  test(
    'sends the token again on the next sign-in without a sign-out',
    () async {
      final messaging = _FakeMessaging();
      addTearDown(messaging.close);
      final registrar = PushDeviceRegistrar(
        dio: () => dio,
        messaging: messaging,
      );

      await registrar.register();
      await registrar.register();

      expect(adapter.requests, hasLength(2));
      expect(adapter.requests.map((request) => request.method), ['PUT', 'PUT']);
    },
  );

  test('does nothing when notifications are not allowed', () async {
    final registrar = PushDeviceRegistrar(
      dio: () => dio,
      messaging: _FakeMessaging(allowed: false),
    );

    await registrar.register();

    expect(adapter.requests, isEmpty);
    expect(registrar.isRegistered, isFalse);
  });

  test(
    'unregisters the registered token and stops following refreshes',
    () async {
      final messaging = _FakeMessaging();
      addTearDown(messaging.close);
      final registrar = PushDeviceRegistrar(
        dio: () => dio,
        messaging: messaging,
      );
      await registrar.register();

      await registrar.unregister();
      messaging.refreshes.add('token-2');
      await pumpEventQueue();

      expect(adapter.requests, hasLength(2));
      expect(adapter.requests.last.method, 'DELETE');
      expect(adapter.requests.last.data, {'token': 'token-1'});
      expect(registrar.isRegistered, isFalse);
    },
  );

  test('swallows network failures', () async {
    adapter.fail = true;
    final registrar = PushDeviceRegistrar(
      dio: () => dio,
      messaging: _FakeMessaging(),
    );

    await expectLater(registrar.register(), completes);
    expect(registrar.isRegistered, isFalse);
    await expectLater(registrar.unregister(), completes);
  });

  test('open handler stays quiet when push is unavailable', () async {
    final handler = PushOpenHandler(messaging: _UnavailableMessaging());

    await expectLater(handler.start((_) {}), completes);
    await expectLater(handler.stop(), completes);
  });

  test('open handler reports the launch notification and later taps', () async {
    final messaging = _FakeMessaging()..initial = {'type': 'inbox'};
    addTearDown(messaging.close);
    final handler = PushOpenHandler(messaging: messaging);
    final opened = <Map<String, String>>[];

    await handler.start(opened.add);
    messaging.opened.add({'type': 'chat', 'room_id': '7'});
    await pumpEventQueue();
    await handler.stop();
    messaging.opened.add({'type': 'ignored'});
    await pumpEventQueue();

    expect(opened, [
      {'type': 'inbox'},
      {'type': 'chat', 'room_id': '7'},
    ]);
  });
}
