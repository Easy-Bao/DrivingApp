import 'package:chat/src/domain/entities/chat_message.dart';
import 'package:chat/src/domain/entities/chat_peer.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'chat_state.freezed.dart';

@freezed
abstract class ChatState with _$ChatState {
  const factory ChatState({
    @Default([]) List<ChatMessage> messages,
    ChatPeer? peer,
    @Default(false) bool isSendingImage,
    @Default(false) bool isLoadingHistory,
    @Default(false) bool hasOlderMessages,
    @Default(false) bool isLoadingOlderMessages,
    @Default(false) bool isConnecting,
    @Default(false) bool isConnected,
    @Default(false) bool isRoomLocked,
    @Default(false) bool isPeerTyping,
    @Default('Chat is closed for this trip.') String lockReasonMessage,
    String? errorMessage,
    @Default(false) bool isAccessDenied,

    /// The server opened this room for the user, so text and pictures can go
    /// over plain requests while the live connection is down.
    @Default(false) bool isRoomOpen,
  }) = _ChatState;

  const ChatState._();

  bool get canSendMessage => !isRoomLocked && (isConnected || isRoomOpen);
}
