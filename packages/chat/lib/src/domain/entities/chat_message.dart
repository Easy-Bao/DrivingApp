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
}) extends Equatable {
  final String id;
  final String imageKey;
  bool get hasImage => imageKey.isNotEmpty;
  final String text;
  final String senderId;
  final bool isFromPeer;
  final DateTime createdAt;
  final ChatMessageDeliveryStatus deliveryStatus;

  /// Client-side identity that survives the server echo, so a sent message
  /// keeps its bubble while its id changes from pending to delivered.
  final String localKey;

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
  ];
}
