import 'package:chat/src/domain/entities/chat_message.dart';
import 'package:chat/src/domain/entities/chat_peer.dart';
import 'package:equatable/equatable.dart';

class const ChatState({
  this.messages = const [],
  this.peer,
  this.isSendingImage = false,
  this.isLoadingHistory = false,
  this.hasOlderMessages = false,
  this.isLoadingOlderMessages = false,
  this.isConnecting = false,
  this.isConnected = false,
  this.isRoomLocked = false,
  this.isPeerTyping = false,
  this.lockReasonMessage = 'Chat is closed for this trip.',
  this.errorMessage,
  this.isAccessDenied = false,
}) extends Equatable {
  static const Object _unset = Object();

  final List<ChatMessage> messages;
  final ChatPeer? peer;
  final bool isSendingImage;
  final bool isLoadingHistory;
  final bool hasOlderMessages;
  final bool isLoadingOlderMessages;
  final bool isConnecting;
  final bool isConnected;
  final bool isRoomLocked;
  final bool isPeerTyping;
  final String lockReasonMessage;
  final String? errorMessage;
  final bool isAccessDenied;

  ChatState copyWith({
    List<ChatMessage>? messages,
    ChatPeer? peer,
    bool? isSendingImage,
    bool? isLoadingHistory,
    bool? hasOlderMessages,
    bool? isLoadingOlderMessages,
    bool? isConnecting,
    bool? isConnected,
    bool? isRoomLocked,
    bool? isPeerTyping,
    String? lockReasonMessage,
    Object? errorMessage = _unset,
    bool? isAccessDenied,
  }) {
    return ChatState(
      messages: messages ?? this.messages,
      peer: peer ?? this.peer,
      isSendingImage: isSendingImage ?? this.isSendingImage,
      isLoadingHistory: isLoadingHistory ?? this.isLoadingHistory,
      hasOlderMessages: hasOlderMessages ?? this.hasOlderMessages,
      isLoadingOlderMessages:
          isLoadingOlderMessages ?? this.isLoadingOlderMessages,
      isConnecting: isConnecting ?? this.isConnecting,
      isConnected: isConnected ?? this.isConnected,
      isRoomLocked: isRoomLocked ?? this.isRoomLocked,
      isPeerTyping: isPeerTyping ?? this.isPeerTyping,
      lockReasonMessage: lockReasonMessage ?? this.lockReasonMessage,
      isAccessDenied: isAccessDenied ?? this.isAccessDenied,
      errorMessage: identical(errorMessage, _unset)
          ? this.errorMessage
          : errorMessage as String?,
    );
  }

  @override
  List<Object?> get props => [
    messages,
    peer,
    isSendingImage,
    isLoadingHistory,
    hasOlderMessages,
    isLoadingOlderMessages,
    isConnecting,
    isConnected,
    isRoomLocked,
    isPeerTyping,
    lockReasonMessage,
    errorMessage,
    isAccessDenied,
  ];
}
