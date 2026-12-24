import 'dart:async';
import 'dart:typed_data';

import 'package:chat/chat.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foundation/foundation.dart';
import 'package:mocktail/mocktail.dart';

class MockChatRepository extends Mock implements ChatRepository {}

void main() {
  setUpAll(() => registerFallbackValue(Uri.parse('wss://example.test')));

  test('coalesces newer visible read receipts during a request', () async {
    final repository = MockChatRepository();
    final events = StreamController<Result<ChatEvent, Failure>>();
    final firstRead = Completer<Result<void, Failure>>();
    ChatMessage peerMessage(int number) => ChatMessage(
      id: 'message-$number',
      text: 'Hello',
      senderId: '8',
      isFromPeer: true,
      createdAt: DateTime.utc(2026, 1, 1, 0, 0, number),
    );
    when(() => repository.connectionStateStream)
        .thenAnswer((_) => const Stream.empty());
    when(() => repository.chatEventsStream).thenAnswer((_) => events.stream);
    when(
      () => repository.establishChatConnection(
        roomId: 'ride-1',
        chatUri: any(named: 'chatUri'),
        token: any(named: 'token'),
      ),
    ).thenAnswer((_) async => const Ok(null));
    when(
      () => repository.fetchMessagePage('ride-1'),
    ).thenAnswer((_) async => Ok(ChatMessagePage(messages: [peerMessage(1)])));
    when(() => repository.markRead('ride-1', 'message-1'))
        .thenAnswer((_) => firstRead.future);
    when(() => repository.markRead('ride-1', 'message-3'))
        .thenAnswer((_) async => const Ok(null));
    when(() => repository.terminateChatConnection())
        .thenAnswer((_) async => const Ok(null));
    when(() => repository.dispose()).thenAnswer((_) async {});

    final cubit = ChatCubit(chatRepository: repository, currentUserId: '7');
    addTearDown(() async {
      await cubit.close();
      await events.close();
    });
    await cubit.connectToChatRoom(
      roomId: 'ride-1',
      chatUri: Uri.parse('wss://example.test/chat'),
    );
    await Future<void>.delayed(Duration.zero);

    final markingRead = cubit.markVisibleMessagesRead();
    for (final number in [2, 3]) {
      events.add(Ok(ChatMessageReceived(peerMessage(number))));
      await Future<void>.delayed(Duration.zero);
      await cubit.markVisibleMessagesRead();
    }
    verifyNever(() => repository.markRead('ride-1', 'message-2'));
    verifyNever(() => repository.markRead('ride-1', 'message-3'));

    firstRead.complete(const Ok(null));
    await markingRead;
    verify(() => repository.markRead('ride-1', 'message-3')).called(1);
    await cubit.markVisibleMessagesRead();
    verifyNever(() => repository.markRead('ride-1', 'message-3'));
  });

  test(
    'two checks require a peer receipt and never regress on stale history',
    () async {
      final repository = MockChatRepository();
      final events = StreamController<Result<ChatEvent, Failure>>();
      when(() => repository.connectionStateStream)
          .thenAnswer((_) => const Stream.empty());
      when(() => repository.chatEventsStream).thenAnswer((_) => events.stream);
      when(
        () => repository.establishChatConnection(
          roomId: 'ride-1',
          chatUri: any(named: 'chatUri'),
          token: any(named: 'token'),
        ),
      ).thenAnswer((_) async => const Ok(null));
      final outgoing = ChatMessage(
        id: 'sent',
        text: 'Hello',
        senderId: '7',
        isFromPeer: false,
        createdAt: DateTime.utc(2026),
      );
      when(() => repository.fetchMessagePage('ride-1'))
          .thenAnswer((_) async => Ok(ChatMessagePage(messages: [outgoing])));
      when(() => repository.terminateChatConnection())
          .thenAnswer((_) async => const Ok(null));
      when(() => repository.dispose()).thenAnswer((_) async {});
      final cubit = ChatCubit(chatRepository: repository, currentUserId: '7');
      await cubit.connectToChatRoom(
        roomId: 'ride-1',
        chatUri: Uri.parse('wss://example.test/chat'),
      );
      await Future<void>.delayed(Duration.zero);
      expect(
        cubit.state.messages.single.deliveryStatus,
        ChatMessageDeliveryStatus.sent,
      );
      events.add(
        Ok(ChatMessagesRead(senderId: '7', through: DateTime.utc(2026))),
      );
      await Future<void>.delayed(Duration.zero);
      expect(
        cubit.state.messages.single.deliveryStatus,
        ChatMessageDeliveryStatus.sent,
      );
      events.add(
        Ok(ChatMessagesRead(senderId: '8', through: DateTime.utc(2026))),
      );
      await Future<void>.delayed(Duration.zero);
      expect(
        cubit.state.messages.single.deliveryStatus,
        ChatMessageDeliveryStatus.seen,
      );
      events.add(Ok(ChatHistoryReceived([outgoing])));
      await Future<void>.delayed(Duration.zero);
      expect(
        cubit.state.messages.single.deliveryStatus,
        ChatMessageDeliveryStatus.seen,
      );
      await cubit.close();
      await events.close();
    },
  );

  test('does not send a message while the connection is offline', () async {
    final repository = MockChatRepository();
    when(
      () => repository.sendChatMessage(
        'I have arrived',
        roomId: any(named: 'roomId'),
        clientMessageId: any(named: 'clientMessageId'),
      ),
    ).thenAnswer((_) async => const Ok(null));
    when(() => repository.terminateChatConnection())
        .thenAnswer((_) async => const Ok(null));
    when(() => repository.dispose()).thenAnswer((_) async {});

    final cubit = ChatCubit(chatRepository: repository, currentUserId: '7');

    expect(await cubit.sendMessage('I have arrived'), isFalse);
    expect(cubit.state.messages, isEmpty);
    verifyNever(
      () => repository.sendChatMessage(
        any(),
        roomId: any(named: 'roomId'),
        clientMessageId: any(named: 'clientMessageId'),
      ),
    );

    await cubit.close();
  });

  test('retries a failed outgoing message in place', () async {
    final repository = MockChatRepository();
    final events = StreamController<Result<ChatEvent, DomainFailure>>();
    var attempts = 0;
    when(() => repository.connectionStateStream)
        .thenAnswer((_) => const Stream<ChatConnectionState>.empty());
    when(
      () => repository.establishChatConnection(
        roomId: 'ride-1',
        chatUri: any(named: 'chatUri'),
        token: any(named: 'token'),
      ),
    ).thenAnswer((_) async => const Ok(null));
    when(() => repository.chatEventsStream).thenAnswer((_) => events.stream);
    when(() => repository.fetchMessagePage('ride-1')).thenAnswer(
      (_) async => const Ok(ChatMessagePage(messages: <ChatMessage>[])),
    );
    when(
      () => repository.sendChatMessage(
        'I have arrived',
        roomId: any(named: 'roomId'),
        clientMessageId: any(named: 'clientMessageId'),
      ),
    ).thenAnswer((_) async {
      attempts++;
      return attempts == 1
          ? const Err(NetworkFailure('Send failed'))
          : const Ok(null);
    });
    when(() => repository.terminateChatConnection())
        .thenAnswer((_) async => const Ok(null));
    when(() => repository.dispose()).thenAnswer((_) async {});

    final cubit = ChatCubit(chatRepository: repository, currentUserId: '7');
    await cubit.connectToChatRoom(
      roomId: 'ride-1',
      chatUri: Uri.parse('wss://example.test/chat/ride-1'),
    );

    expect(await cubit.sendMessage('I have arrived'), isFalse);
    expect(
      cubit.state.messages.single.deliveryStatus,
      ChatMessageDeliveryStatus.failed,
    );
    expect(cubit.state.errorMessage, isNull);

    events.add(
      Ok(ChatMessagesRead(senderId: '8', through: DateTime.utc(2100))),
    );
    await Future<void>.delayed(Duration.zero);
    expect(
      cubit.state.messages.single.deliveryStatus,
      ChatMessageDeliveryStatus.failed,
    );

    expect(await cubit.retryMessage(cubit.state.messages.single), isTrue);
    expect(
      cubit.state.messages.single.deliveryStatus,
      ChatMessageDeliveryStatus.sending,
    );
    expect(cubit.state.errorMessage, isNull);
    expect(attempts, 2);

    await cubit.close();
    await events.close();
  });

  test('loads previous messages when conversation has ended', () async {
    final repository = MockChatRepository();
    when(() => repository.connectionStateStream)
        .thenAnswer((_) => const Stream<ChatConnectionState>.empty());
    when(() => repository.terminateChatConnection())
        .thenAnswer((_) async => const Ok(null));
    when(() => repository.dispose()).thenAnswer((_) async {});
    when(() => repository.fetchPeer('ride-1'))
        .thenAnswer((_) async => const Err(ServerFailure('unavailable')));
    final previousMessage = ChatMessage(
      id: 'old-message',
      text: 'Previous conversation',
      senderId: '8',
      isFromPeer: true,
      createdAt: DateTime.utc(2026),
    );
    when(
      () => repository.fetchMessagePage('ride-1'),
    ).thenAnswer((_) async => Ok(ChatMessagePage(messages: [previousMessage])));
    when(() => repository.initializeChatRoom(roomId: 'ride-1'))
        .thenAnswer((_) async => const Err(ChatRoomLockedFailure()));

    final cubit = ChatCubit(chatRepository: repository);

    final initialized = await cubit.initializeChatRoom(roomId: 'ride-1');

    expect(initialized, isFalse);
    expect(cubit.state.isRoomLocked, isTrue);
    expect(cubit.state.isConnected, isFalse);
    expect(cubit.state.messages, [previousMessage]);
    expect(cubit.state.lockReasonMessage, 'Chat is closed for this trip.');
    expect(cubit.state.errorMessage, isNull);

    await cubit.close();
  });

  test(
    'redacts a realtime lock reason before it reaches presentation state',
    () async {
      final repository = MockChatRepository();
      when(() => repository.connectionStateStream)
          .thenAnswer((_) => const Stream<ChatConnectionState>.empty());
      when(
        () => repository.establishChatConnection(
          roomId: 'ride-1',
          chatUri: Uri.parse('wss://example.test/chat/ride-1'),
          token: any(named: 'token'),
        ),
      ).thenAnswer((_) async => const Ok(null));
      when(() => repository.chatEventsStream).thenAnswer(
        (_) => Stream.value(
          const Ok<ChatEvent, Failure>(
            ChatRoomLocked('pq: relation chat_rooms is missing'),
          ),
        ),
      );
      when(() => repository.fetchMessagePage('ride-1')).thenAnswer(
        (_) async => const Ok(ChatMessagePage(messages: <ChatMessage>[])),
      );
      when(() => repository.terminateChatConnection())
          .thenAnswer((_) async => const Ok(null));
      when(() => repository.dispose()).thenAnswer((_) async {});

      final cubit = ChatCubit(chatRepository: repository);

      await cubit.connectToChatRoom(
        roomId: 'ride-1',
        chatUri: Uri.parse('wss://example.test/chat/ride-1'),
      );
      await Future<void>.delayed(Duration.zero);

      expect(cubit.state.isRoomLocked, isTrue);
      expect(cubit.state.lockReasonMessage, 'Chat is closed for this trip.');
      expect(cubit.state.lockReasonMessage, isNot(contains('pq')));
      verify(() => repository.terminateChatConnection()).called(1);

      await cubit.close();
    },
  );

  test('a sent message keeps one display key through its echo', () async {
    final repository = MockChatRepository();
    final events = StreamController<Result<ChatEvent, Failure>>();
    when(() => repository.connectionStateStream)
        .thenAnswer((_) => const Stream.empty());
    when(() => repository.chatEventsStream).thenAnswer((_) => events.stream);
    when(
      () => repository.establishChatConnection(
        roomId: 'ride-1',
        chatUri: any(named: 'chatUri'),
        token: any(named: 'token'),
      ),
    ).thenAnswer((_) async => const Ok(null));
    when(() => repository.fetchMessagePage('ride-1')).thenAnswer(
      (_) async => const Ok(ChatMessagePage(messages: <ChatMessage>[])),
    );
    when(
      () => repository.sendChatMessage(
        any(),
        roomId: any(named: 'roomId'),
        clientMessageId: any(named: 'clientMessageId'),
      ),
    ).thenAnswer((_) async => const Ok(null));
    when(() => repository.terminateChatConnection())
        .thenAnswer((_) async => const Ok(null));
    when(() => repository.dispose()).thenAnswer((_) async {});
    final cubit = ChatCubit(chatRepository: repository, currentUserId: '7');
    await cubit.connectToChatRoom(
      roomId: 'ride-1',
      chatUri: Uri.parse('wss://example.test/chat'),
    );

    expect(await cubit.sendMessage('On my way'), isTrue);
    final pending = cubit.state.messages.single;
    expect(pending.deliveryStatus, ChatMessageDeliveryStatus.sending);

    final echo = ChatMessage(
      id: 'server-1',
      clientMessageId: pending.clientMessageId,
      text: 'On my way',
      senderId: '7',
      isFromPeer: false,
      createdAt: DateTime.now(),
    );
    events.add(Ok(ChatMessageReceived(echo)));
    await Future<void>.delayed(Duration.zero);
    final delivered = cubit.state.messages.single;
    expect(delivered.id, 'server-1');
    expect(delivered.deliveryStatus, ChatMessageDeliveryStatus.sent);
    expect(delivered.displayKey, pending.displayKey);

    events.add(Ok(ChatHistoryReceived([echo])));
    await Future<void>.delayed(Duration.zero);
    expect(cubit.state.messages.single.displayKey, pending.displayKey);

    await events.close();
    await cubit.close();
  });

  test(
    'reconciles a pending picture only with its own upload response',
    () async {
      registerFallbackValue(Uint8List(0));
      final repository = MockChatRepository();
      final events = StreamController<Result<ChatEvent, Failure>>();
      addTearDown(events.close);
      when(() => repository.connectionStateStream)
          .thenAnswer((_) => const Stream.empty());
      when(() => repository.chatEventsStream).thenAnswer((_) => events.stream);
      when(
        () => repository.establishChatConnection(
          roomId: 'ride-1',
          chatUri: any(named: 'chatUri'),
          token: any(named: 'token'),
        ),
      ).thenAnswer((_) async => const Ok(null));
      when(() => repository.fetchMessagePage('ride-1')).thenAnswer(
        (_) async => const Ok(ChatMessagePage(messages: <ChatMessage>[])),
      );
      final upload = Completer<Result<ChatMessage, Failure>>();
      when(
        () => repository.sendImage(
          'ride-1',
          any(),
          clientMessageId: any(named: 'clientMessageId'),
        ),
      ).thenAnswer((_) => upload.future);
      final remote = Uint8List.fromList([9, 9]);
      var fetches = 0;
      when(() => repository.fetchImage('ride-1', 'peer-picture'))
          .thenAnswer((_) async {
            fetches++;
            return Ok(remote);
          });
      when(() => repository.terminateChatConnection())
          .thenAnswer((_) async => const Ok(null));
      when(() => repository.dispose()).thenAnswer((_) async {});
      final cubit = ChatCubit(chatRepository: repository, currentUserId: '7');
      await cubit.connectToChatRoom(
        roomId: 'ride-1',
        chatUri: Uri.parse('wss://example.test/chat'),
      );
      await Future<void>.delayed(Duration.zero);

      final bytes = Uint8List.fromList([1, 2, 3]);
      final sending = cubit.sendImage(bytes);
      final pending = cubit.state.messages.single;
      expect(pending.hasImage, isTrue);
      expect(pending.deliveryStatus, ChatMessageDeliveryStatus.sending);
      expect(cubit.loadImage(pending.id), same(bytes));

      ChatMessage picture(
        String id,
        DateTime createdAt, {
        String clientMessageId = '',
      }) => ChatMessage(
        id: id,
        clientMessageId: clientMessageId,
        imageKey: 'private',
        text: '',
        senderId: '7',
        isFromPeer: false,
        createdAt: createdAt,
      );
      final older = picture('older-picture', DateTime.utc(2026));
      final confirmed = picture(
        'server-picture',
        DateTime.now(),
        clientMessageId: pending.clientMessageId,
      );
      events.add(Ok(ChatHistoryReceived([older])));
      await Future<void>.delayed(Duration.zero);
      expect(cubit.state.messages, containsAll([older, pending]));

      events.add(Ok(ChatMessageReceived(confirmed)));
      await Future<void>.delayed(Duration.zero);
      upload.complete(Ok(confirmed));
      await sending;
      expect(cubit.state.messages.map((message) => message.id), [
        older.id,
        confirmed.id,
      ]);
      final delivered = cubit.state.messages.last;
      expect(delivered.displayKey, pending.displayKey);
      expect(cubit.loadImage('server-picture'), same(bytes));

      final first = cubit.loadImage('peer-picture');
      final second = cubit.loadImage('peer-picture');
      expect(await first, same(remote));
      expect(await second, same(remote));
      expect(cubit.loadImage('peer-picture'), same(remote));
      expect(fetches, 1);

      await cubit.close();
    },
  );

  test(
    'older history with the same text leaves a pending message waiting',
    () async {
      final repository = MockChatRepository();
      final events = StreamController<Result<ChatEvent, Failure>>();
      addTearDown(events.close);
      when(() => repository.connectionStateStream)
          .thenAnswer((_) => const Stream.empty());
      when(() => repository.chatEventsStream).thenAnswer((_) => events.stream);
      when(
        () => repository.establishChatConnection(
          roomId: 'ride-1',
          chatUri: any(named: 'chatUri'),
          token: any(named: 'token'),
        ),
      ).thenAnswer((_) async => const Ok(null));
      when(() => repository.fetchMessagePage('ride-1')).thenAnswer(
        (_) async => const Ok(ChatMessagePage(messages: <ChatMessage>[])),
      );
      when(
        () => repository.sendChatMessage(
          any(),
          roomId: any(named: 'roomId'),
          clientMessageId: any(named: 'clientMessageId'),
        ),
      ).thenAnswer((_) async => const Ok(null));
      when(() => repository.terminateChatConnection())
          .thenAnswer((_) async => const Ok(null));
      when(() => repository.dispose()).thenAnswer((_) async {});
      final cubit = ChatCubit(chatRepository: repository, currentUserId: '7');
      await cubit.connectToChatRoom(
        roomId: 'ride-1',
        chatUri: Uri.parse('wss://example.test/chat'),
      );

      expect(await cubit.sendMessage('Ok'), isTrue);
      expect(await cubit.sendMessage('Ok'), isTrue);
      final [first, second] = cubit.state.messages;
      expect(first.clientMessageId, isNot(second.clientMessageId));
      final earlierOk = ChatMessage(
        id: 'earlier-ok',
        clientMessageId: 'from-an-earlier-session',
        text: 'Ok',
        senderId: '7',
        isFromPeer: false,
        createdAt: DateTime.utc(2026),
      );
      events.add(Ok(ChatHistoryReceived([earlierOk])));
      await Future<void>.delayed(Duration.zero);
      expect(cubit.state.messages, [earlierOk, first, second]);

      final secondEcho = ChatMessage(
        id: 'server-2',
        clientMessageId: second.clientMessageId,
        text: 'Ok',
        senderId: '7',
        isFromPeer: false,
        createdAt: DateTime.now(),
      );
      events.add(Ok(ChatMessageReceived(secondEcho)));
      await Future<void>.delayed(Duration.zero);
      expect(cubit.state.messages.map((message) => message.id), [
        'earlier-ok',
        first.id,
        'server-2',
      ]);
      expect(
        cubit.state.messages[1].deliveryStatus,
        ChatMessageDeliveryStatus.sending,
      );
      expect(cubit.state.messages.last.displayKey, second.displayKey);

      await cubit.close();
    },
  );

  test(
    'an unacknowledged message fails, then a retry keeps its label',
    () async {
      final repository = MockChatRepository();
      final events = StreamController<Result<ChatEvent, Failure>>();
      addTearDown(events.close);
      final labels = <String>[];
      when(() => repository.connectionStateStream)
          .thenAnswer((_) => const Stream.empty());
      when(() => repository.chatEventsStream).thenAnswer((_) => events.stream);
      when(
        () => repository.establishChatConnection(
          roomId: 'ride-1',
          chatUri: any(named: 'chatUri'),
          token: any(named: 'token'),
        ),
      ).thenAnswer((_) async => const Ok(null));
      when(() => repository.fetchMessagePage('ride-1')).thenAnswer(
        (_) async => const Ok(ChatMessagePage(messages: <ChatMessage>[])),
      );
      when(
        () => repository.sendChatMessage(
          any(),
          roomId: any(named: 'roomId'),
          clientMessageId: any(named: 'clientMessageId'),
        ),
      ).thenAnswer((invocation) async {
        labels.add(invocation.namedArguments[#clientMessageId] as String);
        return const Ok(null);
      });
      when(() => repository.terminateChatConnection())
          .thenAnswer((_) async => const Ok(null));
      when(() => repository.dispose()).thenAnswer((_) async {});
      final cubit = ChatCubit(
        chatRepository: repository,
        currentUserId: '7',
        sendAcknowledgementTimeout: const Duration(milliseconds: 20),
      );
      await cubit.connectToChatRoom(
        roomId: 'ride-1',
        chatUri: Uri.parse('wss://example.test/chat'),
      );

      expect(await cubit.sendMessage('At the gate'), isTrue);
      await Future<void>.delayed(const Duration(milliseconds: 40));
      final failed = cubit.state.messages.single;
      expect(failed.deliveryStatus, ChatMessageDeliveryStatus.failed);

      expect(await cubit.retryMessage(failed), isTrue);
      expect(labels, [failed.clientMessageId, failed.clientMessageId]);
      events.add(
        Ok(
          ChatMessageReceived(
            ChatMessage(
              id: 'server-1',
              clientMessageId: failed.clientMessageId,
              text: 'At the gate',
              senderId: '7',
              isFromPeer: false,
              createdAt: DateTime.now(),
            ),
          ),
        ),
      );
      await Future<void>.delayed(const Duration(milliseconds: 40));
      final delivered = cubit.state.messages.single;
      expect(delivered.id, 'server-1');
      expect(delivered.deliveryStatus, ChatMessageDeliveryStatus.sent);

      await cubit.close();
    },
  );

  test('retries a failed picture with its kept bytes and label', () async {
    registerFallbackValue(Uint8List(0));
    final repository = MockChatRepository();
    final uploads = <({Uint8List bytes, String label})>[];
    when(() => repository.connectionStateStream)
        .thenAnswer((_) => const Stream.empty());
    when(() => repository.chatEventsStream)
        .thenAnswer((_) => const Stream.empty());
    when(
      () => repository.establishChatConnection(
        roomId: 'ride-1',
        chatUri: any(named: 'chatUri'),
        token: any(named: 'token'),
      ),
    ).thenAnswer((_) async => const Ok(null));
    when(() => repository.fetchMessagePage('ride-1')).thenAnswer(
      (_) async => const Ok(ChatMessagePage(messages: <ChatMessage>[])),
    );
    when(
      () => repository.sendImage(
        'ride-1',
        any(),
        clientMessageId: any(named: 'clientMessageId'),
      ),
    ).thenAnswer((invocation) async {
      final label = invocation.namedArguments[#clientMessageId] as String;
      uploads.add((
        bytes: invocation.positionalArguments[1] as Uint8List,
        label: label,
      ));
      if (uploads.length == 1) {
        return const Err(NetworkFailure('Upload failed'));
      }
      return Ok(
        ChatMessage(
          id: 'server-picture',
          clientMessageId: label,
          imageKey: 'private',
          text: '',
          senderId: '7',
          isFromPeer: false,
          createdAt: DateTime.now(),
        ),
      );
    });
    when(() => repository.terminateChatConnection())
        .thenAnswer((_) async => const Ok(null));
    when(() => repository.dispose()).thenAnswer((_) async {});
    final cubit = ChatCubit(chatRepository: repository, currentUserId: '7');
    await cubit.connectToChatRoom(
      roomId: 'ride-1',
      chatUri: Uri.parse('wss://example.test/chat'),
    );
    await Future<void>.delayed(Duration.zero);

    final bytes = Uint8List.fromList([1, 2, 3]);
    await cubit.sendImage(bytes);
    final failed = cubit.state.messages.single;
    expect(failed.deliveryStatus, ChatMessageDeliveryStatus.failed);
    expect(cubit.state.isSendingImage, isFalse);

    expect(await cubit.retryMessage(failed), isTrue);

    expect(uploads, hasLength(2));
    expect(uploads.last.bytes, same(bytes));
    expect(uploads.last.label, failed.clientMessageId);
    final delivered = cubit.state.messages.single;
    expect(delivered.id, 'server-picture');
    expect(delivered.displayKey, failed.displayKey);
    expect(cubit.loadImage('server-picture'), same(bytes));

    await cubit.close();
  });

  test('loads older pages before the oldest message on screen', () async {
    final repository = MockChatRepository();
    ChatMessage peerMessage(int number) => ChatMessage(
      id: 'message-$number',
      text: 'Hello $number',
      senderId: '8',
      isFromPeer: true,
      createdAt: DateTime.utc(2026, 1, 1, 0, number),
    );
    when(() => repository.connectionStateStream)
        .thenAnswer((_) => const Stream.empty());
    when(() => repository.chatEventsStream)
        .thenAnswer((_) => const Stream.empty());
    when(
      () => repository.establishChatConnection(
        roomId: 'ride-1',
        chatUri: any(named: 'chatUri'),
        token: any(named: 'token'),
      ),
    ).thenAnswer((_) async => const Ok(null));
    when(() => repository.fetchMessagePage('ride-1')).thenAnswer(
      (_) async => Ok(
        ChatMessagePage(
          messages: [peerMessage(3), peerMessage(4)],
          hasMore: true,
        ),
      ),
    );
    when(() => repository.fetchMessagePage('ride-1', before: 'message-3'))
        .thenAnswer(
          (_) async =>
              Ok(ChatMessagePage(messages: [peerMessage(1), peerMessage(2)])),
        );
    when(() => repository.terminateChatConnection())
        .thenAnswer((_) async => const Ok(null));
    when(() => repository.dispose()).thenAnswer((_) async {});
    final cubit = ChatCubit(chatRepository: repository, currentUserId: '7');
    await cubit.connectToChatRoom(
      roomId: 'ride-1',
      chatUri: Uri.parse('wss://example.test/chat'),
    );
    await Future<void>.delayed(Duration.zero);
    expect(cubit.state.hasOlderMessages, isTrue);

    final loading = cubit.loadOlderMessages();
    expect(cubit.state.isLoadingOlderMessages, isTrue);
    await loading;

    expect(cubit.state.messages.map((message) => message.id), [
      'message-1',
      'message-2',
      'message-3',
      'message-4',
    ]);
    expect(cubit.state.hasOlderMessages, isFalse);
    expect(cubit.state.isLoadingOlderMessages, isFalse);
    await cubit.loadOlderMessages();
    verify(() => repository.fetchMessagePage('ride-1', before: 'message-3'))
        .called(1);

    await cubit.close();
  });

  test(
    'sends over a plain request while the live connection is down',
    () async {
      final repository = MockChatRepository();
      when(() => repository.fetchPeer('ride-1'))
          .thenAnswer((_) async => const Err(NetworkFailure('Unavailable')));
      when(() => repository.initializeChatRoom(roomId: 'ride-1'))
          .thenAnswer((_) async => const Ok(null));
      when(
        () => repository.sendChatMessage(
          'At the gate',
          roomId: 'ride-1',
          clientMessageId: any(named: 'clientMessageId'),
        ),
      ).thenAnswer(
        (invocation) async => Ok(
          ChatMessage(
            id: 'server-1',
            clientMessageId:
                invocation.namedArguments[#clientMessageId] as String,
            text: 'At the gate',
            senderId: '7',
            isFromPeer: false,
            createdAt: DateTime.now(),
          ),
        ),
      );
      when(() => repository.terminateChatConnection())
          .thenAnswer((_) async => const Ok(null));
      when(() => repository.dispose()).thenAnswer((_) async {});
      final cubit = ChatCubit(
        chatRepository: repository,
        currentUserId: '7',
        sendAcknowledgementTimeout: const Duration(milliseconds: 20),
      );

      expect(await cubit.initializeChatRoom(roomId: 'ride-1'), isTrue);
      expect(cubit.state.isConnected, isFalse);
      expect(await cubit.sendMessage('At the gate'), isTrue);
      await Future<void>.delayed(const Duration(milliseconds: 40));

      final delivered = cubit.state.messages.single;
      expect(delivered.id, 'server-1');
      expect(delivered.deliveryStatus, ChatMessageDeliveryStatus.sent);

      await cubit.close();
    },
  );

  test(
    'fetches replies at each failed reconnect while the room is open',
    () async {
      final repository = MockChatRepository();
      final connection = StreamController<ChatConnectionState>.broadcast();
      addTearDown(connection.close);
      final reply = ChatMessage(
        id: 'reply-1',
        text: 'Coming down',
        senderId: '8',
        isFromPeer: true,
        createdAt: DateTime.utc(2026),
      );
      var pages = 0;
      when(() => repository.fetchPeer('ride-1'))
          .thenAnswer((_) async => const Err(NetworkFailure('Unavailable')));
      when(() => repository.initializeChatRoom(roomId: 'ride-1'))
          .thenAnswer((_) async => const Ok(null));
      when(() => repository.connectionStateStream)
          .thenAnswer((_) => connection.stream);
      when(() => repository.chatEventsStream)
          .thenAnswer((_) => const Stream.empty());
      when(
        () => repository.establishChatConnection(
          roomId: 'ride-1',
          chatUri: any(named: 'chatUri'),
          token: any(named: 'token'),
        ),
      ).thenAnswer((_) async => const Err(NetworkFailure('Upgrade refused')));
      when(() => repository.fetchMessagePage('ride-1')).thenAnswer((_) async {
        pages++;
        return pages == 1
            ? const Err(NetworkFailure('Offline'))
            : Ok(ChatMessagePage(messages: [reply]));
      });
      when(() => repository.terminateChatConnection())
          .thenAnswer((_) async => const Ok(null));
      when(() => repository.dispose()).thenAnswer((_) async {});
      final cubit = ChatCubit(chatRepository: repository, currentUserId: '7');

      await cubit.initializeChatRoom(roomId: 'ride-1');
      await cubit.connectToChatRoom(
        roomId: 'ride-1',
        chatUri: Uri.parse('wss://example.test/chat'),
      );
      final banner = cubit.state.errorMessage;
      expect(banner, isNotNull);

      connection.add(const ChatDisconnected());
      await Future<void>.delayed(Duration.zero);
      expect(cubit.state.messages, isEmpty);
      expect(cubit.state.errorMessage, banner);

      connection.add(const ChatDisconnected());
      await Future<void>.delayed(Duration.zero);
      expect(cubit.state.messages, [reply]);
      expect(cubit.state.errorMessage, banner);

      await cubit.close();
    },
  );

  test('closes an open chat at the first reconnect after its time', () async {
    final repository = MockChatRepository();
    final connection = StreamController<ChatConnectionState>.broadcast();
    addTearDown(connection.close);
    final reply = ChatMessage(
      id: 'reply-1',
      text: 'Thank you',
      senderId: '8',
      isFromPeer: true,
      createdAt: DateTime.utc(2026),
    );
    var chatEnded = false;
    when(() => repository.fetchPeer('ride-1')).thenAnswer(
      (_) async => Ok(
        ChatPeer(
          id: '8',
          name: 'Alex',
          phone: chatEnded ? '' : '+639000000000',
          contactAllowed: !chatEnded,
        ),
      ),
    );
    when(() => repository.initializeChatRoom(roomId: 'ride-1')).thenAnswer(
      (_) async =>
          chatEnded ? const Err(ChatRoomLockedFailure()) : const Ok(null),
    );
    when(() => repository.connectionStateStream)
        .thenAnswer((_) => connection.stream);
    when(() => repository.chatEventsStream)
        .thenAnswer((_) => const Stream.empty());
    when(
      () => repository.establishChatConnection(
        roomId: 'ride-1',
        chatUri: any(named: 'chatUri'),
        token: any(named: 'token'),
      ),
    ).thenAnswer((_) async => const Ok(null));
    when(() => repository.fetchMessagePage('ride-1'))
        .thenAnswer((_) async => Ok(ChatMessagePage(messages: [reply])));
    when(() => repository.terminateChatConnection()).thenAnswer((_) async {
      connection.add(const ChatDisconnected());
      return const Ok(null);
    });
    when(() => repository.dispose()).thenAnswer((_) async {});
    final cubit = ChatCubit(chatRepository: repository, currentUserId: '7');
    await cubit.initializeChatRoom(roomId: 'ride-1');
    await cubit.connectToChatRoom(
      roomId: 'ride-1',
      chatUri: Uri.parse('wss://example.test/chat'),
    );
    await pumpEventQueue();

    connection.add(const ChatDisconnected());
    await pumpEventQueue();
    expect(cubit.state.isRoomLocked, isFalse);
    expect(cubit.state.canSendMessage, isTrue);
    expect(cubit.state.peer?.canCall, isTrue);

    chatEnded = true;
    connection.add(const ChatDisconnected());
    await pumpEventQueue();
    expect(cubit.state.isRoomLocked, isTrue);
    expect(cubit.state.canSendMessage, isFalse);
    expect(cubit.state.errorMessage, isNull);
    expect(cubit.state.messages, [reply]);
    expect(cubit.state.peer?.canCall, isFalse);
    verify(() => repository.terminateChatConnection()).called(1);

    await cubit.close();
  });

  test('keeps the chat open when its closing cannot be checked', () async {
    final repository = MockChatRepository();
    var online = true;
    when(() => repository.fetchPeer('ride-1'))
        .thenAnswer((_) async => const Err(NetworkFailure('Unavailable')));
    when(() => repository.initializeChatRoom(roomId: 'ride-1')).thenAnswer(
      (_) async => online ? const Ok(null) : const Err(NetworkFailure('Off')),
    );
    when(() => repository.terminateChatConnection())
        .thenAnswer((_) async => const Ok(null));
    when(() => repository.dispose()).thenAnswer((_) async {});
    final cubit = ChatCubit(chatRepository: repository, currentUserId: '7');
    await cubit.initializeChatRoom(roomId: 'ride-1');

    online = false;
    await cubit.closeIfTripChatEnded();

    expect(cubit.state.isRoomLocked, isFalse);
    expect(cubit.state.canSendMessage, isTrue);
    expect(cubit.state.errorMessage, isNull);
    verifyNever(() => repository.terminateChatConnection());
    await cubit.close();
  });
}
