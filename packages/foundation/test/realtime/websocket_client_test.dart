import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:foundation/foundation.dart';

void main() {
  test('uses the server-compatible heartbeat interval', () {
    expect(realtimeHeartbeatInterval, const Duration(seconds: 20));
  });

  test('bounds an upgrade that never receives a response', () async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));
    final requestReceived = server.first;
    final uri = Uri(
      scheme: 'ws',
      host: server.address.address,
      port: server.port,
    );
    final socket = openWebSocket(uri, timeout: const Duration(seconds: 1));
    await Future.wait([
      requestReceived,
      expectLater(socket, throwsA(isA<TimeoutException>())),
    ]);
  });

  test(
    'forwards each valid event once with authenticated transport headers',
    () async {
      final socket = _Socket();
      final connector = _Connector(socket);
      final client = RealtimeWebSocketClient(
        uri: Uri.parse('ws://example.test/api/v1/realtime/ws'),
        tokenProvider: () => 'access-token',
        connector: connector,
        reconnectDelay: (_) => const Duration(days: 1),
      );
      final events = <Object>[];
      final subscription = client.events.listen(events.add);

      await client.start();
      socket.add(_eventJson('event-1'));
      socket.add(_eventJson('event-1'));
      await Future<void>.delayed(Duration.zero);

      expect(connector.headers, {
        'Authorization': 'Bearer access-token',
        'X-Request-ID': matches(RegExp(r'^[0-9a-f]{32}$')),
      });
      expect(events, hasLength(1));
      await subscription.cancel();
      await client.dispose();
    },
  );

  test('stop closes its socket and prevents reconnecting', () async {
    final socket = _Socket();
    final client = RealtimeWebSocketClient(
      uri: Uri.parse('ws://example.test/api/v1/realtime/ws'),
      tokenProvider: () => 'access-token',
      connector: _Connector(socket),
      reconnectDelay: (_) => Duration.zero,
    );

    await client.start();
    await client.stop();
    await socket.close();
    await Future<void>.delayed(Duration.zero);

    expect(socket.wasClosed, isTrue);
    expect(client.isConnected, isFalse);
    await client.dispose();
  });

  test('reconnects immediately when network availability drops', () async {
    final firstSocket = _Socket();
    final secondSocket = _Socket();
    final connector = _SequenceConnector([firstSocket, secondSocket]);
    final network = NetworkAvailabilityCoordinator(failureThreshold: 1);
    final client = RealtimeWebSocketClient(
      uri: Uri.parse('ws://example.test/api/v1/realtime/ws'),
      tokenProvider: () => 'access-token',
      connector: connector,
      networkAvailability: network,
      reconnectDelay: (_) => const Duration(days: 1),
    );

    await client.start();
    network.recordFailure();
    await client.reconnectNow();
    await connector.secondConnection.future.timeout(const Duration(seconds: 1));

    expect(firstSocket.wasClosed, isTrue);
    expect(client.isConnected, isTrue);
    expect(connector.headers, hasLength(2));
    expect(
      connector.headers.map((headers) => headers['X-Request-ID']).toSet(),
      hasLength(2),
    );
    await client.dispose();
    await network.dispose();
  });

  test('uses full jitter within the exponential reconnect cap', () async {
    final states = <RealtimeConnectionState>[];
    final client = RealtimeWebSocketClient(
      uri: Uri.parse('ws://example.test/api/v1/realtime/ws'),
      tokenProvider: () => 'access-token',
      connector: _AlwaysFailConnector(),
      reconnectDelay: (_) => const Duration(seconds: 10),
      random: Random(1),
    );
    final subscription = client.states.listen(states.add);

    await client.start();
    await Future<void>.delayed(Duration.zero);

    final disconnected = states.whereType<RealtimeDisconnected>().last;
    expect(
      disconnected.reconnectIn,
      lessThanOrEqualTo(const Duration(seconds: 10)),
    );
    expect(disconnected.reconnectIn, greaterThanOrEqualTo(Duration.zero));

    await subscription.cancel();
    await client.dispose();
  });

  test('refreshes credentials after the first rejected upgrade', () async {
    var accessToken = 'old-token';
    var refreshCount = 0;
    final connector = _ScriptedConnector([
      () async => throw const WebSocketException('', HttpStatus.unauthorized),
      () async => _Socket(),
    ]);
    final client = RealtimeWebSocketClient(
      uri: Uri.parse('ws://example.test/api/v1/realtime/ws'),
      tokenProvider: () async => accessToken,
      refreshToken: () async {
        refreshCount++;
        accessToken = 'new-token';
        return accessToken;
      },
      connector: connector,
      reconnectDelay: (_) => Duration.zero,
    );

    addTearDown(client.dispose);
    final connected = client.states.firstWhere(
      (state) => state is RealtimeConnected,
    );
    await client.start();
    await connected.timeout(const Duration(seconds: 1));

    expect(refreshCount, 1);
    expect(connector.headers.last, {
      'Authorization': 'Bearer new-token',
      'X-Request-ID': matches(RegExp(r'^[0-9a-f]{32}$')),
    });
  });

  test('does not refresh credentials for transport failures', () async {
    final connector = _ScriptedConnector([
      for (var attempt = 0; attempt < 5; attempt++)
        () async => throw const SocketException('network unavailable'),
      () async => throw const WebSocketException('', HttpStatus.badGateway),
      () async => _Socket(),
    ]);
    var refreshCount = 0;
    final client = RealtimeWebSocketClient(
      uri: Uri.parse('ws://example.test/api/v1/realtime/ws'),
      tokenProvider: () => 'access-token',
      connector: connector,
      reconnectDelay: (_) => Duration.zero,
      refreshToken: () async {
        refreshCount++;
        return 'new-token';
      },
    );
    addTearDown(client.dispose);

    final connected = client.states.firstWhere(
      (state) => state is RealtimeConnected,
    );
    await client.start();
    await connected.timeout(const Duration(seconds: 1));

    expect(connector.headers, hasLength(7));
    expect(refreshCount, 0);
  });

  test(
    'start replaces the pending timer before the next socket drops',
    () async {
      final firstSocket = _Socket();
      final connector = _ScriptedConnector([
        () async => throw const SocketException('network unavailable'),
        () async => firstSocket,
        () async => _Socket(),
      ]);
      final client = RealtimeWebSocketClient(
        uri: Uri.parse('ws://example.test/api/v1/realtime/ws'),
        tokenProvider: () => 'access-token',
        connector: connector,
        reconnectDelay: (attempt) =>
            attempt == 1 && connector.headers.length == 1
            ? const Duration(hours: 1)
            : Duration.zero,
        random: Random(1),
      );
      addTearDown(client.dispose);

      await client.start();
      await client.start();
      final recovery = client.states
          .where(
            (state) =>
                state is RealtimeDisconnected || state is RealtimeConnected,
          )
          .take(2)
          .toList();
      firstSocket.fail();

      expect(await recovery.timeout(const Duration(seconds: 1)), [
        isA<RealtimeDisconnected>(),
        isA<RealtimeConnected>(),
      ]);
      expect(firstSocket.wasClosed, isTrue);
    },
  );

  test(
    'reconnect and stop supersede handshakes that have not finished',
    () async {
      final firstDial = Completer<RealtimeSocket>();
      final lastDial = Completer<RealtimeSocket>();
      final firstDialStarted = Completer<void>();
      final lastDialStarted = Completer<void>();
      final connector = _ScriptedConnector([
        () {
          firstDialStarted.complete();
          return firstDial.future;
        },
        () async => _Socket(),
        () {
          lastDialStarted.complete();
          return lastDial.future;
        },
      ]);
      final client = RealtimeWebSocketClient(
        uri: Uri.parse('ws://example.test/api/v1/realtime/ws'),
        tokenProvider: () => 'access-token',
        connector: connector,
      );
      final firstSocket = _Socket();
      final lastSocket = _Socket();
      addTearDown(() async {
        if (!firstDial.isCompleted) firstDial.complete(firstSocket);
        if (!lastDial.isCompleted) lastDial.complete(lastSocket);
        await client.dispose();
      });

      final opening = client.start();
      await firstDialStarted.future;
      await client.reconnectNow().timeout(const Duration(seconds: 1));
      firstDial.complete(firstSocket);
      await opening;
      expect(firstSocket.wasClosed, isTrue);
      expect(client.isConnected, isTrue);

      final reconnecting = client.reconnectNow();
      await lastDialStarted.future;
      await client.stop().timeout(const Duration(seconds: 1));
      lastDial.complete(lastSocket);
      await reconnecting;
      expect(lastSocket.wasClosed, isTrue);
      expect(client.isConnected, isFalse);
    },
  );

  test(
    'cancels a dropped socket subscription and resynchronizes once',
    () async {
      final firstSocket = _Socket();
      final secondSocket = _Socket();
      final connector = _SequenceConnector([firstSocket, secondSocket]);
      final resynced = Completer<void>();
      var resyncCount = 0;
      final client = RealtimeWebSocketClient(
        uri: Uri.parse('ws://example.test/api/v1/realtime/ws'),
        tokenProvider: () => 'access-token',
        onResyncActiveTrip: () {
          resyncCount++;
          if (!resynced.isCompleted) resynced.complete();
          return Future<void>.value();
        },
        connector: connector,
        reconnectDelay: (_) => Duration.zero,
      );

      await client.start();
      await firstSocket.close();
      await connector.secondConnection.future.timeout(
        const Duration(seconds: 1),
      );
      await resynced.future.timeout(const Duration(seconds: 1));

      expect(firstSocket.subscriptionCancelled, isTrue);
      expect(resyncCount, 1);
      await client.dispose();
    },
  );

  test('coalesces concurrent active-trip resynchronization requests', () async {
    final release = Completer<void>();
    var resyncCount = 0;
    final socket = _Socket();
    final client = RealtimeWebSocketClient(
      uri: Uri.parse('ws://example.test/api/v1/realtime/ws'),
      tokenProvider: () => 'access-token',
      onResyncActiveTrip: () {
        resyncCount++;
        return release.future;
      },
      connector: _Connector(socket),
    );

    await client.start();
    final first = client.resyncActiveTrip();
    final second = client.resyncActiveTrip();

    expect(identical(first, second), isTrue);
    expect(resyncCount, 1);
    release.complete();
    await Future.wait([first, second]);
    await client.dispose();
  });

  test(
    'accepts a screen-scoped resync handler after socket construction',
    () async {
      final firstSocket = _Socket();
      final secondSocket = _Socket();
      final connector = _SequenceConnector([firstSocket, secondSocket]);
      final resynced = Completer<void>();
      var resyncCount = 0;
      final client = RealtimeWebSocketClient(
        uri: Uri.parse('ws://example.test/api/v1/realtime/ws'),
        tokenProvider: () => 'access-token',
        connector: connector,
        reconnectDelay: (_) => Duration.zero,
      );

      await client.start();
      client.setActiveTripResyncHandler(() {
        resyncCount++;
        if (!resynced.isCompleted) resynced.complete();
        return Future<void>.value();
      });
      await firstSocket.close();
      await connector.secondConnection.future.timeout(
        const Duration(seconds: 1),
      );
      await resynced.future.timeout(const Duration(seconds: 1));

      expect(resyncCount, 1);
      await client.dispose();
    },
  );

  test('reconnects when network availability recovers', () async {
    final firstSocket = _Socket();
    final secondSocket = _Socket();
    final connector = _SequenceConnector([firstSocket, secondSocket]);
    final availability = NetworkAvailabilityCoordinator(failureThreshold: 1);
    final client = RealtimeWebSocketClient(
      uri: Uri.parse('ws://example.test/api/v1/realtime/ws'),
      tokenProvider: () => 'access-token',
      connector: connector,
      networkAvailability: availability,
      reconnectDelay: (_) => const Duration(hours: 1),
    );

    await client.start();
    final reconnectedState = client.states.firstWhere(
      (state) => state is RealtimeConnected,
    );
    availability.recordFailure();
    availability.recordSuccess();

    await reconnectedState.timeout(const Duration(seconds: 1));
    expect(client.isConnected, isTrue);
    await client.dispose();
    await availability.dispose();
  });

  test(
    'stop clears session dedup state and cancels refresh during in-flight open',
    () async {
      final tokenCompleter = Completer<String?>();
      var refreshCalls = 0;
      final client = RealtimeWebSocketClient(
        uri: Uri.parse('ws://example.test/api/v1/realtime/ws'),
        tokenProvider: () => tokenCompleter.future,
        refreshToken: () async {
          refreshCalls++;
          return 'new-token';
        },
        connector: _AlwaysFailConnector(),
      );

      final startFuture = client.start();
      final stopFuture = client.stop();
      tokenCompleter.completeError(StateError('aborted'));
      await Future.wait([startFuture, stopFuture]);

      expect(refreshCalls, 0);
      await client.dispose();
      await expectLater(client.start(), throwsStateError);
    },
  );

  test(
    'isolates malformed payloads and allows event IDs again after stop/start',
    () async {
      final firstSocket = _Socket();
      final secondSocket = _Socket();
      final connector = _SequenceConnector([firstSocket, secondSocket]);
      final client = RealtimeWebSocketClient(
        uri: Uri.parse('ws://example.test/api/v1/realtime/ws'),
        tokenProvider: () => 'access-token',
        connector: connector,
      );
      final events = <RealtimeEvent>[];
      final sub = client.events.listen(events.add);
      addTearDown(() async {
        await sub.cancel();
        await client.dispose();
      });

      await client.start();
      firstSocket.add('not-json');
      firstSocket.add('{"id":123}');
      firstSocket.add(_eventJson('event-1'));
      await Future<void>.delayed(Duration.zero);
      expect(events, hasLength(1));

      await client.stop();
      await client.start();
      secondSocket.add(_eventJson('event-1'));
      await Future<void>.delayed(Duration.zero);
      expect(events, hasLength(2));
    },
  );
}

String _eventJson(String id) =>
    '''{
  "id":"$id",
  "version":1,
  "type":"ride.status.changed",
  "occurred_at":"2026-08-10T10:00:00.000Z",
  "scope":{"ride_id":"ride-1","driver_id":"driver-1"},
  "payload":{"status":"accepted"}
}''';

final class _Connector(this.socket) implements RealtimeSocketConnector {
  final RealtimeSocket socket;
  Map<String, String>? headers;

  @override
  Future<RealtimeSocket> connect(
    Uri _, {
    required Map<String, String> headers,
  }) async {
    this.headers = headers;
    return socket;
  }
}

final class _Socket implements RealtimeSocket {
  late final StreamController<Object?> _messages;
  bool wasClosed = false;
  bool subscriptionCancelled = false;

  _Socket() {
    _messages = StreamController<Object?>.broadcast(
      onCancel: () => subscriptionCancelled = true,
    );
  }

  @override
  Stream<Object?> get messages => _messages.stream;

  void add(String value) => _messages.add(value);

  void fail() => _messages.addError(const SocketException('connection lost'));

  @override
  Future<void> close() async {
    wasClosed = true;
    await _messages.close();
  }
}

final class _SequenceConnector implements RealtimeSocketConnector {
  _SequenceConnector(this._sockets);

  final List<RealtimeSocket> _sockets;
  final headers = <Map<String, String>>[];
  final secondConnection = Completer<void>();
  var _connectionCount = 0;

  @override
  Future<RealtimeSocket> connect(
    Uri _, {
    required Map<String, String> headers,
  }) async {
    this.headers.add(headers);
    final socket = _sockets[_connectionCount++];
    if (_connectionCount == 2) {
      if (!secondConnection.isCompleted) secondConnection.complete();
    }
    return socket;
  }
}

final class _ScriptedConnector(this.steps) implements RealtimeSocketConnector {
  final List<Future<RealtimeSocket> Function()> steps;
  final headers = <Map<String, String>>[];

  @override
  Future<RealtimeSocket> connect(
    Uri _, {
    required Map<String, String> headers,
  }) async {
    final step = steps[this.headers.length];
    this.headers.add(headers);
    return step();
  }
}

final class _AlwaysFailConnector implements RealtimeSocketConnector {
  @override
  Future<RealtimeSocket> connect(
    Uri _, {
    required Map<String, String> headers,
  }) async {
    throw StateError('connection rejected');
  }
}
