import 'dart:async';
import 'dart:io';

import 'package:chat/src/data/datasources/chat_remote_data_source.dart';
import 'package:chat/src/domain/entities/chat_connection_state.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foundation/foundation.dart';

void main() {
  final uri = Uri.parse('ws://chat.example.test/ws');

  for (final (description, switchRoom, disconnect, expected) in [
    (
      'manual retry sends queued messages in the same room',
      false,
      false,
      ['queued'],
    ),
    ('switching rooms discards the old queue', true, false, <String>[]),
    ('explicit disconnect discards the old queue', false, true, <String>[]),
  ]) {
    test(description, () async {
      final socket = _Socket();
      var attempts = 0;
      final chat = ChatRemoteDataSourceImpl(
        openSocket: (_, {headers}) async {
          if (attempts++ == 0) {
            throw const SocketException('network unavailable');
          }
          return socket;
        },
      );
      addTearDown(chat.dispose);

      await expectLater(chat.connect(uri), throwsA(isA<SocketException>()));
      chat.sendMessage('queued');
      if (disconnect) await chat.disconnect();

      await chat.connect(
        switchRoom ? uri.replace(path: '/another-room') : uri,
        token: 'refreshed-token',
      );

      expect(socket.sent, expected);
    });
  }

  test(
    'skips credential refresh when reconnect attempts fail offline',
    () async {
      var attempts = 0;
      var refreshes = 0;
      final chat = ChatRemoteDataSourceImpl(
        openSocket: (_, {headers}) async {
          attempts++;
          throw const SocketException('network unavailable');
        },
        refreshTokenProvider: () async {
          refreshes++;
          return 'new-token';
        },
      );
      addTearDown(chat.dispose);
      final disconnected = chat.connectionStateStream
          .where(
            (state) => state is ChatDisconnected && state.reconnectIn != null,
          )
          .take(2)
          .toList();

      await expectLater(chat.connect(uri), throwsA(isA<SocketException>()));
      await disconnected.timeout(const Duration(seconds: 2));

      expect(attempts, 2);
      expect(refreshes, 0);
    },
  );

  test('refreshes credentials on the first rejected upgrade', () async {
    var refreshes = 0;
    final chat = ChatRemoteDataSourceImpl(
      openSocket: (_, {headers}) async =>
          throw const WebSocketException('rejected', HttpStatus.unauthorized),
      refreshTokenProvider: () async {
        refreshes++;
        return 'new-token';
      },
    );
    addTearDown(chat.dispose);

    await expectLater(chat.connect(uri), throwsA(isA<WebSocketException>()));

    expect(refreshes, 1);
  });

  test('network recovery bypasses backoff and sends queued messages', () async {
    final availability = NetworkAvailabilityCoordinator(failureThreshold: 1);
    final socket = _Socket();
    var attempts = 0;
    final chat = ChatRemoteDataSourceImpl(
      networkAvailability: availability,
      openSocket: (_, {headers}) async {
        if (attempts++ == 0) {
          throw const SocketException('network unavailable');
        }
        return socket;
      },
    );
    addTearDown(() async {
      await chat.dispose();
      await availability.dispose();
    });

    availability.recordFailure();
    await expectLater(chat.connect(uri), throwsA(isA<SocketException>()));
    chat.sendMessage('queued message');
    final connected = chat.connectionStateStream.firstWhere(
      (state) => state is ChatConnected,
    );
    availability.recordSuccess();

    await connected.timeout(const Duration(milliseconds: 100));
    expect(socket.sent, ['queued message']);

    await chat.disconnect();
    availability.recordFailure();
    availability.recordSuccess();
    await Future<void>.delayed(Duration.zero);
    expect(attempts, 2);
  });

  test('closes both streams even when closing the socket fails', () async {
    final socket = _Socket(failClose: true);
    addTearDown(() async {
      if (socket.closeCalls == 0) {
        await expectLater(socket.close(), throwsA(isA<SocketException>()));
      }
    });
    final chat = ChatRemoteDataSourceImpl(
      openSocket: (_, {headers}) async => socket,
    );
    final eventsDone = chat.eventStream.drain<void>();
    final statesDone = chat.connectionStateStream.drain<void>();
    await chat.connect(uri);

    await chat.dispose();

    await Future.wait([eventsDone, statesDone])
        .timeout(const Duration(seconds: 1));
    expect(socket.closeCalls, 1);
  });
}

final class _Socket extends Stream<dynamic> implements WebSocket {
  _Socket({this.failClose = false});

  final _messages = StreamController<dynamic>.broadcast();
  final bool failClose;
  final sent = <String>[];
  int closeCalls = 0;

  @override
  int get readyState => WebSocket.open;

  @override
  void add(dynamic data) => sent.add(data as String);

  @override
  Future<void> close([int? code, String? reason]) async {
    closeCalls++;
    await _messages.close();
    if (failClose) throw const SocketException('close failed');
  }

  @override
  StreamSubscription<dynamic> listen(
    void Function(dynamic)? onData, {
    Function? onError,
    void Function()? onDone,
    bool? cancelOnError,
  }) => _messages.stream.listen(
    onData,
    onError: onError,
    onDone: onDone,
    cancelOnError: cancelOnError,
  );

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
