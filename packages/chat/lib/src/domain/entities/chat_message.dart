import 'package:freezed_annotation/freezed_annotation.dart';

part 'chat_message.freezed.dart';

enum ChatMessageDeliveryStatus { sending, sent, delivered, seen, failed }

@freezed
abstract class ChatMessage with _$ChatMessage {
  const factory ChatMessage({
    @Default('') String id,
    @Default('') String imageKey,
    required String text,
    required String senderId,
    required bool isFromPeer,
    required DateTime createdAt,
    @Default(ChatMessageDeliveryStatus.sent)
    ChatMessageDeliveryStatus deliveryStatus,
    @Default('') String localKey,

    /// The label this device gave its own message, echoed back by the server so
    /// the pending bubble is matched by label rather than by text.
    @Default('') String clientMessageId,
  }) = _ChatMessage;

  const ChatMessage._();

  bool get hasImage => imageKey.isNotEmpty;

  String get identityKey => id.isNotEmpty
      ? 'id:$id'
      : 'legacy:$senderId:${createdAt.toUtc().toIso8601String()}:$text';

  String get displayKey => localKey.isNotEmpty ? localKey : identityKey;
}
