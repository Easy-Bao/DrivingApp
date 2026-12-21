// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'chat_message.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$ChatMessage {
  String get id;
  String get imageKey;
  String get text;
  String get senderId;
  bool get isFromPeer;
  DateTime get createdAt;
  ChatMessageDeliveryStatus get deliveryStatus;
  String get localKey;

  /// The label this device gave its own message, echoed back by the server so
  /// the pending bubble is matched by label rather than by text.
  String get clientMessageId;

  /// Create a copy of ChatMessage
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $ChatMessageCopyWith<ChatMessage> get copyWith =>
      _$ChatMessageCopyWithImpl<ChatMessage>(this as ChatMessage, _$identity);

  @override
  bool operator ==(Object other) {
    final _this = this as ChatMessage;
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is ChatMessage &&
            (identical(other.id, _this.id) || other.id == _this.id) &&
            (identical(other.imageKey, _this.imageKey) ||
                other.imageKey == _this.imageKey) &&
            (identical(other.text, _this.text) || other.text == _this.text) &&
            (identical(other.senderId, _this.senderId) ||
                other.senderId == _this.senderId) &&
            (identical(other.isFromPeer, _this.isFromPeer) ||
                other.isFromPeer == _this.isFromPeer) &&
            (identical(other.createdAt, _this.createdAt) ||
                other.createdAt == _this.createdAt) &&
            (identical(other.deliveryStatus, _this.deliveryStatus) ||
                other.deliveryStatus == _this.deliveryStatus) &&
            (identical(other.localKey, _this.localKey) ||
                other.localKey == _this.localKey) &&
            (identical(other.clientMessageId, _this.clientMessageId) ||
                other.clientMessageId == _this.clientMessageId));
  }

  @override
  int get hashCode {
    final _this = this as ChatMessage;
    return Object.hash(
      runtimeType,
      _this.id,
      _this.imageKey,
      _this.text,
      _this.senderId,
      _this.isFromPeer,
      _this.createdAt,
      _this.deliveryStatus,
      _this.localKey,
      _this.clientMessageId,
    );
  }

  @override
  String toString() {
    final _this = this as ChatMessage;
    return 'ChatMessage(id: ${_this.id}, imageKey: ${_this.imageKey}, text: ${_this.text}, senderId: ${_this.senderId}, isFromPeer: ${_this.isFromPeer}, createdAt: ${_this.createdAt}, deliveryStatus: ${_this.deliveryStatus}, localKey: ${_this.localKey}, clientMessageId: ${_this.clientMessageId})';
  }
}

/// @nodoc
abstract mixin class $ChatMessageCopyWith<$Res> {
  factory $ChatMessageCopyWith(
    ChatMessage value,
    $Res Function(ChatMessage) _then,
  ) = _$ChatMessageCopyWithImpl;
  @useResult
  $Res call({
    String id,
    String imageKey,
    String text,
    String senderId,
    bool isFromPeer,
    DateTime createdAt,
    ChatMessageDeliveryStatus deliveryStatus,
    String localKey,
    String clientMessageId,
  });
}

/// @nodoc
class _$ChatMessageCopyWithImpl<$Res> implements $ChatMessageCopyWith<$Res> {
  _$ChatMessageCopyWithImpl(this._self, this._then);

  final ChatMessage _self;
  final $Res Function(ChatMessage) _then;

  /// Create a copy of ChatMessage
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? imageKey = null,
    Object? text = null,
    Object? senderId = null,
    Object? isFromPeer = null,
    Object? createdAt = null,
    Object? deliveryStatus = null,
    Object? localKey = null,
    Object? clientMessageId = null,
  }) {
    return _then(
      ChatMessage(
        id: null == id
            ? _self.id
            : id // ignore: cast_nullable_to_non_nullable
                  as String,
        imageKey: null == imageKey
            ? _self.imageKey
            : imageKey // ignore: cast_nullable_to_non_nullable
                  as String,
        text: null == text
            ? _self.text
            : text // ignore: cast_nullable_to_non_nullable
                  as String,
        senderId: null == senderId
            ? _self.senderId
            : senderId // ignore: cast_nullable_to_non_nullable
                  as String,
        isFromPeer: null == isFromPeer
            ? _self.isFromPeer
            : isFromPeer // ignore: cast_nullable_to_non_nullable
                  as bool,
        createdAt: null == createdAt
            ? _self.createdAt
            : createdAt // ignore: cast_nullable_to_non_nullable
                  as DateTime,
        deliveryStatus: null == deliveryStatus
            ? _self.deliveryStatus
            : deliveryStatus // ignore: cast_nullable_to_non_nullable
                  as ChatMessageDeliveryStatus,
        localKey: null == localKey
            ? _self.localKey
            : localKey // ignore: cast_nullable_to_non_nullable
                  as String,
        clientMessageId: null == clientMessageId
            ? _self.clientMessageId
            : clientMessageId // ignore: cast_nullable_to_non_nullable
                  as String,
      ),
    );
  }
}

/// @nodoc

class _ChatMessage extends ChatMessage {
  const _ChatMessage({
    this.id = '',
    this.imageKey = '',
    required this.text,
    required this.senderId,
    required this.isFromPeer,
    required this.createdAt,
    this.deliveryStatus = ChatMessageDeliveryStatus.sent,
    this.localKey = '',
    this.clientMessageId = '',
  }) : super._();

  @override
  @JsonKey()
  final String id;
  @override
  @JsonKey()
  final String imageKey;
  @override
  final String text;
  @override
  final String senderId;
  @override
  final bool isFromPeer;
  @override
  final DateTime createdAt;
  @override
  @JsonKey()
  final ChatMessageDeliveryStatus deliveryStatus;
  @override
  @JsonKey()
  final String localKey;

  /// The label this device gave its own message, echoed back by the server so
  /// the pending bubble is matched by label rather than by text.
  @override
  @JsonKey()
  final String clientMessageId;

  /// Create a copy of ChatMessage
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$ChatMessageCopyWith<_ChatMessage> get copyWith =>
      __$ChatMessageCopyWithImpl<_ChatMessage>(this, _$identity);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _ChatMessage &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.imageKey, imageKey) ||
                other.imageKey == imageKey) &&
            (identical(other.text, text) || other.text == text) &&
            (identical(other.senderId, senderId) ||
                other.senderId == senderId) &&
            (identical(other.isFromPeer, isFromPeer) ||
                other.isFromPeer == isFromPeer) &&
            (identical(other.createdAt, createdAt) ||
                other.createdAt == createdAt) &&
            (identical(other.deliveryStatus, deliveryStatus) ||
                other.deliveryStatus == deliveryStatus) &&
            (identical(other.localKey, localKey) ||
                other.localKey == localKey) &&
            (identical(other.clientMessageId, clientMessageId) ||
                other.clientMessageId == clientMessageId));
  }

  @override
  int get hashCode {
    return Object.hash(
      runtimeType,
      id,
      imageKey,
      text,
      senderId,
      isFromPeer,
      createdAt,
      deliveryStatus,
      localKey,
      clientMessageId,
    );
  }

  @override
  String toString() {
    return 'ChatMessage(id: $id, imageKey: $imageKey, text: $text, senderId: $senderId, isFromPeer: $isFromPeer, createdAt: $createdAt, deliveryStatus: $deliveryStatus, localKey: $localKey, clientMessageId: $clientMessageId)';
  }
}

/// @nodoc
abstract mixin class _$ChatMessageCopyWith<$Res>
    implements $ChatMessageCopyWith<$Res> {
  factory _$ChatMessageCopyWith(
    _ChatMessage value,
    $Res Function(_ChatMessage) _then,
  ) = __$ChatMessageCopyWithImpl;
  @override
  @useResult
  $Res call({
    String id,
    String imageKey,
    String text,
    String senderId,
    bool isFromPeer,
    DateTime createdAt,
    ChatMessageDeliveryStatus deliveryStatus,
    String localKey,
    String clientMessageId,
  });
}

/// @nodoc
class __$ChatMessageCopyWithImpl<$Res> implements _$ChatMessageCopyWith<$Res> {
  __$ChatMessageCopyWithImpl(this._self, this._then);

  final _ChatMessage _self;
  final $Res Function(_ChatMessage) _then;

  /// Create a copy of ChatMessage
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? id = null,
    Object? imageKey = null,
    Object? text = null,
    Object? senderId = null,
    Object? isFromPeer = null,
    Object? createdAt = null,
    Object? deliveryStatus = null,
    Object? localKey = null,
    Object? clientMessageId = null,
  }) {
    return _then(
      _ChatMessage(
        id: null == id
            ? _self.id
            : id // ignore: cast_nullable_to_non_nullable
                  as String,
        imageKey: null == imageKey
            ? _self.imageKey
            : imageKey // ignore: cast_nullable_to_non_nullable
                  as String,
        text: null == text
            ? _self.text
            : text // ignore: cast_nullable_to_non_nullable
                  as String,
        senderId: null == senderId
            ? _self.senderId
            : senderId // ignore: cast_nullable_to_non_nullable
                  as String,
        isFromPeer: null == isFromPeer
            ? _self.isFromPeer
            : isFromPeer // ignore: cast_nullable_to_non_nullable
                  as bool,
        createdAt: null == createdAt
            ? _self.createdAt
            : createdAt // ignore: cast_nullable_to_non_nullable
                  as DateTime,
        deliveryStatus: null == deliveryStatus
            ? _self.deliveryStatus
            : deliveryStatus // ignore: cast_nullable_to_non_nullable
                  as ChatMessageDeliveryStatus,
        localKey: null == localKey
            ? _self.localKey
            : localKey // ignore: cast_nullable_to_non_nullable
                  as String,
        clientMessageId: null == clientMessageId
            ? _self.clientMessageId
            : clientMessageId // ignore: cast_nullable_to_non_nullable
                  as String,
      ),
    );
  }
}
