import 'package:chat/src/domain/entities/chat_message.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'chat_message_dto.freezed.dart';
part 'chat_message_dto.g.dart';

@freezed
abstract class ChatMessageDto with _$ChatMessageDto {
  const factory ChatMessageDto({
    @Default('') @JsonKey(readValue: _readId, fromJson: _trimmedId) String id,
    @Default('') @JsonKey(readValue: _readImageReference) String imageKey,
    @JsonKey(readValue: _readText, fromJson: _text) required String text,
    @JsonKey(readValue: _readSender, fromJson: _readSenderId)
    required String senderId,
    @JsonKey(readValue: _readCreatedAt, fromJson: _createdAt)
    required DateTime createdAt,
    @Default(ChatMessageDeliveryStatus.sent)
    @JsonKey(readValue: _readDeliveryStatus, fromJson: _deliveryStatus)
    ChatMessageDeliveryStatus deliveryStatus,
    @Default('')
    @JsonKey(name: 'client_message_id', fromJson: _clientMessageId)
    String clientMessageId,
  }) = _ChatMessageDto;

  const ChatMessageDto._();

  factory ChatMessageDto.fromJson(Map<String, dynamic> json) =>
      _$ChatMessageDtoFromJson(json)._withLegacyId();

  ChatMessageDto _withLegacyId() => id.isNotEmpty
      ? this
      : copyWith(
          id: 'legacy:$senderId:${createdAt.toUtc().toIso8601String()}:$text',
        );

  ChatMessage toEntity({required String currentUserId}) {
    return ChatMessage(
      id: id,
      imageKey: imageKey,
      text: text,
      senderId: senderId,
      isFromPeer: senderId != currentUserId,
      createdAt: createdAt.toLocal(),
      deliveryStatus: deliveryStatus,
      clientMessageId: clientMessageId,
    );
  }
}

Object? _readId(Map<dynamic, dynamic> json, String _) =>
    json['id'] ?? json['messageId'] ?? json['message_id'];

Object? _readText(Map<dynamic, dynamic> json, String _) =>
    json['text'] ?? json['message'];

Object? _readSender(Map<dynamic, dynamic> json, String _) =>
    json['senderId'] ?? json['sender_id'];

Object? _readCreatedAt(Map<dynamic, dynamic> json, String _) =>
    json['createdAt'] ?? json['created_at'];

Object? _readDeliveryStatus(Map<dynamic, dynamic> json, String _) =>
    json['seen'] == true
    ? 'seen'
    : json['deliveryStatus'] ?? json['delivery_status'];

String _trimmedId(Object? value) =>
    value is String && value.trim().isNotEmpty ? value.trim() : '';

String _text(Object? value) => _readString(value, 'text');

String _clientMessageId(Object? value) =>
    _readString(value, 'client_message_id');

DateTime _createdAt(Object? value) => _readDateTime(value, 'created_at');

String _readImageReference(Map<dynamic, dynamic> json, String _) {
  final url = _readString(json['image_url'], 'image_url');
  if (url.isNotEmpty) return url;
  final key = _readString(json['image_key'], 'image_key');
  if (key.isNotEmpty) return key;
  return json['has_image'] == true ? 'image' : '';
}

String _readString(Object? value, String field) {
  return switch (value) {
    null => '',
    final String text => text,
    _ => throw FormatException('Chat message $field must be a string.'),
  };
}

String _readSenderId(Object? value) {
  return switch (value) {
    null => '',
    final String senderId => senderId,
    final num senderId => senderId.toString(),
    _ => throw const FormatException(
      'Chat message sender_id must be a scalar.',
    ),
  };
}

DateTime _readDateTime(Object? value, String field) {
  return switch (value) {
    null => DateTime.now(),
    final String timestamp => DateTime.tryParse(timestamp) ?? DateTime.now(),
    _ => throw FormatException('Chat message $field must be a string.'),
  };
}

ChatMessageDeliveryStatus _deliveryStatus(Object? value) {
  return switch (value?.toString().trim().toLowerCase()) {
    'sending' => ChatMessageDeliveryStatus.sending,
    'sent' => ChatMessageDeliveryStatus.sent,
    'seen' => ChatMessageDeliveryStatus.seen,
    'delivered' => ChatMessageDeliveryStatus.delivered,
    'failed' => ChatMessageDeliveryStatus.failed,
    _ => ChatMessageDeliveryStatus.sent,
  };
}
