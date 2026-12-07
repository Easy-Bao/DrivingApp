import 'package:equatable/equatable.dart';

enum ChatMessageDeliveryStatus { sending, sent, delivered, seen, failed }

class const ChatMessage({
  this.id = '',
  this.imageKey = '',
  required this.text,
  required this.senderId,
  required this.isFromPeer,
  required this.createdAt,
  this.deliveryStatus = ChatMessageDeliveryStatus.sent,
  this.localKey = '',
  this.clientMessageId = '',
}) extends Equatable {
  final String id;
  final String imageKey;
  bool get hasImage => imageKey.isNotEmpty;
  final String text;
  final String senderId;
  final bool isFromPeer;
  final DateTime createdAt;
  final ChatMessageDeliveryStatus deliveryStatus;
  final String localKey;

  /// The label this device gave its own message, echoed back by the server so
  /// the pending bubble is matched by label rather than by text.
  final String clientMessageId;

  ChatMessage copyWith({
    ChatMessageDeliveryStatus? deliveryStatus,
    String? localKey,
  }) {
    return ChatMessage(
      id: id,
      imageKey: imageKey,
      text: text,
      senderId: senderId,
      isFromPeer: isFromPeer,
      createdAt: createdAt,
      deliveryStatus: deliveryStatus ?? this.deliveryStatus,
      localKey: localKey ?? this.localKey,
      clientMessageId: clientMessageId,
    );
  }

  String get identityKey => id.isNotEmpty
      ? 'id:$id'
      : 'legacy:$senderId:${createdAt.toUtc().toIso8601String()}:$text';

  String get displayKey => localKey.isNotEmpty ? localKey : identityKey;

  @override
  List<Object?> get props => [
    id,
    imageKey,
    text,
    senderId,
    isFromPeer,
    createdAt,
    deliveryStatus,
    localKey,
    clientMessageId,
  ];
}
