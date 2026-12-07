import 'dart:async';
import 'dart:typed_data';

import 'package:chat/src/domain/entities/chat_connection_state.dart';
import 'package:chat/src/domain/entities/chat_event.dart';
import 'package:chat/src/domain/entities/chat_message.dart';
import 'package:chat/src/domain/entities/chat_message_page.dart';
import 'package:chat/src/domain/entities/chat_peer.dart';
import 'package:chat/src/domain/entities/chat_unread_summary.dart';
import 'package:foundation/foundation.dart';

abstract interface class ChatRepository {
  Future<Result<void, Failure>> establishChatConnection({
    required String roomId,
    required Uri chatUri,
    String? token,
  });

  Future<Result<void, Failure>> terminateChatConnection();

  Future<Result<void, Failure>> initializeChatRoom({required String roomId});

  /// Sends over the live socket when it is open and returns null, since the
  /// echo confirms it; otherwise posts to [roomId] and returns the stored
  /// message.
  Future<Result<ChatMessage?, Failure>> sendChatMessage(
    String text, {
    String roomId = '',
    String clientMessageId = '',
  });

  Future<Result<ChatMessage, Failure>> sendImage(
    String roomId,
    Uint8List bytes, {
    String clientMessageId = '',
  });

  Future<Result<Uint8List, Failure>> fetchImage(
    String roomId,
    String messageId,
  );

  Future<Result<void, Failure>> markRead(String roomId, String messageId);

  Future<Result<ChatPeer, Failure>> fetchPeer(String roomId);

  Future<Result<void, Failure>> sendTypingStatus(bool isTyping);

  Future<Result<List<ChatMessage>, Failure>> fetchRoomMessages(String roomId);

  /// Reads the newest messages, or those older than [before] when given.
  Future<Result<ChatMessagePage, Failure>> fetchMessagePage(
    String roomId, {
    String before = '',
    int limit = ChatMessagePage.defaultSize,
  });

  /// Counts unread messages from the other participant; [after] also hides
  /// messages up to that time.
  Future<Result<ChatUnreadSummary, Failure>> fetchUnreadSummary(
    String roomId, {
    DateTime? after,
  });

  Future<void> dispose();

  Stream<Result<ChatEvent, Failure>> get chatEventsStream;

  Stream<ChatConnectionState> get connectionStateStream;

  bool get isSessionConnected;
}

extension ChatRepositoryResultApi on ChatRepository {
  Future<Result<void, DomainFailure>> establishChatConnectionResult({
    required String roomId,
    required Uri chatUri,
    String? token,
  }) {
    return captureResult(
      () => establishChatConnection(
        roomId: roomId,
        chatUri: chatUri,
        token: token,
      ),
      message: 'Unable to connect to chat right now.',
    );
  }

  Future<Result<void, DomainFailure>> terminateChatConnectionResult() {
    return captureResult(
      terminateChatConnection,
      message: 'Unable to disconnect chat right now.',
    );
  }

  Future<Result<void, DomainFailure>> initializeChatRoomResult({
    required String roomId,
  }) {
    return captureResult(
      () => initializeChatRoom(roomId: roomId),
      message: 'Unable to initialize chat right now.',
    );
  }

  Future<Result<ChatMessage?, DomainFailure>> sendChatMessageResult(
    String text, {
    String roomId = '',
    String clientMessageId = '',
  }) {
    return captureResult(
      () => sendChatMessage(
        text,
        roomId: roomId,
        clientMessageId: clientMessageId,
      ),
      message: 'Unable to send chat message right now.',
    );
  }

  Future<Result<void, DomainFailure>> sendTypingStatusResult(bool isTyping) {
    return captureResult(
      () => sendTypingStatus(isTyping),
      message: 'Unable to update chat status right now.',
    );
  }

  Future<Result<List<ChatMessage>, DomainFailure>> fetchRoomMessagesResult(
    String roomId,
  ) {
    return captureResult(
      () => fetchRoomMessages(roomId),
      message: 'Unable to load chat history right now.',
    );
  }

  Future<Result<ChatMessagePage, DomainFailure>> fetchMessagePageResult(
    String roomId, {
    String before = '',
  }) {
    return captureResult(
      () => before.isEmpty
          ? fetchMessagePage(roomId)
          : fetchMessagePage(roomId, before: before),
      message: 'Unable to load chat history right now.',
    );
  }

  Stream<Result<ChatEvent, DomainFailure>> get chatEventsResultStream {
    return chatEventsStream.transform(
      StreamTransformer<
        Result<ChatEvent, Failure>,
        Result<ChatEvent, DomainFailure>
      >.fromHandlers(
        handleData: (event, sink) => sink.add(event),
        handleError: (error, stackTrace, sink) => sink.add(
          Err<ChatEvent, DomainFailure>(
            FailureMapper.fromException(
              error,
              serverMessage: 'The chat connection ended unexpectedly.',
            ),
          ),
        ),
      ),
    );
  }
}
