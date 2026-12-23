import 'dart:async';
import 'dart:convert';

import 'package:chat/chat.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foundation/foundation.dart';

class FakeChatRemoteDataSource implements ChatRemoteDataSource {
  bool sent = false;
  String? sentPayload;
  String? typingPayload;
  String? connectionToken;
  bool disposed = false;

  @override
  Stream<String> eventStream = const Stream.empty();

  Stream<ChatConnectionState> connectionStates = const Stream.empty();

  @override
  Future<void> connect(Uri chatServiceUri, {String? token}) async {
    connectionToken = token;
  }

  @override
  void sendMessage(String messagePayload) {
    sent = true;
    sentPayload = messagePayload;
  }

  @override
  void sendTypingStatus(bool isTyping) {
    typingPayload = jsonEncode({'type': 'typing', 'is_typing': isTyping});
  }

  @override
  Future<void> disconnect() async {}

  @override
  Stream<ChatConnectionState> get connectionStateStream => connectionStates;

  @override
  bool get isConnected => connected;

  bool connected = true;

  @override
  Future<void> dispose() async {
    disposed = true;
  }
}

void main() {
  for (final permission in [true, false, null, 'true']) {
    test(
      'maps counterparty calling permission strictly: $permission',
      () async {
        final dio = Dio(BaseOptions(baseUrl: 'http://localhost'))
          ..httpClientAdapter = _StubHttpClientAdapter((options) {
            expect(options.path, '/api/v1/rides/303/counterparty');
            return ResponseBody.fromString(
              jsonEncode({
                'name': 'Alex',
                'phone': '+639000000000',
                'contact_allowed': ?permission,
              }),
              200,
              headers: {
                Headers.contentTypeHeader: [Headers.jsonContentType],
              },
            );
          });
        final repository = ChatRepositoryImpl(
          remoteDataSource: FakeChatRemoteDataSource(),
          currentUserId: '7',
          httpClient: dio,
        );
        final result = await repository.fetchPeer('303');
        result.fold((failure) => fail(failure.message), (peer) {
          expect(peer.phone, '+639000000000');
          expect(peer.canCall, permission == true);
        });
        await repository.dispose();
        dio.close();
      },
    );
  }

  for (final statusCode in [403, 423]) {
    test(
      'maps HTTP $statusCode room initialization to the correct access failure',
      () async {
        final dio = Dio(BaseOptions(baseUrl: 'http://localhost'))
          ..httpClientAdapter = _StubHttpClientAdapter(
            (_) => ResponseBody.fromString(
              '{}',
              statusCode,
              headers: {
                Headers.contentTypeHeader: [Headers.jsonContentType],
              },
            ),
          );
        final repository = ChatRepositoryImpl(
          remoteDataSource: FakeChatRemoteDataSource(),
          currentUserId: '7',
          httpClient: dio,
        );

        final result = await repository.initializeChatRoom(roomId: '303');

        result.fold(
          (failure) => expect(
            failure,
            statusCode == 423
                ? isA<ChatRoomLockedFailure>()
                : isNot(isA<ChatRoomLockedFailure>()),
          ),
          (_) => fail('Expected the closed chat failure.'),
        );
      },
    );

    test(
      'maps HTTP $statusCode message history to the correct access failure',
      () async {
        final dio = Dio(BaseOptions(baseUrl: 'http://localhost'))
          ..httpClientAdapter = _StubHttpClientAdapter(
            (_) => ResponseBody.fromString(
              '{}',
              statusCode,
              headers: {
                Headers.contentTypeHeader: [Headers.jsonContentType],
              },
            ),
          );
        final repository = ChatRepositoryImpl(
          remoteDataSource: FakeChatRemoteDataSource(),
          currentUserId: '7',
          httpClient: dio,
        );

        final result = await repository.fetchRoomMessages('303');

        result.fold(
          (failure) => expect(
            failure,
            statusCode == 423
                ? isA<ChatRoomLockedFailure>()
                : isNot(isA<ChatRoomLockedFailure>()),
          ),
          (_) => fail('Expected the closed chat failure.'),
        );
      },
    );
  }

  test('reads one history page with its cursor and older flag', () async {
    RequestOptions? capturedRequest;
    final dio = Dio(BaseOptions(baseUrl: 'http://localhost'))
      ..httpClientAdapter = _StubHttpClientAdapter((options) {
        capturedRequest = options;
        return ResponseBody.fromString(
          jsonEncode({
            'messages': [
              {
                'id': 'm1',
                'text': 'Hi',
                'sender_id': '8',
                'created_at': '2026-10-23T00:00:00Z',
              },
            ],
            'has_more': true,
            'next_before': 'm1',
          }),
          200,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        );
      });
    final repository = ChatRepositoryImpl(
      remoteDataSource: FakeChatRemoteDataSource(),
      currentUserId: '7',
      httpClient: dio,
    );

    final result = await repository.fetchMessagePage('303', before: 'm9');

    expect(capturedRequest?.path, '/api/v1/chat/rooms/303/messages');
    expect(capturedRequest?.queryParameters, {'limit': 50, 'before': 'm9'});
    final page = result.fold((_) => fail('Expected a page.'), (page) => page);
    expect(page.hasMore, isTrue);
    expect(page.messages.single.id, 'm1');
  });

  test('asks the server for an unread count after a time', () async {
    RequestOptions? capturedRequest;
    final dio = Dio(BaseOptions(baseUrl: 'http://localhost'))
      ..httpClientAdapter = _StubHttpClientAdapter((options) {
        capturedRequest = options;
        return ResponseBody.fromString(
          jsonEncode({
            'unread_count': 2,
            'latest_peer_message_at': '2026-12-07T01:03:00Z',
          }),
          200,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        );
      });
    final repository = ChatRepositoryImpl(
      remoteDataSource: FakeChatRemoteDataSource(),
      currentUserId: '7',
      httpClient: dio,
    );

    final result = await repository.fetchUnreadSummary(
      '303',
      after: DateTime.utc(2026, 12, 7, 1),
    );

    expect(capturedRequest?.path, '/api/v1/chat/rooms/303/unread');
    expect(capturedRequest?.queryParameters, {
      'after': '2026-12-07T01:00:00.000Z',
    });
    expect(
      result.fold((_) => null, (summary) => summary),
      ChatUnreadSummary(
        count: 2,
        latestPeerMessageAt: DateTime.utc(2026, 12, 7, 1, 3),
      ),
    );
  });

  test('posts text when the live socket is down', () async {
    RequestOptions? capturedRequest;
    final dio = Dio(BaseOptions(baseUrl: 'http://localhost'))
      ..httpClientAdapter = _StubHttpClientAdapter((options) {
        capturedRequest = options;
        return ResponseBody.fromString(
          jsonEncode({
            'id': 'server-1',
            'client_message_id': 'c-1',
            'text': 'On my way',
            'sender_id': '7',
            'created_at': '2026-12-07T01:00:00Z',
          }),
          201,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        );
      });
    final remoteDataSource = FakeChatRemoteDataSource()..connected = false;
    final repository = ChatRepositoryImpl(
      remoteDataSource: remoteDataSource,
      currentUserId: '7',
      httpClient: dio,
    );

    final result = await repository.sendChatMessage(
      ' On my way ',
      roomId: '303',
      clientMessageId: 'c-1',
    );

    expect(remoteDataSource.sent, isFalse);
    expect(capturedRequest?.method, 'POST');
    expect(capturedRequest?.path, '/api/v1/chat/rooms/303/messages');
    expect(capturedRequest?.data, {
      'text': 'On my way',
      'client_message_id': 'c-1',
    });
    final stored = result.fold((_) => null, (message) => message);
    expect(stored?.id, 'server-1');
    expect(stored?.clientMessageId, 'c-1');
  });

  test('opens a chat room with only the authoritative ride id', () async {
    RequestOptions? capturedRequest;
    final dio = Dio(BaseOptions(baseUrl: 'http://localhost'))
      ..httpClientAdapter = _StubHttpClientAdapter((options) {
        capturedRequest = options;
        return ResponseBody.fromString(
          '{}',
          201,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        );
      });
    final repository = ChatRepositoryImpl(
      remoteDataSource: FakeChatRemoteDataSource(),
      currentUserId: '7',
      httpClient: dio,
    );

    final result = await repository.initializeChatRoom(roomId: '303');

    expect(result.isOk, isTrue);
    expect(capturedRequest?.path, '/api/v1/chat/rooms');
    expect(capturedRequest?.data, {'ride_id': '303'});
  });

  test('obtains the websocket token from its composition root', () async {
    final remoteDataSource = FakeChatRemoteDataSource();
    final repository = ChatRepositoryImpl(
      remoteDataSource: remoteDataSource,
      currentUserId: '7',
      httpClient: Dio(),
      tokenProvider: () async => 'session-token',
    );

    final result = await repository.establishChatConnection(
      roomId: '303',
      chatUri: Uri.parse('ws://localhost/chat'),
    );

    expect(result.isOk, isTrue);
    expect(remoteDataSource.connectionToken, 'session-token');
  });

  test('rejects empty and oversized chat messages before transport', () async {
    final remoteDataSource = FakeChatRemoteDataSource();
    final repository = ChatRepositoryImpl(
      remoteDataSource: remoteDataSource,
      currentUserId: '7',
      httpClient: Dio(),
    );

    final empty = await repository.sendChatMessage('  ');
    final oversized = await repository.sendChatMessage('x' * 4097);

    expect(empty, isA<Err<void, Failure>>());
    expect(oversized, isA<Err<void, Failure>>());
    expect(remoteDataSource.sent, isFalse);
  });

  test('sends message content without client identity or timestamps', () async {
    final remoteDataSource = FakeChatRemoteDataSource();
    final repository = ChatRepositoryImpl(
      remoteDataSource: remoteDataSource,
      currentUserId: '7',
      httpClient: Dio(),
    );

    final result = await repository.sendChatMessage('On my way');

    expect(result.isOk, isTrue);
    expect(jsonDecode(remoteDataSource.sentPayload!), {
      'type': 'message',
      'text': 'On my way',
    });
  });

  test('sends the message label so a resend is stored once', () async {
    final remoteDataSource = FakeChatRemoteDataSource();
    final repository = ChatRepositoryImpl(
      remoteDataSource: remoteDataSource,
      currentUserId: '7',
      httpClient: Dio(),
    );

    final result = await repository.sendChatMessage(
      'On my way',
      clientMessageId: 'c-1',
    );

    expect(result.isOk, isTrue);
    expect(jsonDecode(remoteDataSource.sentPayload!), {
      'type': 'message',
      'text': 'On my way',
      'client_message_id': 'c-1',
    });
  });

  test('sends typing status as an ephemeral chat event', () async {
    final remoteDataSource = FakeChatRemoteDataSource();
    final repository = ChatRepositoryImpl(
      remoteDataSource: remoteDataSource,
      currentUserId: '7',
      httpClient: Dio(),
    );

    final result = await repository.sendTypingStatus(true);

    expect(result.isOk, isTrue);
    expect(jsonDecode(remoteDataSource.typingPayload!), {
      'type': 'typing',
      'is_typing': true,
    });
  });

  test('maps peer typing events without exposing transport details', () async {
    final remoteDataSource = FakeChatRemoteDataSource()
      ..eventStream = Stream<String>.value(
        jsonEncode({
          'type': 'typing',
          'room_id': '303',
          'sender_id': '8',
          'is_typing': true,
        }),
      );
    final repository = ChatRepositoryImpl(
      remoteDataSource: remoteDataSource,
      currentUserId: '7',
      httpClient: Dio(),
    );

    final event = await repository.chatEventsStream.first;

    ChatEvent? chatEvent;
    event.fold((_) {}, (value) => chatEvent = value);
    expect(chatEvent, isA<ChatTypingChanged>());
    final typingEvent = chatEvent! as ChatTypingChanged;
    expect(typingEvent.isTyping, isTrue);
    expect(typingEvent.isFromPeer, isTrue);
  });

  test('maps malformed chat history to a safe failure', () async {
    final remoteDataSource = FakeChatRemoteDataSource()
      ..eventStream = Stream<String>.value(
        jsonEncode({
          'type': 'history',
          'messages': ['malformed'],
        }),
      );
    final repository = ChatRepositoryImpl(
      remoteDataSource: remoteDataSource,
      currentUserId: '7',
      httpClient: Dio(),
    );

    final event = await repository.chatEventsStream.first;

    event.fold((failure) {
      expect(failure.message, 'Unable to load messages. Try again.');
      expect(failure.message, isNot(contains('malformed')));
    }, (_) => fail('Expected malformed history to be rejected.'));
  });

  test('rejects connect after remote data source disposal', () async {
    final remoteDataSource = ChatRemoteDataSourceImpl();
    await remoteDataSource.dispose();

    expect(
      () => remoteDataSource.connect(Uri.parse('ws://localhost/chat')),
      throwsStateError,
    );
  });

  test('disposes the websocket data source with the repository', () async {
    final remoteDataSource = FakeChatRemoteDataSource();
    final repository = ChatRepositoryImpl(
      remoteDataSource: remoteDataSource,
      currentUserId: '7',
      httpClient: Dio(),
    );

    await repository.dispose();

    expect(remoteDataSource.disposed, isTrue);
  });
}

class _StubHttpClientAdapter(this._handler) implements HttpClientAdapter {
  final ResponseBody Function(RequestOptions options) _handler;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) async => _handler(options);

  @override
  void close({bool force = false}) {}
}
