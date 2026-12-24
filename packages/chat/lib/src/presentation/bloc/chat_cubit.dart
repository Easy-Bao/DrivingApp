import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:chat/src/domain/entities/chat_connection_state.dart';
import 'package:chat/src/domain/entities/chat_event.dart';
import 'package:chat/src/domain/entities/chat_message.dart';
import 'package:chat/src/domain/failures/chat_failure.dart';
import 'package:chat/src/domain/repositories/chat_repository.dart';
import 'package:chat/src/presentation/bloc/chat_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:foundation/foundation.dart';

class ChatCubit({
  required this._chatRepository,
  this.currentUserId,
  math.Random? random,
  this._sendAcknowledgementTimeout = const Duration(seconds: 12),
}) extends Cubit<ChatState> {
  static const _peerTypingTimeout = Duration(seconds: 3);
  static const _imageCacheLimit = 24;

  final ChatRepository _chatRepository;
  final String? currentUserId;
  final Duration _sendAcknowledgementTimeout;
  final Map<String, Timer> _acknowledgementTimers = {};
  StreamSubscription<Result<ChatEvent, DomainFailure>>? _chatSubscription;
  StreamSubscription<ChatConnectionState>? _connectionStateSubscription;
  Timer? _peerTypingTimer;
  String? _roomId;
  bool _everConnected = false;
  bool _historyRequested = false;
  bool _olderPagesLoaded = false;
  String? _lastReadId;
  bool _markingRead = false;
  ({String roomId, String messageId})? _pendingRead;
  DateTime? _peerReadThrough;
  final Map<String, Uint8List> _images = {};

  /// Bytes of pictures not yet on the server, kept out of the bounded cache so
  /// a failed upload can always be sent again.
  final Map<String, Uint8List> _unsentImages = {};
  final Map<String, Future<Uint8List>> _imageLoads = {};
  final math.Random _random = random ?? math.Random.secure();

  this : super(const ChatState());

  Future<bool> initializeChatRoom({required String roomId}) async {
    _roomId = roomId;
    unawaited(_loadPeer(roomId));
    final result = await _chatRepository.initializeChatRoomResult(
      roomId: roomId,
    );
    if (isClosed) return false;
    final initialized = switch (result) {
      Ok() => () {
        emit(state.copyWith(isRoomOpen: true));
        return true;
      }(),
      Err(:final failure) => () {
        _handleChatFailure(failure);
        return false;
      }(),
    };
    if (!initialized && state.isRoomLocked) {
      await _loadHistory(roomId);
    }
    return initialized;
  }

  Future<void> closeIfTripChatEnded() async {
    final roomId = _roomId;
    if (roomId == null || isClosed || !state.isRoomOpen || state.isRoomLocked) {
      return;
    }
    final result = await _chatRepository.initializeChatRoomResult(
      roomId: roomId,
    );
    if (isClosed || state.isRoomLocked) return;
    if (result case Err(:final ChatRoomLockedFailure failure)) {
      _handleChatFailure(failure);
      unawaited(_loadPeer(roomId));
      await _chatRepository.terminateChatConnectionResult();
    }
  }

  Future<void> _loadPeer(String roomId) async {
    final result = await _chatRepository.fetchPeer(roomId);
    if (isClosed) return;
    if (result case Ok(:final value)) {
      emit(state.copyWith(peer: value));
    }
  }

  Future<Result<String, Failure>> resolveCallPhone() async {
    final roomId = _roomId;
    if (roomId == null || isClosed) {
      return const Err(ValidationFailure('Trip contact is unavailable.'));
    }
    final result = await _chatRepository.fetchPeer(roomId);
    if (isClosed) {
      return const Err(ValidationFailure('Trip contact is unavailable.'));
    }
    return switch (result) {
      Err(:final failure) => Err(failure),
      Ok(:final value) => () {
        emit(state.copyWith(peer: value));
        return value.canCall
            ? Ok<String, Failure>(value.phone.trim())
            : const Err<String, Failure>(
                ValidationFailure(
                  'Calling is no longer available for this trip.',
                ),
              );
      }(),
    };
  }

  Future<void> connectToChatRoom({
    required String roomId,
    required Uri chatUri,
    String? token,
  }) async {
    if (isClosed) return;
    _roomId = roomId;
    _historyRequested = false;
    await _connectionStateSubscription?.cancel();
    _connectionStateSubscription = _chatRepository.connectionStateStream.listen(
      _handleConnectionState,
    );
    await _chatSubscription?.cancel();
    _chatSubscription = null;
    _ensureChatSubscription();
    emit(
      state.copyWith(
        isConnecting: true,
        errorMessage: null,
        isAccessDenied: false,
      ),
    );

    try {
      final connectionResult = await _chatRepository
          .establishChatConnectionResult(
            roomId: roomId,
            chatUri: chatUri,
            token: token,
          );

      if (isClosed) return;
      switch (connectionResult) {
        case Err(:final failure):
          _handleChatFailure(failure);
        case Ok():
          emit(state.copyWith(isConnecting: false, isConnected: true));
          _requestHistory(roomId);
      }
    } catch (error, stackTrace) {
      if (isClosed) return;
      emit(
        state.copyWith(
          isConnecting: false,
          isConnected: false,
          errorMessage: ErrorHandler.getErrorMessage(error, stackTrace),
        ),
      );
    }
  }

  /// A [quiet] load keeps the connection banner as it is when it fails, unless
  /// the trip chat has closed.
  Future<void> _loadHistory(String roomId, {bool quiet = false}) async {
    if (isClosed) return;
    emit(state.copyWith(isLoadingHistory: true));
    final result = await _chatRepository.fetchMessagePageResult(roomId);
    if (isClosed) return;
    switch (result) {
      case Err(:final failure):
        emit(state.copyWith(isLoadingHistory: false));
        if (!quiet || failure is ChatRoomLockedFailure) {
          _handleChatFailure(failure);
        }
      case Ok(:final value):
        emit(
          state.copyWith(
            isLoadingHistory: false,
            messages: _mergeIncomingMessages(state.messages, value.messages),
            // A reconnect reloads only the newest page; older pages already
            // shown keep their own cursor.
            hasOlderMessages: _olderPagesLoaded
                ? state.hasOlderMessages
                : value.hasMore,
            errorMessage: quiet ? state.errorMessage : null,
            isAccessDenied: false,
          ),
        );
    }
  }

  /// Loads the page before the oldest message on screen.
  Future<void> loadOlderMessages() async {
    final roomId = _roomId;
    if (roomId == null ||
        isClosed ||
        !state.hasOlderMessages ||
        state.isLoadingOlderMessages) {
      return;
    }
    final oldest = state.messages
        .where((message) => !_isLocal(message))
        .firstOrNull;
    if (oldest == null) return;
    emit(state.copyWith(isLoadingOlderMessages: true));
    final result = await _chatRepository.fetchMessagePageResult(
      roomId,
      before: oldest.id,
    );
    if (isClosed) return;
    switch (result) {
      case Err():
        emit(state.copyWith(isLoadingOlderMessages: false));
      case Ok(:final value):
        _olderPagesLoaded = true;
        emit(
          state.copyWith(
            isLoadingOlderMessages: false,
            hasOlderMessages: value.hasMore,
            messages: _mergeMessages(state.messages, value.messages),
          ),
        );
    }
  }

  bool _isLocal(ChatMessage message) =>
      message.id.startsWith('pending:') ||
      message.id.startsWith('pending-image:');

  void _requestHistory(String roomId) {
    if (_historyRequested) return;
    _historyRequested = true;
    unawaited(_loadHistory(roomId));
  }

  void _ensureChatSubscription() {
    if (_chatSubscription != null) return;
    _chatSubscription = _chatRepository.chatEventsResultStream.listen(
      (eventResult) {
        if (isClosed) return;
        switch (eventResult) {
          case Err(:final failure):
            emit(
              state.copyWith(
                errorMessage: ErrorHandler.getErrorMessage(failure),
              ),
            );
          case Ok(:final value):
            _handleChatEvent(value);
        }
      },
      onError: (Object error, StackTrace stackTrace) {
        if (isClosed) return;
        emit(
          state.copyWith(
            errorMessage: ErrorHandler.getErrorMessage(error, stackTrace),
          ),
        );
      },
    );
  }

  void _handleChatEvent(ChatEvent chatEvent) {
    switch (chatEvent) {
      case ChatHistoryReceived(:final messages):
        emit(
          state.copyWith(
            messages: _mergeIncomingMessages(state.messages, messages),
            isPeerTyping: false,
          ),
        );
      case ChatMessageReceived(:final message):
        _peerTypingTimer?.cancel();
        emit(
          state.copyWith(
            messages: _mergeIncomingMessages(state.messages, [message]),
            isPeerTyping: false,
            errorMessage: null,
          ),
        );
      case ChatMessagesRead(:final senderId, :final through):
        if (senderId == currentUserId) return;
        final currentReadThrough = _peerReadThrough;
        if (currentReadThrough == null || through.isAfter(currentReadThrough)) {
          _peerReadThrough = through;
        }
        emit(
          state.copyWith(messages: _mergeMessages(state.messages, const [])),
        );
      case ChatTypingChanged(:final isTyping, :final isFromPeer):
        if (isFromPeer) _updatePeerTyping(isTyping);
      case ChatRoomLocked():
        _peerTypingTimer?.cancel();
        _handleChatFailure(const ChatRoomLockedFailure());
        unawaited(_chatRepository.terminateChatConnectionResult());
    }
  }

  Future<bool> sendMessage(String text) async {
    if (!state.canSendMessage || text.trim().isEmpty) {
      return false;
    }

    final trimmed = text.trim();
    final clientMessageId = _newClientMessageId();
    final pendingId = 'pending:$clientMessageId';
    final pendingMessage = ChatMessage(
      id: pendingId,
      localKey: pendingId,
      clientMessageId: clientMessageId,
      text: trimmed,
      senderId: currentUserId ?? '',
      isFromPeer: false,
      createdAt: DateTime.now(),
      deliveryStatus: ChatMessageDeliveryStatus.sending,
    );
    emit(
      state.copyWith(
        messages: _mergeMessages(state.messages, [pendingMessage]),
        errorMessage: null,
      ),
    );
    return _dispatchPendingMessage(pendingMessage, text);
  }

  Future<bool> retryMessage(ChatMessage failedMessage) async {
    if (!state.canSendMessage ||
        failedMessage.isFromPeer ||
        failedMessage.deliveryStatus != ChatMessageDeliveryStatus.failed) {
      return false;
    }
    if (failedMessage.hasImage) return _retryImage(failedMessage);
    if (failedMessage.text.trim().isEmpty) return false;

    final retrying = failedMessage.copyWith(
      deliveryStatus: ChatMessageDeliveryStatus.sending,
    );
    _replacePendingMessage(failedMessage, retrying, clearError: true);
    return _dispatchPendingMessage(retrying, retrying.text);
  }

  Future<bool> _dispatchPendingMessage(
    ChatMessage pendingMessage,
    String rawText,
  ) async {
    final result = await _chatRepository.sendChatMessageResult(
      rawText,
      roomId: _roomId ?? '',
      clientMessageId: pendingMessage.clientMessageId,
    );
    return switch (result) {
      Ok(:final value) => () {
        if (value == null) {
          _awaitAcknowledgement(pendingMessage.id);
        } else if (!isClosed) {
          emit(
            state.copyWith(
              messages: _mergeIncomingMessages(state.messages, [value]),
            ),
          );
        }
        return true;
      }(),
      Err(:final failure) => () {
        if (!isClosed) {
          if (failure is ChatRoomLockedFailure) {
            _handleChatFailure(failure);
          } else {
            _replacePendingMessage(
              pendingMessage,
              pendingMessage.copyWith(
                deliveryStatus: ChatMessageDeliveryStatus.failed,
              ),
            );
          }
        }
        return false;
      }(),
    };
  }

  /// A write can vanish on a half-open socket or sit in the offline queue, so
  /// a message the server has not echoed in time is offered for retry. A late
  /// echo still delivers it, and a retry reuses the label so the server keeps
  /// one copy.
  void _awaitAcknowledgement(String pendingId) {
    _acknowledgementTimers.remove(pendingId)?.cancel();
    _acknowledgementTimers[pendingId] = Timer(_sendAcknowledgementTimeout, () {
      _acknowledgementTimers.remove(pendingId);
      if (isClosed) return;
      final pending = state.messages
          .where((message) => message.id == pendingId)
          .firstOrNull;
      if (pending?.deliveryStatus != ChatMessageDeliveryStatus.sending) return;
      _replacePendingMessage(
        pending!,
        pending.copyWith(deliveryStatus: ChatMessageDeliveryStatus.failed),
      );
    });
  }

  Future<void> sendImage(Uint8List bytes) async {
    final roomId = _roomId;
    if (roomId == null || !state.canSendMessage || state.isSendingImage) {
      return;
    }
    final clientMessageId = _newClientMessageId();
    final pendingId = 'pending-image:$clientMessageId';
    _unsentImages[pendingId] = bytes;
    final pending = ChatMessage(
      id: pendingId,
      localKey: pendingId,
      clientMessageId: clientMessageId,
      imageKey: pendingId,
      text: '',
      senderId: currentUserId ?? '',
      isFromPeer: false,
      createdAt: DateTime.now(),
      deliveryStatus: ChatMessageDeliveryStatus.sending,
    );
    emit(
      state.copyWith(
        isSendingImage: true,
        errorMessage: null,
        messages: _mergeMessages(state.messages, [pending]),
      ),
    );
    await _uploadPendingImage(roomId, pending, bytes);
  }

  Future<bool> _retryImage(ChatMessage failedMessage) async {
    final roomId = _roomId;
    final bytes = _unsentImages[failedMessage.id];
    if (roomId == null || bytes == null || state.isSendingImage) return false;
    final retrying = failedMessage.copyWith(
      deliveryStatus: ChatMessageDeliveryStatus.sending,
    );
    _replacePendingMessage(failedMessage, retrying, clearError: true);
    emit(state.copyWith(isSendingImage: true));
    return _uploadPendingImage(roomId, retrying, bytes);
  }

  Future<bool> _uploadPendingImage(
    String roomId,
    ChatMessage pending,
    Uint8List bytes,
  ) async {
    final result = await _chatRepository.sendImage(
      roomId,
      bytes,
      clientMessageId: pending.clientMessageId,
    );
    if (isClosed) return false;
    final others = state.messages.where((message) => message.id != pending.id);
    switch (result) {
      case Err(:final failure):
        emit(state.copyWith(isSendingImage: false));
        // A live echo may already have delivered it; then nothing is pending.
        _replacePendingMessage(
          pending,
          pending.copyWith(deliveryStatus: ChatMessageDeliveryStatus.failed),
        );
        if (failure is ChatRoomLockedFailure) _handleChatFailure(failure);
        return false;
      case Ok(:final value):
        _unsentImages.remove(pending.id);
        _cacheImage(value.id, bytes);
        emit(
          state.copyWith(
            isSendingImage: false,
            messages: _mergeMessages(others.toList(), [
              value.copyWith(localKey: pending.displayKey),
            ]),
          ),
        );
        return true;
    }
  }

  FutureOr<Uint8List> loadImage(String messageId) {
    final unsent = _unsentImages[messageId];
    if (unsent != null) return unsent;
    final cached = _images.remove(messageId);
    if (cached != null) {
      _images[messageId] = cached;
      return cached;
    }
    // The callback must not return the removed future, or the load would
    // wait on itself.
    return _imageLoads[messageId] ??= _fetchImage(
      messageId,
    ).whenComplete(() => _imageLoads.removeWhere((key, _) => key == messageId));
  }

  Future<Uint8List> _fetchImage(String messageId) async {
    final roomId = _roomId;
    if (roomId == null) throw StateError('Conversation unavailable');
    final result = await _chatRepository.fetchImage(roomId, messageId);
    return switch (result) {
      Err(:final failure) => throw StateError(
        ErrorHandler.getErrorMessage(failure),
      ),
      Ok(:final value) => () {
        _cacheImage(messageId, value);
        return value;
      }(),
    };
  }

  void _cacheImage(String messageId, Uint8List bytes) {
    _images
      ..remove(messageId)
      ..[messageId] = bytes;
    while (_images.length > _imageCacheLimit) {
      _images.remove(_images.keys.first);
    }
  }

  Future<void> markVisibleMessagesRead() async {
    final roomId = _roomId;
    if (roomId == null || isClosed) return;
    final peerMessages = state.messages.where(
      (message) => message.isFromPeer && message.id.isNotEmpty,
    );
    if (peerMessages.isEmpty) return;
    final id = peerMessages.last.id;
    if (id == _lastReadId) return;
    _pendingRead = (roomId: roomId, messageId: id);
    if (_markingRead) return;
    _markingRead = true;
    try {
      while (!isClosed) {
        final pending = _pendingRead;
        if (pending == null) break;
        _pendingRead = null;
        if (pending.roomId != _roomId || pending.messageId == _lastReadId) {
          continue;
        }
        final result = await _chatRepository.markRead(
          pending.roomId,
          pending.messageId,
        );
        if (result.isOk) _lastReadId = pending.messageId;
      }
    } finally {
      _markingRead = false;
    }
  }

  Future<void> updateTypingStatus(bool isTyping) async {
    if (isClosed || state.isRoomLocked) return;
    final result = await _chatRepository.sendTypingStatusResult(isTyping);
    if (result case Err(:final failure) when !isClosed) {
      emit(state.copyWith(errorMessage: ErrorHandler.getErrorMessage(failure)));
    }
  }

  void _updatePeerTyping(bool isTyping) {
    _peerTypingTimer?.cancel();
    if (isClosed) return;

    emit(state.copyWith(isPeerTyping: isTyping));
    if (isTyping) {
      _peerTypingTimer = Timer(_peerTypingTimeout, () {
        if (!isClosed) {
          emit(state.copyWith(isPeerTyping: false));
        }
      });
    }
  }

  void _handleConnectionState(ChatConnectionState connectionState) {
    if (isClosed) return;

    switch (connectionState) {
      case ChatConnecting():
        emit(state.copyWith(isConnecting: true, isConnected: false));
      case ChatConnected():
        _everConnected = true;
        emit(
          state.copyWith(
            isConnecting: false,
            isConnected: true,
            errorMessage: null,
            isAccessDenied: false,
          ),
        );
        final roomId = _roomId;
        if (roomId != null) _requestHistory(roomId);
      case ChatDisconnected():
        _historyRequested = false;
        emit(
          state.copyWith(
            isConnecting: false,
            isConnected: false,
            errorMessage: state.isRoomLocked
                ? null
                : _everConnected
                ? 'Connection lost. Reconnecting…'
                : state.errorMessage,
          ),
        );
        // Each failed attempt is spaced by the transport's backoff, so this
        // fetches replies at that pace on networks that block the socket.
        final roomId = _roomId;
        if (roomId != null && state.isRoomOpen && !state.isRoomLocked) {
          unawaited(_loadHistory(roomId, quiet: true));
          unawaited(closeIfTripChatEnded());
        }
    }
  }

  List<ChatMessage> _mergeMessages(
    List<ChatMessage> current,
    List<ChatMessage> incoming,
  ) {
    final messagesByKey = <String, ChatMessage>{};
    final peerReadThrough = _peerReadThrough;
    for (final message in [...current, ...incoming]) {
      final key = message.identityKey;
      final previous = messagesByKey[key];
      final keepsLocalKey =
          message.localKey.isEmpty && (previous?.localKey.isNotEmpty ?? false);
      final merged = keepsLocalKey
          ? message.copyWith(localKey: previous!.localKey)
          : message;
      final seen =
          !message.isFromPeer &&
          !_isLocal(message) &&
          ((previous?.deliveryStatus == ChatMessageDeliveryStatus.seen) ||
              (peerReadThrough != null &&
                  !message.createdAt.isAfter(peerReadThrough)));
      messagesByKey[key] = seen
          ? merged.copyWith(deliveryStatus: ChatMessageDeliveryStatus.seen)
          : merged;
    }
    final messages = messagesByKey.values.toList()
      ..sort((left, right) => left.createdAt.compareTo(right.createdAt));
    return List<ChatMessage>.unmodifiable(messages);
  }

  /// Matches server copies of this device's messages to their pending
  /// bubbles by client label only; equal text in older history never claims
  /// a bubble that is still on its way.
  List<ChatMessage> _mergeIncomingMessages(
    List<ChatMessage> current,
    List<ChatMessage> incoming,
  ) {
    final remaining = [...current];
    final delivered = <ChatMessage>[];
    for (final message in incoming) {
      final label = message.clientMessageId;
      final index = message.isFromPeer || label.isEmpty
          ? -1
          : remaining.indexWhere(
              (pending) =>
                  !pending.isFromPeer &&
                  pending.clientMessageId == label &&
                  pending.id != message.id,
            );
      if (index < 0) {
        delivered.add(message);
        continue;
      }
      final pending = remaining.removeAt(index);
      _acknowledgementTimers.remove(pending.id)?.cancel();
      final pendingBytes =
          _unsentImages.remove(pending.id) ?? _images.remove(pending.id);
      if (pendingBytes != null) _cacheImage(message.id, pendingBytes);
      delivered.add(message.copyWith(localKey: pending.displayKey));
    }
    return _mergeMessages(remaining, delivered);
  }

  String _newClientMessageId() {
    final buffer = StringBuffer();
    for (var index = 0; index < 16; index++) {
      buffer.write(_random.nextInt(256).toRadixString(16).padLeft(2, '0'));
    }
    return buffer.toString();
  }

  void _replacePendingMessage(
    ChatMessage previous,
    ChatMessage replacement, {
    bool clearError = false,
  }) {
    if (isClosed) return;
    final messages = [...state.messages];
    final index = messages.indexWhere((message) => message.id == previous.id);
    if (index < 0) return;
    messages[index] = replacement;
    emit(
      state.copyWith(
        messages: _mergeMessages(const [], messages),
        errorMessage: clearError ? null : state.errorMessage,
      ),
    );
  }

  void _handleChatFailure(Failure failure) {
    if (isClosed) return;
    final message = ErrorHandler.getErrorMessage(failure);
    if (failure is ChatRoomLockedFailure) {
      emit(
        state.copyWith(
          isConnecting: false,
          isConnected: false,
          isRoomLocked: true,
          messages: state.messages
              .map(
                (item) =>
                    item.deliveryStatus == ChatMessageDeliveryStatus.sending
                    ? item.copyWith(
                        deliveryStatus: ChatMessageDeliveryStatus.failed,
                      )
                    : item,
              )
              .toList(growable: false),
          isPeerTyping: false,
          lockReasonMessage: message,
          errorMessage: null,
          isAccessDenied: false,
        ),
      );
      return;
    }
    emit(
      state.copyWith(
        isConnecting: false,
        errorMessage: message,
        isAccessDenied: failure is ServerFailure && failure.statusCode == 403,
      ),
    );
  }

  @override
  Future<void> close() async {
    _pendingRead = null;
    _peerTypingTimer?.cancel();
    for (final timer in _acknowledgementTimers.values) {
      timer.cancel();
    }
    _acknowledgementTimers.clear();
    await _chatSubscription?.cancel();
    await _connectionStateSubscription?.cancel();
    await _chatRepository.terminateChatConnectionResult();
    await _chatRepository.dispose();
    return super.close();
  }
}
